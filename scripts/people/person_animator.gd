class_name PersonAnimator
extends RefCounted
## Blends a person's movement: standing, walking, running, crouching, falling and
## swimming, with actions laid on top. PersonPose adds what depends on the moment, such
## as where the feet meet the ground.
##
## The tree never runs by itself. update() moves every clip to an exact time, so steps
## match the ground covered, distant people can be updated less often, and a blow lands
## when the weapon does.

## A foot comes down. `is_left` tells which.
signal stepped(is_left: bool)
## An arm pulls through the water.
signal stroked
signal action_finished

## Metres covered by one full stride of each gait, and the speed it suits. The strides are
## what tools/build_gaits.py measures, so that a standing foot stays where it stands.
const GAITS: Array[Dictionary] = [
	{"clip": &"Stride_Walk", "speed": 1.3, "stride": 1.35}, {"clip": &"Stride_Brisk", "speed": 2.0, "stride": 1.71},
	{"clip": &"Stride_Jog", "speed": 3.1, "stride": 2.21}, {"clip": &"Stride_Run", "speed": 4.5, "stride": 2.68},
	{"clip": &"Stride_Sprint", "speed": 7.4, "stride": 3.89}]
const CROUCH_STRIDE: float = 1.55
const SWIM_STRIDE: float = 2.6
## When in its clip the raised weapon is up.
const GUARD_MOMENT: float = 0.3
## Where in the stride each foot lands.
const LEFT_STEP: float = 0.10
const RIGHT_STEP: float = 0.60
## Past the first angle the legs walk backwards, rather than twist further, until the second.
const BACK_ANGLES := Vector2(1.95, 1.30)
const HIPS_LIMIT: float = 1.15
## Where the feet leave the ground in the clip of a jump, and how fast it plays.
const JUMP_FROM: float = 0.06
const JUMP_PACE: float = 1.5
const LEG_BONES: Array[String] = ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]
const SLOTS: Array[String] = ["a", "b"]

var body: PersonBody
var pose: PersonPose

## Metres per second over the ground, and what the person is doing.
var speed: float = 0.0
var is_airborne: bool = false
var is_swimming: bool = false
var is_crouching: bool = false
## The way of travel against the way the body faces, in radians. Left is positive.
var heading: float = 0.0
## From 0 to 1: ready for a fight, and behind a raised weapon.
var stance_goal: float = 0.0
var guard_goal: float = 0.0
## Slows everything for a moment when a blow connects.
var hit_stop: float = 0.0
## The clip a guard is held in.
var guard_clip: StringName = &"Sword_Block"

var action: PersonAction
var action_time: float = 0.0

var _tree := AnimationTree.new()
var _nodes := AnimationNodeBlendTree.new()
var _slot: int = 0
var _slot_actions: Array[PersonAction] = [null, null]
var _slot_times: PackedFloat32Array = [0.0, 0.0]
var _slot_weights: PackedFloat32Array = [0.0, 0.0]
var _is_action_over: bool = true
var _legs: float = 1.0
var _phase: float = 0.0
var _smooth_speed: float = 0.0
var _move: float = 0.0
var _crouch: float = 0.0
var _air: float = 0.0
var _air_time: float = 0.0
var _is_backing: bool = false
var _swim: float = 0.0
var _swim_phase: float = 0.0
var _stance: float = 0.0
var _guard: float = 0.0


func _init(for_body: PersonBody) -> void:
	body = for_body
	_build()
	pose = PersonPose.new()
	body.attach_animator(_tree, pose)


## Starts an action. The one before it fades beneath.
func play(new_action: PersonAction) -> void:
	action = new_action
	action_time = 0.0
	_is_action_over = false
	_slot = 1 - _slot
	_slot_actions[_slot] = new_action
	_slot_times[_slot] = 0.0
	# Whichever slot is on top does the fading, so a clip never fades through standing.
	_slot_weights[_slot] = 1.0 if _slot == 0 and _slot_weights[1] > 0.9 else 0.0
	(_nodes.get_node("clip_" + SLOTS[_slot]) as AnimationNodeAnimation).animation = new_action.clip
	(_nodes.get_node("leg_clip_" + SLOTS[_slot]) as AnimationNodeAnimation).animation = new_action.clip


func stop() -> void:
	if action:
		action = null
		_is_action_over = true


func is_acting() -> bool:
	return action != null and not _is_action_over


func update(delta: float) -> void:
	if hit_stop > 0.0:
		hit_stop -= delta
		delta *= 0.06
	_update_ground(delta)
	_update_states(delta)
	_update_actions(delta)
	_tree.advance(delta)


func _update_ground(delta: float) -> void:
	_smooth_speed = lerpf(_smooth_speed, speed, 1.0 - exp(-14.0 * delta))
	_move = move_toward(_move, clampf(speed / 0.9, 0.0, 1.0), delta * 7.0)
	_turn_hips()
	var stride := CROUCH_STRIDE if is_crouching else _get_stride(_smooth_speed)
	if _move <= 0.0:
		_phase = 0.0
		return
	var before := _phase
	_phase = fposmod(_phase + _smooth_speed / stride * delta * (-1.0 if _is_backing else 1.0), 1.0)
	if not is_airborne and not is_swimming and speed > 0.4:
		for step: Array in [[LEFT_STEP, true], [RIGHT_STEP, false]]:
			if _passed(before, _phase, step[0]):
				stepped.emit(step[1])


