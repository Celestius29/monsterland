class_name TerrainWorld
extends Node3D
## The ground, water and plants around the focus. Streams chunks in and out and is
## the only place that changes terrain.

signal terrain_changed(center: Vector3, radius: float)
signal prop_removed(prop: PlacedProp)

const COLLISION_RADIUS: int = 3
const APPLY_BUDGET_USEC: int = 3500

class Chunk:
	var data: ChunkData
	var view: ChunkView
	var version: int = 0
	var requested_version: int = -1

var generator: TerrainGenerator
var storage: WorldStorage
var materials: WorldMaterials
var library: PropLibrary
## The node that chunks are loaded around.
var focus: Node3D
var view_distance: int = 9:
	set(value):
		view_distance = clampi(value, 4, 20)
		_rebuild_offsets()

## Plants that were picked grow back as the days pass.
var today: int = 1:
	set(value):
		if today != value:
			today = value
			_regrow()

var _chunks: Dictionary[Vector2i, Chunk] = {}
var _pending: Dictionary[Vector2i, bool] = {}
var _offsets: Array[Vector2i] = []
var _center := Vector2i(1 << 30, 0)
var _is_settled: bool = false
var _jobs: JobQueue


func setup(world_seed: int, world_folder: String, version: int = TerrainGenerator.LATEST_VERSION) -> void:
	Definitions.load_all()
	materials = WorldMaterials.new()
	library = PropLibrary.new(materials)
	generator = TerrainGenerator.new(world_seed, version)
	storage = WorldStorage.new(world_folder)
	_jobs = JobQueue.new(clampi(OS.get_processor_count() - 3, 2, 12))
	_rebuild_offsets()


func _process(_delta: float) -> void:
	if not generator or not focus:
		return
	_jobs.collect(APPLY_BUDGET_USEC)
	var center := ChunkData.coord_at(focus.global_position)
	if center != _center:
		_center = center
		_is_settled = false
		_unload_distant()
		_update_collision()
	if not _is_settled:
		_schedule()
	RenderingServer.global_shader_parameter_set(&"player_position", focus.global_position)


func _exit_tree() -> void:
	if _jobs:
		_jobs.cancel_all()


# --- Queries ---

## True once the ground around a point can be stood on.
func is_ready_at(point: Vector3) -> bool:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(point))
	return chunk != null and chunk.view != null and chunk.view.has_collision()


## Share of chunks within `radius` that are visible, from 0 to 1.
func get_load_progress(radius: int) -> float:
	var total := 0
	var shown := 0
	for offset: Vector2i in _offsets:
		if offset.length() <= radius:
			total += 1
			var chunk: Chunk = _chunks.get(_center + offset)
			if chunk and chunk.view:
				shown += 1
	return float(shown) / maxf(total, 1.0)


## Distance to which every chunk is shown. Distant scenery starts there.
func get_shown_radius() -> float:
	for offset: Vector2i in _offsets:
		var chunk: Chunk = _chunks.get(_center + offset)
		if not chunk or not chunk.view:
			return maxf((offset.length() - 1.5) * ChunkData.SIZE, 0.0)
	return (view_distance - 1.0) * ChunkData.SIZE


func is_solid(point: Vector3i) -> bool:
	return _get_sample(point) >= ChunkData.SURFACE


func material_at(point: Vector3) -> TerrainMaterial.Id:
	var sample := Vector3i(point.round())
	var chunk: Chunk = _chunks.get(ChunkData.coord_of(sample))
	if not chunk or sample.y < 0 or sample.y >= ChunkData.HEIGHT:
		return TerrainMaterial.Id.DIRT
	return chunk.data.materials[_index(sample)] as TerrainMaterial.Id


func is_in_water(point: Vector3) -> bool:
	if point.y >= ChunkBuild.WATER_HEIGHT:
		return false
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(point))
	if not chunk:
		return false
	var x := floori(point.x) & 15
	var z := floori(point.z) & 15
	# Tunnels under a lake are dry: only the space above its bed holds water.
	return (chunk.data.water[z * ChunkData.SIZE + x] == 1
			and point.y > chunk.data.tops[z * ChunkData.SIZE + x] - 1.5)


