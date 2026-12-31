class_name PersonPose
extends LimbModifier
## The last touch on a person's pose: looking around, blinking, talking, leaning into
## turns, giving at the knees, and planting each foot on the ground it is on.
##
## The skeleton looks along +Z, so turning about X by a positive angle looks down.

const LOOK_LIMIT := Vector2(1.15, 0.65)
const EYE_LIMIT := Vector2(0.40, 0.26)
const LID_CLOSE: float = 0.62

## How something long is carried on the way: low beside the leg, over the shoulder, or
## upright like a walking staff.
enum Carry { NONE, LOW, SHOULDER, UPRIGHT }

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
## Work with both hands on a tool, how far into it, and whether it still goes on.
var work: WorkStroke
var work_time: float = 0.0
var work_goal: float = 0.0
## What a bare hand reaches for, in the body's own space, or INF.
var reach_for := Vector3.INF
## Pulls the string of a bow, from 0 to 1. Below 0 there is no bow.
var bow_draw: float = -1.0
## Turns the hips and legs away from the chest, to walk sideways. Left is positive.
var hips_goal: float = 0.0
## The rim both hands hold while climbing, in the body's own space, and how firmly.
var rim: Vector3
var rim_goal: float = 0.0
## How the right hand carries what it holds while walking, and how much of that shows.
var carry: Carry = Carry.NONE
var carry_goal: float = 0.0
## How far up the handle the left hand joins the right, in metres. Zero leaves it free.
var hands_apart: float = 0.0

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
var _work: float = 0.0
var _grip: float = 0.0
var _apart: float = 0.0
var _moment: WorkStroke.Moment
var _hips: float = 0.0
var _carry: float = 0.0
var _rim: float = 0.0
## Rocked by a blow: forward and to the left, in radians, and how fast that changes.
var _jolt: Vector2
var _jolt_speed: Vector2


## Knees give under a landing or a heavy blow. Metres per second downwards.
func press_down(push: float) -> void:
	_dip_speed = minf(_dip_speed + push, 3.2)


## Rocks the body the way a blow pushes it. `push` is in the body's own space.
func jolt(push: Vector3) -> void:
	var way := Vector2(push.z, push.x)
	_jolt_speed = (_jolt_speed + way * 5.5).limit_length(9.0)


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
	_moment = work.aim(work.get_moment(work_time), _aim, reach_for) if _work > 0.005 else null
	if absf(_hips) > 0.01:
		_turn_hips(skeleton)
	var feet: Array[Vector3] = [_at(skeleton, "foot_l"), _at(skeleton, "foot_r")]
	_shift_hips(skeleton)
	if ease_stance > 0.01:
		var middle := (feet[0] + feet[1]) * 0.5
		for i in 2:
			feet[i] = feet[i].lerp(middle, ease_stance * 0.42)
	if absf(_aim) > 0.004:
		for bone: String in ["spine_01", "spine_02", "spine_03"]:
			_turn(skeleton, bone, Basis(Vector3.RIGHT, -_aim / 3.0))
	if _jolt.length_squared() > 0.0001:
		for bone: String in ["spine_01", "spine_03", "neck_01"]:
			_turn(skeleton, bone, Basis(Vector3.RIGHT, _jolt.x * 0.4) * Basis(Vector3.BACK, -_jolt.y * 0.4))
	if _moment:
		_bend_to_work(skeleton)
	_look_around(skeleton)
	_plant(skeleton, ["thigh_l", "calf_l", "foot_l"], feet[0] + Vector3.UP * _lifts.x)
	_plant(skeleton, ["thigh_r", "calf_r", "foot_r"], feet[1] + Vector3.UP * _lifts.y)
	if _carry > 0.01 and carry != Carry.NONE:
		_carry_along(skeleton)
	if _rim > 0.01:
		for side: String in ["l", "r"]:
			var hand := rim + Vector3(0.19 if side == "l" else -0.19, 0.05, -0.05)
			_reach(skeleton, ["upperarm_" + side, "lowerarm_" + side, "hand_" + side],
					_at(skeleton, "hand_" + side).lerp(hand, _rim), Vector3(0.5 if side == "l" else -0.5, -0.8, -0.4))
	elif _moment:
		_work_tool(skeleton)
	elif _grip > 0.01:
		var hand := skeleton.get_bone_global_pose(_find(skeleton, "hand_r"))
		var along := (hand.basis.orthonormalized() * HeldItem.get_hold()).y
		_hold_with_left(skeleton, hand * HeldItem.GRIP + along * _apart, along, smoothstep(0.0, 1.0, _grip))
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
	_grip = move_toward(_grip, 1.0 if hands_apart > 0.0 else 0.0, delta * 7.0)
	if hands_apart > 0.0:
		_apart = hands_apart
	_work = move_toward(_work, work_goal, delta / (0.14 if work_goal > _work else 0.26))
	_hips = lerpf(_hips, hips_goal, 1.0 - exp(-11.0 * delta))
	_carry = move_toward(_carry, carry_goal, delta * 4.5)
	_rim = move_toward(_rim, rim_goal, delta * 9.0)
	var spring := minf(delta, 0.03)
	_jolt_speed += (-_jolt * 150.0 - _jolt_speed * 15.0) * spring
	_jolt = (_jolt + _jolt_speed * spring).limit_length(0.5)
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
	if _moment:
		# Going down, the hips also go back, or the body would tip over.
		place.origin += Vector3(0.0, -1.0, -0.35) * _moment.dip * smoothstep(0.0, 1.0, _work)
	skeleton.set_bone_global_pose(hips, place)


