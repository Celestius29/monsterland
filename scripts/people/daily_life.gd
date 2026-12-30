class_name DailyLife
extends RefCounted
## Decides what a person does next. The hour sets the kind of thing, their temper and
## chance choose among what is free, and no two days run to the same minute.

## Hours at which meals begin, and how long they take.
const MEALS: Array[float] = [6.9, 12.4, 18.8]
const MEAL_HOURS: float = 0.9
const SHORT_STAY := Vector2(14.0, 34.0)
const LONG_STAY := Vector2(28.0, 70.0)

enum Block { SLEEP, MEAL, WORK, LEISURE }

## Some people stroll and some hurry.
var pace: float = 1.0

var _npc: Npc
var _block: Block = Block.LEISURE


func _init(npc: Npc) -> void:
	_npc = npc
	pace = [1.0, 0.92, 0.85, 1.15, 1.0][npc.definition.temper]


func get_block(hour: float, day: int) -> Block:
	var who := _npc.definition
	# The same person starts a little earlier on one day and later on the next.
	hour += (float(hash("%s %d" % [who.id, day]) % 100) / 100.0 - 0.5) * 0.7
	if hour < who.wakes_at or hour >= who.sleeps_at:
		return Block.SLEEP
	if not who.meals.is_empty():
		for meal: float in MEALS:
			if hour >= meal and hour < meal + MEAL_HOURS:
				return Block.MEAL
	if hour >= who.works_from and hour < who.works_until:
		return Block.WORK
	return Block.LEISURE


## Expecting the player, whatever the hour.
func is_waiting() -> bool:
	return not _npc.definition.waits_for.is_empty() and _npc.context.objectives.get_count(_npc.definition.waits_for) == 0


## The block of the day changed, so whatever they are doing can wait.
func is_time_to_leave() -> bool:
	return get_block(_npc.context.cycle.time_of_day, _npc.context.cycle.day_number) != _block and not _npc.is_afraid


func choose() -> void:
	_block = get_block(_npc.context.cycle.time_of_day, _npc.context.cycle.day_number)
	var who := _npc.definition
	if _npc.is_afraid:
		_npc.intend(who.bed, &"stand", 12.0)
		return
	if is_waiting():
		_npc.intend(StringName(who.waits_at.get_slice(" ", 0)), StringName(who.waits_at.get_slice(" ", 1)), 6.0)
		return
	if _block == Block.SLEEP:
		_npc.intend(who.bed, &"sleep", 600.0)
		return
	var options: PackedStringArray = [who.leisure, who.meals, who.work, who.leisure][[Block.SLEEP, Block.MEAL, Block.WORK, Block.LEISURE].find(_block)]
	# Lively people take breaks, and nobody works without a pause.
	if _block == Block.WORK and randf() < (0.22 if who.temper == NpcDefinition.Temper.LIVELY else 0.10):
		options = who.leisure
	var best := ""
	var best_score := -INF
	for option: String in options:
		var spot := StringName(option.get_slice(" ", 0))
		if not _npc.place.is_free(spot, _npc):
			continue
		var score := randf() + _get_liking(StringName(option.get_slice(" ", 1)))
		if spot == _npc.spot:
			score -= 0.5
		if score > best_score:
			best_score = score
			best = option
	if best.is_empty():
		_npc.intend(_npc.spot if not _npc.spot.is_empty() else who.bed, &"stand", 8.0)
		return
	var stay := LONG_STAY if _block != Block.LEISURE else SHORT_STAY
	_npc.intend(StringName(best.get_slice(" ", 0)), StringName(best.get_slice(" ", 1)), randf_range(stay.x, stay.y))


## What they shout when something dangerous comes near.
func get_cry() -> String:
	match _npc.definition.temper:
		NpcDefinition.Temper.GRUFF:
			return "Beasts! Get indoors!"
		NpcDefinition.Temper.CAREFUL, NpcDefinition.Temper.DREAMY:
			return "Did you hear that? Inside, quickly!"
	return "Look out! Everyone inside!"


func _get_liking(kind: StringName) -> float:
	match _npc.definition.temper:
		NpcDefinition.Temper.WARM, NpcDefinition.Temper.LIVELY:
			return 0.4 if kind in [&"talk", &"sit_talk"] else 0.0
		NpcDefinition.Temper.GRUFF:
			return -0.3 if kind in [&"talk", &"sit_talk"] else 0.0
		NpcDefinition.Temper.DREAMY:
			return 0.4 if kind in [&"look", &"sit"] else 0.0
	return 0.0
