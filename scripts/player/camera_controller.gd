class_name CameraController
extends Node3D
## Third-person orbit camera with a first-person mode.
##
## This node is the pivot: it sits at the target's head and holds yaw and pitch.
## The Camera3D child is only ever moved backwards along the pivot's local Z.
## Yaw and pitch are shared by both modes, so switching never changes the aim.

enum Mode { THIRD_PERSON, FIRST_PERSON }

signal mode_changed(mode: Mode)
## Emitted with false when the camera is inside, or too close to, the target's
## model, and with true when the model can be shown again.
signal target_visibility_changed(is_target_visible: bool)

## A jump of the target longer than this is a teleport, so follow snaps to it.
const TELEPORT_DISTANCE: float = 3.0

@export var target: Node3D
@export var input: PlayerInput
@export var camera: Camera3D

@export_group("Look")
## Degrees of rotation per pixel of mouse movement, in both modes.
@export_range(0.01, 1.0, 0.01) var mouse_sensitivity: float = 0.12
@export var invert_y: bool = false
@export_range(-89.0, 0.0, 1.0, "degrees") var min_pitch: float = -85.0
@export_range(0.0, 89.0, 1.0, "degrees") var max_pitch: float = 85.0

@export_group("Third Person")
@export_range(0.0, 3.0, 0.05, "suffix:m") var third_person_height: float = 1.6
@export_range(0.5, 20.0, 0.1, "suffix:m") var min_zoom: float = 1.5
@export_range(0.5, 20.0, 0.1, "suffix:m") var max_zoom: float = 8.0
@export_range(0.5, 20.0, 0.1, "suffix:m") var default_zoom: float = 4.0
@export_range(0.1, 2.0, 0.1, "suffix:m") var zoom_step: float = 0.5
## Higher is snappier. Applies to zooming and to easing back out after a collision.
@export_range(1.0, 60.0, 0.5) var zoom_response: float = 12.0
## Higher is snappier. How quickly the pivot catches up with the target.
@export_range(1.0, 60.0, 0.5) var follow_response: float = 25.0
## Moves the camera to the right, so the body does not cover what is aimed at.
@export_range(0.0, 1.5, 0.05, "suffix:m") var shoulder_offset: float = 0.0
## The model is hidden when the camera is closer than this.
@export_range(0.0, 2.0, 0.05, "suffix:m") var hide_target_distance: float = 0.9

@export_group("First Person")
@export_range(0.0, 3.0, 0.01, "suffix:m") var eye_height: float = 1.62

@export_group("Collision")
@export_flags_3d_physics var collision_mask: int = 1
## Must be smaller than the target's collision radius, so the cast starts clear.
@export_range(0.05, 0.5, 0.01, "suffix:m") var collision_radius: float = 0.2

## Off for players who would rather not have the view shake.
var is_kick_allowed: bool = true
var mode: Mode = Mode.THIRD_PERSON
## Radians. Movement code uses this as the "forward" heading.
var yaw: float = 0.0
## Radians. Positive looks up.
var pitch: float = deg_to_rad(-15.0)
## The zoom the player asked for, before smoothing and collision.
var target_zoom: float

## Knocks the view about for a moment. x turns, y tips, in radians.
var _kick: Vector2
var _kick_speed: Vector2

var _smoothed_zoom: float
var _camera_distance: float
var _is_target_visible: bool = true
var _collision_query := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	assert(target and input and camera, "CameraController needs target, input and camera.")
	target_zoom = clampf(default_zoom, min_zoom, max_zoom)
	_smoothed_zoom = target_zoom
	_camera_distance = target_zoom

	var probe := SphereShape3D.new()
	probe.radius = collision_radius
	_collision_query.shape = probe
	_collision_query.collision_mask = collision_mask

	input.look_requested.connect(_on_look_requested)
	input.zoom_requested.connect(_on_zoom_requested)
	input.camera_toggle_requested.connect(toggle_mode)
	global_position = _get_anchor()


# Runs per rendered frame, not per physics tick, so looking around is as smooth as
# the display allows. Querying physics here is safe only while
# physics/3d/run_on_separate_thread is off.
func _process(delta: float) -> void:
	global_basis = Basis.from_euler(Vector3(pitch, yaw, 0.0))
	_settle_kick(minf(delta, 0.03))
	if mode == Mode.FIRST_PERSON:
		global_position = _get_anchor()
		_camera_distance = 0.0
	else:
		_follow_target(delta)
		_update_third_person_distance(delta)
	camera.position = Vector3(_get_shoulder(), 0.0, _camera_distance)
	_update_target_visibility()