## The legs turn with the hips, and the chest keeps looking where it did.
func _turn_hips(skeleton: Skeleton3D) -> void:
	_turn(skeleton, "pelvis", Basis(Vector3.UP, _hips))
	for share: Array in [["spine_01", 0.35], ["spine_02", 0.35], ["spine_03", 0.30]]:
		_turn(skeleton, share[0], Basis(Vector3.UP, -_hips * float(share[1])))


## Keeps a blade out of the way of the face, and long tools off the ground.
func _carry_along(skeleton: Skeleton3D) -> void:
	var shoulder := _at(skeleton, "upperarm_r")
	var swing := _at(skeleton, "hand_r").z - shoulder.z
	var grip: Vector3
	var along: Vector3
	match carry:
		Carry.LOW:
			grip = shoulder + Vector3(-0.09, -0.52, 0.10 + swing * 0.42)
			along = Vector3(0.05, -0.20 - swing * 0.5, 0.97)
		Carry.SHOULDER:
			grip = shoulder + Vector3(0.0, -0.28, 0.27 + swing * 0.06)
			along = Vector3(-0.10, 0.66, -0.72)
		_:
			grip = shoulder + Vector3(-0.12, -0.34, 0.26 + swing * 0.30)
			along = Vector3(-0.04, 1.0, 0.10 + swing * 0.2)
	along = along.normalized()
	var ahead := Vector3.DOWN if carry == Carry.LOW else Vector3.BACK
	var edge := (ahead - along * ahead.dot(along)).normalized()
	var hand := Basis(edge, along, edge.cross(along)) * HeldItem.get_hold().inverse()
	_place_hand(skeleton, "r", grip - hand * HeldItem.GRIP, hand, smoothstep(0.0, 1.0, _carry), Vector3(-0.5, -0.5, -0.8))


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


func _bend_to_work(skeleton: Skeleton3D) -> void:
	var share := smoothstep(0.0, 1.0, _work) / 3.0
	for bone: String in ["spine_01", "spine_02", "spine_03"]:
		_turn(skeleton, bone, Basis(Vector3.UP, _moment.twist * share) * Basis(Vector3.RIGHT, _moment.bend * share))


## The right hand holds the end of the tool and the left hand further up, wherever it goes.
func _work_tool(skeleton: Skeleton3D) -> void:
	var share := smoothstep(0.0, 1.0, _work)
	var hold := HeldItem.GRIP
	var right := Basis(_moment.edge, _moment.along, _moment.edge.cross(_moment.along)) * HeldItem.get_hold().inverse()
	if work.is_bare:
		# Palm down, fingers first.
		var thumb := _moment.edge
		right = Basis(_moment.along.cross(thumb), _moment.along, thumb)
	_place_hand(skeleton, "r", _moment.grip - (right * hold if not work.is_bare else right * Vector3(0.0, 0.14, 0.0)), right, share, Vector3(-0.7, -0.7, -0.4))
	if work.is_bare:
		# The other hand rests on the knee, as far as the knee comes up.
		var knee := _at(skeleton, "calf_l")
		var rest := smoothstep(0.06, 0.24, _moment.dip) * share
		if rest > 0.01:
			_reach(skeleton, ["upperarm_l", "lowerarm_l", "hand_l"], _at(skeleton, "hand_l").lerp(knee + Vector3(0.01, 0.11, 0.02), rest), Vector3(0.8, -0.2, -0.5))
	if work.spread <= 0.0:
		return
	var goal := _moment.grip + _moment.along * work.spread
	_hold_with_left(skeleton, goal, _moment.along, share)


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
