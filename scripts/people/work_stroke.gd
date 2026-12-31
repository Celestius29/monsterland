class_name WorkStroke
extends RefCounted
## One stroke of work done with both hands: digging, mining, chopping, picking.
##
## No recorded clip knows how long the tool is or where the ground lies, so a stroke says
## where the tool goes, and PersonPose lets the arms, back and knees follow it. Places are
## in metres from the point between the feet, with +X to the left and +Z ahead.

## Where the tool is at one moment, and how the body stands.
class Moment:
	## Seconds into the stroke.
	var time: float
	## Where the right hand holds it.
	var grip: Vector3
	## From the right hand towards the head of the tool.
	var along: Vector3
	## Where its edge points.
	var edge: Vector3
	## The back bends forward and turns to the left, in radians, and the hips drop, in metres.
	var bend: float
	var twist: float
	var dip: float


static var _strokes: Dictionary[StringName, WorkStroke] = {}

var length: float
## When the tool bites.
var contact: float
## How far up the handle the left hand holds. Zero leaves it alone.
var spread: float
## The pitch of the aim this stroke was drawn for. Other aims turn the whole stroke.
var pitch: float
## Whether the bare right hand does the work, reaching for a point.
var is_bare: bool = false

var _moments: Array[Moment] = []


static func get_stroke(kind: StringName) -> WorkStroke:
	if _strokes.is_empty():
		_draw_all()
	return _strokes[kind]


func get_moment(seconds: float) -> Moment:
	var last := _moments.size() - 1
	seconds = clampf(seconds, 0.0, _moments[last].time)
	var i := 0
	while i < last - 1 and seconds > _moments[i + 1].time:
		i += 1
	var from := _moments[i]
	var to := _moments[i + 1]
	var before := _moments[maxi(i - 1, 0)]
	var after := _moments[mini(i + 2, last)]
	var share := inverse_lerp(from.time, to.time, seconds)
	var found := Moment.new()
	found.time = seconds
	for property: String in ["grip", "along", "edge"]:
		var place: Vector3 = (from.get(property) as Vector3).cubic_interpolate_in_time(to.get(property), before.get(property), after.get(property),
				share, to.time - from.time, before.time - from.time, after.time - from.time)
		found.set(property, place)
	found.along = found.along.normalized()
	found.edge = (found.edge - found.along * found.edge.dot(found.along)).normalized()
	for property: String in ["bend", "twist", "dip"]:
		found.set(property, cubic_interpolate_in_time(from.get(property), to.get(property), before.get(property), after.get(property),
				share, to.time - from.time, before.time - from.time, after.time - from.time))
	return found


## A moment turned towards what is aimed at, which lies at `aim_pitch` radians above level.
## A bare hand goes to `reach_for`, unless that is INF.
func aim(moment: Moment, aim_pitch: float, reach_for: Vector3) -> Moment:
	if is_bare and reach_for.is_finite():
		# Low things take bent knees, high ones a stretched arm.
		var goal := reach_for.clamp(Vector3(-0.45, 0.12, 0.30), Vector3(0.40, 1.95, 0.85))
		var lowest := get_moment(contact)
		var share := clampf(inverse_lerp(_moments[0].grip.y, lowest.grip.y, moment.grip.y), 0.0, 1.0)
		var low := clampf(inverse_lerp(1.15, 0.2, goal.y), 0.0, 1.0)
		moment.grip = moment.grip.lerp(goal, share)
		moment.along = moment.along.lerp(Vector3(0.05, lerpf(0.5, -0.9, low), 0.6), share).normalized()
		moment.edge = (moment.edge - moment.along * moment.edge.dot(moment.along)).normalized()
		moment.dip = lerpf(moment.dip, low * 0.40, share)
		moment.bend = lerpf(moment.bend, low * 0.62, share)
		return moment
	var turn := Basis(Vector3.RIGHT, (pitch - aim_pitch) * 0.8)
	var pivot := Vector3(0.0, 1.20, 0.05)
	moment.grip = pivot + turn * (moment.grip - pivot)
	moment.along = turn * moment.along
	moment.edge = turn * moment.edge
	return moment


## The stroke as an action, on the legs of someone who stands ready.
func make_action() -> PersonAction:
	var action := PersonAction.hold(&"Sword_Idle", 0.4)
	action.beats = [Vector2(0.0, 0.4), Vector2(length, 0.4)]
	action.is_held = false
	action.fade_in = 0.14
	action.fade_out = 0.26
	action.stroke = self
	return action