## A blow given or taken shakes the view. The aim itself does not move.
func kick(turn: float, tip: float) -> void:
	if is_kick_allowed:
		_kick_speed += Vector2(turn, tip) * 26.0


func _settle_kick(delta: float) -> void:
	_kick_speed += (-_kick * 520.0 - _kick_speed * 30.0) * delta
	_kick += _kick_speed * delta
	camera.rotation = Vector3(_kick.y, _kick.x, _kick.x * 0.4)


func toggle_mode() -> void:
	set_mode(Mode.FIRST_PERSON if mode == Mode.THIRD_PERSON else Mode.THIRD_PERSON)


func set_mode(new_mode: Mode) -> void:
	if new_mode == mode:
		return
	mode = new_mode
	if mode == Mode.THIRD_PERSON:
		global_position = _get_anchor()
		_camera_distance = _get_unobstructed_distance(_smoothed_zoom)
	mode_changed.emit(mode)


func _follow_target(delta: float) -> void:
	var anchor := _get_anchor()
	if global_position.distance_to(anchor) > TELEPORT_DISTANCE:
		global_position = anchor
	else:
		global_position = global_position.lerp(anchor, _smoothing(follow_response, delta))


## Moves in at once when something blocks the view, so walls are never clipped,
## and eases back out when the view clears.
func _update_third_person_distance(delta: float) -> void:
	_smoothed_zoom = lerpf(_smoothed_zoom, target_zoom, _smoothing(zoom_response, delta))
	var clear_distance := _get_unobstructed_distance(_smoothed_zoom)
	if clear_distance < _camera_distance:
		_camera_distance = clear_distance
	else:
		_camera_distance = lerpf(
				_camera_distance, clear_distance, _smoothing(zoom_response, delta))


## Sweeps a sphere backwards from the pivot. A sphere is used instead of a ray so
## that the corners of the near plane also stay out of walls.
func _get_unobstructed_distance(wanted_distance: float) -> float:
	var from := global_position + global_basis.x * _get_shoulder()
	return _sweep(from, global_basis.z * wanted_distance) * wanted_distance


## Zero in first person, and less than the setting beside a wall.
func _get_shoulder() -> float:
	if mode == Mode.FIRST_PERSON or shoulder_offset <= 0.0:
		return 0.0
	return _sweep(global_position, global_basis.x * shoulder_offset) * shoulder_offset


## Share of the motion that is clear, from 0 to 1.
func _sweep(from: Vector3, motion: Vector3) -> float:
	_collision_query.transform = Transform3D(Basis.IDENTITY, from)
	_collision_query.motion = motion
	var fractions := get_world_3d().direct_space_state.cast_motion(_collision_query)
	return fractions[0] if not fractions.is_empty() else 1.0


func _update_target_visibility() -> void:
	var should_be_visible := (
			mode == Mode.THIRD_PERSON and _camera_distance >= hide_target_distance)
	if should_be_visible != _is_target_visible:
		_is_target_visible = should_be_visible
		target_visibility_changed.emit(should_be_visible)


## The point the pivot follows, using the target's position as rendered this frame.
func _get_anchor() -> Vector3:
	var height := eye_height if mode == Mode.FIRST_PERSON else third_person_height
	return target.get_global_transform_interpolated().origin + Vector3.UP * height


## Frame-rate independent weight for lerping towards a goal.
func _smoothing(response: float, delta: float) -> float:
	return 1.0 - exp(-response * delta)


func _on_look_requested(relative: Vector2) -> void:
	var rotation_amount := relative * deg_to_rad(mouse_sensitivity)
	yaw = wrapf(yaw - rotation_amount.x, -PI, PI)
	pitch += rotation_amount.y if invert_y else -rotation_amount.y
	pitch = clampf(pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))


func _on_zoom_requested(steps: float) -> void:
	if mode == Mode.THIRD_PERSON:
		target_zoom = clampf(target_zoom + steps * zoom_step, min_zoom, max_zoom)
