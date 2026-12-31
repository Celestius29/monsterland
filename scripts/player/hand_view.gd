class_name HandView
extends Node3D
## The player's hands and what they hold, as seen in first person. A child of the camera.
## Follows the same actions as the body, so what is seen is what strikes.

## Where a tool is held and how it is turned, in the camera's space, at rest.
const REST_POSITION := Vector3(0.29, -0.31, -0.52)
const REST_TURN := Vector3(0.42, 0.16, 0.0)
## Where the hand winds up and where the blow ends, by clip: place, then turn. A turn about Z
## rolls the edge: up to 1.5 for a cut to the right, down to -1.5 for one to the left.
const SWINGS: Dictionary[StringName, Array] = {
	&"Sword_Regular_A": [Vector3(0.44, -0.20, -0.46), Vector3(0.9, -0.7, -1.3), Vector3(-0.34, -0.34, -0.56), Vector3(-0.15, 1.0, -1.3)],
	&"Sword_Regular_B": [Vector3(-0.30, -0.24, -0.46), Vector3(0.7, 0.9, 1.3), Vector3(0.40, -0.34, -0.56), Vector3(-0.15, -0.8, 1.3)],
	&"Sword_Regular_C": [Vector3(0.34, -0.06, -0.42), Vector3(1.3, -0.3, -0.7), Vector3(-0.20, -0.46, -0.58), Vector3(-0.7, 0.5, -0.7)],
	&"Sword_Attack": [Vector3(0.18, 0.02, -0.40), Vector3(1.6, 0.0, -0.1), Vector3(0.06, -0.44, -0.60), Vector3(-0.8, 0.1, -0.1)],
	&"Sword_Heavy_Combo": [Vector3(0.24, -0.02, -0.40), Vector3(1.5, -0.4, -0.8), Vector3(-0.08, -0.44, -0.58), Vector3(-0.6, 0.4, -0.6)],
	&"TreeChopping": [Vector3(0.32, -0.08, -0.42), Vector3(1.2, -0.5, -0.9), Vector3(-0.14, -0.38, -0.58), Vector3(-0.3, 0.6, -0.9)],
	&"Sword_Dash": [Vector3(0.28, -0.30, -0.28), Vector3(-0.25, 0.05, -0.4), Vector3(0.10, -0.24, -0.72), Vector3(-0.30, 0.05, -0.4)],
	&"OverhandThrow": [Vector3(0.30, 0.02, -0.34), Vector3(1.4, -0.2, -0.2), Vector3(0.08, -0.32, -0.64), Vector3(-0.5, 0.2, 0.1)],
	&"Zombie_Scratch": [Vector3(0.36, -0.06, -0.40), Vector3(1.2, -0.3, -0.5), Vector3(-0.10, -0.40, -0.62), Vector3(-0.5, 0.4, -0.5)],
	&"Consume": [Vector3(0.16, -0.30, -0.42), Vector3(0.7, 0.3, 0.2), Vector3(0.05, -0.20, -0.32), Vector3(0.9, 0.4, 0.3)],
	&"Roll": [REST_POSITION + Vector3(0.0, -0.3, 0.1), REST_TURN, REST_POSITION + Vector3(0.0, -0.35, 0.1), REST_TURN],
}
const OTHER_SWING: Array = [Vector3(0.38, -0.20, -0.42), Vector3(1.1, -0.2, -0.3), Vector3(-0.04, -0.40, -0.62), Vector3(-0.5, 0.4, -0.3)]
## Bare fists, for the hand that strikes: drawn back, and out.
const PUNCH: Array = [Vector3(0.24, -0.26, -0.24), Vector3(0.03, -0.12, -0.68)]
const HOOK: Array = [Vector3(0.42, -0.20, -0.26), Vector3(-0.10, -0.10, -0.56)]
const GUARD_POSITION := Vector3(0.16, -0.24, -0.50)
const GUARD_TURN := Vector3(0.15, 0.9, 0.9)
## Bare hands stay below the view until they are needed.
const LOWERED := Vector3(0.28, -0.62, -0.30)
const READY := Vector3(0.19, -0.25, -0.44)
## The wrist against a handle or fist that is held out straight ahead.
const FIST := Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
const EYE_HEIGHT: float = 1.62
## Where the head of a tool meets the work, in radians below the middle of the view, and how
## much of the body's swing is seen. All of it would take the tool past the eye.
const WORK_PITCH: float = -0.17
const WORK_SHARE: float = 0.62
const WORK_REACH: float = 0.52
const WORK_SPREAD: float = 0.30
## Both hands on a weapon keep further from the eye.
const TWO_HANDED := Vector3(0.02, -0.13, -0.12)
const EYE_AHEAD: float = 0.08

var arms := OwnArms.new()
## What is in the hand, as the arms hold it.
var held_item: HeldItem:
	get:
		return arms.held_item
var is_guarding: bool = false
## Whether something nearby means harm, so that bare fists come up.
var is_ready: bool = false
## Metres per second over the ground, for the sway of a walk.
var speed: float = 0.0
## From 0 to 1, how far a bow is drawn. Below 0 it is held at ease.
var bow_draw: float = -1.0
## The way the body aims while it works, in radians. Upwards is positive.
var aim_pitch: float = 0.0
## What a bare hand picks, in the world, or INF.
var reach_for := Vector3.INF

