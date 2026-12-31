class_name WorldSuite
extends TestSuite
## Loads one real world for the tests of a process to share. Every process uses its own
## save folder.

const WORLD_SEED: int = 7
const LOAD_TIMEOUT: float = 40.0

var _main: Main
var _game: Game
var _context: GameContext
var _player: PlayerCharacter
var _body: PlayerController
var _root: String
var _home: Vector3
## Ground that earlier tests may have dug up or built on.
var _used_spots: Array[Vector3] = []


func _before_all() -> void:
	_root = "user://test_game_%d" % OS.get_process_id()
	_main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	_main.save_root = _root
	_main.settings = Settings.new(_root + "_settings.cfg")
	_main.settings.view_distance = 6
	add_child(_main)
	await _start(_make_save())
	_home = _body.global_position


func _before_each() -> void:
	_context.spawner.is_enabled = false
	for creature: Creature in _context.spawner.get_wild():
		creature.queue_free()
	_context.party.recall()
	_context.cycle.time_of_day = 10.0
	_body.input.set_mouse_captured(true)
	_body.camera_controller.set_mode(CameraController.Mode.THIRD_PERSON)
	_player.combatant.vitals.restore()
	await _go_to(_home)


func _after_all() -> void:
	_main._close_game()
	await get_tree().process_frame
	_remove_folder(_root)

# --- Helpers ---

## The world this suite plays in.
func _make_save() -> WorldSave:
	return WorldSave.create("Test", WORLD_SEED, _root)


func _start(save: WorldSave) -> void:
	_main.start(save)
	var deadline := Time.get_ticks_msec() + int(LOAD_TIMEOUT * 1000.0)
	while not (_main.game and _main.game.has_started) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	_check(_main.game != null and _main.game.has_started, "the world starts")
	_game = _main.game
	_context = _game.context
	_player = _context.player
	_body = _game.controller
	await _ticks(30)


## Moves the player and waits until the ground there can be stood on.
func _go_to(place: Vector3, should_settle: bool = true) -> void:
	_body.teleport(place)
	await get_tree().process_frame
	await _until(func() -> bool: return _context.world.is_ready_at(place) and _context.world.get_load_progress(2) >= 1.0, 20.0)
	_body.teleport(place)
	await _ticks(12 if should_settle else 1)


## What the player is up to, for a check that failed.
func _describe_player() -> String:
	var target := _player.actions.target
	return "at %s, ready %s, mouse %s, held %s, target %s in reach %s, working %s, busy %s, slot %d, window %s, stamina %.0f" % [
			_body.global_position.round(), _context.world.is_ready_at(_body.global_position), _body.input.is_mouse_captured,
			_body.input.is_primary_held, target.collider if target else null, target.is_in_reach if target else false,
			_player.actions.is_working(), _player.fighting.is_busy(), _player.selected, _main.ui.current, _player.combatant.vitals.stamina]


