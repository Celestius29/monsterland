class_name UiTheme
extends RefCounted
## Colours, fonts and shared styles of the interface.

const TEXT := Color(0.94, 0.91, 0.84)
const MUTED := Color(0.72, 0.69, 0.62)
const ACCENT := Color(0.93, 0.66, 0.27)
const PANEL := Color(0.075, 0.078, 0.072, 0.90)
const SLOT := Color(0.16, 0.16, 0.145, 0.85)
const HEALTH := Color(0.76, 0.24, 0.18)
const STAMINA := Color(0.55, 0.66, 0.32)

static var _theme: Theme


static func get_theme() -> Theme:
	if not _theme:
		_theme = _build()
	return _theme


static func make_box(color: Color, radius: int = 6, padding: int = 0, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(padding)
	if border.a > 0.0:
		box.set_border_width_all(2)
		box.border_color = border
	return box


static func make_title(text: String, size: int = 34) -> Label:
	var label := make_label(text, size)
	label.add_theme_font_override("font", _get_font("Alegreya"))
	return label


static func make_label(text: String, size: int = 20, color: Color = TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## A label of several lines. Without a width of its own, a wrapping label first asks for one
## letter per line, and the window around it grows taller than the screen.
static func make_text(text: String, width: float, size: int = 19, color: Color = TEXT) -> Label:
	var label := make_label(text, size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	return label


## Empties a container at once. Children that are only queued to be freed still take up room
## until the end of the frame, next to the ones that replace them.
static func clear(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


## A label that stays readable on top of the world.
static func make_overlay_label(size: int, color: Color = TEXT) -> Label:
	var label := make_label("", size, color)
	label.add_theme_font_override("font", _get_font("AlegreyaSans-Bold"))
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.add_theme_constant_override("shadow_outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Gives the keyboard to a control once its screen stands, unless that has closed by then.
static func focus_soon(control: Control) -> void:
	var take := func(id: int) -> void:
		var wanted := instance_from_id(id) as Control
		if wanted and wanted.is_inside_tree():
			wanted.grab_focus()
	take.call_deferred(control.get_instance_id())


static func make_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(UiSounds.play.bind(&"ui_click"))
	button.pressed.connect(action)
	return button


static func get_item_icon(item: StringName) -> Texture2D:
	return load("res://assets/textures/icons/items/%s.png" % item)


static func get_creature_icon(species: StringName) -> Texture2D:
	return load("res://assets/textures/icons/creatures/%s.png" % species)


## Both typefaces default to old-style figures, which are hard to read in counts.
static func _get_font(file: String) -> Font:
	var font := FontVariation.new()
	font.base_font = load("res://assets/fonts/%s.ttf" % file)
	font.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("lnum"): 1}
	return font


static func _build() -> Theme:
	var theme := Theme.new()
	theme.default_font = _get_font("AlegreyaSans-Regular")
	theme.default_font_size = 20
	theme.set_color("font_color", "Label", TEXT)
	theme.set_stylebox("panel", "PanelContainer", make_box(PANEL, 10, 24))
	theme.set_stylebox("panel", "TooltipPanel", make_box(Color(0.05, 0.05, 0.05, 0.96), 6, 10))
	theme.set_color("font_color", "TooltipLabel", TEXT)
	for type: String in ["Button", "OptionButton", "CheckButton"]:
		theme.set_stylebox("normal", type, make_box(Color(0.20, 0.195, 0.175, 0.95), 6, 10))
		theme.set_stylebox("hover", type, make_box(Color(0.29, 0.275, 0.235, 1.0), 6, 10))
		theme.set_stylebox("pressed", type, make_box(Color(0.15, 0.145, 0.13, 1.0), 6, 10))
		theme.set_stylebox("disabled", type, make_box(Color(0.13, 0.13, 0.12, 0.7), 6, 10))
		var focus := make_box(Color.TRANSPARENT, 6, 0, ACCENT)
		focus.draw_center = false
		theme.set_stylebox("focus", type, focus)
		theme.set_color("font_color", type, TEXT)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_color("font_disabled_color", type, Color(0.55, 0.53, 0.48))
	theme.set_stylebox("normal", "LineEdit", make_box(Color(0.12, 0.12, 0.11, 1.0), 6, 10))
	theme.set_stylebox("focus", "LineEdit", make_box(Color(0.14, 0.14, 0.13, 1.0), 6, 10, ACCENT))
	theme.set_color("font_color", "LineEdit", TEXT)
	theme.set_stylebox("slider", "HSlider", make_box(Color(0.28, 0.27, 0.24), 3, 3))
	theme.set_stylebox("grabber_area", "HSlider", make_box(ACCENT, 3, 3))
	theme.set_stylebox("grabber_area_highlight", "HSlider", make_box(ACCENT.lightened(0.15), 3, 3))
	theme.set_stylebox("panel", "TabContainer", make_box(Color.TRANSPARENT, 0, 0))
	theme.set_stylebox("tab_selected", "TabContainer", make_box(Color(0.29, 0.275, 0.235, 1.0), 6, 12, ACCENT))
	theme.set_stylebox("tab_unselected", "TabContainer", make_box(Color(0.15, 0.145, 0.13, 1.0), 6, 12))
	theme.set_stylebox("tab_hovered", "TabContainer", make_box(Color(0.24, 0.23, 0.20, 1.0), 6, 12))
	theme.set_color("font_selected_color", "TabContainer", TEXT)
	theme.set_color("font_unselected_color", "TabContainer", MUTED)
	theme.set_color("font_hovered_color", "TabContainer", Color.WHITE)
	return theme