var _item: ItemDefinition
var _action: PersonAction
var _action_time: float = 0.0
var _time: float = 0.0
var _place := REST_POSITION
var _turn := REST_TURN
var _fists := [LOWERED, LOWERED]
var _work: float = 0.0
var _stroke: WorkStroke
var _stroke_time: float = 0.0
var _bow: float = 0.0
var _stride: float = 0.0
var _sway: Vector2
var _last_view: Vector2


func _ready() -> void:
	add_child(arms)


func show_person(look: Appearance) -> void:
	arms.show_person(look)


func show_item(item: ItemDefinition) -> void:
	_item = item
	arms.show_item(item)
	# The new thing comes up from below.
	_place.y -= 0.22


func follow(action: PersonAction) -> void:
	_action = action
	_action_time = 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_action = null
		return
	_time += delta
	_action_time += delta
	if _action and _action_time >= _action.get_length():
		_action = null
	_follow_view(delta)
	if _item and _item.style == &"bow":
		_hold_bow(delta)
		return
	var is_working := _action != null and _action.stroke != null
	if is_working:
		_stroke = _action.stroke
		_stroke_time = _action_time
	_work = move_toward(_work, 1.0 if is_working else 0.0, delta / (0.12 if is_working else 0.24))
	var share := smoothstep(0.0, 1.0, _work)
	if _item and _item.category in [ItemDefinition.Category.TOOL, ItemDefinition.Category.WEAPON]:
		_hold_tool(delta, share)
	else:
		_hold_fists(delta, share)


## The hands lag behind a turning view, and swing with each step.
func _follow_view(delta: float) -> void:
	var view := get_parent_node_3d().global_basis.get_euler()
	var turned := Vector2(angle_difference(_last_view.x, view.y), view.x - _last_view.y) / maxf(delta, 0.001)
	_last_view = Vector2(view.y, view.x)
	_sway = _sway.lerp((turned * 0.012).clamp(Vector2(-0.05, -0.04), Vector2(0.05, 0.04)), 1.0 - exp(-10.0 * delta))
	_stride += delta * clampf(speed, 0.0, 8.0) * 1.35
	var walk := clampf(speed / 5.0, 0.0, 1.3)
	arms.position = Vector3(_sway.x + sin(_stride) * 0.010 * walk,
			-_sway.y - absf(cos(_stride)) * 0.014 * walk + sin(_time * 1.6) * 0.003, 0.0)


func _hold_tool(delta: float, share: float) -> void:
	var place := GUARD_POSITION if is_guarding else REST_POSITION
	var turn := GUARD_TURN if is_guarding else REST_TURN
	var response := 14.0
	if _action and not _action.stroke:
		var swing: Array = SWINGS.get(_action.clip, OTHER_SWING)
		var times := _get_strike(_action)
		if _action_time < times.x:
			place = swing[0]
			turn = swing[1]
			response = 3.2 / times.x
		elif _action_time < times.y + 0.07:
			place = swing[2]
			turn = swing[3]
			response = 26.0
		if PlayerFighting.get_style(_item).hands_apart > 0.0:
			place += TWO_HANDED
	_place = _place.lerp(place, 1.0 - exp(-response * delta))
	_turn = _turn.lerp(turn, 1.0 - exp(-response * delta))
	# Along the handle is Y, and the edge X looks down.
	var tool := Transform3D(Basis.from_euler(_turn) * Basis(Vector3.RIGHT, -1.25) * Basis(Vector3.UP, PI * 0.5), _place)
	var spread := PlayerFighting.get_style(_item).hands_apart if _action or is_guarding else 0.0
	if share > 0.0:
		tool = tool.interpolate_with(_get_worked_tool(), share)
		spread = minf(maxf(spread, _stroke.spread), WORK_SPREAD) if share > 0.5 else spread
	var hand := tool.basis * HeldItem.get_hold().inverse()
	var left := Transform3D(FIST, Vector3(-0.30, -0.66, -0.26))
	if spread > 0.0:
		var goal := tool.origin + tool.basis.y * spread
		var way := goal - Vector3(-0.18, -0.24, 0.05)
		var fingers := (way - tool.basis.y * way.dot(tool.basis.y)).normalized()
		var turned := Basis(fingers.cross(tool.basis.y), fingers, tool.basis.y)
		left = Transform3D(turned, goal - turned * (HeldItem.GRIP * Vector3(-1.0, 1.0, 1.0)))
	arms.place_hands(Transform3D(hand, tool.origin - hand * HeldItem.GRIP), left)