func has_water(x: float, z: float) -> bool:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(Vector3(x, 0, z)))
	return chunk != null and chunk.data.water[(floori(z) & 15) * ChunkData.SIZE + (floori(x) & 15)] == 1


## Which way the water runs at a point, and how fast from 0 to 1.
func get_current(x: float, z: float) -> Vector2:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(Vector3(x, 0, z)))
	return chunk.data.get_current(floori(x) & 15, floori(z) & 15) if chunk else Vector2.ZERO


## From 0 for ponds and rivers to 1 for the open sea.
func get_openness(x: float, z: float) -> float:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(Vector3(x, 0, z)))
	return chunk.data.get_openness(floori(x) & 15, floori(z) & 15) if chunk else 0.0


## The colour of the water at a point. Alpha is how far one sees through it, in twelfths
## of 12 m.
func get_water_color(point: Vector3) -> Color:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(point))
	return chunk.data.water_colors[0] if chunk and not chunk.data.water_colors.is_empty() else ChunkBuild.DEFAULT_WATER


## Height of a brook's surface at a point, or NAN where there is none.
func get_brook_level(x: float, z: float) -> float:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(Vector3(x, 0, z)))
	if not chunk or chunk.data.brooks.is_empty():
		return NAN
	var contact := Brooks.find_contact(chunk.data.brooks, x, z)
	return contact.level if contact and contact.is_wet() else NAN


func get_brooks_at(point: Vector3) -> Array[Brooks.Reach]:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(point))
	return chunk.data.brooks if chunk else ([] as Array[Brooks.Reach])


## Highest ground at a point, or NAN if its chunk is not loaded.
func ground_height(x: float, z: float) -> float:
	var chunk: Chunk = _chunks.get(ChunkData.coord_at(Vector3(x, 0, z)))
	if not chunk:
		return NAN
	var column := (floori(z) & 15) * ChunkData.SIZE + (floori(x) & 15)
	var top := chunk.data.tops[column]
	var solid := chunk.data.density[top * ChunkData.AREA + column] - ChunkData.SURFACE
	var open := ChunkData.SURFACE - chunk.data.density[(top + 1) * ChunkData.AREA + column]
	return top + solid / maxf(solid + open, 1.0)


func get_props_near(point: Vector3, radius: float) -> Array[PlacedProp]:
	var found: Array[PlacedProp] = []
	var first := ChunkData.coord_at(point - Vector3(radius, 0, radius))
	var last := ChunkData.coord_at(point + Vector3(radius, 0, radius))
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var chunk: Chunk = _chunks.get(Vector2i(x, z))
			if not chunk:
				continue
			for prop: PlacedProp in chunk.data.props:
				if prop.transform.origin.distance_to(point) <= radius:
					found.append(prop)
	return found


# --- Changes ---

## True if digging or raising ground here would uproot something or touch the arena.
func is_protected(center: Vector3, radius: float) -> bool:
	if generator.is_near_shrine(center.x, center.z, radius + 1.0) or generator.is_settled(center.x, center.z, radius):
		return true
	if center.y - radius < 3.0:
		return true
	return not get_props_near(center, radius + 0.6).is_empty()


## Removes a ball of ground. Returns the material at its centre-most solid sample
## and how much ground was removed, in cubic metres.
func dig(center: Vector3, radius: float) -> Dictionary:
	var removed := 0.0
	var nearest := INF
	var material := TerrainMaterial.Id.DIRT
	var edits: Dictionary[Vector3i, int] = {}
	for point: Vector3i in _samples_in_ball(center, radius + 2.0):
		var before := _get_sample(point)
		var distance := Vector3(point).distance_to(center)
		var after := mini(before, ChunkData.encode_density(distance - radius))
		if after == before:
			continue
		if before >= ChunkData.SURFACE:
			removed += float(before - maxi(after, ChunkData.SURFACE)) / (255 - ChunkData.SURFACE)
			if distance < nearest:
				nearest = distance
				material = material_at(point)
		edits[point] = after | (material_at(point) << 8)
	_apply_edits(edits, center, radius)
	return {"volume": removed, "material": material}


