class_name StatBar
extends Control
## A bar that shows a share, with a pale trail behind recent losses.

var color: Color

var _share: float = 0.0
var _trail: float = 0.0


static func create(new_color: Color, size: Vector2) -> StatBar:
	var bar := StatBar.new()
	bar.color = new_color
	bar.custom_minimum_size = size
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar


func set_share(share: float) -> void:
	_share = clampf(share, 0.0, 1.0)
	_trail = maxf(_trail, _share)
	queue_redraw()


func _process(delta: float) -> void:
	if _trail > _share:
		_trail = move_toward(_trail, _share, delta * 0.45)
		queue_redraw()


func _draw() -> void:
	draw_style_box(UiTheme.make_box(Color(0.05, 0.05, 0.05, 0.72), 4), Rect2(Vector2.ZERO, size))
	var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	for part: Array in [[_trail, Color(0.95, 0.86, 0.68, 0.7)], [_share, color]]:
		if part[0] > 0.01:
			draw_style_box(UiTheme.make_box(part[1], 3), Rect2(inner.position, Vector2(inner.size.x * part[0], inner.size.y)))
