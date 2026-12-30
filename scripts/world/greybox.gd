class_name Greybox
extends Node3D
## The movement test area. Connects the player to the HUD so neither depends on the other.

## The player returns to the start after falling below this height.
@export var fall_limit: float = -20.0
@export var player: PlayerController
@export var hud: HUD

@onready var _spawn_position: Vector3 = player.global_position


func _ready() -> void:
	player.camera_controller.mode_changed.connect(hud.show_camera_mode)
	player.input.mouse_capture_changed.connect(hud.show_mouse_captured)
	hud.show_camera_mode(player.camera_controller.mode)
	hud.show_mouse_captured(player.input.is_mouse_captured)


func _physics_process(_delta: float) -> void:
	if player.global_position.y < fall_limit:
		player.teleport(_spawn_position)