## Adds a ball of ground made of `material`.
func raise(center: Vector3, radius: float, material: TerrainMaterial.Id) -> void:
	var edits: Dictionary[Vector3i, int] = {}
	for point: Vector3i in _samples_in_ball(center, radius + 2.0):
		var before := _get_sample(point)
		var after := maxi(before, ChunkData.encode_density(radius - Vector3(point).distance_to(center)))
		if after != before:
			var kind := material if before < ChunkData.SURFACE else material_at(point)
			edits[point] = after | (kind << 8)
	_apply_edits(edits, center, radius)


func remove_prop(prop: PlacedProp) -> void:
	var coord := ChunkData.coord_at(prop.transform.origin)
	var chunk: Chunk = _chunks.get(coord)
	if not chunk or not chunk.data.props.has(prop):
		return
	chunk.data.props = chunk.data.props.filter(func(other: PlacedProp) -> bool: return other != prop)
	if prop.definition.regrows_after > 0:
		chunk.data.resting.append(prop)
		if not prop.definition.picked_form.is_empty():
			chunk.data.props.append(_make_picked(prop))
	var changes := storage.get_changes(coord)
	changes.removed_props[prop.id] = today
	changes.is_dirty = true
	_mark_for_rebuild(coord)
	prop_removed.emit(prop)


## Removes small plants around a point for good, so none grow through a floor.
func clear_decorations(center: Vector3, radius: float) -> void:
	var first := ChunkData.coord_at(center - Vector3(radius, 0, radius))
	var last := ChunkData.coord_at(center + Vector3(radius, 0, radius))
	for z in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var chunk: Chunk = _chunks.get(Vector2i(x, z))
			if not chunk:
				continue
			var changes := storage.get_changes(Vector2i(x, z))
			changes.clearings = changes.clearings.duplicate()
			changes.clearings.append(Vector3(center.x, center.z, radius))
			changes.is_dirty = true
			_apply_clearings(chunk.data, changes.clearings)
			_mark_for_rebuild(Vector2i(x, z))


# --- Internals ---

func _regrow() -> void:
	for coord: Vector2i in _chunks:
		var data := _chunks[coord].data
		if data.resting.is_empty():
			continue
		var changes := storage.get_changes(coord)
		var due := data.resting.filter(func(prop: PlacedProp) -> bool: return _is_due(prop, changes, today) and not _is_disturbed(prop, changes))
		if due.is_empty():
			continue
		var ids := due.map(func(prop: PlacedProp) -> int: return prop.id)
		var props := data.props.filter(func(prop: PlacedProp) -> bool: return prop.id not in ids)
		props.append_array(due)
		data.props = props
		data.resting = data.resting.filter(func(prop: PlacedProp) -> bool: return prop.id not in ids)
		_mark_for_rebuild(coord)


static func _is_due(prop: PlacedProp, changes: WorldStorage.Changes, day: int) -> bool:
	return day - changes.removed_props[prop.id] >= prop.definition.regrows_after


## Nothing comes back where the ground was dug up, or where someone has built.
static func _is_disturbed(prop: PlacedProp, changes: WorldStorage.Changes) -> bool:
	var at := prop.transform.origin
	for clearing: Vector3 in changes.clearings:
		if Vector2(at.x, at.z).distance_to(Vector2(clearing.x, clearing.y)) < clearing.z:
			return true
	var column := (floori(at.z) & 15) * ChunkData.SIZE + (floori(at.x) & 15)
	return changes.samples.keys().any(func(index: int) -> bool: return index % ChunkData.AREA == column)


static func _make_picked(prop: PlacedProp) -> PlacedProp:
	var picked := PlacedProp.new()
	picked.id = prop.id
	picked.definition = Definitions.props[prop.definition.picked_form]
	picked.variant = prop.variant
	picked.transform = prop.transform
	return picked


## Leaves out what is gone for good, and sorts out what is growing back.
static func _apply_removals(data: ChunkData, changes: WorldStorage.Changes, day: int) -> void:
	var kept: Array[PlacedProp] = []
	for prop: PlacedProp in data.props:
		if not changes.removed_props.has(prop.id):
			kept.append(prop)
		elif prop.definition.regrows_after > 0 and not _is_disturbed(prop, changes):
			if _is_due(prop, changes, day):
				kept.append(prop)
				continue
			data.resting.append(prop)
			if not prop.definition.picked_form.is_empty():
				kept.append(_make_picked(prop))
	data.props = kept


