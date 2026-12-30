class_name PersonPose
extends SkeletonModifier3D
## The last touch on a person's pose: looking around, blinking, talking, leaning into
## turns, giving at the knees, and planting each foot on the ground it is on.
##
## The skeleton looks along +Z, so turning about X by a positive angle looks down.

const LOOK_LIMIT := Vector2(1.15, 0.65)
const EYE_LIMIT := Vector2(0.40, 0.26)
const LID_CLOSE: float = 0.62

## Where the person looks, from the way the body faces: x turns left, y raises. Radians.
var look_goal: Vector2
## Bends the chest up or down towards what is aimed at.
var aim_goal: float = 0.0
## Lean forward and to the left, in radians.
var lean_goal: Vector2
## How far the ground is above each foot's own level, in metres: left, then right.
var foot_lifts: Vector2
## Tilt of the ground from heel to toe, and across.
var ground_tilt: Vector2
## From 0 to 1, how widely the mouth is open.
var mouth: float = 0.0
## Eyes shut, for sleep and for the fallen.
var is_asleep: bool = false
## Brings the feet together, from 0 to 1, for standing at ease.
var ease_stance: float = 0.0
## Brings the right hand to the mouth, from 0 to 1.
var bite_goal: float = 0.0
## Pulls the string of a bow, from 0 to 1. Below 0 there is no bow.
var bow_draw: float = -1.0

var _look: Vector2
var _aim: float = 0.0
var _lean: Vector2
var _lifts: Vector2
var _tilt: Vector2
var _dip: float = 0.0
var _dip_speed: float = 0.0
var _blink: float = 0.0
var _until_blink: float = 2.0
var _glance: Vector2
var _until_glance: float = 1.0
var _bow: float = 0.0
var _bite: float = 0.0
var _chew: float = 0.0
var _bones: Dictionary[String, int] = {}


## Knees give under a landing or a heavy blow. Metres per second downwards.
func press_down(push: float) -> void:
	_dip_speed = minf(_dip_speed + push, 3.2)


func get_aim() -> float:
	return _aim


## The point the chest bends around, in the skeleton's space.
func get_chest_pivot() -> Vector3:
	var skeleton := get_skeleton()
	return skeleton.get_bone_global_pose(_find(skeleton, "spine_01")).origin


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if not skeleton:
		return
	_ease(delta)
	var feet: Array[Vector3] = [_at(skeleton, "foot_l"), _at(skeleton, "foot_r")]
	_shift_hips(skeleton)
	if ease_stance > 0.01:
		var middle := (feet[0] + feet[1]) * 0.5
		for i in 2:
			feet[i] = feet[i].lerp(middle, ease_stance * 0.42)
	if absf(_aim) > 0.004:
		for bone: String in ["spine_01", "spine_02", "spine_03"]:
			_turn(skeleton, bone, Basis(Vector3.RIGHT, -_aim / 3.0))
	_look_around(skeleton)
	_plant(skeleton, ["thigh_l", "calf_l", "foot_l"], feet[0] + Vector3.UP * _lifts.x)
	_plant(skeleton, ["thigh_r", "calf_r", "foot_r"], feet[1] + Vector3.UP * _lifts.y)
	if _bow > 0.01:
		_hold_bow(skeleton)
	if _bite > 0.01:
		_bring_to_mouth(skeleton)


