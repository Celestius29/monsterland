class_name StrikePose
extends RefCounted
## How a body moves while it attacks. Every attack draws back, strikes and recovers, and
## the strike is furthest out at the moment the ability takes effect. BodyAnimator adds
## the result to whatever else the body is doing.
##
## Turns about X: positive lifts the nose, and swings a leg forwards. Shifts are in
## lengths of leg, with -Z ahead.

## The strike starts this long before it lands.
const SNAP: float = 0.11
const HOLD: float = 0.07
const BREATH_SECONDS: float = 0.55

var turns: Dictionary[String, Vector3] = {}
var shift: Vector3
var jaw: float = 0.0
## Spreads folded wings, from 0 to 1.
var wings: float = 0.0
## How far it has drawn back, and then how far it is thrown out, from 0 to 1.
var drawn: float = 0.0
var thrown: float = 0.0

var _motion: AbilityDefinition.Motion = AbilityDefinition.Motion.BITE
var _wind_up: float = 0.3
var _hold: float = HOLD
var _recovery: float = 0.3
var _time: float = INF
var _side: float = 1.0
var _is_biped: bool = false
var _has_arms: bool = false
var _has_wings: bool = false


func _init(skeleton: Skeleton3D) -> void:
	_is_biped = skeleton.find_bone("front_l_upper") < 0
	_has_arms = skeleton.find_bone("arm_l_upper") >= 0
	_has_wings = skeleton.find_bone("wing_l") >= 0


func begin(ability: AbilityDefinition) -> void:
	_motion = _fit(ability.motion)
	_wind_up = maxf(ability.wind_up, 0.05)
	_recovery = maxf(ability.recovery, 0.15)
	_hold = HOLD
	if ability.kind == AbilityDefinition.Kind.DASH:
		_hold = ability.reach / ability.projectile_speed * 0.8
	elif ability.kind == AbilityDefinition.Kind.CONE:
		_hold = BREATH_SECONDS
	_time = 0.0
	_side = -_side


func stop() -> void:
	_time = INF


func is_over() -> bool:
	return _time > _wind_up + _hold + _recovery


## How far into the strike it is, from 0 to 1, for faces and lights.
func get_effort() -> float:
	return 0.0 if is_over() else maxf(_draw_back(), _reach_out())


func update(delta: float) -> void:
	turns.clear()
	shift = Vector3.ZERO
	jaw = 0.0
	wings = 0.0
	drawn = 0.0
	thrown = 0.0
	if is_over():
		return
	_time += delta
	var back := _draw_back()
	var out := _reach_out()
	drawn = back
	thrown = out
	match _motion:
		AbilityDefinition.Motion.BITE:
			_bite(back, out)
		AbilityDefinition.Motion.PECK:
			_peck(back, out)
		AbilityDefinition.Motion.CLAW:
			_claw(back, out)
		AbilityDefinition.Motion.RAM:
			_ram(back, out)
		AbilityDefinition.Motion.POUNCE:
			_pounce(back, out)
		AbilityDefinition.Motion.CHARGE:
			_charge(back, out)
		AbilityDefinition.Motion.STAMP:
			_stamp(back, out)
		AbilityDefinition.Motion.PUNCH:
			_punch(back, out)
		AbilityDefinition.Motion.LASH:
			_lash(back, out)
		AbilityDefinition.Motion.SPIT:
			_spit(back, out)
		AbilityDefinition.Motion.BREATHE:
			_breathe(back, out)
		AbilityDefinition.Motion.CALL:
			_call(back, out)


## Bodies without the right parts do the nearest thing they can.
func _fit(motion: AbilityDefinition.Motion) -> AbilityDefinition.Motion:
	if not _is_biped:
		return AbilityDefinition.Motion.CLAW if motion == AbilityDefinition.Motion.PUNCH else motion
	if _has_wings and motion in [AbilityDefinition.Motion.BITE, AbilityDefinition.Motion.RAM]:
		return AbilityDefinition.Motion.PECK
	if _has_arms and motion in [AbilityDefinition.Motion.BITE, AbilityDefinition.Motion.CLAW, AbilityDefinition.Motion.RAM]:
		return AbilityDefinition.Motion.PUNCH
	return motion


func _draw_back() -> float:
	return smoothstep(0.0, _wind_up * 0.7, _time) * (1.0 - smoothstep(_wind_up - SNAP, _wind_up, _time))


func _reach_out() -> float:
	return smoothstep(_wind_up - SNAP, _wind_up + 0.01, _time) * (1.0 - smoothstep(_wind_up + _hold, _wind_up + _hold + _recovery, _time))


## A shiver of held strength near the end of a long wind-up.
func _tremble() -> float:
	return sin(_time * 46.0) * 0.022 * smoothstep(0.3, 0.6, _time) * _draw_back()


# --- The motions ---

