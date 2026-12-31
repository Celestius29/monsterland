class_name LooseLimbs
extends RefCounted
## Moves what four-legged bodies do not have. BodyAnimator calls it after posing the torso.
## The parts are found by the names that tools/creature_plans.py gives them:
##   coil_<n>                             a body that winds along the ground
##   wave_<n>                             the same, but in the air or in water
##   leg_<pair>_<l|r>_<upper|lower|foot>  legs of a body that has more than four
##   strand_<n>_<joint>                   arms and veils: they trail, and whip in a strike
##   sail_<l|r><pair>, and ..._tip        broad wings that beat slowly
##   orbit_<n>                            goes round its own upright axis without end
##   bell                                 draws in and lets go, as a jellyfish does

## How far each joint of a winding body is behind the one before it.
const COIL_LAG: float = 0.82
const STRAND_LAG: float = 0.55
## Asleep, a winding body lies in a ring and a little more.
const RING: float = TAU * 1.12


class Chain:
	var bones: PackedInt32Array = []
	var rests: Array[Quaternion] = []
	## Turning about `lift` raises the chain, or swings a hanging one forwards.
	var lift: Vector3 = Vector3.RIGHT
	var sweep: Vector3 = Vector3.BACK
	var is_hanging: bool = true
	## 1 for a chain at the front of the body, 0 for one at the back.
	var front: float = 0.5
	var side: float = 1.0


var _skeleton: Skeleton3D
var _root: int
var _coil: Chain
var _wave: Chain
var _coil_lengths: PackedFloat32Array = []
var _legs: Array[Chain] = []
var _strands: Array[Chain] = []
var _sails: Array[Chain] = []
var _sail_rate: float = 6.0
var _orbits: Chain
var _bell: int = -1
var _turned: float = 0.0


