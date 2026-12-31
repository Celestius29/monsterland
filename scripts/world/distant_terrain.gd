class_name DistantTerrain
extends Node3D
## Coarse terrain and flat trees out to the horizon. Shaders cut it away where the
## detailed chunks are shown.

const TILE: int = 128
const STEP: int = 8
const POINTS: int = TILE / STEP + 1
const REACH: int = 8
## Sunk slightly so coarse slopes do not poke through detailed ones at the border.
const SINK: float = 1.0
const TREE_REACH: int = 4

class Tile:
	var coord: Vector2i
	var arrays: Array
	var has_water: bool
	var water_color: Color
	var grass_colors: PackedColorArray
	var trees: Dictionary[StringName, PackedFloat32Array] = {}

var world: TerrainWorld

var _tiles: Dictionary[Vector2i, Node3D] = {}
var _pending: Dictionary[Vector2i, bool] = {}
var _jobs := JobQueue.new(3)
var _center := Vector2i(1 << 30, 0)
var _tree_meshes: Dictionary[StringName, Mesh] = {}
var _shown_radius: float = 0.0


func _process(delta: float) -> void:
	if not world or not world.focus:
		return
	_jobs.collect(1500)
	var focus := world.focus.global_position
	_center = Vector2i(floori(focus.x / TILE), floori(focus.z / TILE))
	_request_tiles()
	# Retreat at once so no gap opens, but advance gently.
	var radius := world.get_shown_radius()
	_shown_radius = radius if radius < _shown_radius else move_toward(_shown_radius, radius, delta * 60.0)
	RenderingServer.global_shader_parameter_set(&"near_area", Vector3(focus.x, focus.z, _shown_radius))


func _exit_tree() -> void:
	_jobs.cancel_all()


func _request_tiles() -> void:
	for ring in REACH + 1:
		for z in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var coord := _center + Vector2i(x, z)
				if _tiles.has(coord) or _pending.has(coord):
					continue
				if not _jobs.has_room():
					return
				_pending[coord] = true
				_jobs.add(_build.bind(world.generator, coord, ring <= TREE_REACH), _on_built)
	for coord: Vector2i in _tiles.keys():
		if maxi(absi(coord.x - _center.x), absi(coord.y - _center.y)) > REACH + 1:
			_tiles[coord].queue_free()
			_tiles.erase(coord)


## Runs on a worker thread.
static func _build(generator: TerrainGenerator, coord: Vector2i, with_trees: bool) -> Tile:
	var tile := Tile.new()
	tile.coord = coord
	var origin := Vector2(coord) * TILE
	var side := POINTS + 2
	var heights := PackedFloat32Array()
	var biomes: Array[BiomeDefinition] = []
	for z in side:
		for x in side:
			var column := generator.sample(origin.x + (x - 1) * STEP, origin.y + (z - 1) * STEP)
			heights.append(column.height)
			biomes.append(column.biome)

	var result := TerrainMesher.Result.new()
	for z in POINTS:
		for x in POINTS:
			var i := (z + 1) * side + x + 1
			var slope := Vector2(heights[i + 1] - heights[i - 1], heights[i + side] - heights[i - side]) / (2.0 * STEP)
			result.vertices.append(Vector3(x * STEP, heights[i] - SINK, z * STEP))
			result.normals.append(Vector3(-slope.x, 1.0, -slope.y).normalized())
			var material := generator.surface_material(origin.x + x * STEP, origin.y + z * STEP,
					heights[i], slope.length(), biomes[i])
			var weights := PackedByteArray([0, 0, 0, 0, 0, 0, 0, 0])
			weights[material] = 255
			result.colors.append(Color8(weights[0], weights[1], weights[2], weights[3]))
			result.custom.append_array(weights.slice(4))
			result.uvs.append(Vector2.ONE)
			tile.has_water = tile.has_water or heights[i] < ChunkData.SEA_LEVEL
	for z in POINTS - 1:
		for x in POINTS - 1:
			var i := z * POINTS + x
			result.indices.append_array([i, i + 1, i + POINTS, i + 1, i + POINTS + 1, i + POINTS])
	tile.arrays = result.to_arrays()
	if tile.has_water:
		tile.water_color = generator.get_water_colors(Rect2(origin + Vector2.ONE * TILE * 0.5, Vector2.ZERO))[0]
	tile.grass_colors = generator.get_grass_colors(Rect2(origin, Vector2(TILE, TILE)))

	if with_trees:
		for tree: PlacedProp in generator.get_trees(Rect2(origin, Vector2(TILE, TILE))):
			if not tile.trees.has(tree.definition.id):
				tile.trees[tree.definition.id] = PackedFloat32Array()
			var b := tree.transform.basis
			var o := tree.transform.origin
			tile.trees[tree.definition.id].append_array([
				b.x.x, b.y.x, b.z.x, o.x - origin.x,
				b.x.y, b.y.y, b.z.y, o.y - SINK * 0.5,
				b.x.z, b.y.z, b.z.z, o.z - origin.y])
	return tile


func _on_built(tile: Tile) -> void:
	_pending.erase(tile.coord)
	var node := Node3D.new()
	node.position = Vector3(tile.coord.x, 0, tile.coord.y) * TILE
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tile.arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	mesh.surface_set_material(0, world.materials.distant_ground)
	ChunkView.apply_tint(_add_instance(node, mesh), tile.grass_colors)
	if tile.has_water:
		var plane := PlaneMesh.new()
		plane.size = Vector2(TILE, TILE)
		plane.center_offset = Vector3(TILE * 0.5, ChunkBuild.WATER_HEIGHT - 0.1, TILE * 0.5)
		plane.material = world.materials.distant_water
		_add_instance(node, plane).set_instance_shader_parameter(&"distant_tint", tile.water_color)
	for id: StringName in tile.trees:
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _get_tree_mesh(id)
		multimesh.instance_count = tile.trees[id].size() / 12
		multimesh.buffer = tile.trees[id]
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = multimesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(instance)
	add_child(node)
	_tiles[tile.coord] = node


func _add_instance(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


## Side of the square picture that a whole tree fits in.
static func card_size(tree: PropLibrary.PropVariant) -> float:
	var bounds := tree.local * tree.mesh.get_aabb()
	var reach := maxf(maxf(-bounds.position.x, bounds.end.x), maxf(-bounds.position.z, bounds.end.z))
	return maxf(bounds.end.y, reach * 2.0) * 1.03


func _get_tree_mesh(id: StringName) -> Mesh:
	if _tree_meshes.has(id):
		return _tree_meshes[id]
	var material := WorldMaterials.make_shader_material("distant_tree")
	material.set_shader_parameter(&"card", load("res://assets/textures/foliage/distant_%s.png" % id))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size := card_size(world.library.get_variant(id, 0))
	var half := size * 0.5
	for i in 2:
		var turn := Basis(Vector3.UP, i * PI / 2.0)
		var corners := [Vector3(-half, 0, 0), Vector3(half, 0, 0), Vector3(half, size, 0), Vector3(-half, size, 0)]
		var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for corner: int in [0, 2, 1, 0, 3, 2]:
			tool.set_uv(uvs[corner])
			tool.set_normal(Vector3.UP)
			tool.add_vertex(turn * corners[corner])
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	_tree_meshes[id] = mesh
	return mesh
