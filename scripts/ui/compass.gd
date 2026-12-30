class_name Compass
extends Control
## A strip of directions at the top of the screen, with marks for places.

const VISIBLE_ANGLE: float = PI * 0.75
const NAMES: Dictionary[String, float] = {"N": 0.0, "E": PI * 0.5, "S": PI, "W": -PI * 0.5}

## Heading to the right of north, in radians.
var heading: float = 0.0
## Colour to world offset from the player.
var marks: Dictionary[Color, Vector3] = {}


func _ready() -> void:
	custom_minimum_size = Vector2(460, 34)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var middle := size.x * 0.5
	var font := UiTheme.get_theme().default_font
	for i in 24:
		var angle := i * TAU / 24.0
		_draw_tick(angle, 5.0 if i % 6 else 0.0)
	for name: String in NAMES:
		var x := _get_x(NAMES[name])
		if x > 0.0:
			draw_string_outline(font, Vector2(x - 20, 22), name, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, 5, Color(0, 0, 0, 0.5 * _fade(x)))
			draw_string(font, Vector2(x - 20, 22), name, HORIZONTAL_ALIGNMENT_CENTER, 40, 22, Color(UiTheme.TEXT, _fade(x)))
	for color: Color in marks:
		var offset := marks[color]
		var x := _get_x(atan2(offset.x, -offset.z))
		if x < 0.0:
			# Behind the player: hold the mark at the nearer end.
			x = 8.0 if wrapf(atan2(offset.x, -offset.z) - heading, -PI, PI) < 0.0 else size.x - 8.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, 24), Vector2(x + 6, 30), Vector2(x, 36), Vector2(x - 6, 30)]), color)
	draw_line(Vector2(middle, 26), Vector2(middle, 32), UiTheme.ACCENT, 2.0)


func _draw_tick(angle: float, height: float) -> void:
	var x := _get_x(angle)
	if x > 0.0 and height > 0.0:
		draw_line(Vector2(x, 14 - height * 0.5), Vector2(x, 14 + height), Color(UiTheme.TEXT, 0.5 * _fade(x)), 1.5)


func _get_x(angle: float) -> float:
	var difference := wrapf(angle - heading, -PI, PI)
	if absf(difference) > VISIBLE_ANGLE * 0.5:
		return -1.0
	return size.x * (0.5 + difference / VISIBLE_ANGLE)


func _fade(x: float) -> float:
	return smoothstep(0.0, 0.25, minf(x, size.x - x) / size.x)
