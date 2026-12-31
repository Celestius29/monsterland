class_name GameUi
extends CanvasLayer
## Every screen of a running game, and which one is open. Owns the mouse: it is
## captured exactly when no screen is open.

signal menu_requested
signal quit_requested

## The screens that have a key of their own, by action.
const SCREENS: Dictionary[StringName, StringName] = {
	&"inventory": &"inventory_screen", &"companions": &"companion_screen", &"map": &"map_screen", &"journal": &"journal_screen"}
## Screens that sound like what they are. The others open and close like a book.
const OPEN_SOUNDS: Dictionary[StringName, StringName] = {
	&"ChestScreen": &"chest_open", &"MapScreen": &"page", &"JournalScreen": &"page", &"DialoguePanel": &"", &"CookingScreen": &""}
const CLOSE_SOUNDS: Dictionary[StringName, StringName] = {&"ChestScreen": &"chest_close", &"DialoguePanel": &"", &"CookingScreen": &""}
## What the lessons hear when a screen opens.
const OPENED_EVENTS: Dictionary[StringName, StringName] = {
	&"InventoryScreen": &"opened_bag", &"CompanionScreen": &"opened_companions", &"JournalScreen": &"opened_journal"}

var game: Game
var settings: Settings
var hud := GameHud.new()
var inventory_screen := InventoryScreen.new()
var companion_screen := CompanionScreen.new()
var pause_menu := PanelContainer.new()
var journal_screen := JournalScreen.new()
var map_screen := MapScreen.new()
var trade_screen := TradeScreen.new()
var starter_screen := StarterScreen.new()
var dialogue_panel := DialoguePanel.new()
var cooking_screen := CookingScreen.new()
var chest_screen := ChestScreen.new()
var furnace_screen := FurnaceScreen.new()
## The open screen, or null while playing.
var current: Control

var _root := Control.new()
var _shade := ColorRect.new()
var _loading := ColorRect.new()
var _loading_bar := StatBar.create(UiTheme.ACCENT, Vector2(420, 8))
var _downed := VBoxContainer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_root.theme = UiTheme.get_theme()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_build_loading()


## Call once the game has entered the tree.
func connect_game() -> void:
	var context := game.context
	_root.add_child(hud)
	_root.move_child(hud, 0)
	hud.setup(context)
	hud.hide()
	_shade.color = Color(0.02, 0.02, 0.02, 0.45)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.hide()
	_root.add_child(_shade)
	for screen: Control in _get_screens():
		_shade.add_child(screen)
		screen.hide()
		screen.minimum_size_changed.connect(_fit.bind(screen))
	inventory_screen.setup(context)
	for screen: Control in [companion_screen, journal_screen, map_screen, trade_screen, starter_screen, cooking_screen, chest_screen, furnace_screen]:
		screen.call(&"setup", context)
	starter_screen.chosen.connect(close)
	dialogue_panel.finished.connect(func() -> void:
		if current == dialogue_panel:
			close())
	_build_downed()
	_root.move_child(_loading, -1)
	game.loading_progressed.connect(_loading_bar.set_share)
	game.started.connect(_on_started)
	game.controller.input.mouse_capture_changed.connect(_on_mouse_capture_changed)
	game.controller.input.action_requested.connect(_on_action)
	context.player.downed.connect(_on_downed)
	settings.changed.connect(hud.refresh_keys)
	context.player.actions.nest_opened.connect(func() -> void: open(companion_screen))
	context.player.actions.talk_started.connect(_talk)
	context.player.actions.notices_opened.connect(func() -> void: open(journal_screen))
	context.player.actions.starter_shown.connect(func(index: int) -> void:
		starter_screen.show_starter(index)
		open(starter_screen))
	context.player.actions.cooking_opened.connect(func(station: Structure) -> void:
		cooking_screen.show_station(station)
		open(cooking_screen))
	context.player.actions.chest_opened.connect(func(chest: Structure) -> void:
		chest_screen.show_chest(chest)
		open(chest_screen))
	context.player.actions.furnace_opened.connect(func(furnace: Structure) -> void:
		furnace_screen.show_station(furnace)
		open(furnace_screen))
	context.player.combatant.hit_taken.connect(func(_amount: float, _hit: Hit) -> void:
		if current == cooking_screen:
			close())
	context.screen_requested.connect(_on_screen_requested)
	context.player.actions.workbench_opened.connect(func() -> void: open(inventory_screen))


