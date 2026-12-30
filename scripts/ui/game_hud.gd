class_name GameHud
extends Control
## What is shown while playing: health, hotbar, compass, target and messages.

const MESSAGE_SECONDS: float = 4.5

var context: GameContext

var _health := StatBar.create(UiTheme.HEALTH, Vector2(300, 18))
var _stamina := StatBar.create(UiTheme.STAMINA, Vector2(300, 10))
var _experience := StatBar.create(UiTheme.ACCENT, Vector2(300, 6))
var _level := UiTheme.make_overlay_label(18)
var _slots: Array[ItemSlot] = []
var _item_name := UiTheme.make_overlay_label(20)
var _compass := Compass.new()
var _clock := UiTheme.make_overlay_label(18, UiTheme.MUTED)
var _target_title := UiTheme.make_overlay_label(22)
var _target_hint := UiTheme.make_overlay_label(18, Color(0.86, 0.82, 0.74))
var _work := StatBar.create(UiTheme.ACCENT, Vector2(150, 8))
var _messages := VBoxContainer.new()
var _goal_marker := GoalMarker.new()
var _objective_box := PanelContainer.new()
var _objective_stage := UiTheme.make_overlay_label(17, UiTheme.ACCENT)
var _coins := UiTheme.make_overlay_label(18, UiTheme.ACCENT)
var _objective_title := UiTheme.make_overlay_label(22)
var _objective_hint := UiTheme.make_overlay_label(18, Color(0.86, 0.82, 0.74))
var _companion_icon := TextureRect.new()
var _companion_name := UiTheme.make_overlay_label(18)
var _companion_health := StatBar.create(Color(0.45, 0.68, 0.5), Vector2(170, 9))
var _companion_box := HBoxContainer.new()
var _boss_box := VBoxContainer.new()
var _boss_name := UiTheme.make_title("The Hollow Warden", 30)
var _boss_health := StatBar.create(Color(0.35, 0.66, 0.78), Vector2(620, 16))
var _hurt := ColorRect.new()
var _name_time_left: float = 0.0
var _meals := HBoxContainer.new()


func setup(new_context: GameContext) -> void:
	context = new_context
	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hurt_edge()
	_goal_marker.context = context
	add_child(_goal_marker)
	_build_bottom()
	_build_top()
	_build_center()
	_build_sides()
	for child: Node in find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

	var player := context.player
	player.inventory.changed.connect(_update_slots)
	player.selection_changed.connect(_on_selection_changed)
	player.combatant.vitals.changed.connect(_update_vitals)
	player.combatant.statuses.changed.connect(_update_vitals)
	player.combatant.hit_taken.connect(func(_amount: float, _hit: Hit) -> void: _flash_hurt())
	player.progress.changed.connect(_update_vitals)
	player.coins_changed.connect(_update_vitals)
	player.nourishment.changed.connect(_update_meals)
	_update_meals()
	player.actions.target_changed.connect(_on_target_changed)
	player.actions.harvesting.progress_changed.connect(_on_work_progressed)
	player.collected.connect(func(item: ItemDefinition, amount: int) -> void:
		show_message("+%d %s" % [amount, item.display_name], UiTheme.MUTED))
	context.message_posted.connect(func(text: String) -> void: show_message(text, UiTheme.TEXT))
	context.objectives.changed.connect(_update_objective)
	context.party.changed.connect(_update_companion)
	_update_slots()
	_on_selection_changed(player.selected)
	_update_vitals()
	_update_objective()
	_update_companion()


func show_message(text: String, color: Color) -> void:
	var label := UiTheme.make_overlay_label(20, color)
	label.text = text
	_messages.add_child(label)
	if _messages.get_child_count() > 7:
		_messages.get_child(0).free()
	var tween := label.create_tween()
	tween.tween_interval(MESSAGE_SECONDS)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


