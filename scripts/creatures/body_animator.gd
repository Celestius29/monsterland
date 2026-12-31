class_name BodyAnimator
extends RefCounted
## Moves a skeleton procedurally: walking, breathing, looking, striking, resting and
## showing feeling. Works for any body that uses the shared bone names, whatever its
## proportions, because it only turns bones that exist. Coils, extra legs, arms and other
## parts that most bodies lack are left to LooseLimbs.

## A front foot comes down.
signal stepped
signal wing_beat

## What a body is doing besides moving. Poses blend into each other.
enum Pose { NONE, SIT, LIE, SLEEP, EAT, PLAY, CELEBRATE, CALL, SHAKE }

const LEGS: Array[String] = ["front_l", "front_r", "back_l", "back_r"]
## Where each leg is in the stride: a walk moves them one by one, a run in pairs.
const WALK_PHASES: Array[float] = [0.0, PI, PI * 1.5, PI * 0.5]
const RUN_PHASES: Array[float] = [0.0, PI * 0.25, PI, PI * 1.25]
## How a wing folds: turns around the wing's own upright axis, from spread to closed.
const WING_FOLDS: Dictionary[String, float] = {
	"": -0.92, "_fore": 2.46, "_hand": -2.62, "_sec1": -1.10, "_sec2": -0.96,
	"_pri1": 1.10, "_pri2": 0.62, "_pri3": 0.20,
}
const WING_TILT: float = 1.36

var skeleton: Skeleton3D
## Distance covered by one full stride.
var stride: float = 1.0
var is_biped: bool = false
var pose: Pose = Pose.NONE
## From 0 to 1: narrowed, pleased eyes and wide, wary ones.
var joy: float = 0.0
var alarm: float = 0.0
## How far each foot must rise (or drop) to meet uneven ground, in the order of
## get_rest_feet().
var foot_offsets: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
## Sideways lean into a turn, in radians.
var lean: float = 0.0

var _bones: Dictionary[String, int] = {}
var _rests: Dictionary[String, Quaternion] = {}
var _root_rest: Vector3
var _phase: float = 0.0
var _time: float = randf() * 10.0
var _gait: float = 0.0
var _run: float = 0.0
var _air: float = 0.0
var _strike: StrikePose
var _loose: LooseLimbs
## What a strike's shifts are measured in: the length of a leg, or half the body's height.
var _reach: float
var _look: Vector2 = Vector2.ZERO
var _hurt: float = 0.0
var _reel: float = 0.0
var _reel_length: float = 1.0
var _blink: float = 0.0
var _until_blink: float = randf_range(1.0, 4.0)
var _weights: PackedFloat32Array
var _wing_spread: float = 0.0


func _init(new_skeleton: Skeleton3D, leg_length: float) -> void:
	skeleton = new_skeleton
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		_bones[bone] = i
		_rests[bone] = skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	_root_rest = skeleton.get_bone_rest(_bones["root"]).origin
	is_biped = not _bones.has("front_l_upper")
	_strike = StrikePose.new(skeleton)
	stride = maxf(leg_length * 2.4, 0.4)
	_reach = _root_rest.y
	_weights.resize(Pose.size())
	_loose = LooseLimbs.new(skeleton)
	if _loose.is_empty():
		_loose = null
	else:
		_reach = maxf(_reach, leg_length * 0.7)
		foot_offsets.resize(maxi(_loose.get_rest_feet().size(), 4))


## Where the feet stand when the body is at rest: in LEGS order, or as LooseLimbs has them.
## Empty for bodies that do not touch the ground.
func get_rest_feet() -> PackedVector3Array:
	var feet: PackedVector3Array = _loose.get_rest_feet() if _loose else PackedVector3Array()
	if feet.is_empty() and _bones.has("back_l_foot"):
		for leg: String in LEGS:
			var bone := leg + "_foot"
			feet.append(skeleton.get_bone_global_rest(_bones[bone if _bones.has(bone) else "back" + leg.right(2) + "_foot"]).origin)
	return feet


func strike(ability: AbilityDefinition) -> void:
	_strike.begin(ability)


func stop_strike() -> void:
	_strike.stop()


func flinch() -> void:
	_hurt = 1.0


## Loses its footing for a while.
func reel(seconds: float) -> void:
	_strike.stop()
	_reel = 1.0
	_reel_length = maxf(seconds, 0.1)


## How strongly a pose shows right now, from 0 to 1.
func get_weight(which: Pose) -> float:
	return _weights[which]


