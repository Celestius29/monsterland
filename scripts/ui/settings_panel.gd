class_name SettingsPanel
extends VBoxContainer
## Controls for every setting, in three pages. Changes apply at once and are saved.

signal closed

enum Page { SOUND, CONTROLS, GRAPHICS }

const PAGE_NAMES: Array[String] = ["Sound", "Controls", "Graphics"]
## Every page has this size, so the panel does not jump between them.
const PAGE_SIZE := Vector2(580, 620)

var settings: Settings

var _tabs: Array[Button] = []
var _page := VBoxContainer.new()
var _preview := SoundPreview.new()


func setup(new_settings: Settings, first_page: Page = Page.SOUND) -> void:
	settings = new_settings
	add_theme_constant_override("separation", 14)
	add_child(_preview)
	add_child(UiTheme.make_title("Settings"))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for page: Page in Page.values():
		var tab := UiTheme.make_button(PAGE_NAMES[page], show_page.bind(page))
		tab.toggle_mode = true
		tab.button_group = group
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_color_override("font_pressed_color", UiTheme.ACCENT)
		tab.add_theme_color_override("font_hover_pressed_color", UiTheme.ACCENT)
		_tabs.append(tab)
		bar.add_child(tab)
	add_child(bar)
	_page.custom_minimum_size = PAGE_SIZE
	_page.add_theme_constant_override("separation", 12)
	add_child(_page)
	add_child(UiTheme.make_button("Back", func() -> void: closed.emit()))
	show_page(first_page)


func show_page(page: Page) -> void:
	_tabs[page].set_pressed_no_signal(true)
	for child: Node in _page.get_children():
		_page.remove_child(child)
		child.queue_free()
	match page:
		Page.SOUND:
			_build_sound()
		Page.CONTROLS:
			_build_controls()
		Page.GRAPHICS:
			_build_graphics()


func _build_sound() -> void:
	_add_volume("Everything", settings.volume, &"Master", func(value: float) -> void: settings.volume = value)
	_add_volume("Music", settings.music_volume, &"Music", func(value: float) -> void: settings.music_volume = value)
	_add_volume("Nature", settings.nature_volume, &"Nature", func(value: float) -> void: settings.nature_volume = value)
	_add_volume("Effects", settings.effects_volume, &"Effects", func(value: float) -> void: settings.effects_volume = value)
	_add_restore(Page.SOUND, settings.restore_sound)


func _build_controls() -> void:
	_add_slider("Mouse sensitivity", settings.mouse_sensitivity, 0.02, 0.4, 0.01,
			func(value: float) -> void: settings.mouse_sensitivity = value)
	_add_toggle("Invert vertical look", settings.invert_y, func(value: bool) -> void: settings.invert_y = value)
	_add_toggle("Press once to sprint", settings.is_sprint_toggled,
			func(value: bool) -> void: settings.is_sprint_toggled = value)
	var list := KeyList.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.setup(settings.keys)
	list.keys_changed.connect(_apply)
	_page.add_child(list)
	_add_restore(Page.CONTROLS, settings.restore_controls)


func _build_graphics() -> void:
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
	_add_row("Quality", quality)
	_add_toggle("Fullscreen", settings.is_fullscreen, func(value: bool) -> void: settings.is_fullscreen = value)
	_add_restore(Page.GRAPHICS, settings.restore_graphics)


func _add_volume(text: String, value: float, bus: StringName, change: Callable) -> void:
	_add_slider(text, value, 0.0, 1.0, 0.05, func(current: float) -> void:
		change.call(current)
		_preview.play_for(bus))


func _add_slider(text: String, value: float, low: float, high: float, step: float, change: Callable) -> void:
	var row := HBoxContainer.new()
	var number := UiTheme.make_label("", 20, UiTheme.MUTED)
	number.custom_minimum_size.x = 60
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show_value := func(current: float) -> void:
		number.text = "%.2f" % current if step < 0.05 else ("%d%%" % roundi(current * 100.0) if high <= 1.0 else str(roundi(current)))
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.custom_minimum_size.x = 290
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
	label.custom_minimum_size.x = 220
	row.add_child(label)
	row.add_child(control)
	_page.add_child(row)


func _add_restore(page: Page, restore: Callable) -> void:
	var button := UiTheme.make_button("Restore defaults", func() -> void:
		restore.call()
		_apply()
		show_page.call_deferred(page))
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END if page != Page.CONTROLS else Control.SIZE_SHRINK_END
	_page.add_child(button)


func _apply() -> void:
	settings.apply(get_viewport())
	settings.save()
