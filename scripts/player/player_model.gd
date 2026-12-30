class_name PlayerModel
extends Node3D
## The player's animated body. Faces -Z.

signal struck(seconds: float)

const LEG_LENGTH: float = 0.85

var animator: BodyAnimator
var held_item: HeldItem

var _speed: float = 0.0
var _is_airborne: bool = false
var _is_swimming: bool = false
var _look: Vector2


func _ready() -> void:
	for node: Node in find_children("*", "MeshInstance3D"):
		var mesh := node as MeshInstance3D
		CreatureMaterials.apply(mesh, CreatureMaterials.Coat.BARE)
		mesh.set_instance_shader_parameter(&"genes", Vector4(0.0, 1.0, 1.0, 0.0))
	var skeleton: Skeleton3D = find_children("*", "Skeleton3D")[0]
	animator = BodyAnimator.new(skeleton, LEG_LENGTH)
	held_item = HeldItem.new()
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	hand.add_child(held_item)


func _process(delta: float) -> void:
	animator.update(delta, _speed, _is_airborne, _look)
	# Swimmers lean forward and lie flatter in the water.
	var lean := -0.85 * clampf(_speed / 3.0, 0.15, 1.0) if _is_swimming else 0.0
	rotation.x = lerpf(rotation.x, lean, 1.0 - exp(-6.0 * delta))


## Swings the right arm.
func strike(seconds: float) -> void:
	animator.strike(seconds)
	struck.emit(seconds)


func set_motion(speed: float, is_airborne: bool, is_swimming: bool, look_yaw: float, look_pitch: float) -> void:
	_speed = speed
	_is_airborne = is_airborne
	_is_swimming = is_swimming
	_look = Vector2(clampf(angle_difference(rotation.y, look_yaw), -1.0, 1.0), clampf(look_pitch, -0.7, 0.7))


## Hides the body from the camera but keeps its shadow, so the player still has a
## shadow in first person.
func set_model_visible(should_show: bool) -> void:
	var setting := (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if should_show
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	for part: Node in find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).cast_shadow = setting
	held_item.shadow_setting = setting