func _ease(delta: float) -> void:
	_look = _look.lerp(look_goal.clamp(-LOOK_LIMIT, LOOK_LIMIT), 1.0 - exp(-7.0 * delta))
	_aim = lerpf(_aim, aim_goal, 1.0 - exp(-14.0 * delta))
	_lean = _lean.lerp(lean_goal, 1.0 - exp(-7.0 * delta))
	_lifts = _lifts.lerp(foot_lifts, 1.0 - exp(-16.0 * delta))
	_tilt = _tilt.lerp(ground_tilt, 1.0 - exp(-10.0 * delta))
	_bow = move_toward(_bow, 1.0 if bow_draw >= 0.0 else 0.0, delta * 6.0)
	_bite = lerpf(_bite, bite_goal, 1.0 - exp(-9.0 * delta))
	_chew += delta
	# The knees are a damped spring.
	var step := minf(delta, 0.03)
	_dip_speed += (-_dip * 190.0 - _dip_speed * 19.0) * step
	_dip = clampf(_dip + _dip_speed * step, -0.02, 0.34)
	_until_blink -= delta
	if _until_blink <= 0.0:
		_until_blink = randf_range(1.6, 5.5)
		_blink = 1.0
	_blink = maxf(_blink - delta / 0.16, 0.0)
	_until_glance -= delta
	if _until_glance <= 0.0:
		_until_glance = randf_range(0.7, 2.8)
		_glance = Vector2(randf_range(-0.16, 0.16), randf_range(-0.07, 0.05)) if randf() < 0.6 else Vector2.ZERO


func _shift_hips(skeleton: Skeleton3D) -> void:
	var hips := _find(skeleton, "pelvis")
	var place := skeleton.get_bone_global_pose(hips)
	place.basis = Basis(Vector3.RIGHT, _lean.x) * Basis(Vector3.BACK, -_lean.y) * place.basis
	# The lower foot decides how far the hips can stay up.
	place.origin.y += minf(minf(_lifts.x, _lifts.y), 0.0) - _dip
	skeleton.set_bone_global_pose(hips, place)


func _look_around(skeleton: Skeleton3D) -> void:
	for share: Array in [["neck_01", 0.35], ["Head", 0.55]]:
		_turn(skeleton, share[0], Basis(Vector3.UP, _look.x * share[1]) * Basis(Vector3.RIGHT, -_look.y * share[1]))
	var gaze := (_glance + look_goal - _look * 0.9).clamp(-EYE_LIMIT, EYE_LIMIT)
	var shut := 1.0 if is_asleep else sin(_blink * PI)
	for side: String in ["_l", "_r"]:
		if not is_asleep:
			_turn(skeleton, "eye" + side, Basis(Vector3.UP, gaze.x) * Basis(Vector3.RIGHT, -gaze.y))
		_turn(skeleton, "lid" + side, Basis(_across_head(skeleton), LID_CLOSE * shut + maxf(-gaze.y, 0.0) * 0.6))
	var open := maxf(mouth, _bite * (0.55 + 0.45 * sin(_chew * 11.0)))
	if open > 0.01:
		_turn(skeleton, "jaw", Basis(_across_head(skeleton), open * 0.22))


func _across_head(skeleton: Skeleton3D) -> Vector3:
	return (_at(skeleton, "eye_l") - _at(skeleton, "eye_r")).normalized()


## Bends a leg so that the ankle reaches `goal`. The knee keeps pointing where it did.
func _plant(skeleton: Skeleton3D, bones: Array[String], goal: Vector3) -> void:
	var knee := Vector3.ZERO
	if ease_stance > 0.01:
		# Knees point ahead, or the legs would bow as the feet come together.
		var hip := _at(skeleton, bones[0])
		knee = (_at(skeleton, bones[1]) - (hip + _at(skeleton, bones[2])) * 0.5).normalized().lerp(
				Vector3(signf(hip.x) * 0.10, 0.0, 1.0), ease_stance)
	_reach(skeleton, bones, goal, knee)
	if _tilt.length_squared() > 0.0004:
		_turn(skeleton, bones[2], Basis(Vector3.RIGHT, -_tilt.x) * Basis(Vector3.BACK, _tilt.y))