func open(screen: Control) -> void:
	if not game.has_started or not game.context.player.combatant.is_alive():
		return
	if current:
		_leave(current)
	current = screen
	# A conversation leaves the world in view.
	_shade.color.a = 0.0 if screen in [dialogue_panel, cooking_screen] else 0.45
	_shade.show()
	screen.show()
	if screen == pause_menu:
		_show_pause_home()
	elif screen.has_method(&"refresh"):
		screen.call(&"refresh")
	var kind: StringName = (screen.get_script() as Script).get_global_name() if screen.get_script() != null else &""
	UiSounds.play(OPEN_SOUNDS.get(kind, &"ui_open"))
	if OPENED_EVENTS.has(kind):
		game.context.objectives.notify(OPENED_EVENTS[kind])
	get_tree().paused = screen == pause_menu
	game.controller.input.set_mouse_captured(false)
	_center.call_deferred(screen)


func close() -> void:
	if not current:
		return
	var kind: StringName = (current.get_script() as Script).get_global_name() if current.get_script() != null else &""
	UiSounds.play(CLOSE_SOUNDS.get(kind, &"ui_close"))
	_leave(current)
	current = null
	_shade.hide()
	get_tree().paused = false
	game.controller.input.set_mouse_captured(true)


func _get_screens() -> Array[Control]:
	return [inventory_screen, companion_screen, journal_screen, map_screen, trade_screen, starter_screen, cooking_screen, chest_screen, furnace_screen, dialogue_panel, pause_menu]


func _leave(screen: Control) -> void:
	screen.hide()
	if screen == dialogue_panel:
		dialogue_panel.leave()
	elif screen == cooking_screen:
		cooking_screen.leave()


func _talk(npc: Npc) -> void:
	game.controller.face(npc.global_position - game.controller.global_position)
	open(dialogue_panel)
	if current == dialogue_panel:
		dialogue_panel.begin(npc)


func _on_screen_requested(kind: StringName, npc: Npc) -> void:
	match kind:
		&"trade":
			trade_screen.show_merchant(npc.definition)
			open(trade_screen)
		&"starter":
			starter_screen.show_starter(0)
			open(starter_screen)
		_:
			push_error("Nobody knows how to show %s" % kind)


func _input(event: InputEvent) -> void:
	if not current:
		return
	if event.is_action_pressed(&"toggle_mouse_capture"):
		close()
	elif get_viewport().gui_get_focus_owner() is LineEdit:
		# Letters belong to the name being typed.
		return
	else:
		var wanted: Control = null
		for action: StringName in SCREENS:
			if event.is_action_pressed(action):
				wanted = get(SCREENS[action])
		if not wanted or current == pause_menu:
			return
		# While talking or choosing, those keys only end the talk.
		if current == wanted or current in [dialogue_panel, starter_screen]:
			close()
		else:
			open(wanted)
	get_viewport().set_input_as_handled()


## Windows grow by themselves when their contents do, but never shrink again.
func _fit(screen: Control) -> void:
	if screen == current:
		_center.call_deferred(screen)


func _center(screen: Control) -> void:
	screen.reset_size()
	if screen == dialogue_panel:
		screen.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, 60)
		screen.grow_horizontal = Control.GROW_DIRECTION_BOTH
		screen.grow_vertical = Control.GROW_DIRECTION_BEGIN
		return
	if screen == cooking_screen:
		# To one side, so the fire stays in view.
		screen.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 60)
		screen.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		screen.grow_vertical = Control.GROW_DIRECTION_BOTH
		return
	screen.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	screen.grow_horizontal = Control.GROW_DIRECTION_BOTH
	screen.grow_vertical = Control.GROW_DIRECTION_BOTH


func _on_started() -> void:
	hud.show()
	game.controller.input.set_mouse_captured(true)
	var tween := create_tween()
	tween.tween_property(_loading, "modulate:a", 0.0, 0.8)
	tween.tween_callback(_loading.hide)