static func _draw_all() -> void:
	const LEFT := Vector3.RIGHT
	const DOWN := Vector3.DOWN
	# The blade goes in ahead of the feet, the handle is pushed down, and the earth thrown aside.
	_add(&"dig", 0.42, 0.40, -0.55, [
		[0.00, Vector3(-0.20, 0.98, 0.20), Vector3(0.30, -0.50, 0.80), LEFT, -0.20, 0.10, 0.04],
		[0.24, Vector3(-0.20, 1.16, 0.20), Vector3(0.18, -0.84, 0.50), LEFT, -0.28, 0.05, 0.02],
		[0.42, Vector3(-0.10, 0.80, 0.46), Vector3(0.06, -0.88, 0.46), LEFT, 0.02, 0.05, 0.20],
		[0.56, Vector3(-0.10, 0.62, 0.40), Vector3(0.08, -0.50, 0.86), LEFT, 0.05, 0.05, 0.25],
		[0.76, Vector3(-0.24, 0.84, 0.24), Vector3(0.40, -0.14, 0.88), LEFT, -0.14, 0.15, 0.10],
		[0.90, Vector3(-0.06, 0.96, 0.26), Vector3(0.88, 0.02, 0.42), Vector3(0.3, 0.9, 0.0), -0.22, 0.60, 0.04],
		[1.06, Vector3(-0.20, 0.98, 0.20), Vector3(0.30, -0.50, 0.80), LEFT, -0.20, 0.10, 0.04]])
	# Straight up over the right shoulder, and down with the whole back behind it.
	_add(&"mine", 0.44, 0.30, 0.0, [
		[0.00, Vector3(-0.16, 0.92, 0.26), Vector3(0.12, 0.55, 0.82), DOWN, 0.06, -0.05, 0.05],
		[0.20, Vector3(-0.20, 1.30, 0.20), Vector3(0.04, 0.95, 0.20), Vector3(0, 0.2, 1), -0.08, -0.15, 0.02],
		[0.32, Vector3(-0.18, 1.52, 0.04), Vector3(0.10, 0.62, -0.76), Vector3(0, 0.8, 0.6), -0.20, -0.18, 0.0],
		[0.44, Vector3(-0.08, 0.86, 0.40), Vector3(0.04, 0.16, 0.98), DOWN, 0.26, 0.08, 0.14],
		[0.52, Vector3(-0.08, 0.88, 0.38), Vector3(0.04, 0.24, 0.97), DOWN, 0.24, 0.08, 0.14],
		[0.88, Vector3(-0.16, 0.92, 0.26), Vector3(0.12, 0.55, 0.82), DOWN, 0.06, -0.05, 0.05]])
	# From behind the right shoulder round into the trunk. The hips turn first.
	_add(&"chop", 0.42, 0.26, 0.0, [
		[0.00, Vector3(-0.18, 0.94, 0.28), Vector3(-0.06, 0.45, 0.89), LEFT, 0.04, -0.10, 0.05],
		[0.18, Vector3(-0.36, 1.12, 0.10), Vector3(-0.72, 0.66, 0.18), Vector3(0.3, 0.2, 1), -0.02, -0.55, 0.04],
		[0.29, Vector3(-0.40, 1.22, -0.02), Vector3(-0.62, 0.52, -0.58), Vector3(-0.6, 0.0, 0.8), -0.04, -0.80, 0.03],
		[0.42, Vector3(0.00, 0.90, 0.44), Vector3(0.05, 0.10, 1.0), LEFT, 0.16, 0.28, 0.12],
		[0.50, Vector3(0.00, 0.90, 0.43), Vector3(0.05, 0.11, 1.0), LEFT, 0.16, 0.26, 0.12],
		[0.84, Vector3(-0.18, 0.94, 0.28), Vector3(-0.06, 0.45, 0.89), LEFT, 0.04, -0.10, 0.05]])
	# A smith's hammer, down on what lies on the anvil and up again by its own bounce.
	_add(&"forge", 0.30, 0.0, 0.0, [
		[0.00, Vector3(-0.24, 1.22, 0.18), Vector3(-0.02, 0.92, 0.38), Vector3(0, -0.4, 1), 0.10, -0.12, 0.04],
		[0.14, Vector3(-0.26, 1.34, 0.12), Vector3(-0.02, 0.98, -0.10), Vector3(0, 0.1, 1), 0.06, -0.18, 0.03],
		[0.30, Vector3(-0.14, 0.98, 0.34), Vector3(0.10, -0.05, 0.99), DOWN, 0.22, 0.06, 0.07],
		[0.38, Vector3(-0.15, 1.04, 0.32), Vector3(0.08, 0.20, 0.97), DOWN, 0.20, 0.03, 0.06],
		[0.67, Vector3(-0.24, 1.22, 0.18), Vector3(-0.02, 0.92, 0.38), Vector3(0, -0.4, 1), 0.10, -0.12, 0.04]])
	# The bare hand goes down to the plant, closes, and comes back with what it found.
	_add(&"pick", 0.36, 0.0, -0.4, [
		[0.00, Vector3(-0.20, 0.95, 0.26), Vector3(0.05, -0.50, 0.86), LEFT, 0.10, 0.0, 0.05],
		[0.36, Vector3(-0.06, 0.45, 0.62), Vector3(0.05, -0.62, 0.78), LEFT, 0.34, 0.10, 0.20],
		[0.46, Vector3(-0.06, 0.45, 0.60), Vector3(0.05, -0.62, 0.78), LEFT, 0.34, 0.10, 0.20],
		[0.78, Vector3(-0.18, 0.98, 0.24), Vector3(0.15, -0.30, 0.90), LEFT, 0.10, 0.0, 0.05]], true)


static func _add(kind: StringName, bites_at: float, hands_apart: float, drawn_for: float, moments: Array, bare: bool = false) -> void:
	var stroke := WorkStroke.new()
	stroke.contact = bites_at
	stroke.spread = hands_apart
	stroke.pitch = drawn_for
	stroke.is_bare = bare
	for entry: Array in moments:
		var moment := Moment.new()
		moment.time = entry[0]
		moment.grip = entry[1]
		moment.along = (entry[2] as Vector3).normalized()
		moment.edge = entry[3]
		moment.bend = entry[4]
		moment.twist = entry[5]
		moment.dip = entry[6]
		stroke._moments.append(moment)
	stroke.length = stroke._moments[-1].time
	_strokes[kind] = stroke
