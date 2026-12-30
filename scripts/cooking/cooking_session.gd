class_name CookingSession
extends RefCounted
## One pan over one fire. Heat builds up by itself. The cook stirs when it threatens to
## catch, and takes it off when it is done.

signal stirred(is_in_time: bool)

enum Result { UNDERDONE, FINE, PERFECT, BURNT }

## Before this much heat, pressing only stirs.
const EARLIEST_OFF: float = 0.62
const STIR_SHARE: float = 0.15
const FINE_MARGIN: float = 0.09

var seconds: float
var heat: float = 0.0
## Where each call to stir begins, as a share of the heat.
var stirs: PackedFloat32Array
var done_from: float
var done_to: float
var missed: int = 0
var is_over: bool = false

var _next: int = 0


static func create(recipe: RecipeDefinition, skill: int, random: RandomNumberGenerator) -> CookingSession:
	var session := CookingSession.new()
	session.seconds = recipe.seconds
	session.stirs = PackedFloat32Array([random.randf_range(0.12, 0.20), random.randf_range(0.36, 0.44)])
	var half := 0.050 + 0.008 * clampi(skill, 0, 5)
	var middle := random.randf_range(0.80, 0.86)
	session.done_from = middle - half
	session.done_to = middle + half
	return session


## Whether the food wants stirring right now.
func wants_stir() -> bool:
	return _next < stirs.size() and heat >= stirs[_next] and heat < stirs[_next] + STIR_SHARE


func update(delta: float) -> void:
	if is_over:
		return
	heat = minf(heat + delta / seconds, 1.0)
	if _next < stirs.size() and heat >= stirs[_next] + STIR_SHARE:
		_next += 1
		missed += 1
		stirred.emit(false)
	is_over = heat >= 1.0


func press() -> void:
	if is_over:
		return
	if wants_stir():
		_next += 1
		stirred.emit(true)
	elif heat >= EARLIEST_OFF:
		is_over = true


func get_result() -> Result:
	if heat >= done_to + FINE_MARGIN or heat >= 1.0:
		return Result.BURNT
	if heat < done_from - FINE_MARGIN:
		return Result.UNDERDONE
	return Result.PERFECT if heat >= done_from and heat <= done_to and missed == 0 else Result.FINE


## Portions from this many batches. A good pan gives a little more, and a bad one a little
## less, but never nothing.
static func get_portions(result: Result, batches: int) -> int:
	match result:
		Result.PERFECT:
			return batches + ceili(batches * 0.5)
		Result.FINE:
			return batches
	return maxi(batches - ceili(batches * 0.34), 1)