func _until(condition: Callable, seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		if condition.call():
			return
		await get_tree().physics_frame


func _ground(point: Vector3) -> float:
	return _context.world.ground_height(point.x, point.z)


func _on_ground(point: Vector3) -> Vector3:
	return Vector3(point.x, _ground(point), point.z)


## A place some way from a point where the spawner could put something.
func _find_firm_ground(from: Vector3, distance: float) -> Vector3:
	for i in 24:
		var at := _on_ground(from + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * distance)
		if _context.spawner.is_firm(at) and absf(at.y - from.y) < 3.0 and not _context.world.is_in_water(at):
			return at
	_check(false, "found firm ground")
	return from


## A gentle, empty spot. Nothing stands on or rises between it and `reach` metres to
## the north, where creatures are placed.
func _find_open_ground(reach: float = 5.0) -> Vector3:
	await _go_to(_home)
	for radius in range(3, 46):
		for i in 12:
			var angle := i * TAU / 12.0 + radius
			var spot := _on_ground(_home + Vector3(cos(angle), 0, sin(angle)) * radius)
			var slope := 0.0
			for offset: Vector3 in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
				slope = maxf(slope, absf(_ground(spot + offset) - spot.y))
			if (slope < 0.6 and spot.y > ChunkBuild.WATER_HEIGHT + 0.5
					and _context.settlement.get_distance_to_nearest(spot) > 6.0
					and not _context.settlement.is_lit(spot, 12.0)
					and _is_line_open(spot, reach)
					and _used_spots.all(func(used: Vector3) -> bool: return used.distance_to(spot) > 6.0)):
				_used_spots.append(spot)
				return spot
	_check(false, "found open ground")
	return _home


func _is_line_open(spot: Vector3, reach: float) -> bool:
	var end := _on_ground(spot + Vector3(0, 0, -reach))
	for step in range(0, int(reach) + 3):
		var at := spot.lerp(end, step / reach)
		if _ground(at) > at.y + 0.5 or not _context.world.get_props_near(_on_ground(at), 2.8).is_empty():
			return false
	return absf(end.y - spot.y) < reach * 0.35


func _find_prop(filter: Callable) -> PlacedProp:
	var props := _context.world.get_props_near(_body.global_position, 45.0).filter(filter)
	props.sort_custom(func(a: PlacedProp, b: PlacedProp) -> bool:
		return (a.transform.origin.distance_squared_to(_body.global_position)
				< b.transform.origin.distance_squared_to(_body.global_position)))
	return props[0] if not props.is_empty() else null


func _find_water() -> Vector3:
	var generator := _context.world.generator
	for radius in range(20, 600, 8):
		for i in 16:
			var angle := i * TAU / 16.0
			var at := _home + Vector3(cos(angle), 0, sin(angle)) * radius
			if generator.height_at(at.x, at.z) < ChunkData.SEA_LEVEL - 3.0:
				return Vector3(at.x, ChunkBuild.WATER_HEIGHT + 0.5, at.z)
	return Vector3.INF


func _stand_before(point: Vector3, distance: float) -> void:
	for i in 12:
		var offset := Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)) * distance
		var place := _on_ground(point + offset)
		if absf(place.y - point.y) < 0.8 and _context.world.get_props_near(place, 1.2).is_empty():
			await _go_to(place + Vector3.UP * 0.2)
			break
	_body.camera_controller.set_mode(CameraController.Mode.FIRST_PERSON)
	_look_at(point + Vector3.UP * 1.2)
	await _ticks(5)


func _look_at(point: Vector3) -> void:
	var camera := _body.camera_controller
	camera.set_mode(CameraController.Mode.FIRST_PERSON)
	var direction := point - (_body.global_position + Vector3.UP * camera.eye_height)
	camera.yaw = atan2(-direction.x, -direction.z)
	camera.pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())


func _give(item: StringName, slot: int, amount: int = 1) -> void:
	_player.inventory.slots[slot].item = item
	_player.inventory.slots[slot].amount = amount
	_player.inventory.changed.emit()
	_player.select(slot)


func _spawn(species: StringName, level: int, distance: float,
		personality: CreatureState.Personality = CreatureState.Personality.STEADY) -> Creature:
	var spot := await _find_open_ground(distance)
	await _go_to(spot + Vector3.UP * 0.2)
	var creature := _context.spawner.spawn(species, level, _on_ground(spot + Vector3(0, 0, -distance)) + Vector3.UP * 0.3)
	creature.state.personality = personality
	# Whoever attacked in the test before no longer holds a turn.
	_player.combatant._attack_ends.clear()
	await _ticks(10)
	return creature


func _add_companion(species: StringName, level: int) -> CreatureState:
	var party := _context.party
	party.recall()
	party.members.clear()
	var state := CreatureState.create_wild(species, level, _context.random)
	party.add(state)
	party.select(party.members.find(state))
	return state


func _build(id: StringName, aim: Vector3, normal: Vector3, pointed: Structure) -> Settlement.Plan:
	var piece := Definitions.pieces[id]
	var plan := _context.settlement.plan(piece, aim, normal, pointed, 0, 0.0)
	_context.settlement.build(piece, plan.place)
	return plan


func _press(button: MouseButton, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = is_pressed
	Input.parse_input_event(event)


## Only ever used on the folder this process created.
func _remove_folder(path: String) -> void:
	if not path.begins_with("user://test_game_"):
		push_error("Refusing to clean up %s" % path)
		return
	for folder: String in DirAccess.get_directories_at(path):
		_remove_folder(path.path_join(folder))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
	if path == _root and FileAccess.file_exists(_root + "_settings.cfg"):
		DirAccess.remove_absolute(_root + "_settings.cfg")


## Turns a creature to look at the player, who would otherwise stand unseen behind it.
func _face(creature: Creature) -> void:
	var toward := _body.global_position - creature.global_position
	creature.model.rotation.y = atan2(-toward.x, -toward.z)
	creature.focus_point = _player.combatant.get_aim_point()
