class_name PersonAction
extends RefCounted
## One movement laid over walking and standing: a blow, a roll, a bite to eat.
##
## The clip does not simply play. `beats` pairs seconds with places in the clip, so a
## wind-up can be slow and the blow after it fast, and code knows exactly when the
## weapon passes.

var clip: StringName
## x is seconds since the start, y is the time in the clip. In order.
var beats: PackedVector2Array
## Whether the legs join in. They only do while the person stands or commits.
var uses_legs: bool = true
## Keeps the legs in the clip even while moving, as a roll does.
var is_whole: bool = false
var fade_in: float = 0.08
var fade_out: float = 0.22
## Stays in its last beat until something else starts, or stop() is called.
var is_held: bool = false
## Work done with both hands on a tool, which then leads instead of the clip.
var stroke: WorkStroke
## Repeats the stretch between the first and last beat.
var is_looped: bool = false


static func create(from_clip: StringName, from: float, to: float, seconds: float) -> PersonAction:
	var action := PersonAction.new()
	action.clip = from_clip
	action.beats = [Vector2(0.0, from), Vector2(maxf(seconds, 0.05), to)]
	return action


## A pose or repeating movement that lasts until it is stopped.
static func hold(from_clip: StringName, from: float, to: float = -1.0) -> PersonAction:
	var action := create(from_clip, from, maxf(to, from), maxf(to - from, 0.05))
	action.is_held = true
	action.is_looped = to > from
	action.fade_in = 0.2
	return action


func get_length() -> float:
	return beats[beats.size() - 1].x


func get_clip_time(seconds: float) -> float:
	if is_looped:
		seconds = fposmod(seconds, get_length())
	for i in range(1, beats.size()):
		if seconds <= beats[i].x:
			return lerpf(beats[i - 1].y, beats[i].y, inverse_lerp(beats[i - 1].x, beats[i].x, seconds))
	return beats[beats.size() - 1].y
