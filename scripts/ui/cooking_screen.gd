class_name CookingScreen
extends PanelContainer
## Cooking at one fire, pot or oven: choosing a dish or trying something new, and then
## minding it until it is done.

const MOST_BATCHES: int = 5
const RESULT_TEXT: Dictionary[CookingSession.Result, String] = {
	CookingSession.Result.UNDERDONE: "A little raw in the middle. Some of it is good.",
	CookingSession.Result.FINE: "That will do nicely.",
	CookingSession.Result.PERFECT: "Perfect. There is even some to spare.",
	CookingSession.Result.BURNT: "Burnt. You save what you can."}

var context: GameContext
var station: Structure

var _title := UiTheme.make_title("")
var _list := VBoxContainer.new()
var _detail := VBoxContainer.new()
var _gauge := HeatGauge.new()
var _call := UiTheme.make_title("", 28)
var _shown: RecipeDefinition
var _is_trying: bool = false
var _batches: int = 1
## What goes into something new, up to four kinds.
var _mixture: Array[StringName] = []
var _session: CookingSession
var _cooking: RecipeDefinition
var _view: CookingView
var _outcome: String = ""


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	column.add_child(_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	column.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330, 540)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	row.add_child(scroll)
	_detail.custom_minimum_size = Vector2(430, 0)
	_detail.add_theme_constant_override("separation", 12)
	row.add_child(_detail)


func _exit_tree() -> void:
	for part: Control in [_gauge, _call]:
		if not part.get_parent():
			part.queue_free()


func show_station(new_station: Structure) -> void:
	station = new_station
	_shown = null
	_is_trying = false
	_batches = 1
	_mixture.clear()
	_outcome = ""


func refresh() -> void:
	if _session:
		return
	var kind := station.definition.station
	_title.text = station.definition.display_name
	var known: Array[RecipeDefinition] = []
	var rumoured: Array[RecipeDefinition] = []
	for recipe: RecipeDefinition in Cooking.get_recipes(kind):
		if context.player.knows(recipe.id):
			known.append(recipe)
		elif recipe.discovery == RecipeDefinition.Discovery.TRIED:
			rumoured.append(recipe)
	# What can be cooked right now comes first.
	var ready := known.filter(func(recipe: RecipeDefinition) -> bool: return _can_cook(recipe))
	known = ready + known.filter(func(recipe: RecipeDefinition) -> bool: return recipe not in ready)
	if not _shown and not _is_trying:
		if known.is_empty():
			_is_trying = true
		else:
			_shown = known[0]
	for child: Node in _list.get_children():
		child.queue_free()
	var try := UiTheme.make_button("  Try something new", func() -> void: _choose(null))
	try.custom_minimum_size.y = 46
	try.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mark(try, _is_trying)
	_list.add_child(try)
	for recipe: RecipeDefinition in known:
		_list.add_child(_make_entry(recipe, recipe in ready))
	if not rumoured.is_empty():
		_list.add_child(UiTheme.make_label("Not found yet", 18, UiTheme.MUTED))
		for recipe: RecipeDefinition in rumoured:
			_add_note(_list, recipe.hint)
	_show_detail()


func is_cooking() -> bool:
	return _session != null


## Whatever is on the fire comes off as it is, so nothing is lost by walking away.
func leave() -> void:
	if _session:
		_finish()


func _process(delta: float) -> void:
	if not _session:
		return
	_session.update(delta)
	var heat := _session.heat
	_view.show_heat(heat, smoothstep(_session.done_to, 1.0, heat))
	var text := "Wait for it"
	if _session.wants_stir():
		text = KeyBindings.fill_in("Stir!  {interact}")
	elif heat >= _session.done_to:
		text = KeyBindings.fill_in("It is catching!  {interact}")
	elif heat >= _session.done_from:
		text = KeyBindings.fill_in("Now! Take it off  {interact}")
	_call.text = text
	_call.modulate = HeatGauge.DONE if text != "Wait for it" else UiTheme.MUTED
	if _session.is_over:
		_finish()


func _input(event: InputEvent) -> void:
	if _session and is_visible_in_tree() and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"jump")):
		_session.press()
		get_viewport().set_input_as_handled()


func _choose(recipe: RecipeDefinition) -> void:
	_shown = recipe
	_is_trying = recipe == null
	_batches = 1
	_outcome = ""
	refresh()


func _can_cook(recipe: RecipeDefinition, batches: int = 1) -> bool:
	return not Cooking.gather(recipe, context.player.inventory, batches).is_empty()


func _show_detail() -> void:
	for child: Node in _detail.get_children():
		if child in [_gauge, _call]:
			_detail.remove_child(child)
		else:
			child.queue_free()
	if _is_trying:
		_show_mixture()
	elif _shown:
		_show_recipe()
	if not _outcome.is_empty():
		_add_note(_detail, _outcome, UiTheme.ACCENT)


