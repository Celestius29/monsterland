class_name CompanionScreen
extends PanelContainer
## Lists companions and shows the chosen one: stats, genes, skills, evolution
## and, beside a nest, raising young.

var context: GameContext

var _list := VBoxContainer.new()
var _detail := VBoxContainer.new()
var _shown: CreatureState
var _first_parent: CreatureState


func setup(new_context: GameContext) -> void:
	context = new_context
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 14)
	left.add_child(UiTheme.make_title("Companions"))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(380, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	left.add_child(scroll)
	row.add_child(left)
	_detail.custom_minimum_size = Vector2(560, 0)
	_detail.add_theme_constant_override("separation", 10)
	row.add_child(_detail)
	context.party.changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh.call_deferred())


func refresh() -> void:
	var party := context.party
	if _shown not in party.members and _shown not in party.resting:
		_shown = party.get_selected()
	for child: Node in _list.get_children():
		child.queue_free()
	if party.members.is_empty() and party.resting.is_empty():
		_add_note(_list, "No companions yet. Feed a wild creature sunberries until it trusts you, or throw a bond charm at one that is worn down.")
	for state: CreatureState in party.members:
		_list.add_child(_make_entry(state))
	if not party.resting.is_empty():
		_list.add_child(UiTheme.make_label("Resting at home", 18, UiTheme.MUTED))
		for state: CreatureState in party.resting:
			_list.add_child(_make_entry(state))
	_show_detail()


func _make_entry(state: CreatureState) -> Button:
	var button := UiTheme.make_button("", func() -> void:
		_shown = state
		if state in context.party.members:
			context.party.select(context.party.members.find(state))
		refresh())
	button.icon = UiTheme.get_creature_icon(state.species)
	button.expand_icon = true
	button.custom_minimum_size.y = 68
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text = "  %s\n  Level %d, %d%% health" % [state.get_display_name(), state.level, roundi(state.health_share * 100.0)]
	if state.is_egg():
		button.text = "  %s egg\n  Hatches in %d h" % [state.get_display_name(), ceili(state.hatch_hours)]
	if state == _shown:
		button.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.26, 0.24, 0.19), 6, 10, UiTheme.ACCENT))
	return button


func _show_detail() -> void:
	for child: Node in _detail.get_children():
		child.queue_free()
	if not _shown:
		return
	var state := _shown
	var definition := state.get_definition()
	var name_edit := LineEdit.new()
	name_edit.text = state.get_display_name()
	name_edit.max_length = 18
	name_edit.tooltip_text = "Type a name and press Enter"
	name_edit.text_submitted.connect(func(text: String) -> void:
		state.nickname = text.strip_edges()
		name_edit.release_focus()
		context.party.changed.emit())
	_detail.add_child(name_edit)
	_add_note(_detail, definition.description)
	var facts := "%s, %s, level %d" % [Elements.get_name_of(definition.element), CreatureState.PERSONALITY_NAMES[state.personality].to_lower(), state.level]
	if state.generation > 1:
		facts += ", generation %d" % state.generation
	_detail.add_child(UiTheme.make_label(facts, 20, UiTheme.ACCENT))
	_add_note(_detail, Elements.describe_matchups(definition.element))
	_add_note(_detail, "Loves %s." % Tastes.describe(definition.element))
	if state.is_egg():
		_add_note(_detail, "Warm and quiet. It hatches in about %d hours." % ceili(state.hatch_hours))
	else:
		_add_stats(state)
		_add_skills(definition)
		_add_evolutions(state)
	_add_buttons(state)


func _add_stats(state: CreatureState) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 22)
	var rows := [
		["Health", state.get_max_health(), &"vigour"], ["Attack", state.get_attack(), &"might"],
		["Defence", state.get_defence(), &"hide"], ["Speed", state.get_speed(), &"swiftness"]]
	for entry: Array in rows:
		grid.add_child(UiTheme.make_label(entry[0], 19, UiTheme.MUTED))
		grid.add_child(UiTheme.make_label("%.1f" % entry[1] if entry[0] == "Speed" else str(roundi(entry[1])), 19))
		var row := HBoxContainer.new()
		var bar := StatBar.create(UiTheme.ACCENT, Vector2(170, 10))
		bar.set_share(float(state.genes[entry[2]]) / CreatureState.MAX_GENE)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		row.add_child(UiTheme.make_label("  %s %d" % [String(entry[2]).capitalize(), state.genes[entry[2]]], 17, UiTheme.MUTED))
		grid.add_child(row)
	_detail.add_child(grid)
	_detail.add_child(UiTheme.make_label("Experience %d / %d     Bond %d%%" % [
			state.experience, state.get_experience_to_next(), floori(state.bond)], 18, UiTheme.MUTED))


