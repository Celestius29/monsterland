class_name HeatGauge
extends Control
## The heat of a dish as a bar: when to stir, when it is done, and where it is now.

const EARLY := Color(0.34, 0.33, 0.29)
const STIR := Color(0.45, 0.62, 0.72)
const FINE := Color(0.62, 0.48, 0.22)
const DONE := Color(0.96, 0.76, 0.36)
const BURNT := Color(0.42, 0.13, 0.09)

var session: CookingSession


func _init() -> void:
	custom_minimum_size = Vector2(0, 46)


func _process(_delta: float) -> void:
	if session and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if not session:
		return
	var bar := Rect2(0, 12, size.x, 22)
	draw_style_box(UiTheme.make_box(EARLY.darkened(0.45), 6), bar)
	for start: float in session.stirs:
		_draw_part(bar, start, start + CookingSession.STIR_SHARE, STIR)
	_draw_part(bar, session.done_from - CookingSession.FINE_MARGIN, session.done_to + CookingSession.FINE_MARGIN, FINE)
	_draw_part(bar, session.done_from, session.done_to, DONE)
	_draw_part(bar, session.done_to + CookingSession.FINE_MARGIN, 1.0, BURNT)
	var x := bar.position.x + bar.size.x * session.heat
	draw_rect(Rect2(x - 2.0, 4.0, 4.0, 38.0), UiTheme.TEXT)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 0), Vector2(x + 8, 0), Vector2(x, 9)]), UiTheme.TEXT)


func _draw_part(bar: Rect2, from: float, to: float, color: Color) -> void:
	draw_rect(Rect2(bar.position.x + bar.size.x * from, bar.position.y, bar.size.x * (minf(to, 1.0) - from), bar.size.y), color)
