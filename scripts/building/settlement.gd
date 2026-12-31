class_name Settlement
extends Node3D
## Every building the player has placed, and what living there provides.

signal changed

const STATION_RANGE: float = 7.0
const HOME_RANGE: float = 24.0
const NEIGHBOUR_RANGE: float = 9.0

class Plan:
	var place: Transform3D
	## Empty if the piece can be built there, otherwise the reason.
	var obstacle: String = ""

var context: GameContext

var _structures: Dictionary[int, Structure] = {}
## Belongs to a settled place. Can be used, but is neither the player's nor saved.
var _kept: Array[Structure] = []
var _occupied: Dictionary[Vector4i, int] = {}
var _best_comfort: int = 0


func get_structures() -> Array[Structure]:
	return _structures.values()


func add_kept(structure: Structure) -> void:
	_kept.append(structure)


## Works out where a piece would go when pointing at `aim`.
func plan(piece: BuildPieceDefinition, aim: Vector3, normal: Vector3, pointed: Structure,
		turns: int, view_yaw: float) -> Plan:
	var result := Plan.new()
	if piece.snap == BuildPieceDefinition.Snap.FREE:
		result.place = Transform3D(Basis(Vector3.UP, view_yaw + turns * PI * 0.25), aim)
		if normal.y < 0.7:
			result.obstacle = "Needs flat ground"
	else:
		var neighbour := _find_snapping_neighbour(aim)
		var base := neighbour.position.y if neighbour else _get_foundation_height(aim)
		# A nudge along the surface keeps the point out of the piece it touches.
		var point := aim + normal * 0.05
		result.place = BuildGrid.get_place(piece, point, base, turns, pointed)
		if piece.snap == BuildPieceDefinition.Snap.CELL and _is_occupied(piece, result.place):
			for option: Transform3D in BuildGrid.get_neighbours(result.place, aim):
				if not _is_occupied(piece, option):
					result.place = option
					break
	if result.obstacle.is_empty():
		result.obstacle = _find_obstacle(piece, result.place)
	return result


func build(piece: BuildPieceDefinition, place: Transform3D) -> Structure:
	var structure := _add(context.ids.allocate(), piece, place)
	context.world.clear_decorations(place.origin, 1.5)
	context.play(&"place", place.origin)
	context.objectives.notify(StringName("build:" + piece.id))
	_update_comfort()
	context.objectives.set_value(&"comfort", get_best_comfort())
	return structure


## Takes a structure down and returns the item it was made from.
func dismantle(structure: Structure) -> StringName:
	_structures.erase(structure.id)
	_occupied.erase(BuildGrid.get_key(structure.definition, structure.transform))
	context.effects.burst(structure.global_position + Vector3.UP * 0.8, Color(0.55, 0.45, 0.34), 20, 2.5, false)
	context.play(&"rock_break" if structure.definition.is_stone else &"place", structure.global_position, 0.9, -4.0)
	structure.queue_free()
	_update_comfort()
	for item: StringName in Definitions.items:
		if Definitions.items[item].piece == structure.definition.id:
			return item
	return &""


func get_stations_near(point: Vector3) -> Array[StringName]:
	var stations: Array[StringName] = []
	for structure: Structure in _structures.values() + _kept:
		var station := structure.definition.station
		if not station.is_empty() and station not in stations and structure.position.distance_to(point) < STATION_RANGE:
			stations.append(station)
	return stations


## The closest thing with one of these uses, the player's own or a settlement's, or null.
## A furnace that has gone out can be left aside.
func find_nearest_station(point: Vector3, stations: Array, must_burn: bool = false) -> Structure:
	var nearest: Structure = null
	for structure: Structure in _structures.values() + _kept:
		if must_burn and structure.furnace and not structure.furnace.is_burning():
			continue
		if structure.definition.station in stations and (not nearest
				or structure.global_position.distance_to(point) < nearest.global_position.distance_to(point)):
			nearest = structure
	return nearest


func get_distance_to_nearest(point: Vector3) -> float:
	var nearest := INF
	for structure: Structure in _structures.values():
		nearest = minf(nearest, structure.position.distance_to(point))
	return nearest


## Lanterns and hearths keep wisps away.
func is_lit(point: Vector3, distance: float) -> bool:
	for structure: Structure in _structures.values() + _kept:
		if structure.is_shining() and structure.position.distance_to(point) < distance:
			return true
	return false


## How pleasant the surroundings of a point are. Counts only near a hearth, and
## repeating one kind of piece adds less and less.
func get_comfort(point: Vector3) -> int:
	var counts: Dictionary[StringName, int] = {}
	for structure: Structure in _structures.values():
		if structure.position.distance_to(point) < HOME_RANGE:
			counts[structure.definition.id] = counts.get(structure.definition.id, 0) + 1
	if not counts.has(&"hearth"):
		return 0
	var total := 0.0
	for id: StringName in counts:
		total += Definitions.pieces[id].comfort * minf(counts[id], 1.0 + sqrt(counts[id]))
	return roundi(total)