func _process(delta: float) -> void:
	if not context:
		return
	var controller := context.player.controller
	_compass.heading = -controller.camera_controller.yaw
	_compass.marks.clear()
	var objective := context.objectives.get_current()
	if objective and objective.marks_shrine:
		_compass.marks[Color(0.4, 0.82, 1.0)] = context.encounter.global_position - controller.global_position
	var goal := Vector3.INF
	if objective and not (objective.is_lesson and context.objectives.is_paused):
		goal = context.guide.get_mark(objective.mark)
	if goal.is_finite():
		_compass.marks[Color(1.0, 0.86, 0.45)] = goal - controller.global_position
	_goal_marker.point_at(goal)
	if context.settlement.get_best_comfort() > 0:
		_compass.marks[UiTheme.ACCENT] = context.player.respawn_position - controller.global_position
	var minutes := int(context.cycle.time_of_day * 60.0)
	_clock.text = "Day %d   %02d:%02d" % [context.cycle.day_number, minutes / 60, minutes % 60 / 10 * 10]
	if is_instance_valid(context.party.active):
		_companion_health.set_share(context.party.active.combatant.vitals.get_health_share())
	_boss_box.visible = context.encounter.is_active()
	if _boss_box.visible:
		_boss_health.set_share(context.encounter.warden.combatant.vitals.get_health_share())
	_update_meal_times()
	_name_time_left -= delta
	_item_name.modulate.a = clampf(_name_time_left, 0.0, 1.0)
	_hurt.material.set_shader_parameter(&"low_health",
			smoothstep(0.35, 0.05, context.player.combatant.vitals.get_health_share()))


func _build_bottom() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 22)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.alignment = BoxContainer.ALIGNMENT_END
	add_child(column)
	_item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_item_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	for i in Inventory.HOTBAR_SIZE:
		var slot := ItemSlot.new(i)
		_slots.append(slot)
		row.add_child(slot)

	var vitals := VBoxContainer.new()
	vitals.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	vitals.grow_vertical = Control.GROW_DIRECTION_BEGIN
	vitals.add_theme_constant_override("separation", 5)
	_meals.add_theme_constant_override("separation", 12)
	for part: Control in [_meals, _coins, _level, _health, _stamina, _experience]:
		vitals.add_child(part)
	add_child(vitals)


func _build_top() -> void:
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 16)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.add_child(_compass)
	_compass.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_clock)
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_box.add_child(_boss_health)
	_boss_box.hide()
	column.add_child(_boss_box)


func _build_center() -> void:
	var crosshair := Panel.new()
	crosshair.add_theme_stylebox_override("panel", UiTheme.make_box(Color(1, 0.98, 0.92, 0.85), 3, 0))
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.size = Vector2(5, 5)
	crosshair.position -= Vector2(2.5, 2.5)
	add_child(crosshair)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.offset_top = 46
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.add_theme_constant_override("separation", 2)
	add_child(column)
	_work.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_work.modulate.a = 0.0
	column.add_child(_work)
	for label: Label in [_target_title, _target_hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)


func _build_sides() -> void:
	var left := VBoxContainer.new()
	left.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	add_child(left)
	_objective_hint.custom_minimum_size.x = 360
	_objective_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_objective_box)
	_objective_box.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.05, 0.05, 0.045, 0.42), 8, 14))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_objective_box.add_child(column)
	column.add_child(_objective_stage)
	column.add_child(_objective_title)
	column.add_child(_objective_hint)

	_messages.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_messages.offset_left = 28
	_messages.offset_bottom = -170
	_messages.offset_top = -170
	_messages.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_messages)

	_companion_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	_companion_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_companion_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_companion_box.add_theme_constant_override("separation", 12)
	_companion_icon.custom_minimum_size = Vector2(64, 64)
	_companion_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_companion_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var facts := VBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_child(_companion_name)
	facts.add_child(_companion_health)
	_companion_box.add_child(facts)
	_companion_box.add_child(_companion_icon)
	add_child(_companion_box)


func _build_hurt_edge() -> void:
	_hurt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hurt.material = WorldMaterials.make_shader_material("hurt_edge")
	add_child(_hurt)


func _flash_hurt() -> void:
	_hurt.material.set_shader_parameter(&"flash", 1.0)
	create_tween().tween_property(_hurt.material, "shader_parameter/flash", 0.0, 0.5)