## Esc, or switching to another window, releases the mouse. That opens the menu.
func _on_mouse_capture_changed(is_captured: bool) -> void:
	if not is_captured and not current and game.context.player.combatant.is_alive():
		open(pause_menu)


func _on_action(action: StringName) -> void:
	if SCREENS.has(action):
		open(get(SCREENS[action]))


func _show_pause_home() -> void:
	var column := _open_pause_column()
	column.custom_minimum_size.x = 340
	column.add_child(UiTheme.make_title("Paused"))
	var resume := UiTheme.make_button("Resume", close)
	column.add_child(resume)
	resume.grab_focus.call_deferred()
	column.add_child(UiTheme.make_button("Appearance", _show_appearance))
	column.add_child(UiTheme.make_button("Settings", _show_settings.bind(SettingsPanel.Page.SOUND)))
	column.add_child(UiTheme.make_button("Controls", _show_settings.bind(SettingsPanel.Page.CONTROLS)))
	column.add_child(_make_return_button())
	column.add_child(UiTheme.make_button("Save and leave", func() -> void: menu_requested.emit()))
	column.add_child(UiTheme.make_button("Save and quit", func() -> void: quit_requested.emit()))


## The way out for anyone who is stuck. Asks once more, because it can be a long walk back.
func _make_return_button() -> Button:
	var button := UiTheme.make_button("Return to safety", func() -> void: pass)
	button.tooltip_text = "Stuck? This takes you back to where you last rested, or to where you began. You keep everything you carry."
	button.pressed.connect(func() -> void:
		if button.text == "Return to safety":
			button.text = "Really go back?"
			return
		close()
		game.context.player.return_to_safety())
	return button


## Changing clothes, hair or face later on.
func _show_appearance() -> void:
	var player := game.context.player
	var creator := CharacterCreator.new()
	_root.add_child(creator)
	creator.setup(player.appearance, "Done", "Cancel")
	pause_menu.hide()
	creator.confirmed.connect(func(look: Appearance) -> void:
		player.wear(look)
		creator.queue_free()
		pause_menu.show())
	creator.cancelled.connect(func() -> void:
		creator.queue_free()
		pause_menu.show())


func _show_settings(page: SettingsPanel.Page) -> void:
	var panel := SettingsPanel.new()
	_open_pause_column().add_child(panel)
	panel.setup(settings, page)
	panel.closed.connect(_show_pause_home)


func _open_pause_column() -> VBoxContainer:
	UiTheme.clear(pause_menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	pause_menu.add_child(column)
	_center.call_deferred(pause_menu)
	return column


func _build_loading() -> void:
	_loading.color = Color(0.055, 0.058, 0.052)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_loading)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.grow_horizontal = Control.GROW_DIRECTION_BOTH
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	var title := UiTheme.make_title(game.save.data["name"], 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(_loading_bar)
	_loading_bar.set_share(0.0)
	_loading.add_child(column)


func _build_downed() -> void:
	_downed.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_downed.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_downed.grow_vertical = Control.GROW_DIRECTION_BOTH
	var title := UiTheme.make_title("You collapse", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_downed.add_child(title)
	var note := UiTheme.make_label("Something carries you back to where you last rested.", 22, UiTheme.MUTED)
	_downed.add_child(note)
	_downed.hide()
	_root.add_child(_downed)


func _on_downed() -> void:
	close()
	_downed.show()
	_downed.modulate.a = 0.0
	var fade := ColorRect.new()
	fade.color = Color(0.02, 0.015, 0.01)
	fade.modulate.a = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(fade)
	_root.move_child(_downed, -1)
	var tween := create_tween()
	tween.tween_property(_downed, "modulate:a", 1.0, 0.6)
	tween.parallel().tween_property(fade, "modulate:a", 1.0, 2.6)
	tween.tween_interval(0.6)
	tween.tween_callback(func() -> void:
		game.context.player.respawn()
		_downed.hide())
	tween.tween_interval(0.5)
	tween.tween_property(fade, "modulate:a", 0.0, 0.9)
	tween.tween_callback(fade.queue_free)
