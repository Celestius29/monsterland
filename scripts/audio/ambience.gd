class_name Ambience
extends Node
## The sound of the land around the player: what goes on all the time, single calls from
## somewhere out there, and the nearest water and fire.

const SILENT: float = SoundPlayer.SILENT
const STEP_SECONDS: float = 0.5
## Between one call out in the land and the next.
const CALL_PAUSE := Vector2(7.0, 24.0)
const CALL_DISTANCE := Vector2(28.0, 75.0)
const CALL_REACH: float = 240.0
const CAVE_CALLS: Dictionary[StringName, float] = {&"far_drip": 5.0, &"far_stones": 1.0}
const VILLAGE_CALLS: Dictionary[StringName, float] = {&"far_dog": 1.0, &"chop": 1.4, &"saw": 0.8, &"far_songbird": 1.5}
const WATER_CALLS: Dictionary[StringName, float] = {&"far_loon": 1.0, &"far_crane": 0.5}
const SEA_CALLS: Dictionary[StringName, float] = {&"far_gull": 4.0}
const COLD_BIOMES: Array[StringName] = [&"frostfell", &"dunes"]
## Birds are loudest around sunrise.
const DAWN := Vector2(4.8, 7.6)
const FALL_REACH: float = 60.0
const WINDY_HEIGHT: float = 62.0
const FIRES: Array = [&"hearth", &"campfire", &"grill", &"pot", &"furnace"]

var context: GameContext
var water := NearbyWater.new()
## From 0 in the open to 1 deep in a cave.
var enclosure: float = 0.0
var is_underwater: bool = false

var _time_left: float = 0.0
var _until_call: float = 6.0
## What was playing at the last look, so that it can fade when it no longer belongs.
var _playing: Dictionary[StringName, float] = {}


func _exit_tree() -> void:
	Acoustics.reset()


func _process(delta: float) -> void:
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = randf_range(CALL_PAUSE.x, CALL_PAUSE.y)
		_call_from_afar()
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = STEP_SECONDS
	var at := _get_ear()
	is_underwater = context.world.is_in_water(at)
	enclosure = lerpf(enclosure, _measure_enclosure(at), 0.35)
	Acoustics.set_underwater(is_underwater)
	Acoustics.set_enclosure(enclosure)
	water.look_around(context.world, at)
	_play_layers(get_layers(at))
	_play_water(at)
	_play_fire(at)


## Every sound that belongs to this place and hour, with its volume.
func get_layers(at: Vector3) -> Dictionary[StringName, float]:
	var layers: Dictionary[StringName, float] = {}
	if is_underwater:
		layers[&"ambience_underwater"] = -4.0
		return layers
	var openness := 1.0 - enclosure
	if enclosure > 0.15:
		layers[&"ambience_cave"] = linear_to_db(enclosure) - 5.0
	if openness < 0.1:
		return layers
	var muffled := linear_to_db(openness)
	var biome := context.world.generator.biome_at(at.x, at.z)
	var hour := context.cycle.time_of_day
	var land := biome.night_ambience if context.cycle.is_night() else biome.day_ambience
	for sound: StringName in land:
		layers[sound] = land[sound] + muffled
	if biome.id not in COLD_BIOMES:
		if hour > DAWN.x and hour < DAWN.y:
			layers[&"ambience_dawn"] = -9.0 + muffled
		if context.cycle.is_night() and water.still_distance < NearbyWater.REACH:
			layers[&"ambience_frogs"] = lerpf(-9.0, -22.0, water.still_distance / NearbyWater.REACH) + muffled
	if at.y > WINDY_HEIGHT:
		layers[&"ambience_highland"] = maxf(layers.get(&"ambience_highland", SILENT),
				lerpf(-16.0, -5.0, smoothstep(WINDY_HEIGHT, WINDY_HEIGHT + 35.0, at.y)) + muffled)
	return layers