func _update_slots() -> void:
	for i in _slots.size():
		var stack := context.player.inventory.slots[i]
		_slots[i].show_stack(stack.item, stack.amount)


func _on_selection_changed(index: int) -> void:
	for i in _slots.size():
		_slots[i].is_selected = i == index
	var item := context.player.get_selected_item()
	var text := item.display_name if item else ""
	if text != _item_name.text:
		_item_name.text = text
		_name_time_left = 2.5


## Call after the player's keys have changed.
func refresh_keys() -> void:
	_update_objective()
	_update_companion()


## What was eaten last, with the time its effect has left.
func _update_meals() -> void:
	for child: Node in _meals.get_children():
		child.free()
	for portion: Nourishment.Portion in context.player.nourishment.get_portions():
		var icon := TextureRect.new()
		icon.texture = UiTheme.get_item_icon(portion.item.id)
		icon.custom_minimum_size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.05, 0.05, 0.045, 0.6), 6, 5))
		plate.add_child(icon)
		_meals.add_child(plate)
		_meals.add_child(UiTheme.make_overlay_label(18))
	_update_meal_times()


func _update_meal_times() -> void:
	var portions := context.player.nourishment.get_portions()
	for i in mini(portions.size(), _meals.get_child_count() / 2):
		var text := "%s\n%s" % [Nourishment.describe(portions[i].item), Nourishment.describe_time(portions[i].seconds_left)]
		var label: Label = _meals.get_child(i * 2 + 1)
		if label.text != text:
			label.text = text


func _update_vitals() -> void:
	var vitals := context.player.combatant.vitals
	var progress := context.player.progress
	_health.set_share(vitals.get_health_share())
	_stamina.set_share(vitals.stamina / vitals.max_stamina)
	_experience.set_share(float(progress.experience) / progress.get_experience_to_next())
	_coins.text = "%d coins" % context.player.coins
	_coins.visible = context.player.coins > 0
	_level.text = "Level %d   %d / %d" % [progress.level, ceili(vitals.health), roundi(vitals.max_health)]
	if not context.player.combatant.statuses.get_active().is_empty():
		_level.text += "   " + context.player.combatant.statuses.describe()


func _update_objective() -> void:
	var objective := context.objectives.get_current()
	_objective_stage.visible = objective != null and objective.is_lesson
	if objective and objective.is_lesson:
		var progress := context.objectives.get_stage_progress(objective)
		_objective_stage.text = "%s   %d of %d" % [objective.stage, progress.x, progress.y]
		if context.objectives.is_paused:
			_objective_stage.text = "Lessons put off"
			_objective_title.text = "On your own feet"
			_objective_hint.text = KeyBindings.fill_in("Go on with them in the journal, {journal}.")
			return
	if not objective:
		_objective_title.text = "The valley is yours"
		_objective_hint.text = "Explore, build, and raise companions as you like."
		return
	_objective_title.text = objective.title
	if objective.amount > 1:
		_objective_title.text += "   %d / %d" % [context.objectives.get_count(objective.event), objective.amount]
	_objective_hint.text = KeyBindings.fill_in(objective.hint)


func _update_companion() -> void:
	var state := context.party.get_selected()
	_companion_box.visible = state != null
	if not state:
		return
	var is_out := context.party.is_out(state)
	_companion_icon.texture = UiTheme.get_creature_icon(state.species)
	_companion_icon.modulate = Color.WHITE if is_out else Color(0.6, 0.6, 0.6, 0.8)
	_companion_name.text = "%s   %d" % [state.get_display_name(), state.level]
	if state.is_egg():
		_companion_name.text = "%s egg" % state.get_display_name()
	elif not is_out:
		_companion_name.text += "   %s call" % KeyBindings.get_text(&"summon")
	_companion_health.set_share(state.health_share)


func _on_target_changed(title: String, hint: String) -> void:
	_target_title.text = title
	_target_hint.text = hint


func _on_work_progressed(share: float) -> void:
	_work.modulate.a = 1.0 if share > 0.0 else 0.0
	_work.set_share(share)
