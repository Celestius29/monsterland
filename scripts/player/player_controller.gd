class_name PlayerController
extends CharacterBody3D
## Moves the player's body. Identical in first and third person: only the camera's
## yaw is used, never its mode, except to choose which way the model faces.

signal jumped
signal landed(impact_speed: float)

@export var input: PlayerInput
@export var camera_controller: CameraController
@export var model: PlayerModel

@export_group("Ground Movement")
@export_range(0.0, 20.0, 0.1, "suffix:m/s") var walk_speed: float = 4.5
@export_range(0.0, 30.0, 0.1, "suffix:m/s") var sprint_speed: float = 7.5
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var ground_acceleration: float = 45.0
@export_range(0.0, 200.0, 1.0, "suffix:m/s²") var ground_deceleration: float = 60.0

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

@export_group("Model")
## Higher turns the model faster.
@export_range(1.0, 60.0, 0.5) var turn_response: float = 14.0

var is_sprinting: bool = false

var _coyote_time_left: float = 0.0
var _jump_buffer_left: float = 0.0


func _ready() -> void:
	assert(input and camera_controller and model,
			"PlayerController needs input, camera_controller and model.")
	input.jump_requested.connect(_on_jump_requested)
	camera_controller.target_visibility_changed.connect(model.set_model_visible)


func _physics_process(delta: float) -> void:
	var direction := _get_move_direction()
	_update_sprint(direction)
	_apply_gravity(delta)
	_update_jump(delta)
	_apply_horizontal_movement(direction, delta)
	_move_and_report_landing()
	_turn_model(direction, delta)


func is_moving() -> bool:
	return get_horizontal_velocity().length_squared() > 0.01


func get_horizontal_velocity() -> Vector3:
	return Vector3(velocity.x, 0.0, velocity.z)


## Moves the player instantly, without the renderer interpolating across the gap.
func teleport(new_position: Vector3) -> void:
	global_position = new_position
	velocity = Vector3.ZERO
	reset_physics_interpolation()


## World-space direction on the ground plane. Its length is at most 1.
func _get_move_direction() -> Vector3:
	var move := input.move_vector
	return Vector3(move.x, 0.0, move.y).rotated(Vector3.UP, camera_controller.yaw)


func _update_sprint(direction: Vector3) -> void:
	# Only changes on the ground, so a jump keeps the speed it started with.
	if is_on_floor():
		is_sprinting = input.is_sprint_held and not direction.is_zero_approx()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)


func _update_jump(delta: float) -> void:
	_coyote_time_left = coyote_time if is_on_floor() else _coyote_time_left - delta
	if _jump_buffer_left > 0.0 and _coyote_time_left > 0.0:
		# Launching half a tick of gravity slower cancels the overshoot from moving
		# in discrete ticks, so the peak matches jump_height at any tick rate.
		velocity.y = sqrt(2.0 * gravity * jump_height) - gravity * delta * 0.5
		_coyote_time_left = 0.0
		_jump_buffer_left = 0.0
		jumped.emit()
	_jump_buffer_left -= delta


func _apply_horizontal_movement(direction: Vector3, delta: float) -> void:
	var target_velocity := direction * (sprint_speed if is_sprinting else walk_speed)
	var rate: float
	if is_on_floor():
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
		landed.emit(fall_speed)


func _turn_model(direction: Vector3, delta: float) -> void:
	var is_first_person := camera_controller.mode == CameraController.Mode.FIRST_PERSON
	if is_first_person:
		model.rotation.y = camera_controller.yaw
	elif not direction.is_zero_approx():
		var goal := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(
				model.rotation.y, goal, 1.0 - exp(-turn_response * delta))


func _on_jump_requested() -> void:
	_jump_buffer_left = jump_buffer_time
