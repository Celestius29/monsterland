class_name PlayerController
extends CharacterBody3D
## Moves the player's body. Identical in first and third person: only the camera's
## yaw is used, never its mode, except to choose which way the model faces.

signal jumped
signal landed(impact_speed: float)
## Takes hold of a ledge to climb it.
signal climbed

@export var input: PlayerInput
@export var camera_controller: CameraController
@export var model: PlayerModel

@export_group("Ground Movement")
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var walk_speed: float = 4.5
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var sprint_speed: float = 7.5
## While the walk key is held, and while crouching.
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var stroll_speed: float = 1.9
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var crouch_speed: float = 2.1
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var ground_acceleration: float = 32.0
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var ground_deceleration: float = 42.0

@export_group("Air Movement")
## Steering strength in the air. Set to 0 to disable air control.
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var air_acceleration: float = 15.0
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var air_deceleration: float = 4.0
@export_range(0.0, 100.0, 0.5, "suffix:m/s²") var gravity: float = 24.0
@export_range(1.0, 200.0, 1.0, "suffix:m/s") var max_fall_speed: float = 50.0

@export_group("Jumping")
## Slightly over 1 m, so the player clears a single block.
@export_range(0.0, 10.0, 0.05, "suffix:m") var jump_height: float = 1.35
## Time after walking off a ledge during which a jump still works.
@export_range(0.0, 0.5, 0.01, "suffix:s") var coyote_time: float = 0.1
## Time before landing during which a jump press is remembered.
@export_range(0.0, 0.5, 0.01, "suffix:s") var jump_buffer_time: float = 0.12

@export_group("Swimming")
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var swim_speed: float = 3.4
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var swim_rise_speed: float = 2.6

@export_group("Flying")
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var fly_speed: float = 10.0
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var fast_fly_speed: float = 22.0
@export_range(0.0, 60.0, 0.5, "suffix:m/s") var fly_climb_speed: float = 8.0
## Time in which jump must be pressed twice to take off, or to drop.
@export_range(0.1, 1.0, 0.01, "suffix:s") var double_press_time: float = 0.32

@export_group("Model")
## Higher turns the model faster.
@export_range(1.0, 60.0, 0.5) var turn_response: float = 14.0

var is_sprinting: bool = false
var is_swimming: bool = false
var is_crouching: bool = false
## Only in creative worlds.
var can_fly: bool = false
var is_flying: bool = false
## Cleared while the player is out of breath.
var is_sprint_allowed: bool = true
## Slows the player down while something holds or chills them.
var speed_factor: float = 1.0
## Slows the player down while they strike or hold up a guard.
var action_factor: float = 1.0
## Keeps the body turned the way the camera looks, as behind a guard.
var is_facing_camera: bool = false
## Tells whether a point is in water: func(point: Vector3) -> bool. Worlds without
## water leave it unset.
var water_test: Callable

var climb: LedgeClimb

var _coyote_time_left: float = 0.0
var _jump_buffer_left: float = 0.0
var _double_press_left: float = 0.0
var _face_camera_time_left: float = 0.0
var _facing: float = NAN
var _lunge: Vector3
var _lunge_length: float = 0.0
var _lunge_left: float = 0.0
var _is_lunge_eased: bool = false


func _ready() -> void:
	assert(input and camera_controller and model,
			"PlayerController needs input, camera_controller and model.")
	climb = LedgeClimb.new(self, $CollisionShape3D)
	model.climb = climb
	input.jump_requested.connect(_on_jump_requested)
	camera_controller.target_visibility_changed.connect(model.set_model_visible)


func _physics_process(delta: float) -> void:
	var direction := _get_move_direction()
	_double_press_left -= delta
	is_swimming = not is_flying and water_test.is_valid() and water_test.call(global_position + Vector3.UP * 1.05)
	if climb.is_climbing():
		_follow_climb(delta)
		return
	_update_sprint(direction)
	if is_flying:
		_fly(delta)
	elif is_swimming:
		_swim(delta)
	else:
		_apply_gravity(delta)
		_update_jump(delta)
	_apply_horizontal_movement(direction, delta)
	_move_and_report_landing()
	_look_for_ledge(direction)
	_turn_model(direction, delta)
	model.set_motion(velocity, not is_on_floor() and not is_swimming, is_swimming, is_crouching, camera_controller.yaw, camera_controller.pitch)


## In the air, whoever pushes on towards a ledge pulls themselves up onto it.
func _look_for_ledge(direction: Vector3) -> void:
	if (is_on_floor() or is_swimming or is_flying or _lunge_left > 0.0 or action_factor < 1.0
			or velocity.y > 3.5 or direction.length_squared() < 0.2):
		return
	if climb.try_start(direction):
		velocity = Vector3.ZERO
		is_crouching = false
		_facing = atan2(-climb.way.x, -climb.way.z)
		climbed.emit()


func _follow_climb(delta: float) -> void:
	climb.advance(delta)
	velocity = Vector3.ZERO
	var is_first_person := camera_controller.mode == CameraController.Mode.FIRST_PERSON
	model.rotation.y = camera_controller.yaw if is_first_person else lerp_angle(model.rotation.y, _facing, 1.0 - exp(-turn_response * delta))
	model.set_motion(Vector3.ZERO, false, false, false, camera_controller.yaw, camera_controller.pitch)


## Carries the body along `path` in the given time: a step into a blow, or a roll. An
## eased lunge starts fast and runs out.
func lunge(path: Vector3, seconds: float, is_eased: bool = true) -> void:
	_lunge = path * Vector3(1.0, 0.0, 1.0)
	_lunge_length = maxf(seconds, 0.05)
	_lunge_left = _lunge_length
	_is_lunge_eased = is_eased