func _index(point: Vector3i) -> int:
	return ChunkData.index_of(point.x & 15, point.y, point.z & 15)


func _get_sample(point: Vector3i) -> int:
	if point.y < 0:
		return 255
	if point.y >= ChunkData.HEIGHT:
		return 0
	var chunk: Chunk = _chunks.get(ChunkData.coord_of(point))
	return chunk.data.density[_index(point)] if chunk else 255


func _samples_in_ball(center: Vector3, radius: float) -> Array[Vector3i]:
	var points: Array[Vector3i] = []
	var low := Vector3i((center - Vector3.ONE * radius).ceil())
	var high := Vector3i((center + Vector3.ONE * radius).floor())
	for y in range(maxi(low.y, 1), mini(high.y, ChunkData.HEIGHT - 2) + 1):
		for z in range(low.z, high.z + 1):
			for x in range(low.x, high.x + 1):
				if Vector3(x, y, z).distance_squared_to(center) <= radius * radius:
					points.append(Vector3i(x, y, z))
	return points


func _apply_edits(edits: Dictionary[Vector3i, int], center: Vector3, radius: float) -> void:
	var by_chunk: Dictionary[Vector2i, Array] = {}
	for point: Vector3i in edits:
		var coord := ChunkData.coord_of(point)
		if not by_chunk.has(coord):
			by_chunk[coord] = []
		by_chunk[coord].append(point)
	var to_rebuild: Dictionary[Vector2i, bool] = {}
	for coord: Vector2i in by_chunk:
		var chunk: Chunk = _chunks.get(coord)
		if not chunk:
			continue
		# Worker threads may still be reading the old arrays, so replace them.
		chunk.data.density = chunk.data.density.duplicate()
		chunk.data.materials = chunk.data.materials.duplicate()
		chunk.data.tops = chunk.data.tops.duplicate()
		var changes := storage.get_changes(coord)
		for point: Vector3i in by_chunk[coord]:
			var index := _index(point)
			chunk.data.density[index] = edits[point] & 255
			chunk.data.materials[index] = edits[point] >> 8
			changes.samples[index] = edits[point]
			chunk.data.rebuild_top(point.x & 15, point.z & 15)
			for offset_z in [-1, 1]:
				for offset_x in [-1, 1]:
					to_rebuild[ChunkData.coord_of(point + Vector3i(offset_x, 0, offset_z))] = true
		changes.is_dirty = true
		_remove_decorations(chunk.data, center, radius + 0.4)
	for coord: Vector2i in to_rebuild:
		_mark_for_rebuild(coord)
	terrain_changed.emit(center, radius)


func _remove_decorations(data: ChunkData, center: Vector3, radius: float) -> void:
	var kept: Dictionary[StringName, Array] = {}
	for id: StringName in data.decorations:
		kept[id] = data.decorations[id].filter(func(place: Transform3D) -> bool:
			return place.origin.distance_to(center) > radius)
	data.decorations = kept


func _mark_for_rebuild(coord: Vector2i) -> void:
	if _chunks.has(coord):
		_chunks[coord].version += 1
		_is_settled = false


func _rebuild_offsets() -> void:
	_offsets.clear()
	for z in range(-view_distance, view_distance + 1):
		for x in range(-view_distance, view_distance + 1):
			if Vector2i(x, z).length() <= view_distance:
				_offsets.append(Vector2i(x, z))
	_offsets.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.length_squared() < b.length_squared())
	_is_settled = false


## Starts jobs for the nearest chunks that need them. A chunk can only be meshed
## when all eight neighbours have been generated.
func _schedule() -> void:
	var is_complete := true
	for offset: Vector2i in _offsets:
		if not _jobs.has_room():
			return
		var coord := _center + offset
		var chunk: Chunk = _chunks.get(coord)
		if chunk and chunk.requested_version == chunk.version:
			continue
		is_complete = false
		if _request_missing_around(coord) and _jobs.has_room():
			var neighbours: Array[ChunkData] = []
			for z in range(-1, 2):
				for x in range(-1, 2):
					neighbours.append(_snapshot(_chunks[coord + Vector2i(x, z)].data))
			chunk.requested_version = chunk.version
			_jobs.add(ChunkBuild.create.bind(neighbours, library, chunk.version),
					_on_chunk_built, chunk.view != null)
	_is_settled = is_complete and _jobs.is_idle()