## The tool as the body holds it, seen from the body's eyes, with the head brought up to where
## the player looks when it lands.
func _get_worked_tool() -> Transform3D:
	var landed := _get_tool_at(_stroke.contact)
	var head := landed.origin + landed.basis.y * maxf(held_item.get_length(), 0.4)
	var up := clampf(WORK_PITCH - atan2(head.y, -head.z), 0.0, 0.8)
	var raised := Transform3D(Basis(Vector3.RIGHT, up), Vector3(0.0, -0.05, -0.10))
	# The body stoops and the view does not, which would leave the hands out of reach.
	var far := raised * landed.origin
	raised.origin -= far.normalized() * maxf(far.length() - WORK_REACH, 0.0)
	var tool := raised * landed.interpolate_with(_get_tool_at(_stroke_time), WORK_SHARE)
	# A tool that is swung high goes up in front of the face, not through it.
	tool.origin.y = minf(tool.origin.y, -0.22)
	tool.origin.z = minf(tool.origin.z, -0.50)
	return tool


func _get_tool_at(seconds: float) -> Transform3D:
	var moment := _stroke.aim(_stroke.get_moment(seconds), aim_pitch, _get_reach())
	var tool := Transform3D(Basis(moment.edge, moment.along, moment.edge.cross(moment.along)), moment.grip)
	return _look_from_eyes() * tool


## From the body's space, which looks along +Z, to that of the camera at its eyes.
func _look_from_eyes() -> Transform3D:
	var pitch := get_parent_node_3d().global_basis.get_euler().x
	return Transform3D(Basis(Vector3.RIGHT, -pitch), Vector3.ZERO) * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, -EYE_HEIGHT, EYE_AHEAD))


func _get_reach() -> Vector3:
	if not reach_for.is_finite():
		return Vector3.INF
	return _look_from_eyes().affine_inverse() * (get_parent_node_3d().global_transform.affine_inverse() * reach_for)


## Bare hands, or one that carries something small.
func _hold_fists(delta: float, share: float) -> void:
	var is_carrying := _item != null
	for side in 2:
		var goal := READY if (is_ready or is_guarding) and not is_carrying else LOWERED
		if is_carrying and side == 0:
			goal = Vector3(0.24, -0.30, -0.46)
		var response := 12.0
		if _action and not _action.stroke:
			var is_left := _action.clip == &"Punch_Jab"
			var blow: Array = HOOK if _action.clip == &"Melee_Hook" else PUNCH
			var times := _get_strike(_action)
			if _action.clip == &"Consume":
				goal = Vector3(0.06, -0.16, -0.30) if side == 0 else goal
			elif is_left == (side == 1):
				goal = blow[0] if _action_time < times.x else (blow[1] if _action_time < times.y + 0.08 else READY)
				response = 30.0 if _action_time >= times.x else 16.0
			else:
				goal = READY
		_fists[side] = (_fists[side] as Vector3).lerp(goal, 1.0 - exp(-response * delta))
	var right := Transform3D(FIST, _fists[0])
	if is_carrying:
		# Palm up, to look at what is in it.
		right.basis = _palm_up()
	if share > 0.0 and _stroke.is_bare:
		var moment := _stroke.aim(_stroke.get_moment(_stroke_time), aim_pitch, _get_reach())
		var seen := _look_from_eyes()
		var picking := Basis(moment.along.cross(moment.edge), moment.along, moment.edge)
		var hand := seen * Transform3D(picking, moment.grip - picking * Vector3(0.0, 0.14, 0.0))
		hand.origin = hand.origin.limit_length(WORK_REACH + 0.08)
		right = right.interpolate_with(hand, share)
	var left_place: Vector3 = _fists[1]
	left_place.x = -left_place.x
	arms.place_hands(right, Transform3D(FIST, left_place))


static func _palm_up() -> Basis:
	var fingers := Vector3(-0.35, 0.25, -0.90).normalized()
	var palm := (Vector3(-0.35, 0.9, 0.2) - fingers * Vector3(-0.35, 0.9, 0.2).dot(fingers)).normalized()
	return Basis(-palm, fingers, (-palm).cross(fingers))


## The left hand holds the bow out, and the right draws the string to the cheek.
func _hold_bow(delta: float) -> void:
	_bow = move_toward(_bow, 1.0 if bow_draw >= 0.0 else 0.0, delta * 6.0)
	var up := smoothstep(0.0, 1.0, _bow)
	# At ease it lies across the view, low and tilted.
	var eased := Basis(Vector3.BACK, lerpf(1.0, 0.16, up)) * Basis(Vector3.RIGHT, lerpf(-0.25, 0.0, up)) * FIST
	var held := Vector3(-0.26, -0.42, -0.46).lerp(Vector3(-0.07, -0.13, -0.62), up)
	var cheek := Vector3(0.12, -0.13, -0.12)
	var string := held + Vector3(0.09, 0.0, 0.14)
	var pull := string.lerp(cheek, clampf(bow_draw, 0.0, 1.0) * 0.9)
	var right := Transform3D(Basis(Vector3.BACK, 0.7) * FIST, Vector3(0.30, -0.62, -0.28).lerp(pull, up))
	arms.place_hands(right, Transform3D(eased, held))


## When the blow lands and when it is over, in seconds.
static func _get_strike(action: PersonAction) -> Vector2:
	var beats := action.beats
	if beats.size() > 3:
		return Vector2(beats[1].x, beats[2].x)
	return Vector2(action.get_length() * 0.40, action.get_length() * 0.62)
