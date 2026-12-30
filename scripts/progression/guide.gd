class_name Guide
extends Node3D
## Runs the lessons in the world: measures what the player does, keeps a creature at hand
## for the first capture, and knows where everything the player is sent to is.

## The creature of the first capture, how far from the camp it is, and what helps.
const LESSON_SPECIES: StringName = &"pebblit"
const LESSON_RANGE := Vector2(17.0, 27.0)
const LESSON_FORGET: float = 55.0
const LESSON_CHANCE: float = 0.55
const LESSON_HELP: float = 0.2
const LESSON_CHARMS: int = 5
const CAPTURE_STEPS: Array[StringName] = [&"lesson_find", &"lesson_bond"]
## Dusk waits a little for someone who is still learning.
const EVENING := Vector2(13.0, 19.3)
const EVENING_PACE: float = 0.3
## What comes with skipping the lessons, so that nobody starts behind.
const SKIP_SUPPLIES: Dictionary[StringName, int] = {&"sunberry": 6, &"bond_charm": 5, &"wood": 6, &"stone": 4, &"fibre": 4}

var context: GameContext
var lesson_creature: Creature

var _failures: int = 0
var _last_position: Vector3
var _walked: float = 0.0
var _sprinted: float = 0.0
var _looked: float = 0.0
var _last_yaw: float = 0.0
var _check_left: float = 0.0
var _berries: Vector3 = Vector3.INF
var _next_search: int = 0


func setup(new_context: GameContext) -> void:
	context = new_context
	var controller := context.player.controller
	controller.jumped.connect(func() -> void: context.objectives.notify(&"jumped"))
	context.player.fighting.landed.connect(func(move: AttackMove, _struck: Combatant, _damage: float) -> void:
		if move == PlayerFighting.get_style(context.player.get_selected_item()).heavy:
			context.objectives.notify(&"heavy_hit"))
	context.spawner.bond_failed.connect(func(creature: Creature) -> void:
		if creature == lesson_creature:
			_failures += 1)


func _physics_process(delta: float) -> void:
	var is_evening := context.cycle.time_of_day > EVENING.x and context.cycle.time_of_day < EVENING.y
	context.cycle.pace = EVENING_PACE if is_evening and context.objectives.is_teaching() and not context.objectives.is_paused else 1.0
	if not context.objectives.is_teaching():
		return
	_measure()
	_check_left -= delta
	if _check_left > 0.0:
		return
	_check_left = 0.5
	var step := context.objectives.get_current()
	if step.id in CAPTURE_STEPS and not context.objectives.is_paused:
		_offer_creature()
	for id: StringName in context.places:
		if context.places[id].get_distance(context.player.controller.global_position) < context.places[id].site.definition.radius:
			context.objectives.set_value(StringName("place:" + id), 1)


## Added to the chance of a charm, and the least it can be. Only for the creature of the
## first lesson, and only while that lesson lasts.
func help_with(creature: Creature, chance: float) -> float:
	if creature != lesson_creature or not is_first_capture():
		return chance
	return minf(maxf(chance, LESSON_CHANCE) + LESSON_HELP * _failures, 0.98)


func is_first_capture() -> bool:
	var step := context.objectives.get_current()
	return step != null and step.id in CAPTURE_STEPS


func skip_lessons() -> void:
	var dropped := context.objectives.skip_lessons()
	if dropped.is_empty():
		return
	for item: StringName in SKIP_SUPPLIES:
		context.player.collect(item, SKIP_SUPPLIES[item])
	context.post("The lessons are over. You can read them in the journal.")


func set_paused(is_paused: bool) -> void:
	context.objectives.is_paused = is_paused
	context.objectives.changed.emit()