## `look` is yaw and pitch of the gaze relative to the body, in radians.
func update(delta: float, speed: float, is_airborne: bool, look: Vector2) -> void:
	_time += delta
	_gait = lerpf(_gait, clampf(speed / 4.0, 0.0, 1.25), 1.0 - exp(-10.0 * delta))
	_run = lerpf(_run, smoothstep(2.6, 4.6, speed), 1.0 - exp(-5.0 * delta))
	_air = lerpf(_air, 1.0 if is_airborne else 0.0, 1.0 - exp(-12.0 * delta))
	var before := _phase
	_phase = wrapf(_phase + speed / (stride * (1.0 + 0.5 * _run)) * TAU * delta, 0.0, TAU)
	if speed > 0.35 and not is_airborne:
		_report_steps(before)
	_strike.update(delta)
	_hurt = maxf(_hurt - delta * 3.0, 0.0)
	_reel = maxf(_reel - delta / _reel_length, 0.0)
	_look = _look.lerp(look, 1.0 - exp(-8.0 * delta))
	for i in _weights.size():
		# Nothing keeps sitting while it walks away.
		var wanted := 1.0 if i == pose and i != Pose.NONE and speed < 0.4 and not is_airborne else 0.0
		_weights[i] = move_toward(_weights[i], wanted, delta * (2.2 if wanted > 0.0 else 4.0))
	_until_blink -= delta
	if _until_blink <= 0.0:
		_until_blink = randf_range(1.6, 5.5)
		_blink = 1.0
	_blink = maxf(_blink - delta * 6.0, 0.0)
	_pose_legs()
	_pose_torso()
	_pose_arms()
	_pose_wings(delta)
	_pose_buzzing()
	_pose_tail_and_ears()
	_pose_face()
	if _loose:
		_loose.update(delta, _time, _phase, minf(_gait, 1.0), _lying(), joy, _strike, foot_offsets)


## A foot meets the ground a quarter of the way through its turn.
func _report_steps(before: float) -> void:
	if _bones.has("back_l_foot") or _bones.has("leg_1_l_foot"):
		for offset: float in [0.0, PI if is_biped else lerp_angle(WALK_PHASES[1], RUN_PHASES[1], _run)]:
			if wrapf(before + offset - PI * 0.5, 0.0, TAU) > wrapf(_phase + offset - PI * 0.5, 0.0, TAU):
				stepped.emit()


func _eased(which: Pose) -> float:
	return smoothstep(0.0, 1.0, _weights[which])


## How far the body is lowered onto the ground, from 0 to 1.
func _lying() -> float:
	return maxf(_eased(Pose.LIE), _eased(Pose.SLEEP))


func _pose_legs() -> void:
	var swing := (0.62 if is_biped else lerpf(0.50, 0.66, _run)) * _gait
	var lying := _lying()
	var sitting := _eased(Pose.SIT)
	var bow := _eased(Pose.PLAY) * (0.6 + 0.4 * sin(_time * 3.0))
	for i in LEGS.size():
		var leg := LEGS[i]
		if not _bones.has(leg + "_upper"):
			continue
		var is_rear := i >= 2
		var phase := _phase + (PI * (i % 2) if is_biped else lerp_angle(WALK_PHASES[i], RUN_PHASES[i], _run))
		var lift := maxf(cos(phase), 0.0) * _gait
		var upper := sin(phase) * swing + _air * (0.5 if i % 2 == 0 else -0.25)
		var lower := -lift * 0.95 - _air * 0.7
		var foot := lift * 0.5 + _air * 0.2
		# Reach up or down to uneven ground by folding or straightening the leg.
		var bend := clampf(foot_offsets[i] / _root_rest.y, -0.10, 0.45) * (1.0 - lying) * (1.0 - _gait * 0.5)
		upper += bend * 1.3
		lower -= bend * 2.6
		foot += bend * 1.3
		if is_biped:
			pass
		elif is_rear:
			upper += lying * 1.05 + sitting * 0.95
			lower += lying * -1.95 + sitting * -1.65
			foot += lying * 1.20 + sitting * 0.95
		else:
			upper += lying * 1.10 + bow * 0.95 - sitting * 0.52
			lower += lying * -0.75 - bow * 0.55
			foot += lying * 0.30 + bow * 0.20
		var splay := (lying * 0.25 + sitting * 0.12) * (1.0 if i % 2 == 0 else -1.0) if is_rear else 0.0
		_turn(leg + "_upper", Vector3(upper, 0, splay))
		_turn(leg + "_lower", Vector3(lower, 0, 0))
		_turn(leg + "_foot", Vector3(foot, 0, 0))


