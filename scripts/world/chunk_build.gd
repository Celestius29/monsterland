class_name ChunkBuild
extends RefCounted
## Everything needed to show one chunk, computed on a worker thread.
## Creating nodes and rendering resources from it is left to ChunkView.

const WATER_HEIGHT: float = ChunkData.SEA_LEVEL - 0.25
## Metres of water in which waves reach their full height.
const FULL_DEPTH: float = 4.0
const FALL_ROWS: int = 8
const BROOK_COLUMNS: int = 4
## How far the ribbon runs on under the bank, so that no gap shows.
const BROOK_OVERLAP: float = 0.4
const DEFAULT_WATER := Color(0.10, 0.22, 0.17, 0.27)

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
var water_state := PackedColorArray()
var water_colors := PackedByteArray()
## Brooks: a ribbon each, with its indices.
var brook_vertices := PackedVector3Array()
var brook_normals := PackedVector3Array()
var brook_uvs := PackedVector2Array()
var brook_state := PackedColorArray()
var brook_colors := PackedByteArray()
var brook_indices := PackedInt32Array()
## The foot of each waterfall, with its height in w.
var falls: Array[Vector4] = []
var batches: Array[Batch] = []


static func create(chunks: Array[ChunkData], library: PropLibrary, new_version: int) -> ChunkBuild:
	var build := ChunkBuild.new()
	var center := chunks[4]
	build.coord = center.coord
	build.version = new_version
	build.surface = TerrainMesher.build(chunks)
	build.faces = build.surface.to_faces()
	build._add_water(chunks)
	build._add_brooks(chunks)
	build._batch_props(center, library)
	return build


## The surface of still and flowing water. What each corner knows is explained in
## water.gdshader.
func _add_water(chunks: Array[ChunkData]) -> void:
	var center := chunks[4]
	var is_colored := not center.water_colors.is_empty()
	for z in ChunkData.SIZE:
		for x in ChunkData.SIZE:
			if (_is_water(chunks, x, z) or _is_water(chunks, x + 1, z)
					or _is_water(chunks, x, z + 1) or _is_water(chunks, x + 1, z + 1)):
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var at := corner + Vector2i(x, z)
					var current := center.get_current(at.x, at.y)
					var deepness := (WATER_HEIGHT - _get_top(chunks, at.x, at.y)) / FULL_DEPTH
					water_vertices.append(Vector3(at.x, WATER_HEIGHT, at.y))
					water_state.append(Color(current.x * 0.5 + 0.5, current.y * 0.5 + 0.5, center.get_openness(at.x, at.y), clampf(deepness, 0.0, 1.0)))
					var share := Vector2(at) / ChunkData.SIZE
					var color := center.water_colors[0].lerp(center.water_colors[1], share.x).lerp(
							center.water_colors[2].lerp(center.water_colors[3], share.x), share.y) if is_colored else DEFAULT_WATER
					water_colors.append_array([color.r8, color.g8, color.b8, color.a8])


## Lays a ribbon over every piece of brook that begins in this chunk. What it knows is
## explained in brook.gdshader.
func _add_brooks(chunks: Array[ChunkData]) -> void:
	var center := chunks[4]
	var origin := Vector3(coord.x, 0, coord.y) * ChunkData.SIZE
	for reach: Brooks.Reach in center.brooks:
		var brook := reach.brook
		for i: int in reach.pieces:
			if ChunkData.coord_at(brook.points[i]) != coord:
				continue
			var from := brook.points[i] - origin
			var to := brook.points[i + 1] - origin
			var churn := maxf(_get_churn(brook, i), 0.0)
			var next_churn := _get_churn(brook, i + 1)
			if i in brook.falls:
				var drop := from.y - to.y
				falls.append(Vector4(brook.points[i + 1].x, brook.points[i + 1].y, brook.points[i + 1].z, drop))
				for row in FALL_ROWS + 1:
					var share := float(row) / FALL_ROWS
					var at := from.lerp(to, share)
					# Thrown clear of the ledge before it drops.
					at.y = from.y - drop * share * share
					var lean := atan(2.0 * drop * share)
					_add_row(chunks, brook, i, share, at, lean, i + drop * share, smoothstep(0.0, 0.35, share), share * share, row > 0)
				continue
			for end in 2:
				var slope := brook.get_slope(i + end)
				_add_row(chunks, brook, i, end, to if end else from, atan(slope), i + end, smoothstep(0.22, 0.85, slope),
						next_churn if end else churn, end == 1)


## Water stays white for a few metres below a fall.
static func _get_churn(brook: Brooks.Brook, i: int) -> float:
	var most := 0.0
	for fall: int in brook.falls:
		if i > fall:
			most = maxf(most, 1.0 - (i - fall - 1) / 6.0)
	return most


func _add_row(chunks: Array[ChunkData], brook: Brooks.Brook, i: int, share: float, at: Vector3,
		lean: float, along: float, steep: float, churn: float, is_joined: bool) -> void:
	var way := brook.get_way(i).lerp(brook.get_way(i + 1), share).normalized()
	var side := Vector3(-way.z, 0, way.x)
	var normal := (Vector3.UP * cos(lean) + way * sin(lean)).normalized()
	var width := lerpf(brook.half_widths[i], brook.half_widths[i + 1], share) + BROOK_OVERLAP * (1.0 - steep)
	var center := chunks[4]
	# Where the bed was dug away, the water lies lower.
	var ground := _get_top(chunks, clampi(floori(at.x), 0, 31), clampi(floori(at.z), 0, 31))
	if steep < 0.5 and at.y - ground > 2.6:
		at.y = ground + 1.3
	var color := center.water_colors[0] if not center.water_colors.is_empty() else DEFAULT_WATER
	var first := brook_vertices.size()
	for column in BROOK_COLUMNS + 1:
		var across := lerpf(-1.0, 1.0, float(column) / BROOK_COLUMNS)
		brook_vertices.append(at + side * across * width)
		brook_normals.append(normal)
		brook_uvs.append(Vector2(across * width, along))
		brook_state.append(Color(steep, churn, 1.0 - absf(across)))
		brook_colors.append_array([color.r8, color.g8, color.b8, color.a8])
	if not is_joined:
		return
	for column in BROOK_COLUMNS:
		var near := first + column
		var far := near - BROOK_COLUMNS - 1
		brook_indices.append_array([far, far + 1, near + 1, far, near + 1, near])


static func _get_top(chunks: Array[ChunkData], x: int, z: int) -> int:
	var chunk := chunks[4 + (1 if x >= 16 else 0) + (3 if z >= 16 else 0)]
	return chunk.tops[(z & 15) * ChunkData.SIZE + (x & 15)]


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