## Where a mark is, or INF if it is nowhere.
func get_mark(mark: StringName) -> Vector3:
	if mark.is_empty():
		return Vector3.INF
	if mark == &"shrine":
		return context.encounter.global_position
	if mark == &"berries":
		return _find_berries()
	if mark == &"creature":
		return lesson_creature.combatant.get_aim_point() + Vector3.UP * 0.7 if is_instance_valid(lesson_creature) else Vector3.INF
	if mark == &"fire":
		var fire := context.settlement.find_nearest_station(context.player.controller.global_position, Cooking.METHODS.keys())
		return fire.global_position + Vector3.UP * 1.6 if fire else Vector3.INF
	if mark == &"waystone":
		var stone := context.landmarks.find_nearest_new(context.player.controller.global_position)
		return stone + Vector3.UP * 2.6 if stone.is_finite() else Vector3.INF
	for place: SettledPlace in context.places.values():
		var person := place.get_person(mark)
		if person:
			return person.get_eye_point() + Vector3.UP * 0.55
		if place.has_spot(mark):
			return place.get_spot(mark).origin + Vector3.UP * 1.6
		if place.site.definition.id == mark:
			return place.get_spot(&"green_s" if place.has_spot(&"green_s") else &"hub").origin + Vector3.UP * 3.0
	return Vector3.INF


## The nearest bush with sunberries, looked for once in a while.
func _find_berries() -> Vector3:
	var now := Time.get_ticks_msec()
	if now < _next_search:
		return _berries
	_next_search = now + 1500
	_berries = Vector3.INF
	var from := context.player.controller.global_position
	for prop: PlacedProp in context.world.get_props_near(from, 50.0):
		if prop.definition.drops.has(&"sunberry"):
			var at := prop.transform.origin + Vector3.UP * 1.5
			if not _berries.is_finite() or from.distance_to(at) < from.distance_to(_berries):
				_berries = at
	return _berries


func _measure() -> void:
	var controller := context.player.controller
	var step := (controller.global_position - _last_position) * Vector3(1, 0, 1)
	_last_position = controller.global_position
	_looked += absf(angle_difference(_last_yaw, controller.camera_controller.yaw))
	_last_yaw = controller.camera_controller.yaw
	context.objectives.set_value(&"looked", int(_looked / 0.5))
	if step.length() > 1.0 or not controller.is_on_floor():
		return
	_walked += step.length()
	if controller.is_sprinting:
		_sprinted += step.length()
	context.objectives.set_value(&"walked", int(_walked))
	context.objectives.set_value(&"sprinted", int(_sprinted))


## Keeps a calm young creature within a short walk until one is bonded.
func _offer_creature() -> void:
	var player := context.player.controller.global_position
	if is_instance_valid(lesson_creature) and not lesson_creature.is_leaving:
		if lesson_creature.combatant.get_distance_to(context.player.combatant) < 7.0:
			context.objectives.notify(&"found_creature")
		if lesson_creature.global_position.distance_to(player) < LESSON_FORGET:
			return
		lesson_creature.queue_free()
	var camp: SettledPlace = context.places.get(TerrainGenerator.CAMP)
	if not camp:
		return
	# Someone who has wandered off meets one where they are.
	var middle := camp.global_place() if camp.get_distance(player) < 45.0 else player
	if context.player.inventory.count(&"bond_charm") == 0 and _failures > 0:
		context.player.collect(&"bond_charm", 2)
	for attempt in 12:
		var at := middle + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(LESSON_RANGE.x, LESSON_RANGE.y)
		at.y = context.world.ground_height(at.x, at.z)
		if (is_nan(at.y) or at.distance_to(player) < 8.0 or absf(at.y - middle.y) > 5.0
				or context.world.is_in_water(at + Vector3.UP * 0.2) or not context.spawner.is_firm(at)
				or not context.world.get_props_near(at, 1.5).is_empty()):
			continue
		lesson_creature = context.spawner.spawn(LESSON_SPECIES, 1, at + Vector3.UP * 0.3)
		lesson_creature.state.personality = CreatureState.Personality.CURIOUS
		lesson_creature.refresh()
		lesson_creature.combatant.vitals.restore()
		return
