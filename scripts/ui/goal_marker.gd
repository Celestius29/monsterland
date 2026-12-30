class_name GoalMarker
extends Control
## Floats over what the player is sent to, with the distance. When that is out of view,
## an arrow at the edge of the screen shows which way to turn.

const HIDE_WITHIN: float = 2.2
const EDGE := Vector2(70.0, 120.0)

var context: GameContext

var _label := UiTheme.make_overlay_label(17)
var _spot: Vector2
var _is_shown: bool = false
## Which way the arrow points. Down when the goal is in view.
var _direction := Vector2.DOWN


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.custom_minimum_size.x = 120
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)


func point_at(goal: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	_is_shown = goal.is_finite() and camera != null
	if _is_shown:
		var away := context.player.controller.global_position.distance_to(goal)
		_is_shown = away > HIDE_WITHIN
		_place(camera, goal)
		_label.text = "%d m" % roundi(away) if away > 12.0 else ""
		_label.position = _spot + (Vector2(-60.0, 10.0) if _direction == Vector2.DOWN else Vector2(-60.0, -12.0) - _direction * 34.0)
	_label.visible = _is_shown
	queue_redraw()


func _place(camera: Camera3D, goal: Vector3) -> void:
	var is_behind := camera.is_position_behind(goal)
	_direction = Vector2.DOWN
	if not is_behind:
		_spot = camera.unproject_position(goal)
		if Rect2(Vector2.ONE * 30.0, size - Vector2.ONE * 60.0).has_point(_spot):
			return
	# Seen from the camera: x to the right, y down.
	var local := camera.global_transform.affine_inverse() * goal
	_direction = Vector2(local.x, -local.y * (0.25 if is_behind else 1.0)).normalized()
	if absf(_direction.x) < 0.15:
		_direction = Vector2(0.15 * signf(_direction.x + 0.001), _direction.y).normalized()
	var reach := size * 0.5 - EDGE
	_spot = size * 0.5 + _direction * minf(reach.x / absf(_direction.x), reach.y / maxf(absf(_direction.y), 0.001))


func _draw() -> void:
	if not _is_shown:
		return
	var bob := sin(Time.get_ticks_msec() * 0.004) * 3.0
	draw_set_transform(_spot + _direction * (bob - 6.0), _direction.angle() - PI * 0.5)
	for entry: Array in [[13.0, Color(0, 0, 0, 0.45)], [10.0, UiTheme.ACCENT]]:
		var reach: float = entry[0]
		draw_colored_polygon(PackedVector2Array([Vector2(-reach * 0.75, -reach), Vector2(reach * 0.75, -reach), Vector2(0, reach * 0.55)]), entry[1])