func _init(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton
	_root = skeleton.find_bone("root")
	_bell = skeleton.find_bone("bell")
	_coil = _find_chain("coil_%d")
	_wave = _find_chain("wave_%d")
	_orbits = _find_chain("orbit_%d")
	for i in _coil.bones.size() - 1:
		_coil_lengths.append(maxf(_get_place(_coil, i).distance_to(_get_place(_coil, i + 1)), 0.01))
	for pair in range(1, 6):
		for side: String in ["l", "r"]:
			var leg := _find_leg("leg_%d_%s" % [pair, side])
			if leg:
				_legs.append(leg)
			var sail := _find_sail("sail_%s%d" % [side, pair])
			if sail:
				_sails.append(sail)
	var number := 1
	while skeleton.find_bone("strand_%d_1" % number) >= 0:
		var strand := _find_chain("strand_" + str(number) + "_%d")
		_aim(strand)
		_strands.append(strand)
		number += 1
	if not _sails.is_empty():
		var wing := _sails[0]
		var span := absf(_get_place(wing, wing.bones.size() - 1).x) * 2.0
		_sail_rate = clampf(7.5 / sqrt(maxf(span, 0.1)), 3.2, 16.0)


func is_empty() -> bool:
	return (_coil.bones.is_empty() and _wave.bones.is_empty() and _orbits.bones.is_empty()
			and _legs.is_empty() and _strands.is_empty() and _sails.is_empty() and _bell < 0)


func has_coils() -> bool:
	return not _coil.bones.is_empty()


## Where the body touches the ground at rest: its feet, or the joints of its coils.
func get_rest_feet() -> PackedVector3Array:
	var feet: PackedVector3Array = []
	for leg: Chain in _legs:
		feet.append(_get_place(leg, 2))
	for i in _coil.bones.size():
		feet.append(_get_place(_coil, i))
	return feet


## `phase` is how far the stride has come, `gait` how fast it moves, `lying` whether it
## rests, each as BodyAnimator has them. `ground` is how far the ground at each of
## get_rest_feet() is above or below the body's own height.
func update(delta: float, time: float, phase: float, gait: float, lying: float, joy: float, strike: StrikePose, ground: PackedFloat32Array) -> void:
	if not _coil.bones.is_empty():
		_wind(time, phase, gait, lying, strike, ground)
	if not _wave.bones.is_empty():
		_ripple(time, phase, gait, lying, strike)
	for i in _legs.size():
		_step(_legs[i], i, phase, gait, lying, strike, ground)
	for i in _strands.size():
		_sway(_strands[i], i, time, phase, gait, lying, joy, strike)
	for sail: Chain in _sails:
		_beat(sail, time, gait, lying, strike)
	if not _orbits.bones.is_empty():
		_turned = fmod(_turned + delta * (0.55 + 0.5 * joy + 2.6 * strike.get_effort()) * (1.0 - 0.7 * lying), TAU * 60.0)
		for i in _orbits.bones.size():
			# Neighbours go round in opposite directions, and none at quite the same speed.
			var pace := (1.0 + 0.27 * i) * (1.0 if i % 2 == 0 else -1.0)
			_pose(_orbits, i, Quaternion(Vector3.UP, _turned * pace))
	if _bell >= 0:
		var breath := sin(time * lerpf(2.1, 1.1, lying) + 0.6 * sin(time * 0.7)) * (0.055 + 0.045 * gait) + 0.12 * strike.drawn - 0.10 * strike.thrown
		_skeleton.set_bone_pose_scale(_bell, Vector3(1.0 + breath, 1.0 - breath * 0.9, 1.0 + breath))


## A serpent on the ground. Each joint turns a little after the one before it, so the wave
## runs back along the body, and each lies as high as the ground under it.
func _wind(time: float, phase: float, gait: float, lying: float, strike: StrikePose, ground: PackedFloat32Array) -> void:
	var count := _coil.bones.size()
	var swing := (0.045 + 0.30 * gait + 0.12 * strike.drawn) * (1.0 - lying) * (1.0 - 0.6 * strike.thrown)
	var slope := 0.0
	for i in count:
		var yaw := sin(phase - i * COIL_LAG) * swing * gait + sin(time * 0.8 - i * COIL_LAG) * swing * (1.0 - gait) + lying * RING / count
		var pitch := 0.0
		if ground.size() > _legs.size() + i + 1:
			var at := _legs.size() + i
			var next := clampf(atan2(ground[at + 1] - ground[at], _coil_lengths[i]), -0.7, 0.7)
			pitch = slope - next
			slope = next
		var turn := Quaternion.from_euler(Vector3(pitch, yaw, 0.0))
		# The front of the body may rear up. What lies on the ground stays there.
		if i == 0:
			turn = _skeleton.get_bone_pose_rotation(_root).inverse() * turn
		_pose(_coil, i, turn)


## A long body that swims, or flies as if it swam.
func _ripple(time: float, phase: float, gait: float, lying: float, strike: StrikePose) -> void:
	var count := _wave.bones.size()
	var swing := (0.10 + 0.16 * gait + 0.10 * strike.drawn) * (1.0 - 0.6 * lying)
	for i in count:
		var at := time * (1.5 + 2.2 * gait) - i * COIL_LAG
		_pose(_wave, i, Quaternion.from_euler(Vector3(cos(at * 0.6 + 1.0) * swing * 0.5, sin(at) * swing + lying * RING * 0.8 / count, 0.0)))


## Legs take turns: neighbours on one side, and the two of a pair, are never lifted together.
func _step(leg: Chain, index: int, phase: float, gait: float, lying: float, strike: StrikePose, ground: PackedFloat32Array) -> void:
	@warning_ignore("integer_division")
	var pair := index / 2
	var turn := phase * 1.6 + PI * ((pair + index) % 2) - pair * 0.35
	var raised := maxf(cos(turn), 0.0) * gait
	var swing := sin(turn) * gait * 0.36
	var reach := raised * 0.42 + lying * 0.62
	var fold := -raised * 0.30 - lying * 0.95
	if index < ground.size():
		var bend := clampf(ground[index] / maxf(_get_place(leg, 0).y, 0.05), -0.5, 0.8) * (1.0 - lying)
		reach += bend * 0.75
		fold -= bend * 0.35
	if pair == 0:  # It strikes with the first pair.
		reach += strike.drawn * 0.95 - strike.thrown * 0.18
		fold += strike.drawn * 0.35 + strike.thrown * 0.30
		swing += strike.drawn * 0.15 + strike.thrown * 0.55
	else:
		reach -= strike.drawn * 0.10
	_pose(leg, 0, Quaternion(Vector3.UP, swing * leg.side) * Quaternion(leg.lift, reach))
	_pose(leg, 1, Quaternion(leg.lift, fold))
	_pose(leg, 2, Quaternion(leg.lift, -fold * 0.3 - reach * 0.4))


func _sway(strand: Chain, index: int, time: float, phase: float, gait: float, lying: float, joy: float, strike: StrikePose) -> void:
	var count := strand.bones.size()
	for i in count:
		var lag := i * STRAND_LAG
		var loose := (0.05 + 0.10 * i / count) * (1.0 + joy * 0.8)
		var lift := sin(time * (1.15 + joy) + index * 1.9 - lag) * loose
		var sweep := cos(time * 0.95 + index * 2.6 - lag) * loose
		if strand.is_hanging:
			lift -= gait * 0.17 - lying * 0.10
			lift += (strike.thrown * 0.62 - strike.drawn * 0.24) * (0.35 + 0.65 * strand.front)
		else:
			# Arms that reach over the ground pull the body along, one after another.
			var turn := phase * 1.3 + index * 2.4 - lag
			lift += maxf(cos(turn), 0.0) * gait * (0.34 if i == 0 else -0.12)
			sweep += sin(turn) * gait * 0.20 * strand.side
			lift += (strike.drawn * 0.55 - strike.thrown * 0.12) * strand.front * (1.0 if i < 2 else -0.6)
			sweep += strike.thrown * 0.22 * strand.front * strand.side
		_pose(strand, i, Quaternion(strand.lift, lift) * Quaternion(strand.sweep, sweep))


func _beat(sail: Chain, time: float, gait: float, lying: float, strike: StrikePose) -> void:
	var rate := _sail_rate * (1.0 - 0.75 * lying)
	var strength := (0.34 + 0.20 * gait) * (1.0 - 0.8 * lying)
	# A second pair follows the first.
	var turn := time * rate - (0.55 if sail.front < 0.5 else 0.0)
	var lift := sin(turn) * strength + strike.drawn * 0.55 - strike.thrown * 0.50 - lying * 0.30 + 0.10
	_pose(sail, 0, Quaternion(Vector3.BACK, lift * sail.side))
	for i in range(1, sail.bones.size()):
		_pose(sail, i, Quaternion(Vector3.BACK, sin(turn - 0.9 * i) * strength * 0.75 * sail.side))


# --- Finding the parts ---

func _find_chain(pattern: String) -> Chain:
	var chain := Chain.new()
	var number := 1
	while _skeleton.find_bone(pattern % number) >= 0:
		_add(chain, pattern % number)
		number += 1
	return chain


func _find_leg(prefix: String) -> Chain:
	if _skeleton.find_bone(prefix + "_upper") < 0:
		return null
	var leg := Chain.new()
	for part: String in ["_upper", "_lower", "_foot"]:
		_add(leg, prefix + part)
	_aim(leg)
	leg.lift = Vector3.BACK * leg.side
	return leg


func _find_sail(prefix: String) -> Chain:
	if _skeleton.find_bone(prefix) < 0:
		return null
	var sail := Chain.new()
	_add(sail, prefix)
	if _skeleton.find_bone(prefix + "_tip") >= 0:
		_add(sail, prefix + "_tip")
	sail.side = 1.0 if prefix.contains("_l") else -1.0
	sail.front = 1.0 if prefix.ends_with("1") else 0.0
	return sail


func _add(chain: Chain, bone: String) -> void:
	var index := _skeleton.find_bone(bone)
	chain.bones.append(index)
	chain.rests.append(_skeleton.get_bone_rest(index).basis.get_rotation_quaternion())


## Works out which way a chain points, and so which turns raise and sweep it.
func _aim(chain: Chain) -> void:
	var start := _get_place(chain, 0)
	var along := (_get_place(chain, chain.bones.size() - 1) - start).normalized()
	var from_middle := start - _skeleton.get_bone_global_rest(_root).origin
	chain.side = 1.0 if from_middle.x + along.x >= 0.0 else -1.0
	chain.front = clampf(0.5 - (from_middle.z + along.z * 0.5) * 1.5, 0.0, 1.0)
	chain.is_hanging = absf(along.y) > 0.62
	if not chain.is_hanging:
		chain.lift = along.cross(Vector3.UP).normalized()
		chain.sweep = Vector3.UP


func _get_place(chain: Chain, index: int) -> Vector3:
	return _skeleton.get_bone_global_rest(chain.bones[index]).origin


func _pose(chain: Chain, index: int, turn: Quaternion) -> void:
	_skeleton.set_bone_pose_rotation(chain.bones[index], chain.rests[index] * turn)