## Legs walk the way they go, whichever way the chest looks.
func _turn_hips() -> void:
	if speed < 0.5 or is_airborne or is_swimming:
		pose.hips_goal = 0.0
		_is_backing = false
		return
	_is_backing = absf(heading) > (BACK_ANGLES.y if _is_backing else BACK_ANGLES.x)
	var turn := heading - signf(heading) * PI if _is_backing else heading
	pose.hips_goal = clampf(turn, -HIPS_LIMIT, HIPS_LIMIT)


func _get_stride(at_speed: float) -> float:
	for i in range(1, GAITS.size()):
		if at_speed <= GAITS[i]["speed"]:
			return lerpf(GAITS[i - 1]["stride"], GAITS[i]["stride"],
					clampf(inverse_lerp(GAITS[i - 1]["speed"], GAITS[i]["speed"], at_speed), 0.0, 1.0))
	return GAITS[GAITS.size() - 1]["stride"]


static func _passed(from: float, to: float, mark: float) -> bool:
	if absf(to - from) > 0.5:
		return mark >= maxf(from, to) or mark <= minf(from, to)
	return (mark > from and mark <= to) or (mark > to and mark <= from)


func _update_states(delta: float) -> void:
	_air_time = _air_time + delta if is_airborne else 0.0
	_air = move_toward(_air, 1.0 if is_airborne and _air_time > 0.06 else 0.0, delta * (6.0 if is_airborne else 9.0))
	_swim = move_toward(_swim, 1.0 if is_swimming else 0.0, delta * 4.0)
	_crouch = move_toward(_crouch, 1.0 if is_crouching else 0.0, delta * 5.0)
	_stance = move_toward(_stance, stance_goal, delta * 4.0)
	_guard = move_toward(_guard, guard_goal, delta * 9.0)
	var swum := _swim_phase
	_swim_phase = fposmod(_swim_phase + maxf(_smooth_speed, 0.9) / SWIM_STRIDE * delta, 1.0)
	if is_swimming and _smooth_speed > 0.8 and (_passed(swum, _swim_phase, 0.1) or _passed(swum, _swim_phase, 0.6)):
		stroked.emit()
	_put("gait/blend_position", _smooth_speed)
	_put("gait_time/seek_request", _phase)
	_put("move/blend_amount", smoothstep(0.0, 1.0, _move))
	_put("crouch_time/seek_request", _phase)
	_put("crouch_move/blend_amount", _move)
	_put("crouch/blend_amount", smoothstep(0.0, 1.0, _crouch))
	_put("stance/blend_amount", smoothstep(0.0, 1.0, _stance) * (1.0 - _move) * (1.0 - _crouch))
	pose.ease_stance = (1.0 - _move) * (1.0 - _stance) * (1.0 - _crouch) * (1.0 - _air) * (1.0 - _swim) * (0.0 if is_acting() else 1.0)
	pose.carry_goal = _move * (1.0 - _guard) if not is_acting() and not is_airborne and not is_swimming else 0.0
	_put("air/blend_amount", smoothstep(0.0, 1.0, _air))
	_put("rise_time/seek_request", JUMP_FROM + _air_time * JUMP_PACE)
	_put("fall/blend_amount", smoothstep(0.55, 0.85, _air_time))
	_put("swim_time/seek_request", _swim_phase)
	_put("swim_move/blend_amount", clampf(_smooth_speed / 1.4, 0.0, 1.0))
	_put("swim/blend_amount", smoothstep(0.0, 1.0, _swim))
	_put("guard/blend_amount", smoothstep(0.0, 1.0, _guard))
	_put("guard_time/seek_request", GUARD_MOMENT)
	(_nodes.get_node("guard_clip") as AnimationNodeAnimation).animation = guard_clip