func _pose_torso() -> void:
	var sleeping := _eased(Pose.SLEEP)
	var lying := _lying()
	var sitting := 0.0 if is_biped else _eased(Pose.SIT)
	var eating := _eased(Pose.EAT)
	var playing := _eased(Pose.PLAY)
	var calling := _eased(Pose.CALL)
	var shaking := _eased(Pose.SHAKE) * sin(_time * 34.0)
	var cheer := _eased(Pose.CELEBRATE)
	var breath := sin(_time * lerpf(1.9, 0.9, sleeping)) * (1.0 - _gait * 0.6)
	var bob := absf(sin(_phase)) * 0.028 * _gait * _root_rest.y
	bob += absf(sin(_time * 7.0)) * 0.16 * cheer * _root_rest.y
	var gallop := sin(_phase) * _run * _gait
	var flinching := sin(_hurt * PI) * 0.8
	var height := _root_rest.y
	var reeling := smoothstep(0.0, 0.25, _reel)
	var winds := _loose != null and _loose.has_coils()
	var drop := lying * height * (0.0 if winds else 0.62) + sitting * height * 0.47 + reeling * height * 0.16
	if not _loose:
		var lowest := minf(minf(foot_offsets[0], foot_offsets[1]), minf(foot_offsets[2], foot_offsets[3]))
		drop -= clampf(lowest, -0.12 * height, 0.0) * (1.0 - lying)
	skeleton.set_bone_pose_position(_bones["root"], _root_rest + Vector3(0, bob + breath * 0.004 * height - drop,
			(0.0 if is_biped else flinching * height * 0.45)) + _strike.shift * _reach)
	_turn("root", Vector3(gallop * 0.10 + sitting * 0.50 - playing * 0.30, shaking * 0.05,
			sin(_phase) * 0.03 * _gait - lean * 0.5 + shaking * 0.10 + reeling * (0.13 + 0.10 * sin(_time * 9.0))))
	_turn("spine", Vector3(breath * 0.014 - (0.10 * _gait if is_biped else gallop * 0.16) - playing * 0.10 - (lying * 0.55 + sleeping * 0.55 if winds else 0.0),
			sin(_phase) * 0.07 * _gait * (1.0 - _run) + lean * 0.3, shaking * 0.12 - lean * 0.2))
	# A curled sleeper tucks its head against its flank.
	var nod := sin(_time * 5.2) * 0.10 * eating
	_turn("neck", Vector3(_look.y * 0.4 + sin(_phase * 2.0) * 0.03 * _gait - gallop * 0.08
			- sitting * 0.42 - reeling * 0.45 - eating * (0.35 if is_biped and not winds else 0.95) - sleeping * 0.55 + calling * 0.55 + playing * 0.25 + flinching * 0.3,
			_look.x * 0.45 * (1.0 - sleeping) + sleeping * 0.75 - lean * 0.3, 0))
	_turn("head", Vector3(_look.y * 0.5 + breath * 0.02 - sitting * 0.12 - eating * 0.15 + nod
			- sleeping * 0.25 + calling * 0.35 + playing * 0.15,
			_look.x * 0.5 * (1.0 - sleeping) + sleeping * 0.35, sin(_time * 0.7) * 0.04 + shaking * 0.25 + joy * 0.16 * sin(_time * 1.3)))


func _pose_arms() -> void:
	for side: String in ["l", "r"]:
		if not _bones.has("arm_%s_upper" % side):
			continue
		var direction := 1.0 if side == "l" else -1.0
		var swing := -sin(_phase + (0.0 if side == "l" else PI)) * 0.55 * _gait
		var outward := direction * (0.07 + _air * 0.5)
		var bend := 0.22 + 0.55 * _gait
		_turn("arm_%s_upper" % side, Vector3(swing, 0, outward))
		_turn("arm_%s_lower" % side, Vector3(bend, 0, 0))