## Two bones that share one bend. `elbow` pulls the joint that way, or zero keeps it.
func _reach(skeleton: Skeleton3D, bones: Array[String], goal: Vector3, elbow: Vector3) -> void:
	var first := _find(skeleton, bones[0])
	var second := _find(skeleton, bones[1])
	var end := _find(skeleton, bones[2])
	var last_basis := skeleton.get_bone_global_pose(end).basis
	var a := skeleton.get_bone_global_pose(first)
	var b := skeleton.get_bone_global_pose(second)
	var tip := skeleton.get_bone_global_pose(end).origin
	if tip.distance_squared_to(goal) < 0.000004 and elbow == Vector3.ZERO:
		return
	var upper := a.origin.distance_to(b.origin)
	var lower := b.origin.distance_to(tip)
	var way := goal - a.origin
	var far := clampf(way.length(), absf(upper - lower) + 0.01, upper + lower - 0.004)
	way = way.normalized()
	var bend := elbow if elbow != Vector3.ZERO else b.origin - a.origin
	bend = (bend - way * bend.dot(way)).normalized()
	var along := (upper * upper + far * far - lower * lower) / (2.0 * far)
	var knee := a.origin + way * along + bend * sqrt(maxf(upper * upper - along * along, 0.0))
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (knee - a.origin).normalized())) * a.basis
	skeleton.set_bone_global_pose(first, a)
	b = skeleton.get_bone_global_pose(second)
	tip = skeleton.get_bone_global_pose(end).origin
	b.basis = Basis(Quaternion((tip - b.origin).normalized(), (a.origin + way * far - b.origin).normalized())) * b.basis
	skeleton.set_bone_global_pose(second, b)
	var last := skeleton.get_bone_global_pose(end)
	last.basis = last_basis
	skeleton.set_bone_global_pose(end, last)


## The left arm holds the bow out along the aim, and the right hand draws to the cheek.
func _hold_bow(skeleton: Skeleton3D) -> void:
	var chest := _at(skeleton, "spine_03")
	var way := (Vector3.BACK + Vector3.UP * tan(clampf(_aim * 0.5, -0.8, 0.8))).normalized()
	var held := chest + Vector3(0.10, 0.22, 0.0) + way * 0.60
	var cheek := _at(skeleton, "Head") + Vector3(-0.07, 0.01, 0.05)
	var pulled := held.lerp(cheek, clampf(bow_draw, 0.0, 1.0) * 0.84 + 0.12)
	_reach(skeleton, ["upperarm_l", "lowerarm_l", "hand_l"], _at(skeleton, "hand_l").lerp(held, _bow), Vector3(0.4, -1.0, 0.0))
	_reach(skeleton, ["upperarm_r", "lowerarm_r", "hand_r"], _at(skeleton, "hand_r").lerp(pulled, _bow), Vector3(-1.0, 0.1, -0.5))


## What the right hand holds goes to the lips, with the palm towards the face.
func _bring_to_mouth(skeleton: Skeleton3D) -> void:
	var share := smoothstep(0.0, 1.0, _bite)
	var face := Basis(Vector3.UP, _look.x * 0.9)
	var lips := (_at(skeleton, "eye_l") + _at(skeleton, "eye_r")) * 0.5 + face * Vector3(0.0, -0.075, 0.035)
	var along := face * Vector3(0.8, 0.6, 0.0)
	var palm := face * Vector3(0.0, 0.0, 1.0)
	var hand := Basis(palm, along, palm.cross(along))
	var wrist := lips - along * 0.10 + palm * 0.075
	_reach(skeleton, ["upperarm_r", "lowerarm_r", "hand_r"], _at(skeleton, "hand_r").lerp(wrist, share), Vector3(-0.6, -1.0, 0.1))
	var index := _find(skeleton, "hand_r")
	var place := skeleton.get_bone_global_pose(index)
	place.basis = Basis(place.basis.get_rotation_quaternion().slerp(hand.get_rotation_quaternion(), share))
	skeleton.set_bone_global_pose(index, place)


func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
	var index := _find(skeleton, bone)
	var place := skeleton.get_bone_global_pose(index)
	place.basis = by * place.basis
	skeleton.set_bone_global_pose(index, place)


func _at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(_find(skeleton, bone)).origin


func _find(skeleton: Skeleton3D, bone: String) -> int:
	if not _bones.has(bone):
		_bones[bone] = skeleton.find_bone(bone)
	return _bones[bone]
