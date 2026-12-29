class_name HUD
extends CanvasLayer
## Displays state it is told about. It never looks up gameplay nodes itself.

@export var camera_mode_label: Label
@export var crosshair: Control
@export var paused_prompt: Control


func show_camera_mode(mode: CameraController.Mode) -> void:
	var is_first_person := mode == CameraController.Mode.FIRST_PERSON
	camera_mode_label.text = "First person" if is_first_person else "Third person"
	crosshair.visible = is_first_person


func show_mouse_captured(is_captured: bool) -> void:
	paused_prompt.visible = not is_captured