## What can be heard once in a while, and how common each is.
func get_calls(at: Vector3) -> Dictionary[StringName, float]:
	if is_underwater:
		return {}
	if enclosure > 0.5:
		return CAVE_CALLS
	var is_night := context.cycle.is_night()
	var biome := context.world.generator.biome_at(at.x, at.z)
	var calls: Dictionary[StringName, float] = (biome.night_calls if is_night else biome.day_calls).duplicate()
	if not is_night:
		for place: SettledPlace in context.places.values():
			if place.get_distance(at) < place.site.definition.radius + 25.0:
				calls.merge(VILLAGE_CALLS, true)
	if water.sea_distance < NearbyWater.REACH and not is_night:
		calls.merge(SEA_CALLS)
	elif water.still_distance < NearbyWater.REACH and biome.id not in COLD_BIOMES:
		calls.merge(WATER_CALLS)
	return calls


static func choose(weights: Dictionary[StringName, float], roll: float) -> StringName:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	roll *= total
	for sound: StringName in weights:
		roll -= weights[sound]
		if roll <= 0.0:
			return sound
	return &""


func _play_layers(layers: Dictionary[StringName, float]) -> void:
	for sound: StringName in _playing:
		if not layers.has(sound):
			context.sounds.set_loop(sound, SILENT, 0.6 if is_underwater else 4.0)
	for sound: StringName in layers:
		# Small changes are not worth a new fade.
		if absf(layers[sound] - _playing.get(sound, SILENT)) > 0.7:
			context.sounds.set_loop(sound, layers[sound], 0.6 if is_underwater else 4.0)
		else:
			layers[sound] = _playing[sound]
	_playing = layers


func _call_from_afar() -> void:
	var at := _get_ear()
	var sound := choose(get_calls(at), randf())
	if sound.is_empty():
		return
	var distance := randf_range(CALL_DISTANCE.x, CALL_DISTANCE.y) if enclosure < 0.5 else randf_range(6.0, 18.0)
	var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * distance
	context.sounds.play_at(sound, at + way + Vector3.UP * 4.0, 1.0, -1.0, CALL_REACH if enclosure < 0.5 else SoundPlayer.REACH)


func _play_water(at: Vector3) -> void:
	var sounds := context.sounds
	if is_underwater:
		for source: StringName in [&"flowing", &"still", &"sea", &"brook", &"fall"]:
			sounds.set_place(source, &"", at, SILENT, 1.0, 0.5)
		return
	sounds.set_place(&"flowing", &"water_river", water.flowing, -8.0 if water.flowing_distance < NearbyWater.REACH else SILENT, 65.0)
	sounds.set_place(&"still", &"water_shore", water.still, -2.0 if water.still_distance < 26.0 else SILENT, 34.0)
	sounds.set_place(&"sea", &"water_surf", water.sea, -6.0 if water.sea_distance < NearbyWater.REACH else SILENT, 85.0)
	sounds.set_place(&"brook", &"water_brook", water.brook, -6.0 if water.brook_distance < 24.0 else SILENT, 30.0)
	sounds.set_place(&"fall", &"water_fall", water.fall, clampf(-4.0 + water.fall_height * 0.5, -3.0, 4.0) if water.fall_distance < FALL_REACH else SILENT, 95.0)


func _play_fire(at: Vector3) -> void:
	var fire := context.settlement.find_nearest_station(at, FIRES, true)
	var is_near := fire != null and fire.global_position.distance_to(at) < 20.0
	context.sounds.set_place(&"fire", &"fire", fire.global_position if fire else at, 0.0 if is_near else SILENT, 26.0)


## Ground overhead, here and a few steps around, means a cave rather than an overhang.
func _measure_enclosure(at: Vector3) -> float:
	var covered := 0
	for offset: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
		var top := context.world.ground_height(at.x + offset.x, at.z + offset.y)
		if not is_nan(top) and top > at.y + 1.5:
			covered += 1
	var top_here := context.world.ground_height(at.x, at.z)
	return covered / 5.0 if not is_nan(top_here) and top_here > at.y + 1.5 else 0.0


func _get_ear() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera else context.player.controller.global_position + Vector3.UP * 1.6
