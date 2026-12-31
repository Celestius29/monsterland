class_name SettledPlace
extends Node3D
## A camp or hamlet in the world: its buildings, its people, and the ways between them.

## Small things are not drawn from farther away than this.
const SMALL_THINGS_SEEN: float = 110.0
const SMALL: float = 4.0

var context: GameContext
var site: WorldSite
var people: Array[Npc] = []

var _ways := AStar3D.new()
var _numbers: Dictionary[StringName, int] = {}
## Spot to the person who is there or on the way.
var _taken: Dictionary[StringName, Npc] = {}


func setup(new_context: GameContext, new_site: WorldSite) -> void:
	context = new_context
	site = new_site
	var plan := site.definition
	name = String(plan.id)
	for i in plan.pieces.size():
		var piece: BuildPieceDefinition = Definitions.pieces[plan.pieces[i]]
		var structure := Structure.create(-1 - i, piece, site.place * plan.piece_places[i])
		structure.is_kept = true
		add_child(structure)
		context.settlement.add_kept(structure)
		_limit_sight(structure)
		if piece.station == &"waystone":
			context.landmarks.adopt(structure)
		elif piece.station == &"target":
			TrainingPost.create(structure, context)
	for plant: StringName in plan.plants:
		_plant(plant, plan.plants[plant])
	for spot: StringName in plan.spots:
		_numbers[spot] = _numbers.size()
		_ways.add_point(_numbers[spot], get_spot(spot).origin)
	for link: String in plan.links:
		_ways.connect_points(_numbers[StringName(link.get_slice(" ", 0))], _numbers[StringName(link.get_slice(" ", 1))])
	for definition: NpcDefinition in Definitions.people.values():
		if definition.place == plan.id:
			var person := Npc.create(definition, self, context)
			people.append(person)
			add_child(person)


func has_spot(spot: StringName) -> bool:
	return _numbers.has(spot)


func get_spot(spot: StringName) -> Transform3D:
	return site.place * site.definition.spots[spot]


## The points to pass on the way from a position to a spot.
func find_way(from: Vector3, spot: StringName) -> PackedVector3Array:
	var way := _ways.get_point_path(_ways.get_closest_point(from), _numbers[spot])
	# Skips the first point if the second is no farther away, so nobody walks back first.
	if way.size() > 1 and from.distance_to(way[1]) <= way[0].distance_to(way[1]) + 0.3:
		way.remove_at(0)
	return way


func is_free(spot: StringName, person: Npc) -> bool:
	return not _taken.has(spot) or _taken[spot] == person or not is_instance_valid(_taken[spot])


func take(spot: StringName, person: Npc) -> void:
	for other: StringName in _taken.keys():
		if _taken[other] == person:
			_taken.erase(other)
	_taken[spot] = person


func get_person(id: StringName) -> Npc:
	for person: Npc in people:
		if person.definition.id == id:
			return person
	return null


## The middle of the place, on the ground.
func global_place() -> Vector3:
	return site.place.origin


func get_distance(point: Vector3) -> float:
	return site.get_distance(point.x, point.z)


## A field or a garden bed, drawn in one go.
func _plant(plant: StringName, places: Array) -> void:
	var model: Node3D = (load("res://assets/models/food/plant_%s.glb" % plant) as PackedScene).instantiate()
	ItemMaterials.apply(model)
	for node: Node in model.find_children("*", "MeshInstance3D"):
		var part := node as MeshInstance3D
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part.mesh.duplicate()
		for surface in many.mesh.get_surface_count():
			many.mesh.surface_set_material(surface, part.get_active_material(surface))
		many.instance_count = places.size()
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		for i in places.size():
			many.set_instance_transform(i, site.place * (places[i] as Transform3D))
		shown.visibility_range_end = 130.0
		add_child(shown)
	model.free()


func _limit_sight(structure: Structure) -> void:
	for node: Node in structure.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.get_aabb().size.length() < SMALL:
			mesh.visibility_range_end = SMALL_THINGS_SEEN
			mesh.visibility_range_end_margin = 10.0