func _bite(back: float, out: float) -> void:
	shift = Vector3(0.0, -0.10 * back - 0.04 * out, 0.26 * back - 0.62 * out)
	_turn("root", 0.10 * back - 0.16 * out)
	_turn("spine", 0.10 * back - 0.10 * out)
	_turn("neck", 0.42 * back - 0.42 * out, 0.0, 0.14 * _side * back)
	_turn("head", 0.16 * back + 0.22 * out, 0.0, 0.30 * _side * out)
	_brace(back, out)
	# Open on the way there, shut on the target.
	var shut := smoothstep(_wind_up - 0.02, _wind_up + 0.05, _time)
	jaw = 0.62 * maxf(back, out * (1.0 - shut)) + 0.05 * out


func _peck(back: float, out: float) -> void:
	shift = Vector3(0.0, 0.10 * back - 0.10 * out, 0.16 * back - 0.45 * out)
	_turn("root", 0.30 * back - 0.55 * out)
	_turn("neck", 0.35 * back - 0.45 * out)
	_turn("head", -0.20 * back + 0.15 * out)
	wings = maxf(back * 0.8, out)
	jaw = 0.35 * back


func _claw(back: float, out: float) -> void:
	var leg := "front_l" if _side > 0.0 else "front_r"
	shift = Vector3(0.0, 0.16 * back, 0.14 * back - 0.46 * out)
	_turn("root", 0.34 * back + 0.06 * out, _side * (0.24 * back - 0.34 * out), _side * (0.12 * back - 0.10 * out))
	_turn("neck", -0.18 * back - 0.10 * out, _side * -0.18 * back)
	_turn(leg + "_upper", 1.45 * back + 0.55 * out, 0.0, _side * (0.55 * back - 0.55 * out))
	_turn(leg + "_lower", -1.25 * back - 0.10 * out)
	_turn(leg + "_foot", 0.75 * back - 0.45 * out)
	_turn(("front_r" if _side > 0.0 else "front_l") + "_upper", -0.22 * back)
	for rear: String in ["back_l", "back_r"]:
		_turn(rear + "_upper", -0.30 * back)
	jaw = 0.40 * back + 0.30 * out


func _ram(back: float, out: float) -> void:
	shift = Vector3(0.0, -0.08 * back, 0.24 * back - 0.62 * out)
	_turn("root", -0.14 * back + 0.05 * out)
	# Head down behind the horns, then up through the target.
	_turn("neck", -0.70 * back + 0.10 * out)
	_turn("head", -0.35 * back + 0.35 * out)
	_brace(back, out)
	_paw(back)


func _pounce(back: float, out: float) -> void:
	shift = Vector3(0.0, -0.36 * back, 0.24 * back - 0.10 * out)
	_turn("root", -0.12 * back + 0.16 * out, _tremble() * 3.0)
	_turn("spine", 0.16 * back - 0.12 * out)
	_turn("neck", 0.10 * back - 0.10 * out)
	for side: String in ["l", "r"]:
		_turn("front_%s_upper" % side, 0.62 * back + 1.05 * out)
		_turn("front_%s_lower" % side, -1.10 * back - 0.20 * out)
		_turn("front_%s_foot" % side, 0.45 * back - 0.30 * out)
		_turn("back_%s_upper" % side, 0.60 * back - 0.95 * out)
		_turn("back_%s_lower" % side, -1.05 * back + 0.35 * out)
		_turn("back_%s_foot" % side, 0.45 * back - 0.45 * out)
	for i in range(1, 5):
		_turn("tail_%d" % i, 0.10 * back, 0.16 * sin(_time * 17.0 - i) * back)
	wings = out
	jaw = 0.30 * back + 0.62 * out


func _charge(back: float, out: float) -> void:
	shift = Vector3(0.0, -0.10 * back, 0.20 * back)
	_turn("root", -0.16 * back - 0.10 * out, _tremble())
	_turn("neck", -0.66 * back - 0.55 * out)
	_turn("head", -0.30 * back + 0.05 * out)
	_brace(back, 0.0)
	_paw(back)
	if _is_biped:
		wings = maxf(back, out)
		for side: String in ["l", "r"]:
			_turn("arm_%s_upper" % side, -0.9 * out)


func _stamp(back: float, out: float) -> void:
	if _is_biped:
		_smash(back, out)
		return
	shift = Vector3(0.0, 0.42 * back - 0.14 * out, 0.10 * back - 0.10 * out)
	_turn("root", 0.68 * back - 0.10 * out, _tremble())
	_turn("neck", -0.22 * back - 0.32 * out)
	for side: String in ["l", "r"]:
		var early := 1.0 if side == "l" else 0.82
		_turn("front_%s_upper" % side, 0.55 * back * early + 0.10 * out)
		_turn("front_%s_lower" % side, -1.35 * back * early)
		_turn("back_%s_upper" % side, -0.62 * back)
		_turn("back_%s_lower" % side, -0.10 * back)
	jaw = 0.35 * back + 0.25 * out
	wings = back


