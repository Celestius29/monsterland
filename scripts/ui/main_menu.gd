class_name MainMenu
extends Control
## Title screen: continue, choose or create a world, settings, controls.

signal world_chosen(save: WorldSave)
signal quit_requested

const WORLD_NAMES: Array[String] = ["Greenfall", "Amberreach", "Hollowmere", "Stillwater", "Redpine Vale", "Longmeadow", "Farrow Hills"]

var settings: Settings
var save_root: String = WorldSave.ROOT

var _panel := PanelContainer.new()


func _ready() -> void:
	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var picture := TextureRect.new()
	picture.texture = load("res://assets/textures/ui/title.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 52)
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	show_home()


func show_home() -> void:
	var column := _open_column()
	column.custom_minimum_size.x = 380
	column.add_child(UiTheme.make_title("Monsterland", 64))
	var saves := WorldSave.list(save_root)
	if not saves.is_empty():
		var latest := saves[0]
		_focus(_add_button(column, "Continue %s" % latest.data["name"], func() -> void: world_chosen.emit(latest)))
		_add_button(column, "Worlds", show_worlds)
	var fresh := _add_button(column, "New world", show_new_world)
	if saves.is_empty():
		_focus(fresh)
	_add_button(column, "Settings", show_settings.bind(SettingsPanel.Page.SOUND))
	_add_button(column, "Controls", show_settings.bind(SettingsPanel.Page.CONTROLS))
	_add_button(column, "Quit", func() -> void: quit_requested.emit())


func show_settings(page: SettingsPanel.Page) -> void:
	var panel := SettingsPanel.new()
	_open_column().add_child(panel)
	panel.setup(settings, page)
	panel.closed.connect(show_home)


func show_new_world() -> void:
	var column := _open_column()
	column.custom_minimum_size.x = 420
	column.add_child(UiTheme.make_title("New world"))
	column.add_child(UiTheme.make_label("Name", 18, UiTheme.MUTED))
	var name_edit := LineEdit.new()
	name_edit.text = WORLD_NAMES.pick_random()
	name_edit.max_length = 28
	column.add_child(name_edit)
	column.add_child(UiTheme.make_label("Seed. The same seed always gives the same land.", 18, UiTheme.MUTED))
	var seed_edit := LineEdit.new()
	seed_edit.placeholder_text = "Random"
	seed_edit.max_length = 28
	column.add_child(seed_edit)
	_focus(_add_button(column, "Begin", func() -> void:
		var world_seed := randi_range(1, 999999)
		var text := seed_edit.text.strip_edges()
		if not text.is_empty():
			world_seed = text.to_int() if text.is_valid_int() else absi(hash(text)) % 1000000
		var world_name := name_edit.text.strip_edges()
		world_chosen.emit(WorldSave.create(world_name if not world_name.is_empty() else "World", world_seed, save_root))))
	_add_button(column, "Back", show_home)


func show_worlds() -> void:
	var column := _open_column()
	column.custom_minimum_size.x = 560
	column.add_child(UiTheme.make_title("Worlds"))
	for save: WorldSave in WorldSave.list(save_root):
		var row := HBoxContainer.new()
		var open := UiTheme.make_button("%s   Day %d" % [save.data["name"], save.data.get("day", 1)],
				func() -> void: world_chosen.emit(save))
		open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(open)
		var remove := Button.new()
		remove.text = "Delete"
		remove.pressed.connect(func() -> void:
			if remove.text == "Delete":
				remove.text = "Move to recycle bin?"
				return
			var error := save.discard()
			if error != OK:
				remove.text = "Could not delete"
			else:
				show_worlds())
		row.add_child(remove)
		column.add_child(row)
	_add_button(column, "Back", show_home)


func _open_column() -> VBoxContainer:
	for child: Node in _panel.get_children():
		child.queue_free()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_panel.add_child(column)
	_panel.reset_size.call_deferred()
	return column


func _add_button(column: VBoxContainer, text: String, action: Callable) -> Button:
	var button := UiTheme.make_button(text, action)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	column.add_child(button)
	return button


func _focus(button: Button) -> void:
	button.grab_focus.call_deferred()
