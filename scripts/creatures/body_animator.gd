class_name BodyAnimator
extends RefCounted
## Moves a skeleton procedurally: walking, breathing, looking and striking. Works
## for any body that uses the shared bone names, whatever its proportions, because
## it only rotates bones that exist.

const LEGS: Array[String] = ["front_l", "front_r", "back_l", "back_r"]
## Where each leg is in the stride. Diagonal legs move together.
const LEG_PHASES: Array[float] = [0.0, PI, PI, 0.0]

var skeleton: Skeleton3D
## Distance covered by one full stride.
var stride: float = 1.0
var is_biped: bool = false

var _bones: Dictionary[String, int] = {}
var _root_rest: Vector3
var _phase: float = 0.0
var _time: float = randf() * 10.0
var _gait: float = 0.0
var _air: float = 0.0
var _strike: float = 0.0
var _strike_length: float = 0.4
var _look: Vector2 = Vector2.ZERO


func _init(new_skeleton: Skeleton3D, leg_length: float) -> void:
	skeleton = new_skeleton
	for i in skeleton.get_bone_count():
		_bones[skeleton.get_bone_name(i)] = i
	_root_rest = skeleton.get_bone_rest(_bones["root"]).origin
	is_biped = not _bones.has("front_l_upper")
	stride = maxf(leg_length * 2.4, 0.4)


func strike(seconds: float) -> void:
	_strike_length = maxf(seconds, 0.1)
	_strike = 1.0


## `look` is yaw and pitch of the gaze relative to the body, in radians.
func update(delta: float, speed: float, is_airborne: bool, look: Vector2) -> void:
	_time += delta
	_gait = lerpf(_gait, clampf(speed / 4.0, 0.0, 1.25), 1.0 - exp(-10.0 * delta))
	_air = lerpf(_air, 1.0 if is_airborne else 0.0, 1.0 - exp(-12.0 * delta))
	_phase = wrapf(_phase + speed / stride * TAU * delta, 0.0, TAU)
	_strike = maxf(_strike - delta / _strike_length, 0.0)
	_look = _look.lerp(look, 1.0 - exp(-8.0 * delta))
	_pose_legs()
	_pose_torso()
	_pose_arms_and_wings()
	_pose_tail_and_ears()


func _pose_legs() -> void:
	var swing := (0.62 if is_biped else 0.52) * _gait
	for i in LEGS.size():
		var leg := LEGS[i]
		if not _bones.has(leg + "_upper"):
			continue
		var phase := _phase + LEG_PHASES[i]
		var lift := maxf(cos(phase), 0.0) * _gait
		var upper := sin(phase) * swing + _air * (0.5 if i % 2 == 0 else -0.25)
		_rotate(leg + "_upper", Vector3(upper, 0, 0))
		_rotate(leg + "_lower", Vector3(-lift * 0.95 - _air * 0.7, 0, 0))
		_rotate(leg + "_foot", Vector3(lift * 0.5 + _air * 0.2, 0, 0))


func _pose_torso() -> void:
	var breath := sin(_time * 1.9) * (1.0 - _gait * 0.6)
	var bob := absf(sin(_phase)) * 0.028 * _gait * _root_rest.y
	var lunge := sin(_strike * PI)
	skeleton.set_bone_pose_position(_bones["root"], _root_rest
			+ Vector3(0, bob + breath * 0.004, 0 if is_biped else -lunge * _root_rest.y * 0.45))
	_rotate("root", Vector3(-lunge * 0.10, 0, sin(_phase) * 0.03 * _gait))
	_rotate("spine", Vector3(breath * 0.012 - (0.10 * _gait if is_biped else 0.0) - lunge * 0.12,
			sin(_phase) * 0.07 * _gait, 0))
	_rotate("neck", Vector3(_look.y * 0.4 - lunge * 0.3 + sin(_phase * 2.0) * 0.03 * _gait, _look.x * 0.45, 0))
	_rotate("head", Vector3(_look.y * 0.5 + breath * 0.02 + lunge * 0.15, _look.x * 0.5, sin(_time * 0.7) * 0.04))


func _pose_arms_and_wings() -> void:
	for side: String in ["l", "r"]:
		var direction := 1.0 if side == "l" else -1.0
		if _bones.has("arm_%s_upper" % side):
			var swing := -sin(_phase + (0.0 if side == "l" else PI)) * 0.55 * _gait
			var outward := direction * (0.07 + _air * 0.5)
			var bend := 0.22 + 0.55 * _gait
			if side == "r" and _strike > 0.0:
				# Raise quickly, then bring the arm down across the body.
				var t := 1.0 - _strike
				swing = lerpf(0.4, 2.7, smoothstep(0.0, 0.35, t)) - 2.6 * smoothstep(0.35, 0.65, t)
				outward += 0.35 * sin(t * PI)
				bend = 0.3 + 0.6 * sin(t * PI)
			_rotate("arm_%s_upper" % side, Vector3(swing, 0, outward))
			_rotate("arm_%s_lower" % side, Vector3(bend, 0, 0))
		if _bones.has("wing_" + side):
			var flap := _air * (0.9 + 0.8 * sin(_time * 22.0)) + sin(_strike * PI) * 1.2 + 0.04 * sin(_time * 2.0)
			_rotate("wing_" + side, Vector3(0, 0, direction * flap))
			_rotate("wing_%s_tip" % side, Vector3(0, 0, direction * flap * 0.4))


func _pose_tail_and_ears() -> void:
	for i in range(1, 5):
		var wag := sin(_time * (1.7 + _gait * 4.0) - i * 0.7) * (0.10 + 0.08 * _gait)
		_rotate("tail_%d" % i, Vector3(sin(_time * 1.1 + i) * 0.05 + _air * 0.15, wag, 0))
	var twitch := maxf(sin(_time * 0.9) * sin(_time * 7.3) - 0.72, 0.0) * 1.4
	_rotate("ear_l", Vector3(0.25 * _gait, 0, -twitch))
	_rotate("ear_r", Vector3(0.25 * _gait, 0, twitch * 0.6))


func _rotate(bone: String, angles: Vector3) -> void:
	if _bones.has(bone):
		skeleton.set_bone_pose_rotation(_bones[bone], Quaternion.from_euler(angles))