## Returns true if a chunk and all its neighbours have been generated.
func _request_missing_around(coord: Vector2i) -> bool:
	var is_complete := true
	for z in range(-1, 2):
		for x in range(-1, 2):
			if not _chunks.has(coord + Vector2i(x, z)):
				is_complete = false
				if _jobs.has_room():
					_request_chunk(coord + Vector2i(x, z))
	return is_complete


## A shallow copy. Arrays are never changed in place once shared, only replaced,
## so the worker sees one consistent moment.
func _snapshot(data: ChunkData) -> ChunkData:
	var copy := ChunkData.new()
	copy.coord = data.coord
	copy.density = data.density
	copy.materials = data.materials
	copy.tops = data.tops
	copy.water = data.water
	copy.water_colors = data.water_colors
	copy.currents = data.currents
	copy.openness = data.openness
	copy.brooks = data.brooks
	copy.props = data.props
	copy.decorations = data.decorations
	return copy


func _request_chunk(coord: Vector2i) -> void:
	if _pending.has(coord):
		return
	_pending[coord] = true
	_jobs.add(_generate.bind(coord, storage.get_changes(coord), today), _on_chunk_generated)


## Runs on a worker thread. `changes` is not modified while the chunk is pending,
## because only loaded chunks can be edited.
func _generate(coord: Vector2i, changes: WorldStorage.Changes, day: int) -> ChunkData:
	var data := generator.generate(coord)
	if changes.is_empty():
		return data
	for index: int in changes.samples:
		data.density[index] = changes.samples[index] & 255
		data.materials[index] = changes.samples[index] >> 8
	data.rebuild_all_tops()
	_apply_removals(data, changes, day)
	if not changes.samples.is_empty():
		var edited: Dictionary[int, bool] = {}
		for index: int in changes.samples:
			edited[index % ChunkData.AREA] = true
		for id: StringName in data.decorations:
			data.decorations[id] = data.decorations[id].filter(func(place: Transform3D) -> bool:
				var column := (floori(place.origin.z) & 15) * 16 + (floori(place.origin.x) & 15)
				return not edited.has(column))
	_apply_clearings(data, changes.clearings)
	return data


static func _apply_clearings(data: ChunkData, clearings: PackedVector3Array) -> void:
	if clearings.is_empty():
		return
	var kept: Dictionary[StringName, Array] = {}
	for id: StringName in data.decorations:
		kept[id] = data.decorations[id].filter(func(place: Transform3D) -> bool:
			var at := Vector2(place.origin.x, place.origin.z)
			for clearing: Vector3 in clearings:
				if at.distance_to(Vector2(clearing.x, clearing.y)) < clearing.z:
					return false
			return true)
	data.decorations = kept


func _on_chunk_generated(data: ChunkData) -> void:
	_pending.erase(data.coord)
	var chunk := Chunk.new()
	chunk.data = data
	_chunks[data.coord] = chunk
	_is_settled = false


func _on_chunk_built(build: ChunkBuild) -> void:
	var chunk: Chunk = _chunks.get(build.coord)
	if not chunk or (chunk.view and chunk.view.version > build.version):
		return
	if not chunk.view:
		chunk.view = ChunkView.new(build.coord)
		add_child(chunk.view)
	chunk.view.apply(build, chunk.data, materials, library)
	if _is_collision_range(build.coord):
		chunk.view.set_collision_enabled(true, chunk.data)


func _is_collision_range(coord: Vector2i) -> bool:
	return maxi(absi(coord.x - _center.x), absi(coord.y - _center.y)) <= COLLISION_RADIUS


func _update_collision() -> void:
	for coord: Vector2i in _chunks:
		var chunk := _chunks[coord]
		if chunk.view:
			chunk.view.set_collision_enabled(_is_collision_range(coord), chunk.data)


func _unload_distant() -> void:
	for coord: Vector2i in _chunks.keys():
		if (coord - _center).length() > view_distance + 3.0:
			var chunk := _chunks[coord]
			if chunk.view:
				chunk.view.queue_free()
			_chunks.erase(coord)
			storage.release(coord)
