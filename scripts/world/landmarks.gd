class_name Landmarks
extends Node3D
## Waystones, and what the player has seen of the land. Touching a waystone shows the
## country around it on the map.

const SEEN_CELL: float = 40.0
const SIGHT: float = 95.0
const STONE_SIGHT: float = 300.0
const BUILD_DISTANCE: float = 190.0
const EXPERIENCE: int = 40
const VILLAGE_STONE_ROW: int = 1000000
const NAMES_A: Array[String] = ["Grey", "Listening", "Old", "Leaning", "Moss", "Raven", "Lark", "Low", "Bitter", "Lantern", "Hare", "Winter", "Long", "Singing"]
const NAMES_B: Array[String] = ["Finger", "Mother", "Sentry", "Shepherd", "Tooth", "Widow", "Marker", "Brother", "Candle", "Traveller", "Pilgrim"]

signal seen_changed

var context: GameContext
## Cells of the map the player has seen.
var seen: Dictionary[Vector2i, bool] = {}
var found: Array[Vector2i] = []
## Stones that stand where people live, by numbers no cell of the land has.
var village_stones: Dictionary[Vector2i, Vector3] = {}

var _stones: Dictionary[Vector2i, Structure] = {}
var _last_cell := Vector2i.MAX
var _check_left: float = 0.0


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left > 0.0 or not context.player:
		return
	_check_left = 1.0
	var at := context.player.controller.global_position
	var cell := get_cell(at)
	if cell != _last_cell:
		_last_cell = cell
		reveal(at, SIGHT)
	var stones := context.world.generator.waystones
	for id: Vector2i in stones:
		var is_near := stones[id].distance_to(at) < BUILD_DISTANCE
		if is_near and not _stones.has(id):
			_raise(id, stones[id])
		elif not is_near and _stones.has(id):
			_stones[id].queue_free()
			_stones.erase(id)


## Takes in a waystone that was placed with a camp or hamlet.
func adopt(structure: Structure) -> void:
	var id := Vector2i(village_stones.size(), VILLAGE_STONE_ROW)
	structure.set_meta(&"waystone", id)
	village_stones[id] = structure.global_position


## Every waystone there is, by id.
func get_stones() -> Dictionary[Vector2i, Vector3]:
	var stones := village_stones.duplicate()
	stones.merge(context.world.generator.waystones)
	return stones


static func get_cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / SEEN_CELL), floori(at.z / SEEN_CELL))


func reveal(at: Vector3, distance: float) -> void:
	var reach := ceili(distance / SEEN_CELL)
	var middle := get_cell(at)
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			if Vector2(x, z).length() * SEEN_CELL <= distance:
				seen[middle + Vector2i(x, z)] = true
	seen_changed.emit()


## Called when the player lays a hand on a waystone.
func touch(structure: Structure) -> void:
	var id: Vector2i = structure.get_meta(&"waystone")
	context.effects.shock_wave(structure.global_position, 5.0, Color(0.55, 0.85, 1.0), 1.0)
	context.play(&"waystone", structure.global_position, 1.0, -2.0)
	if id in found:
		context.post("%s. You know this country." % get_stone_name(id))
		return
	found.append(id)
	reveal(structure.global_position, STONE_SIGHT)
	context.player.progress.gain_experience(EXPERIENCE)
	context.player.combatant.vitals.restore()
	context.post("%s shows you the land around it. Look at your map." % get_stone_name(id))
	context.objectives.notify(&"landmark")


func get_stone_name(id: Vector2i) -> String:
	var hash_value := context.world.generator.hash_cell(id.x, id.y, 73)
	return "The %s %s" % [NAMES_A[hash_value % NAMES_A.size()], NAMES_B[(hash_value >> 8) % NAMES_B.size()]]


func find_nearest_new(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var stones := get_stones()
	for id: Vector2i in stones:
		if id not in found and (not best.is_finite() or from.distance_to(stones[id]) < from.distance_to(best)):
			best = stones[id]
	return best


func to_data() -> Dictionary:
	var cells := PackedInt32Array()
	for cell: Vector2i in seen:
		cells.append(cell.x)
		cells.append(cell.y)
	return {"seen": cells, "found": found}


func load_data(data: Dictionary) -> void:
	var cells: PackedInt32Array = data.get("seen", PackedInt32Array())
	for i in range(0, cells.size() - 1, 2):
		seen[Vector2i(cells[i], cells[i + 1])] = true
	found.assign(data.get("found", []))


func _raise(id: Vector2i, at: Vector3) -> void:
	var turn := float(context.world.generator.hash_cell(id.x, id.y, 74) % 628) / 100.0
	var stone := Structure.create(-100000 - _stones.size(), Definitions.pieces[&"waystone"], Transform3D(Basis(Vector3.UP, turn), at))
	stone.is_kept = true
	stone.set_meta(&"waystone", id)
	add_child(stone)
	_stones[id] = stone
