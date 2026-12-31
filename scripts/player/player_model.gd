class_name PlayerModel
extends Node3D
## The player's body: how they look, move and strike. Faces -Z.

## A foot comes down.
signal stepped(is_left: bool)
signal stroked
## An action begins, so that other views of it can follow.
signal acted(action: PersonAction)

const FOOT_REACH: float = 0.55
const TURN_LEAN: float = 0.030

var body := PersonBody.new()
var animator: PersonAnimator
var held_item := HeldItem.new()
## The way the chest bends to reach what is aimed at, in radians. Upwards is positive.
var aim_pitch: float = 0.0
## What a bare hand is picking, in the world, or INF.
var reach_for := Vector3.INF

## A ledge that is being climbed. Set by the controller.
var climb: LedgeClimb

var _hand := BoneAttachment3D.new()
var _off_hand := BoneAttachment3D.new()
var _velocity: Vector3
var _look: Vector2
var _last_yaw: float = 0.0
var _turn: float = 0.0
var _last_speed: float = 0.0
var _push: float = 0.0


func _ready() -> void:
	Definitions.load_all()
	add_child(body)
	_hand.add_child(held_item)
	body.rebuilt.connect(_mount_hands)
	show_person(FacePresets.make_default())
	animator = PersonAnimator.new(body)
	animator.stepped.connect(stepped.emit)
	animator.stroked.connect(stroked.emit)


func _exit_tree() -> void:
	# Hands hang on a skeleton that may already have been replaced.
	for hand: Node in [_hand, _off_hand]:
		if not hand.is_inside_tree() and not hand.get_parent():
			hand.queue_free()


func show_person(look: Appearance) -> void:
	body.show_person(look)


func show_item(item: ItemDefinition) -> void:
	var is_bow := item != null and item.style == &"bow"
	var wanted: Node = _off_hand if is_bow else _hand
	if held_item.get_parent() != wanted:
		held_item.reparent(wanted, false)
	held_item.is_left = is_bow
	held_item.show_item(item)
	animator.pose.carry = HeldItem.get_carry(item)


## Holds what is in the hand to the mouth for this long.
func bite(seconds: float) -> void:
	animator.pose.bite_goal = 1.0
	acted.emit(PersonAction.create(&"Consume", 0.0, 1.0, seconds + 0.3))
	await get_tree().create_timer(seconds, false).timeout
	animator.pose.bite_goal = 0.0


func act(action: PersonAction) -> void:
	animator.play(action)
	acted.emit(action)


## Eased by a landing or a heavy blow.
func press_down(push: float) -> void:
	animator.pose.press_down(push)


func set_motion(velocity: Vector3, is_airborne: bool, is_swimming: bool, is_crouching: bool, look_yaw: float, look_pitch: float) -> void:
	_velocity = velocity
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	animator.speed = flat.length()
	animator.is_airborne = is_airborne
	animator.is_swimming = is_swimming
	animator.is_crouching = is_crouching
	animator.heading = (-global_basis.z).signed_angle_to(flat, Vector3.UP) if flat.length() > 0.5 else 0.0
	_look = Vector2(clampf(angle_difference(rotation.y, look_yaw), -1.0, 1.0), clampf(look_pitch, -0.7, 0.7))


func _physics_process(_delta: float) -> void:
	if animator.is_airborne or animator.is_swimming or not is_visible_in_tree():
		animator.pose.foot_lifts = Vector2.ZERO
		animator.pose.ground_tilt = Vector2.ZERO
		return
	animator.pose.foot_lifts = Vector2(_find_ground("foot_l"), _find_ground("foot_r"))


func _process(delta: float) -> void:
	var pose := animator.pose
	pose.look_goal = _look
	pose.aim_goal = aim_pitch
	pose.rim_goal = 1.0 if climb and climb.is_climbing() and climb.get_progress() < 0.62 else 0.0
	if pose.rim_goal > 0.0:
		pose.rim = body.skeleton.global_transform.affine_inverse() * climb.rim
	pose.reach_for = body.skeleton.global_transform.affine_inverse() * reach_for if reach_for.is_finite() else Vector3.INF
	# Leans into speed, against stopping, and into turns.
	_push = lerpf(_push, clampf((animator.speed - _last_speed) / maxf(delta, 0.001) * 0.012, -0.20, 0.16), 1.0 - exp(-9.0 * delta))
	_last_speed = animator.speed
	_turn = lerpf(_turn, angle_difference(_last_yaw, rotation.y) / maxf(delta, 0.001), 1.0 - exp(-7.0 * delta))
	_last_yaw = rotation.y
	pose.lean_goal = Vector2(_push, clampf(_turn * animator.speed * TURN_LEAN * 0.35, -0.22, 0.22)) if not animator.is_swimming else Vector2.ZERO
	animator.update(delta)


## How far the ground beneath a foot is above the ground the body stands on.
func _find_ground(bone: String) -> float:
	var skeleton := body.skeleton
	var at := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin
	at.y = global_position.y
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * FOOT_REACH, at + Vector3.DOWN * FOOT_REACH, PhysicsLayers.SOLID)
	var found := get_world_3d().direct_space_state.intersect_ray(ray)
	if found.is_empty():
		return 0.0
	# Fast feet keep to the clip, so that a run stays smooth.
	return clampf(found.position.y - at.y, -0.32, 0.35) * clampf(1.4 - animator.speed / 6.0, 0.35, 1.0)


## Hides the body from the camera but keeps its shadow, so the player still has a
## shadow in first person.
func set_model_visible(should_show: bool) -> void:
	var setting := (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if should_show
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	body.set_shadow_setting(setting)
	held_item.set_shadow_setting(setting)


func _mount_hands(skeleton: Skeleton3D) -> void:
	for entry: Array in [[_hand, "hand_r"], [_off_hand, "hand_l"]]:
		var hand: BoneAttachment3D = entry[0]
		if hand.get_parent():
			hand.get_parent().remove_child(hand)
		skeleton.add_child(hand)
		hand.bone_name = entry[1]