func end_lunge() -> void:
	_lunge_left = 0.0


## Which way the player wants to go, or no way at all.
func get_wish() -> Vector3:
	return _get_move_direction()


func get_facing() -> Vector3:
	return -model.global_basis.z


func is_moving() -> bool:
	return get_horizontal_velocity().length_squared() > 0.01


func get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


## Moves the player instantly, without the renderer interpolating across the gap.
func teleport(new_position: Vector3) -> void:
	climb.cancel()
	global_position = new_position
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## World-space direction on the ground plane. Its length is at most 1.
func _get_move_direction() -> Vector3:
	var move := input.move_vector
	return Vector3(move.x, 0.0, move.y).rotated(Vector3.UP, camera_controller.yaw)


func _update_sprint(direction: Vector3) -> void:
	# Only changes on the ground or in flight, so a jump keeps the speed it started with.
	if is_flying:
		is_sprinting = input.is_sprint_held and not direction.is_zero_approx()
	elif is_on_floor():
		is_sprinting = (input.is_sprint_held and is_sprint_allowed and action_factor >= 1.0
				and not direction.is_zero_approx())
		if is_sprinting:
			is_crouching = false
	if is_swimming:
		is_crouching = false


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)


## Jump climbs, the crouch and dodge keys sink, and touching the ground ends it.
func _fly(delta: float) -> void:
	var climb := float(input.is_jump_held) - float(input.is_descend_held)
	velocity.y = move_toward(velocity.y, climb * fly_climb_speed, 45.0 * delta)
	is_crouching = false
	_jump_buffer_left = 0.0


## Floats with the head above water. Holding jump rises, and pushes the player up
## onto the bank at the surface.
func _swim(delta: float) -> void:
	var is_head_under: bool = water_test.call(global_position + Vector3.UP * 1.45)
	var goal := 0.9 if is_head_under else 0.0
	if input.is_jump_held:
		goal = swim_rise_speed if is_head_under else 6.0
	velocity.y = move_toward(velocity.y, goal, 22.0 * delta)
	_jump_buffer_left = 0.0


func _update_jump(delta: float) -> void:
	_coyote_time_left = coyote_time if is_on_floor() else _coyote_time_left - delta
	if _jump_buffer_left > 0.0 and _coyote_time_left > 0.0:
		# Launching half a tick of gravity slower cancels the overshoot from moving
		# in discrete ticks, so the peak matches jump_height at any tick rate.
		velocity.y = sqrt(2.0 * gravity * jump_height) - gravity * delta * 0.5
		_coyote_time_left = 0.0
		_jump_buffer_left = 0.0
		is_crouching = false
		jumped.emit()
	_jump_buffer_left -= delta


func _apply_horizontal_movement(direction: Vector3, delta: float) -> void:
	if _lunge_left > 0.0:
		# The speed falls off, but the whole path is still covered.
		var share := _lunge_left / _lunge_length
		var pace := 2.0 * share if _is_lunge_eased else 1.0
		_lunge_left -= delta
		velocity.x = _lunge.x / _lunge_length * pace
		velocity.z = _lunge.z / _lunge_length * pace
		return
	var speed := sprint_speed if is_sprinting else walk_speed
	if is_flying:
		speed = fast_fly_speed if is_sprinting else fly_speed
	elif is_swimming:
		speed = swim_speed
	elif is_crouching:
		speed = crouch_speed
	elif input.is_walk_held and not is_sprinting:
		speed = stroll_speed
	var target_velocity := direction * speed * speed_factor * action_factor
	var rate: float
	if is_on_floor() or is_swimming or is_flying:
		rate = ground_deceleration if direction.is_zero_approx() else ground_acceleration
	else:
		rate = air_deceleration if direction.is_zero_approx() else air_acceleration
	var horizontal := get_horizontal_velocity().move_toward(target_velocity, rate * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _move_and_report_landing() -> void:
	var was_on_floor := is_on_floor()
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		is_flying = false
		landed.emit(fall_speed)


## Turns the body to face the way the camera looks, to act on what is ahead.
func face_camera() -> void:
	_facing = NAN
	_face_camera_time_left = 0.6


## Turns the body towards a direction for a while.
func face(direction: Vector3, seconds: float = 0.6) -> void:
	if Vector2(direction.x, direction.z).length_squared() > 0.0001:
		_facing = atan2(-direction.x, -direction.z)
		_face_camera_time_left = seconds


func _turn_model(direction: Vector3, delta: float) -> void:
	_face_camera_time_left -= delta
	var is_first_person := camera_controller.mode == CameraController.Mode.FIRST_PERSON
	if is_first_person:
		model.rotation.y = camera_controller.yaw
	elif not direction.is_zero_approx() or _face_camera_time_left > 0.0 or is_facing_camera:
		var goal := atan2(-direction.x, -direction.z)
		if _face_camera_time_left > 0.0 and not is_nan(_facing):
			goal = _facing
			delta *= 1.8
		elif _face_camera_time_left > 0.0 or is_facing_camera:
			goal = camera_controller.yaw
		model.rotation.y = lerp_angle(
				model.rotation.y, goal, 1.0 - exp(-turn_response * delta))


func _on_jump_requested() -> void:
	if can_fly and _double_press_left > 0.0:
		is_flying = not is_flying
		_double_press_left = 0.0
		velocity.y = 0.0
		return
	_double_press_left = double_press_time
	_jump_buffer_left = jump_buffer_time
