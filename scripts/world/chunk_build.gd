class_name ChunkBuild
extends RefCounted
## Everything needed to show one chunk, computed on a worker thread.
## Creating nodes and rendering resources from it is left to ChunkView.

const WATER_HEIGHT: float = ChunkData.SEA_LEVEL - 0.25

class Batch:
	var prop_id: StringName
	var variant: int
	var count: int
	## Twelve floats per instance, in the layout MultiMesh.buffer expects.
	var buffer: PackedFloat32Array

var coord: Vector2i
var version: int
var surface: TerrainMesher.Result
var faces: PackedVector3Array
var water_vertices := PackedVector3Array()
var batches: Array[Batch] = []


static func create(chunks: Array[ChunkData], library: PropLibrary, new_version: int) -> ChunkBuild:
	var build := ChunkBuild.new()
	var center := chunks[4]
	build.coord = center.coord
	build.version = new_version
	build.surface = TerrainMesher.build(chunks)
	build.faces = build.surface.to_faces()
	build._add_water(chunks)
	build._batch_props(center, library)
	return build


func _add_water(chunks: Array[ChunkData]) -> void:
	for z in ChunkData.SIZE:
		for x in ChunkData.SIZE:
			if (_is_water(chunks, x, z) or _is_water(chunks, x + 1, z)
					or _is_water(chunks, x, z + 1) or _is_water(chunks, x + 1, z + 1)):
				var a := Vector3(x, WATER_HEIGHT, z)
				var b := a + Vector3(1, 0, 0)
				var c := a + Vector3(1, 0, 1)
				var d := a + Vector3(0, 0, 1)
				water_vertices.append_array([a, b, c, a, c, d])


static func _is_water(chunks: Array[ChunkData], x: int, z: int) -> bool:
	var chunk := chunks[4 + (1 if x >= 16 else 0) + (3 if z >= 16 else 0)]
	return chunk.water[(z & 15) * ChunkData.SIZE + (x & 15)] == 1


func _batch_props(chunk: ChunkData, library: PropLibrary) -> void:
	var origin := Vector3(chunk.coord.x, 0, chunk.coord.y) * ChunkData.SIZE
	var grouped: Dictionary[StringName, Dictionary] = {}
	for prop: PlacedProp in chunk.props:
		_group(grouped, library, prop.definition.id, prop.variant, prop.transform)
	for id: StringName in chunk.decorations:
		var places := chunk.decorations[id]
		for i in places.size():
			_group(grouped, library, id, i, places[i])

	for id: StringName in grouped:
		for variant: int in grouped[id]:
			var batch := Batch.new()
			batch.prop_id = id
			batch.variant = variant
			var places: Array = grouped[id][variant]
			batch.count = places.size()
			var local := library.get_variant(id, variant).local
			for place: Transform3D in places:
				place.origin -= origin
				var t := place * local
				batch.buffer.append_array([
					t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x,
					t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
					t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
			batches.append(batch)


func _group(grouped: Dictionary[StringName, Dictionary], library: PropLibrary,
		id: StringName, number: int, place: Transform3D) -> void:
	var variant := number % library.variant_count(id)
	if not grouped.has(id):
		grouped[id] = {}
	if not grouped[id].has(variant):
		grouped[id][variant] = []
	grouped[id][variant].append(place)
