class_name PlayerInput
extends Node
## Reads input devices and turns them into player intent.
##
## The only script that touches the Input singleton. Movement and camera code
## consume the values and signals below, so the source of intent can be replaced
## later (for example by a gamepad scheme or a networked player).

## Mouse movement in screen pixels since the last event.
signal look_requested(relative: Vector2)
## Positive values move the camera away from the player.
signal zoom_requested(steps: float)
signal jump_requested
signal camera_toggle_requested
signal interact_requested
signal mouse_capture_changed(is_captured: bool)

@export var capture_mouse_on_start: bool = true

## Desired movement: x is right, y is backward. Never longer than 1, so moving
## diagonally is not faster than moving straight.
var move_vector: Vector2:
	get:
		if not is_mouse_captured:
			return Vector2.ZERO
		return Input.get_vector(
				&"move_left", &"move_right", &"move_forward", &"move_backward")

var is_sprint_held: bool:
	get:
		return is_mouse_captured and Input.is_action_pressed(&"sprint")

## While false the player has the cursor, and gameplay input is ignored.
var is_mouse_captured: bool = false


func _ready() -> void:
	if capture_mouse_on_start:
		set_mouse_captured(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_mouse_captured(false)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_mouse_capture"):
		set_mouse_captured(not is_mouse_captured)
		get_viewport().set_input_as_handled()
	elif not is_mouse_captured:
		_recapture_on_click(event)
	else:
		_emit_gameplay_intent(event)


func set_mouse_captured(should_capture: bool) -> void:
	if is_mouse_captured == should_capture:
		return
	is_mouse_captured = should_capture
	Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED if should_capture else Input.MOUSE_MODE_VISIBLE)
	mouse_capture_changed.emit(should_capture)


func _recapture_on_click(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		set_mouse_captured(true)
		# The click that resumes play must not also trigger a gameplay action.
		get_viewport().set_input_as_handled()


func _emit_gameplay_intent(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		# screen_relative ignores UI scaling, so sensitivity does not change
		# with the window size.
		look_requested.emit(motion.screen_relative)
	elif event.is_action_pressed(&"jump"):
		jump_requested.emit()
	elif event.is_action_pressed(&"toggle_camera"):
		camera_toggle_requested.emit()
	elif event.is_action_pressed(&"interact"):
		interact_requested.emit()
	elif event.is_action_pressed(&"zoom_in"):
		zoom_requested.emit(-1.0)
	elif event.is_action_pressed(&"zoom_out"):
		zoom_requested.emit(1.0)
