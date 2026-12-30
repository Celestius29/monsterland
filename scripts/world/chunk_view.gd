class_name ChunkView
extends Node3D
## Shows one chunk and, while the player is near, provides its collision.

const TINT_NAMES: Array[StringName] = [&"tint_00", &"tint_10", &"tint_01", &"tint_11"]
## Measured to the middle of the chunk.
const GRASS_DETAIL_DISTANCE: float = 26.0
const GRASS_DISTANCE: float = 82.0

var version: int = -1

var _ground := MeshInstance3D.new()
var _water: MeshInstance3D
var _batches: Array[MultiMeshInstance3D] = []
var _faces: PackedVector3Array
var _body: StaticBody3D
var _prop_bodies: Array[PropBody] = []


func _init(coord: Vector2i) -> void:
	name = "Chunk_%d_%d" % [coord.x, coord.y]
	position = Vector3(coord.x, 0, coord.y) * ChunkData.SIZE
	add_child(_ground)


func apply(build: ChunkBuild, chunk: ChunkData, materials: WorldMaterials, library: PropLibrary) -> void:
	version = build.version
	var mesh := ArrayMesh.new()
	if not build.surface.indices.is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, build.surface.to_arrays(), [], {},
				Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		mesh.surface_set_material(0, materials.ground)
	_ground.mesh = mesh
	apply_tint(_ground, chunk.grass_colors)
	_faces = build.faces
	_apply_water(build, materials)
	_apply_batches(build, chunk, library)
	if has_collision():
		set_collision_enabled(false, chunk)
		set_collision_enabled(true, chunk)


func has_collision() -> bool:
	return _body != null


func set_collision_enabled(should_enable: bool, chunk: ChunkData) -> void:
	if should_enable == has_collision():
		return
	if not should_enable:
		# Freed at once, so that ground which was dug away stops blocking right now.
		_body.free()
		_body = null
		for body: PropBody in _prop_bodies:
			body.free()
		_prop_bodies.clear()
		return

	_body = StaticBody3D.new()
	_body.collision_layer = PhysicsLayers.WORLD
	_body.collision_mask = 0
	if not _faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(_faces)
		var collider := CollisionShape3D.new()
		collider.shape = shape
		_body.add_child(collider)
	add_child(_body)
	for prop: PlacedProp in chunk.props:
		var body := PropBody.create(prop)
		body.position -= position
		add_child(body)
		_prop_bodies.append(body)


func _apply_water(build: ChunkBuild, materials: WorldMaterials) -> void:
	if build.water_vertices.is_empty():
		return
	if not _water:
		_water = MeshInstance3D.new()
		_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_water)
	var normals := PackedVector3Array()
	normals.resize(build.water_vertices.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = build.water_vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, materials.water)
	_water.mesh = mesh


func _apply_batches(build: ChunkBuild, chunk: ChunkData, library: PropLibrary) -> void:
	for batch: MultiMeshInstance3D in _batches:
		batch.queue_free()
	_batches.clear()
	for batch: ChunkBuild.Batch in build.batches:
		var definition := Definitions.props[batch.prop_id]
		var instance := _add_batch(batch, library.get_variant(batch.prop_id, batch.variant).mesh)
		if batch.prop_id == &"grass":
			instance.visibility_range_end = GRASS_DETAIL_DISTANCE
			var far := _add_batch(batch, library.distant_grass)
			far.visibility_range_begin = GRASS_DETAIL_DISTANCE
			far.visibility_range_end = GRASS_DISTANCE
			for tufts: MultiMeshInstance3D in [instance, far]:
				tufts.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				apply_tint(tufts, chunk.grass_colors)
			continue
		if definition.visible_distance > 0.0:
			# Distance is measured to the chunk, so allow for its half diagonal.
			instance.visibility_range_end = definition.visible_distance + 12.0
		if not definition.casts_shadow:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_batch(batch: ChunkBuild.Batch, mesh: Mesh) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = batch.count
	multimesh.buffer = batch.buffer
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	add_child(instance)
	_batches.append(instance)
	return instance


static func apply_tint(instance: GeometryInstance3D, colors: PackedColorArray) -> void:
	for i in 4:
		instance.set_instance_shader_parameter(TINT_NAMES[i], colors[i])