## Wings are modelled spread. Closing them turns each joint around the wing's own upright
## axis while the whole wing tips down against the flank.
func _pose_wings(delta: float) -> void:
	if not _bones.has("wing_l"):
		return
	var wanted := maxf(maxf(_air, _strike.wings), maxf(_eased(Pose.CELEBRATE), _eased(Pose.PLAY) * 0.6))
	_wing_spread = lerpf(_wing_spread, wanted, 1.0 - exp(-14.0 * delta))
	var closed := 1.0 - _wing_spread
	var beat := sin(_time * 19.0)
	if _wing_spread > 0.6 and _air > 0.5 and fposmod(_time * 19.0, TAU) < delta * 19.0:
		wing_beat.emit()
	var flap := _wing_spread * (0.15 + 0.75 * beat) + 0.03 * sin(_time * 2.0) * closed
	for side: String in ["l", "r"]:
		var direction := 1.0 if side == "l" else -1.0
		for joint: String in WING_FOLDS:
			_turn("wing_%s%s" % [side, joint], Vector3(0, WING_FOLDS[joint] * closed * direction, 0))
		var shoulder := Quaternion(Vector3.BACK, direction * (flap - WING_TILT * closed)) \
				* Quaternion(Vector3.UP, WING_FOLDS[""] * closed * direction)
		_set_rotation("wing_" + side, shoulder)
		# The hand lags behind the arm, so the wing bends as it beats.
		var lag := _wing_spread * 0.45 * sin(_time * 19.0 - 0.9)
		_set_rotation("wing_%s_hand" % side, Quaternion(Vector3.UP, WING_FOLDS["_hand"] * closed * direction)
				* Quaternion(Vector3.BACK, direction * lag))


## The wings of an insect never rest. Front and rear pairs beat against each other.
func _pose_buzzing() -> void:
	if not _bones.has("buzz_l1"):
		return
	for pair in 2:
		var beat := 0.25 + 0.75 * sin(_time * 88.0 + pair * 1.9)
		_turn("buzz_l%d" % (pair + 1), Vector3(0.0, 0.0, beat))
		_turn("buzz_r%d" % (pair + 1), Vector3(0.0, 0.0, -beat))


func _pose_tail_and_ears() -> void:
	var sleeping := _eased(Pose.SLEEP)
	var happy := maxf(joy, maxf(_eased(Pose.CELEBRATE), _eased(Pose.PLAY)))
	for i in range(1, 5):
		var wag := sin(_time * (1.7 + _gait * 4.0) - i * 0.7) * (0.10 + 0.08 * _gait)
		wag += sin(_time * 11.0 - i * 0.8) * 0.20 * happy
		_turn("tail_%d" % i, Vector3(sin(_time * 1.1 + i) * 0.05 + _air * 0.15 + alarm * 0.12 - _run * 0.08
				- (_lying() * 0.35 if i < 3 else 0.0), wag * (1.0 - sleeping) + sleeping * 0.62 - lean * 0.25, 0))
	var twitch := maxf(sin(_time * 0.9) * sin(_time * 7.3) - 0.72, 0.0) * 1.4
	var back := 0.25 * _gait + 0.55 * _run * _gait + 0.5 * joy + 0.9 * sin(_hurt * PI) + 0.35 * sleeping - 0.18 * alarm
	_turn("ear_l", Vector3(back, _look.x * 0.25, -twitch - joy * 0.15))
	_turn("ear_r", Vector3(back, _look.x * 0.25, twitch * 0.6 + joy * 0.15))


func _pose_face() -> void:
	var closed := sin(_blink * PI)
	closed = maxf(closed, _eased(Pose.SLEEP))
	closed = maxf(closed, maxf(joy, _eased(Pose.CELEBRATE)) * 0.55)
	closed = maxf(closed, sin(_hurt * PI) * 0.8)
	closed = maxf(closed, _strike.get_effort() * 0.30) - alarm * 0.10
	for side: String in ["l", "r"]:
		_turn("lid_" + side, Vector3(closed * 1.02, 0, 0))
		# Eyes lead the head: they move first and furthest.
		_turn("eye_" + side, Vector3(clampf(-_look.y * 0.35, -0.25, 0.25), clampf(_look.x * 0.45, -0.32, 0.32), 0))
	var open := _strike.jaw + sin(_hurt * PI) * 0.35 + _eased(Pose.CALL) * 0.38
	open += _eased(Pose.EAT) * (0.16 + 0.16 * sin(_time * 10.4)) + joy * 0.12 + _run * 0.12 * (0.5 + 0.5 * sin(_time * 8.0))
	_turn("jaw", Vector3(-open, 0, 0))


func _turn(bone: String, angles: Vector3) -> void:
	if _bones.has(bone):
		angles += _strike.turns.get(bone, Vector3.ZERO)
		skeleton.set_bone_pose_rotation(_bones[bone], _rests[bone] * Quaternion.from_euler(angles))


func _set_rotation(bone: String, rotation: Quaternion) -> void:
	if _bones.has(bone):
		skeleton.set_bone_pose_rotation(_bones[bone], _rests[bone] * rotation)