## The comfort of the best home. Kept up to date as buildings change.
func get_best_comfort() -> int:
	return _best_comfort


func to_data() -> Array:
	return _structures.values().map(func(structure: Structure) -> Dictionary:
		var entry := {"id": structure.id, "piece": structure.definition.id, "place": structure.transform}
		if structure.contents:
			entry["contents"] = structure.contents.to_data()
		if structure.furnace:
			entry["furnace"] = structure.furnace.to_data()
		return entry)


func load_data(data: Array) -> void:
	for entry: Dictionary in data:
		var piece := StringName(entry["piece"])
		if Definitions.pieces.has(piece):
			var structure := _add(entry["id"], Definitions.pieces[piece], entry["place"])
			if structure.contents:
				structure.contents.load_data(entry.get("contents", []))
			if structure.furnace:
				structure.furnace.load_data(entry.get("furnace", {}))
		else:
			push_warning("Skipping a saved building of unknown kind %s" % piece)
	_update_comfort()


func _update_comfort() -> void:
	_best_comfort = 0
	for structure: Structure in _structures.values():
		if structure.definition.id == &"hearth":
			_best_comfort = maxi(_best_comfort, get_comfort(structure.position))
	changed.emit()


func _add(id: int, piece: BuildPieceDefinition, place: Transform3D) -> Structure:
	var structure := Structure.create(id, piece, place)
	_structures[id] = structure
	if structure.furnace:
		structure.furnace.finished.connect(_on_smelted)
	_occupied[BuildGrid.get_key(piece, place)] = id
	add_child(structure)
	return structure


## Furnaces go on burning while the player sleeps.
func pass_time(seconds: float) -> void:
	for structure: Structure in _structures.values():
		if structure.furnace:
			structure.furnace.advance(seconds)


func _on_smelted(item: StringName) -> void:
	context.objectives.notify(StringName("craft:" + item))
	context.player.progress.gain_experience(4)


func _is_occupied(piece: BuildPieceDefinition, place: Transform3D) -> bool:
	return _occupied.has(BuildGrid.get_key(piece, place))


func _find_snapping_neighbour(point: Vector3) -> Structure:
	var nearest: Structure = null
	var best := NEIGHBOUR_RANGE
	for structure: Structure in _structures.values():
		if structure.definition.snap == BuildPieceDefinition.Snap.FREE:
			continue
		var distance := structure.position.distance_to(point)
		if distance < best:
			best = distance
			nearest = structure
	return nearest


## The first floor of a building rests on the highest ground beneath it.
func _get_foundation_height(aim: Vector3) -> float:
	var corner := Vector2(floorf(aim.x / BuildGrid.CELL), floorf(aim.z / BuildGrid.CELL)) * BuildGrid.CELL
	var highest := aim.y
	for offset: Vector2 in [Vector2(0.1, 0.1), Vector2(1.9, 0.1), Vector2(0.1, 1.9), Vector2(1.9, 1.9), Vector2.ONE]:
		var ground := context.world.ground_height(corner.x + offset.x, corner.y + offset.y)
		# Ignores cliffs beside the cell and ground above a cave.
		if not is_nan(ground) and absf(ground - aim.y) < 1.5:
			highest = maxf(highest, ground)
	return highest - 0.04


func _find_obstacle(piece: BuildPieceDefinition, place: Transform3D) -> String:
	if _is_occupied(piece, place):
		return "Already built here"
	if context.world.generator.is_near_shrine(place.origin.x, place.origin.z, 2.0):
		return "The shrine rejects it"
	if context.world.generator.is_settled(place.origin.x, place.origin.z, 1.0):
		return "This ground is already someone's"
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = PhysicsLayers.PLAYER | PhysicsLayers.PROPS | PhysicsLayers.PLANTS | PhysicsLayers.CREATURES
	if piece.snap == BuildPieceDefinition.Snap.FREE:
		query.collision_mask |= PhysicsLayers.STRUCTURES
	for i in piece.box_centers.size():
		var shape := BoxShape3D.new()
		shape.size = (piece.box_sizes[i] - Vector3.ONE * 0.12).max(Vector3.ONE * 0.02)
		query.shape = shape
		query.transform = place * Structure.get_box_transform(piece, i)
		query.transform.origin.y += 0.09
		var contacts := get_world_3d().direct_space_state.intersect_shape(query, 1)
		if not contacts.is_empty():
			return "A plant or rock is in the way" if contacts[0]["collider"] is PropBody else "Something is in the way"
	return ""
