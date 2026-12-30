class_name SettingsPanel
extends VBoxContainer
## Controls for every setting. Changes apply at once and are saved.

signal closed

var settings: Settings


func setup(new_settings: Settings) -> void:
	settings = new_settings
	add_theme_constant_override("separation", 12)
	add_child(UiTheme.make_title("Settings"))
	_add_slider("Volume", settings.volume, 0.0, 1.0, 0.05, func(value: float) -> void: settings.volume = value)
	_add_slider("Mouse sensitivity", settings.mouse_sensitivity, 0.02, 0.4, 0.01,
			func(value: float) -> void: settings.mouse_sensitivity = value)
	_add_slider("Field of view", settings.field_of_view, 55.0, 100.0, 1.0,
			func(value: float) -> void: settings.field_of_view = value)
	_add_slider("View distance", settings.view_distance, 6, 16, 1,
			func(value: float) -> void: settings.view_distance = int(value))
	var quality := OptionButton.new()
	for name: String in ["Fast", "Balanced", "Sharp"]:
		quality.add_item(name)
	quality.selected = settings.quality
	quality.item_selected.connect(func(index: int) -> void:
		settings.quality = index as Settings.Quality
		_apply())
	_add_row("Graphics", quality)
	_add_toggle("Fullscreen", settings.is_fullscreen, func(value: bool) -> void: settings.is_fullscreen = value)
	_add_toggle("Invert vertical look", settings.invert_y, func(value: bool) -> void: settings.invert_y = value)
	add_child(UiTheme.make_button("Back", func() -> void: closed.emit()))


func _add_slider(text: String, value: float, low: float, high: float, step: float, change: Callable) -> void:
	var row := HBoxContainer.new()
	var number := UiTheme.make_label("", 20, UiTheme.MUTED)
	number.custom_minimum_size.x = 56
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show_value := func(current: float) -> void:
		number.text = "%.2f" % current if step < 0.05 else ("%d%%" % roundi(current * 100.0) if high <= 1.0 else str(roundi(current)))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.custom_minimum_size.x = 260
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(current: float) -> void:
		change.call(current)
		show_value.call(current)
		_apply())
	show_value.call(value)
	row.add_child(slider)
	row.add_child(number)
	_add_row(text, row)


func _add_toggle(text: String, value: bool, change: Callable) -> void:
	var toggle := CheckButton.new()
	toggle.button_pressed = value
	toggle.toggled.connect(func(current: bool) -> void:
		change.call(current)
		_apply())
	_add_row(text, toggle)


func _add_row(text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var label := UiTheme.make_label(text)
	label.custom_minimum_size.x = 210
	row.add_child(label)
	row.add_child(control)
	add_child(row)


func _apply() -> void:
	settings.apply(get_viewport())
	settings.save()