func _show_recipe() -> void:
	var dish := _shown.get_dish()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(_make_icon(dish.id, 92))
	var names := VBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_child(UiTheme.make_title(dish.display_name, 26))
	if dish.rarity > ItemDefinition.Rarity.COMMON:
		names.add_child(UiTheme.make_label(ItemDefinition.RARITY_NAMES[dish.rarity], 17, ItemDefinition.RARITY_COLORS[dish.rarity]))
	head.add_child(names)
	_detail.add_child(head)
	_add_note(_detail, dish.describe())
	for ingredient: StringName in _shown.ingredients:
		var has := Cooking.count_available(ingredient, context.player.inventory)
		var needed := _shown.ingredients[ingredient] * _batches
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var choices := Cooking.get_choices(ingredient, context.player.inventory)
		var icon: StringName = ingredient
		if ingredient.begins_with(RecipeDefinition.ANY):
			icon = choices[0] if not choices.is_empty() else &""
		row.add_child(_make_icon(icon, 34))
		row.add_child(UiTheme.make_label("%s   %d / %d" % [RecipeDefinition.get_ingredient_name(ingredient), has, needed], 20,
				UiTheme.TEXT if has >= needed else Color(0.86, 0.5, 0.4)))
		_detail.add_child(row)
	var amounts := HBoxContainer.new()
	amounts.add_theme_constant_override("separation", 10)
	var less := UiTheme.make_button(" - ", _change_batches.bind(-1))
	less.disabled = _batches <= 1
	var more := UiTheme.make_button(" + ", _change_batches.bind(1))
	more.disabled = _batches >= MOST_BATCHES or not _can_cook(_shown, _batches + 1)
	amounts.add_child(less)
	amounts.add_child(UiTheme.make_label("%d at once" % _batches, 20))
	amounts.add_child(more)
	_detail.add_child(amounts)
	var is_possible := _can_cook(_shown, _batches)
	var cook := UiTheme.make_button("Cook", _cook.bind(_shown))
	cook.disabled = not is_possible
	_detail.add_child(cook)
	var practice: int = context.player.cooked.get(_shown.id, 0)
	if practice >= Cooking.MASTERY:
		var leave_it := UiTheme.make_button("Cook without watching", _cook.bind(_shown, true))
		leave_it.disabled = not is_possible
		leave_it.tooltip_text = "Your hands know this one. It always turns out fine, but never perfect."
		_detail.add_child(leave_it)
	else:
		_add_note(_detail, "Turned out well %d of %d times. After that it no longer needs watching." % [practice, Cooking.MASTERY])


func _show_mixture() -> void:
	_detail.add_child(UiTheme.make_title("Try something new", 26))
	_add_note(_detail, "Put in one each of up to four things and see what comes of it.")
	var pan := HBoxContainer.new()
	pan.add_theme_constant_override("separation", 6)
	for i in Cooking.MOST_KINDS:
		var slot := ItemSlot.new(i)
		if i < _mixture.size():
			slot.show_stack(_mixture[i], 1)
		slot.clicked.connect(func(index: int) -> void:
			if index < _mixture.size():
				_mixture.remove_at(index)
				refresh())
		pan.add_child(slot)
	_detail.add_child(pan)
	var cook := UiTheme.make_button("See what happens", _try_mixture)
	cook.disabled = _mixture.is_empty()
	_detail.add_child(cook)
	_detail.add_child(UiTheme.make_label("From your bag", 18, UiTheme.MUTED))
	var bag := HFlowContainer.new()
	bag.custom_minimum_size.x = 420
	var seen: Array[StringName] = []
	for slot: Inventory.Slot in context.player.inventory.slots:
		if slot.is_empty() or slot.item in seen or slot.item in _mixture or not Cooking.is_ingredient(Definitions.items[slot.item]):
			continue
		seen.append(slot.item)
		var choice := ItemSlot.new(seen.size() - 1)
		choice.show_stack(slot.item, context.player.inventory.count(slot.item))
		choice.clicked.connect(func(index: int) -> void:
			if _mixture.size() < Cooking.MOST_KINDS:
				_mixture.append(seen[index])
				_outcome = ""
				refresh())
		bag.add_child(choice)
	if seen.is_empty() and _mixture.is_empty():
		_add_note(_detail, "You have nothing to cook with. Look for plants, or something that was running about.")
	_detail.add_child(bag)


func _change_batches(by: int) -> void:
	_batches = clampi(_batches + by, 1, MOST_BATCHES)
	refresh()


