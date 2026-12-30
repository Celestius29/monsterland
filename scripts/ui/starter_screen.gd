class_name StarterScreen
extends PanelContainer
## Getting to know the keeper's three young creatures, and taking one along.

signal chosen

var context: GameContext

var _index: int = 0
var _stage := CreatureStage.new()
var _detail := VBoxContainer.new()
var _tabs := HBoxContainer.new()
var _confirm: Button
var _is_asking: bool = false


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	column.add_child(UiTheme.make_title("Who will come with you?"))
	_tabs.add_theme_constant_override("separation", 8)
	column.add_child(_tabs)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	column.add_child(row)
	_stage.custom_minimum_size = Vector2(520, 470)
	row.add_child(_stage)
	_detail.custom_minimum_size = Vector2(480, 470)
	_detail.add_theme_constant_override("separation", 9)
	row.add_child(_detail)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 12)
	last.alignment = BoxContainer.ALIGNMENT_END
	last.add_child(UiTheme.make_label("The other two stay with Maren. You can meet their kind in the wild.", 18, UiTheme.MUTED))
	_confirm = UiTheme.make_button("", _on_confirm)
	last.add_child(_confirm)
	column.add_child(last)


func show_starter(index: int) -> void:
	_index = index
	refresh()


func refresh() -> void:
	_is_asking = false
	for child: Node in _tabs.get_children():
		child.queue_free()
	for i in Starters.SPECIES.size():
		var species := Definitions.creatures[Starters.SPECIES[i]]
		var tab := UiTheme.make_button("  %s   %s" % [species.display_name, Elements.get_name_of(species.element)], show_starter.bind(i))
		tab.icon = UiTheme.get_creature_icon(species.id)
		tab.expand_icon = true
		tab.custom_minimum_size = Vector2(336, 56)
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i == _index:
			tab.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.26, 0.24, 0.19), 6, 10, Elements.get_color(species.element)))
		_tabs.add_child(tab)
	var state := Starters.make_state(_index)
	_stage.show_creature(state)
	_show_detail(state)
	_confirm.text = "Take %s along" % state.get_definition().display_name


func _show_detail(state: CreatureState) -> void:
	for child: Node in _detail.get_children():
		child.queue_free()
	var definition := state.get_definition()
	_detail.add_child(UiTheme.make_title(definition.display_name, 30))
	_detail.add_child(UiTheme.make_label("%s   Level %d   %s" % [Elements.get_name_of(definition.element), state.level,
			CreatureState.PERSONALITY_NAMES[state.personality]], 20, Elements.get_color(definition.element).lightened(0.25)))
	_add_text(Starters.NATURES[_index], UiTheme.TEXT)
	_add_text(Starters.ROLES[_index] + ".", UiTheme.ACCENT)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 20)
	for entry: Array in [["Health", state.get_max_health()], ["Attack", state.get_attack()], ["Defence", state.get_defence()], ["Speed", state.get_speed()]]:
		stats.add_child(UiTheme.make_label("%s %d" % [entry[0], roundi(entry[1])], 19))
	_detail.add_child(stats)
	for ability: AbilityDefinition in definition.abilities:
		_add_text("%s: %s" % [ability.display_name, ability.description], UiTheme.TEXT)
	_add_text("%s: %s" % [definition.passive.display_name, definition.passive.description], UiTheme.TEXT)
	_add_text(Elements.describe_matchups(definition.element), UiTheme.MUTED)


func _add_text(text: String, color: Color) -> void:
	var label := UiTheme.make_label(text, 19, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 480
	_detail.add_child(label)


func _on_confirm() -> void:
	# Asked twice, because it happens only once.
	if not _is_asking:
		_is_asking = true
		_confirm.text = "Yes, %s it is" % Definitions.creatures[Starters.SPECIES[_index]].display_name
		return
	chosen.emit()
	context.starters.choose(_index)