## Both fists, or both feet, straight down.
func _smash(back: float, out: float) -> void:
	shift = Vector3(0.0, 0.05 * back - 0.16 * out, 0.06 * back - 0.12 * out)
	_turn("root", 0.08 * back - 0.14 * out)
	_turn("spine", 0.24 * back - 0.42 * out)
	for side: String in ["l", "r"]:
		var outward := 1.0 if side == "l" else -1.0
		_turn("arm_%s_upper" % side, 2.75 * back + 0.75 * out, 0.0, outward * (0.10 * back + 0.05 * out))
		_turn("arm_%s_lower" % side, 0.60 * back + 0.10 * out)
		_turn("back_%s_upper" % side, 0.30 * out)
		_turn("back_%s_lower" % side, -0.45 * out)
	wings = maxf(back, out)
	jaw = 0.40 * maxf(back, out)


func _punch(back: float, out: float) -> void:
	var arm := "arm_l" if _side > 0.0 else "arm_r"
	var other := "arm_r" if _side > 0.0 else "arm_l"
	shift = Vector3(0.0, -0.05 * out, 0.08 * back - 0.30 * out)
	_turn("root", 0.05 * back - 0.10 * out)
	_turn("spine", 0.10 * back - 0.22 * out, _side * (-0.40 * back + 0.50 * out))
	_turn(arm + "_upper", 1.75 * back + 1.10 * out, 0.0, _side * (0.45 * back - 0.25 * out))
	_turn(arm + "_lower", 1.15 * back + 0.15 * out)
	_turn(other + "_upper", 0.45 * back - 0.40 * out)
	jaw = 0.25 * maxf(back, out)


## A whip of the tail, or of whatever else is long.
func _lash(back: float, out: float) -> void:
	shift = Vector3(0.0, 0.05 * back, 0.18 * back - 0.30 * out)
	_turn("root", 0.12 * back - 0.06 * out, _side * (-0.55 * back + 0.70 * out))
	_turn("neck", 0.10 * back - 0.20 * out, _side * (0.40 * back - 0.35 * out))
	for i in range(1, 5):
		_turn("tail_%d" % i, 0.10 * back, _side * (-0.30 * back + 0.42 * out))
	if _has_arms:
		_punch(back, out)
	jaw = 0.2 * out


func _spit(back: float, out: float) -> void:
	shift = Vector3(0.0, 0.0, 0.16 * back - 0.16 * out)
	_turn("root", 0.10 * back - 0.05 * out)
	_turn("neck", 0.40 * back - 0.24 * out)
	_turn("head", 0.12 * back - 0.05 * out)
	_brace(back * 0.6, out * 0.6)
	if _has_arms:
		for side: String in ["l", "r"]:
			_turn("arm_%s_upper" % side, 0.90 * back + 1.45 * out, 0.0, (0.35 if side == "l" else -0.35) * back)
			_turn("arm_%s_lower" % side, 1.20 * back)
	wings = maxf(back, out) if _is_biped else 0.0
	jaw = 0.12 * back + 0.70 * out


func _breathe(back: float, out: float) -> void:
	shift = Vector3(0.0, 0.02 * back, 0.20 * back - 0.14 * out)
	_turn("root", 0.14 * back - 0.05 * out)
	_turn("spine", 0.16 * back - 0.08 * out)
	# The breath sweeps a little from side to side.
	_turn("neck", 0.55 * back - 0.16 * out, sin((_time - _wind_up) * 9.0) * 0.16 * out)
	_turn("head", 0.18 * back + sin(_time * 40.0) * 0.012 * out)
	_brace(back, out * 0.4)
	wings = maxf(back, out)
	jaw = 0.10 * back + 0.60 * out


func _call(back: float, out: float) -> void:
	var held := maxf(back, out)
	shift = Vector3(0.0, 0.05 * out, 0.06 * held)
	_turn("root", 0.10 * held)
	_turn("neck", 0.30 * back + 0.62 * out)
	_turn("head", 0.10 * back + 0.36 * out)
	if _has_arms:
		for side: String in ["l", "r"]:
			_turn("arm_%s_upper" % side, 0.6 * back + 1.3 * out, 0.0, (0.5 if side == "l" else -0.5) * out)
	wings = held
	jaw = 0.10 * back + 0.50 * out


# --- Shared ---

## Legs fold as the weight goes back, and push as it comes forward.
func _brace(back: float, out: float) -> void:
	for side: String in ["l", "r"]:
		_turn("front_%s_upper" % side, 0.42 * back + 0.28 * out)
		_turn("front_%s_lower" % side, -0.30 * back)
		_turn("back_%s_upper" % side, 0.24 * back - 0.55 * out)
		_turn("back_%s_lower" % side, -0.40 * back + 0.20 * out)
		_turn("back_%s_foot" % side, 0.20 * back - 0.25 * out)


## Scrapes the ground with one foot.
func _paw(back: float) -> void:
	var scrape := sin(_time * 15.0)
	_turn("front_l_upper", (0.25 + 0.42 * scrape) * back)
	_turn("front_l_lower", -0.45 * maxf(cos(_time * 15.0), 0.0) * back)


func _turn(bone: String, x: float, y: float = 0.0, z: float = 0.0) -> void:
	turns[bone] = turns.get(bone, Vector3.ZERO) + Vector3(x, y, z)