func _try_mixture() -> void:
	var inventory := context.player.inventory
	var recipe := Cooking.find_match(_mixture, station.definition.station)
	if recipe and recipe.discovery == RecipeDefinition.Discovery.TAUGHT and not context.player.knows(recipe.id):
		_outcome = "This wants to be something, but you can't tell what. Somebody must know how it is done."
		refresh()
		return
	if recipe and context.player.knows(recipe.id):
		_choose(recipe)
		_outcome = "You know this one."
		refresh()
		return
	for item: StringName in _mixture:
		inventory.remove(item, 1)
	_mixture.clear()
	if recipe:
		context.player.learn(recipe.id)
		_shown = recipe
		_is_trying = false
		_start(recipe)
		return
	context.player.collect(Cooking.FAILURE, 1)
	context.play(&"cook_burnt", station.global_position)
	_outcome = "Well. It is hot, and it is on a plate."
	refresh()


func _cook(recipe: RecipeDefinition, is_unwatched: bool = false) -> void:
	var needed := Cooking.gather(recipe, context.player.inventory, _batches)
	if needed.is_empty():
		return
	for item: StringName in needed:
		context.player.inventory.remove(item, needed[item])
	if is_unwatched:
		_serve(recipe, CookingSession.Result.FINE)
		refresh()
	else:
		_start(recipe)


func _start(recipe: RecipeDefinition) -> void:
	_outcome = ""
	_cooking = recipe
	_session = CookingSession.create(recipe, context.player.get_cooking_skill(), context.random)
	_session.stirred.connect(_on_stirred)
	_gauge.session = _session
	_view = CookingView.create(station)
	_view.show_food(recipe.get_dish())
	for child: Node in _list.get_children():
		if child is Button:
			(child as Button).disabled = true
	for child: Node in _detail.get_children():
		child.queue_free()
	_detail.add_child(UiTheme.make_title(recipe.get_dish().display_name, 26))
	_add_note(_detail, KeyBindings.fill_in("Stir when the mark is in the blue, and take it off in the gold. Press {interact}, or the button."))
	_detail.add_child(_gauge)
	_detail.add_child(_call)
	_detail.add_child(UiTheme.make_button("Stir, or take it off", _session.press))
	var body := context.player.controller.model
	context.player.controller.face(station.global_position - context.player.controller.global_position)
	body.act(Activity.make_action(&"cook"))
	context.play(&"sizzle", station.global_position, 1.0, -4.0)
	context.sounds.set_place(&"pan", &"pan", station.global_position, -6.0, 18.0)


func _on_stirred(is_in_time: bool) -> void:
	if is_in_time:
		_view.stir()
		context.play(&"stir", station.global_position)
	else:
		context.play(&"sizzle", station.global_position, 1.2, -2.0)


func _finish() -> void:
	var result := _session.get_result()
	_session = null
	_gauge.session = null
	_view.finish()
	context.sounds.set_place(&"pan", &"pan", station.global_position, SoundPlayer.SILENT, 18.0, 0.4)
	context.player.controller.model.animator.stop()
	_serve(_cooking, result)
	if is_visible_in_tree():
		refresh()


func _serve(recipe: RecipeDefinition, result: CookingSession.Result) -> void:
	var player := context.player
	var portions := CookingSession.get_portions(result, _batches)
	var is_good := result in [CookingSession.Result.FINE, CookingSession.Result.PERFECT]
	var is_first := not player.cooked.has(recipe.id)
	player.collect(recipe.id, portions)
	if is_good:
		player.cooked[recipe.id] = player.cooked.get(recipe.id, 0) + 1
		player.progress.gain_experience(8 + (25 if is_first else 0))
	context.play(&"cook_done" if is_good else &"cook_burnt", station.global_position)
	context.objectives.notify(&"cooked")
	_outcome = "%s  %d %s." % [RESULT_TEXT[result], portions, recipe.get_dish().display_name.to_lower()]
	_batches = 1


func _make_entry(recipe: RecipeDefinition, is_ready: bool) -> Button:
	var dish := recipe.get_dish()
	var button := UiTheme.make_button("  " + dish.display_name, _choose.bind(recipe))
	button.icon = UiTheme.get_item_icon(dish.id)
	button.expand_icon = true
	button.custom_minimum_size.y = 50
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.modulate.a = 1.0 if is_ready else 0.55
	_mark(button, recipe == _shown)
	return button


func _mark(button: Button, is_chosen: bool) -> void:
	if is_chosen:
		button.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.26, 0.24, 0.19), 6, 10, UiTheme.ACCENT))


func _make_icon(item: StringName, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = UiTheme.get_item_icon(item) if not item.is_empty() else null
	icon.custom_minimum_size = Vector2(side, side)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon


func _add_note(parent: Container, text: String, color: Color = UiTheme.MUTED) -> void:
	var label := UiTheme.make_label(text, 18, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 300
	parent.add_child(label)