func _update_actions(delta: float) -> void:
	action_time += delta
	if action and not action.is_held and not _is_action_over and action_time >= action.get_length() - action.fade_out:
		_is_action_over = true
		action_finished.emit()
	# Walking takes the legs back, unless the whole body is busy.
	var wants_legs := 0.0 if speed > 1.8 or is_airborne or is_swimming else 1.0
	_legs = move_toward(_legs, wants_legs, delta * 7.0)
	var is_working := is_acting() and action.stroke != null
	pose.work_goal = 1.0 if is_working else 0.0
	if is_working:
		pose.work = action.stroke
		pose.work_time = fposmod(action_time, action.stroke.length) if action.is_looped else action_time
	# Empty once an action has ended and faded away.
	var top := _slot_actions[_slot]
	for i in SLOTS.size():
		var layer := _slot_actions[i]
		if not layer:
			continue
		_slot_times[i] += delta
		var is_current := i == _slot and not _is_action_over and layer == action
		# The slot beneath keeps its pose until the one above covers it.
		if i == _slot:
			_slot_weights[i] = move_toward(_slot_weights[i], 1.0 if is_current else 0.0,
					delta / maxf(layer.fade_in if is_current else layer.fade_out, 0.01))
		elif i == 1 or _slot_weights[1] >= 1.0:
			_slot_weights[i] = move_toward(_slot_weights[i], 0.0, delta / maxf(top.fade_in if top else layer.fade_out, 0.01))
		var weight := smoothstep(0.0, 1.0, _slot_weights[i])
		var time := layer.get_clip_time(_slot_times[i])
		var legs := weight * (1.0 if layer.is_whole else (_legs if layer.uses_legs else 0.0))
		_put("time_%s/seek_request" % SLOTS[i], time)
		_put("leg_time_%s/seek_request" % SLOTS[i], time)
		_put("upper_%s/blend_amount" % SLOTS[i], weight)
		_put("lower_%s/blend_amount" % SLOTS[i], legs)
		if weight <= 0.0 and not is_current:
			_slot_actions[i] = null


func _put(parameter: String, value: float) -> void:
	_tree.set("parameters/" + parameter, value)


func _build() -> void:
	var gait := AnimationNodeBlendSpace1D.new()
	gait.min_space = 0.0
	gait.max_space = 10.0
	for entry: Dictionary in GAITS:
		gait.add_blend_point(_make_cycle(entry["clip"]), entry["speed"], -1, entry["clip"])
	_add("idle", _make_clip(&"Idle"))
	_add("gait", gait)
	_add("gait_time", AnimationNodeTimeSeek.new(), ["gait"])
	_add("move", AnimationNodeBlend2.new(), ["idle", "gait_time"])
	_add("stance_clip", _make_clip(&"Sword_Idle"))
	_add("stance", AnimationNodeBlend2.new(), ["move", "stance_clip"])
	_add("crouch_idle", _make_clip(&"Crouch_Idle"))
	_add("crouch_walk", _make_cycle(&"Crouch_Fwd"))
	_add("crouch_time", AnimationNodeTimeSeek.new(), ["crouch_walk"])
	_add("crouch_move", AnimationNodeBlend2.new(), ["crouch_idle", "crouch_time"])
	_add("crouch", AnimationNodeBlend2.new(), ["stance", "crouch_move"])
	_add("air_clip", _make_clip(&"Jump"))
	_add("rise_clip", _make_clip(&"Jump_Start"))
	_add("rise_time", AnimationNodeTimeSeek.new(), ["rise_clip"])
	_add("fall", AnimationNodeBlend2.new(), ["rise_time", "air_clip"])
	_add("air", AnimationNodeBlend2.new(), ["crouch", "fall"])
	_add("swim_idle", _make_clip(&"Swim_Idle"))
	_add("swim_clip", _make_cycle(&"Swim_Fwd"))
	_add("swim_time", AnimationNodeTimeSeek.new(), ["swim_clip"])
	_add("swim_move", AnimationNodeBlend2.new(), ["swim_idle", "swim_time"])
	_add("swim", AnimationNodeBlend2.new(), ["air", "swim_move"])
	_add("guard_clip", _make_clip(guard_clip))
	_add("guard_time", AnimationNodeTimeSeek.new(), ["guard_clip"])
	_add("guard", _make_part(false), ["swim", "guard_time"])
	var last := "guard"
	for part: String in ["lower", "upper"]:
		for slot: String in SLOTS:
			var prefix := "leg_" if part == "lower" else ""
			_add(prefix + "clip_" + slot, _make_clip(&"Idle"))
			_add(prefix + "time_" + slot, AnimationNodeTimeSeek.new(), [prefix + "clip_" + slot])
			_add(part + "_" + slot, _make_part(part == "lower"), [last, prefix + "time_" + slot])
			last = part + "_" + slot
	_nodes.connect_node("output", 0, last)
	_tree.name = "Tree"
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_tree.tree_root = _nodes


func _add(node_name: String, node: AnimationNode, inputs: Array = []) -> void:
	_nodes.add_node(node_name, node)
	for i in inputs.size():
		_nodes.connect_node(node_name, i, inputs[i])


static func _make_clip(clip: StringName) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = clip
	return node


## A gait squeezed into one second, so that different gaits stay in step.
static func _make_cycle(clip: StringName) -> AnimationNodeAnimation:
	var node := _make_clip(clip)
	node.use_custom_timeline = true
	node.stretch_time_scale = true
	node.timeline_length = 1.0
	node.loop_mode = Animation.LOOP_LINEAR
	return node


static func _make_part(is_lower: bool) -> AnimationNodeBlend2:
	var node := AnimationNodeBlend2.new()
	node.filter_enabled = true
	for bone: String in PersonBody.get_frame(&"broad").bones:
		if (bone in LEG_BONES) == is_lower:
			node.set_filter_path(NodePath("Skeleton3D:" + bone), true)
	return node