func _add_skills(definition: CreatureDefinition) -> void:
	for ability: AbilityDefinition in definition.abilities:
		var label := UiTheme.make_label("%s: %s" % [ability.display_name, ability.description], 19)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Elements.get_color(ability.element).lightened(0.3))
		_detail.add_child(label)
	if definition.passive:
		var passive := UiTheme.make_label("%s: %s" % [definition.passive.display_name, definition.passive.description], 19)
		passive.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail.add_child(passive)


## Each way it can change, what that still asks for, and a stone if there is one to use.
func _add_evolutions(state: CreatureState) -> void:
	var party := context.party
	var place := EvolutionPlace.from_context(context)
	var stone := party.get_stone_for(state)
	for path: EvolutionPath in state.get_definition().evolutions:
		var form := Definitions.creatures[path.into]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_detail.add_child(row)
		var missing := path.get_obstacles(state, place)
		var button := UiTheme.make_button("Evolve into %s" % form.display_name, func() -> void: party.evolve(state, path))
		button.disabled = not missing.is_empty()
		row.add_child(button)
		if not missing.is_empty() and not stone.is_empty() and path.get_obstacles(state, place, true).is_empty():
			row.add_child(UiTheme.make_button("Use %s" % Definitions.items[stone].display_name,
					func() -> void: party.evolve(state, path, true)))
		if not path.calling.is_empty():
			_add_note(_detail, path.calling)
		if not missing.is_empty():
			_add_note(_detail, "Needs %s." % ", ".join(missing))


func _add_buttons(state: CreatureState) -> void:
	var party := context.party
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	_detail.add_child(row)
	var is_travelling := state in party.members
	if is_travelling and not state.is_egg():
		row.add_child(UiTheme.make_button("Send back" if party.is_out(state) else "Call", party.toggle_active))
	var food := party.find_food_for(state)
	if food and not state.is_egg() and not party.is_out(state) and state.health_share < 1.0:
		row.add_child(UiTheme.make_button("Feed it %s" % food.display_name.to_lower(), party.nurse.bind(state, food)))
	row.add_child(UiTheme.make_button("Leave at home" if is_travelling else "Travel together", party.swap.bind(state)))
	_add_nest_button(row, state)
	var release := Button.new()
	release.text = "Set free"
	row.add_child(release)
	release.pressed.connect(func() -> void:
		# Asks once more on the same button, because this cannot be undone.
		if release.text == "Set free":
			release.text = "Really set free?"
		else:
			party.release(state))


func _add_nest_button(row: Container, state: CreatureState) -> void:
	var stations := context.settlement.get_stations_near(context.player.controller.global_position)
	if &"nest" not in stations or state.is_egg():
		return
	if not _first_parent or _first_parent == state:
		row.add_child(UiTheme.make_button("Choose as first parent", func() -> void:
			_first_parent = state
			context.post("Now choose the second parent.")
			refresh()))
		return
	var obstacle := CreatureState.get_breeding_obstacle(_first_parent, state)
	var button := UiTheme.make_button("Raise young with %s" % _first_parent.get_display_name(), func() -> void:
		var child := CreatureState.breed(_first_parent, state, context.random)
		_first_parent = null
		context.party.add(child)
		context.post("There is an egg in the nest."))
	button.disabled = not obstacle.is_empty()
	button.tooltip_text = obstacle
	row.add_child(button)
	var cancel := UiTheme.make_button("Choose another first parent", func() -> void:
		_first_parent = null
		refresh())
	row.add_child(cancel)
	if not obstacle.is_empty():
		_add_note(_detail, obstacle + ".")


func _add_note(parent: Container, text: String) -> void:
	var label := UiTheme.make_label(text, 19, UiTheme.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 340
	parent.add_child(label)
