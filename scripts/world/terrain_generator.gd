class_name TerrainGenerator
extends RefCounted
## Builds the world from a seed. The same seed and place always give the same
## result. Holds no mutable state after _init, so worker threads can share it.

const SEA: int = ChunkData.SEA_LEVEL
const SNOW_LINE: float = 88.0
const TREE_CELL: int = 5
const PADDED: int = ChunkData.SIZE + 3
const SHRINE_RADIUS: float = 13.0

## Surface height, biome and slope at one point.
class Column:
	var height: float
	var biome: BiomeDefinition

var world_seed: int
## Centre of the Warden's arena, on the ground.
var shrine_position: Vector3

var _continent := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _mountains := FastNoiseLite.new()
var _mountain_regions := FastNoiseLite.new()
var _rivers := FastNoiseLite.new()
var _temperature := FastNoiseLite.new()
var _humidity := FastNoiseLite.new()
var _tunnel_a := FastNoiseLite.new()
var _tunnel_b := FastNoiseLite.new()
var _patches := FastNoiseLite.new()

var _climates: PackedVector2Array
var _hill_heights: PackedFloat32Array


func _init(new_seed: int) -> void:
	world_seed = new_seed
	_configure(_continent, 1, 0.0016, 3)
	_configure(_hills, 2, 0.008, 3)
	_configure(_detail, 9, 0.045, 3)
	_configure(_mountains, 3, 0.0032, 5)
	_mountains.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_configure(_mountain_regions, 11, 0.0010, 2)
	_configure(_rivers, 4, 0.0016, 2)
	_configure(_temperature, 5, 0.0011, 2)
	_configure(_humidity, 6, 0.0013, 2)
	_configure(_tunnel_a, 7, 0.018, 2)
	_configure(_tunnel_b, 8, 0.018, 2)
	_configure(_patches, 10, 0.06, 2)
	for biome: BiomeDefinition in Definitions.biomes:
		_climates.append(Vector2(biome.temperature, biome.humidity))
		_hill_heights.append(biome.hill_height)
	shrine_position = _find_shrine()


func generate(coord: Vector2i) -> ChunkData:
	var chunk := ChunkData.new()
	chunk.coord = coord
	var origin := coord * ChunkData.SIZE

	# Heights with one extra row on the low side and two on the high side, so
	# slopes can be measured at every sample and props can be interpolated.
	var heights := PackedFloat32Array()
	heights.resize(PADDED * PADDED)
	var biomes: Array[BiomeDefinition] = []
	biomes.resize(PADDED * PADDED)
	var lowest := INF
	var highest := 0.0
	for z in PADDED:
		for x in PADDED:
			var column := sample(origin.x + x - 1, origin.y + z - 1)
			heights[z * PADDED + x] = column.height
			biomes[z * PADDED + x] = column.biome
			lowest = minf(lowest, column.height)
			highest = maxf(highest, column.height)

	_fill_ground(chunk, heights, biomes, floori(lowest) - 5, ceili(highest) + 3)
	_carve_caves(chunk, origin, heights)
	chunk.rebuild_all_tops()
	chunk.grass_color = biomes[PADDED * (PADDED / 2) + PADDED / 2].grass_color
	_place_trees(chunk, origin)
	_place_undergrowth(chunk, origin, heights, biomes)
	return chunk


func sample(x: float, z: float) -> Column:
	var climate := Vector2(_temperature.get_noise_2d(x, z), _humidity.get_noise_2d(x, z)) * 2.2
	var best := 0
	var best_distance := INF
	var hill_height := 0.0
	var weight_sum := 0.0
	for i in _climates.size():
		var distance := climate.distance_squared_to(_climates[i])
		if distance < best_distance:
			best_distance = distance
			best = i
		var closeness := 1.0 / (distance + 0.01)
		var weight := closeness * closeness * closeness
		hill_height += _hill_heights[i] * weight
		weight_sum += weight
	hill_height /= weight_sum

	var height := SEA + 7.0 + _continent.get_noise_2d(x, z) * 34.0
	height += _hills.get_noise_2d(x, z) * hill_height
	# Mountains keep to their own regions, with foothills leading up to them.
	var region := smoothstep(0.12, 0.50, _mountain_regions.get_noise_2d(x, z))
	if region > 0.0:
		var ridge := clampf(_mountains.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
		height += region * (8.0 + ridge * ridge * 62.0)
	height += _detail.get_noise_2d(x, z) * (0.45 + region * 2.2)
	if height > SEA - 4.0:
		# Valleys widen with the height of the land they cut through, so rivers run
		# between slopes instead of cliffs.
		var width := 0.10 + maxf(height - SEA, 0.0) * 0.0075
		var bank := smoothstep(0.014, width, absf(_rivers.get_noise_2d(x, z)))
		height = lerpf(SEA - 3.5, height, bank)
	if shrine_position != Vector3.ZERO:
		var distance := Vector2(x - shrine_position.x, z - shrine_position.z).length()
		var flat := smoothstep(SHRINE_RADIUS + 14.0, SHRINE_RADIUS + 1.0, distance)
		height = lerpf(height, shrine_position.y, flat)

	var column := Column.new()
	column.height = clampf(height, 6.0, ChunkData.HEIGHT - 12.0)
	column.biome = Definitions.biomes[best]
	return column


func height_at(x: float, z: float) -> float:
	return sample(x, z).height


func biome_at(x: float, z: float) -> BiomeDefinition:
	return sample(x, z).biome


## Ground material for untouched terrain at a given height and slope.
func surface_material(x: float, z: float, height: float, slope: float,
		biome: BiomeDefinition) -> TerrainMaterial.Id:
	var wobble := _patches.get_noise_2d(x, z)
	if height < SEA + 1.2 + wobble:
		return TerrainMaterial.Id.SAND if height > SEA - 5.0 else TerrainMaterial.Id.GRAVEL
	if slope > 1.05 + wobble * 0.35:
		return TerrainMaterial.Id.ROCK
	if height > SNOW_LINE + wobble * 9.0:
		return TerrainMaterial.Id.SNOW
	if slope > 0.72 + wobble * 0.3 or wobble > 0.62:
		return biome.filler
	return biome.surface


## A dry, gentle place near the origin for a new player.
func find_spawn_position() -> Vector3:
	var fallback := Vector3(0.0, height_at(0.0, 0.0), 0.0)
	for ring in 60:
		for step in 8:
			var angle := step * TAU / 8.0 + ring * 0.7
			var x := cos(angle) * ring * 10.0
			var z := sin(angle) * ring * 10.0
			var column := sample(x, z)
			if column.height < SEA + 3 or column.height > SEA + 18:
				continue
			var roughness := 0.0
			for offset: Vector2 in [Vector2(14, 0), Vector2(-14, 0), Vector2(0, 14), Vector2(0, -14)]:
				roughness = maxf(roughness, absf(height_at(x + offset.x, z + offset.y) - column.height))
			if roughness > 4.0:
				continue
			fallback = Vector3(x, column.height, z)
			if column.biome.id == &"meadow" and get_trees(Rect2(x - 3, z - 3, 6, 6)).is_empty():
				return fallback
	return fallback


## Trees whose trunk is inside the area. Also used for distant scenery, which must
## show the same trees that appear up close.
func get_trees(area: Rect2) -> Array[PlacedProp]:
	var trees: Array[PlacedProp] = []
	var first := Vector2i((area.position / TREE_CELL).floor())
	var last := Vector2i((area.end / TREE_CELL).floor())
	for cell_z in range(first.y, last.y + 1):
		for cell_x in range(first.x, last.x + 1):
			var roll := chance(cell_x, cell_z, 22)
			if roll > 0.8:
				continue
			var random := hash_cell(cell_x, cell_z, 21)
			var x := (cell_x + 0.1 + (random & 255) / 320.0) * TREE_CELL
			var z := (cell_z + 0.1 + ((random >> 8) & 255) / 320.0) * TREE_CELL
			if not area.has_point(Vector2(x, z)):
				continue
			var column := sample(x, z)
			if (column.biome.tree.is_empty() or roll >= column.biome.tree_chance
					or column.height < SEA + 1.8 or column.height > SNOW_LINE - 4.0
					or is_near_shrine(x, z, 3.0)):
				continue
			if absf(height_at(x + 1.0, z) - column.height) + absf(height_at(x, z + 1.0) - column.height) > 1.3:
				continue
			trees.append(_make_prop(column.biome.tree, Vector3(x, column.height, z),
					Vector3.UP, cell_x, cell_z, 1))
	return trees


func is_near_shrine(x: float, z: float, margin: float) -> bool:
	return Vector2(x - shrine_position.x, z - shrine_position.z).length() < SHRINE_RADIUS + margin


## Positive pseudo-random integer that depends only on its inputs and the seed.
func hash_cell(x: int, z: int, salt: int) -> int:
	var h := (x * 374761393 + z * 668265263 + (salt + world_seed * 31) * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1103515245) & 0x7fffffff
	return h ^ (h >> 16)


func chance(x: int, z: int, salt: int) -> float:
	return (hash_cell(x, z, salt) & 0xffff) / 65536.0


func _configure(noise: FastNoiseLite, salt: int, frequency: float, octaves: int) -> void:
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = (world_seed * 31 + salt * 7919) & 0x7fffffff
	noise.frequency = frequency
	noise.fractal_octaves = octaves


## Solid rock below `from`, a graded surface up to `to`, and air above.
func _fill_ground(chunk: ChunkData, heights: PackedFloat32Array,
		biomes: Array[BiomeDefinition], from: int, to: int) -> void:
	from = maxi(from, 1)
	chunk.density = _filled(from * ChunkData.AREA, 255)
	chunk.density.append_array(_filled((ChunkData.HEIGHT - from) * ChunkData.AREA, 0))
	chunk.materials = _filled(ChunkData.HEIGHT * ChunkData.AREA, TerrainMaterial.Id.ROCK)
	chunk.water = _filled(ChunkData.AREA, 0)
	var origin := chunk.coord * ChunkData.SIZE
	for z in ChunkData.SIZE:
		for x in ChunkData.SIZE:
			var i := (z + 1) * PADDED + x + 1
			var height := heights[i]
			var slope := Vector2(heights[i + 1] - heights[i - 1],
					heights[i + PADDED] - heights[i - PADDED]).length() * 0.5
			var surface := surface_material(origin.x + x, origin.y + z, height, slope, biomes[i])
			var filler := surface
			if surface == biomes[i].surface:
				filler = biomes[i].filler
			if height < SEA:
				chunk.water[z * ChunkData.SIZE + x] = 1
			var cell := from * ChunkData.AREA + z * ChunkData.SIZE + x
			for y in range(from, to):
				var depth := height - y
				chunk.density[cell] = ChunkData.encode_density(depth)
				if depth < 1.2:
					chunk.materials[cell] = surface
				elif depth < 4.0:
					chunk.materials[cell] = filler
				cell += ChunkData.AREA


## Tunnels run where two independent noise fields are both near zero.
func _carve_caves(chunk: ChunkData, origin: Vector2i, heights: PackedFloat32Array) -> void:
	for z in ChunkData.SIZE:
		for x in ChunkData.SIZE:
			var height := heights[(z + 1) * PADDED + x + 1]
			# Stay well below lakes and rivers so they do not hang over empty space,
			# and away from the arena so its floor stays whole.
			var ceiling := height + 2.0
			if height < SEA + 3 or is_near_shrine(origin.x + x, origin.y + z, 6.0):
				ceiling = height - 7.0
			for y in range(4, int(ceiling) + 1):
				var a := _tunnel_a.get_noise_3d(origin.x + x, y * 1.4, origin.y + z)
				if a > 0.13 or a < -0.13:
					continue
				var b := _tunnel_b.get_noise_3d(origin.x + x, y * 1.4, origin.y + z)
				var wall := (sqrt(a * a + b * b) - 0.075) * 26.0
				if wall < 2.0:
					var cell := ChunkData.index_of(x, y, z)
					chunk.density[cell] = mini(chunk.density[cell], ChunkData.encode_density(wall))


func _place_trees(chunk: ChunkData, origin: Vector2i) -> void:
	for tree: PlacedProp in get_trees(Rect2(origin, Vector2(16, 16))):
		if _has_ground_below(chunk, tree.transform.origin):
			chunk.props.append(tree)


func _place_undergrowth(chunk: ChunkData, origin: Vector2i,
		heights: PackedFloat32Array, biomes: Array[BiomeDefinition]) -> void:
	for z in ChunkData.SIZE:
		for x in ChunkData.SIZE:
			var i := (z + 1) * PADDED + x + 1
			var world_x := origin.x + x
			var world_z := origin.y + z
			var height := heights[i]
			if height < SEA + 1.0 or is_near_shrine(world_x, world_z, 1.0):
				continue
			var slope_x := heights[i + 1] - height
			var slope_z := heights[i + PADDED] - height
			var normal := Vector3(-slope_x, 1.0, -slope_z).normalized()
			if normal.y < 0.55:
				continue
			var biome := biomes[i]
			var random := hash_cell(world_x, world_z, 41)
			var offset := Vector2((random & 63) / 64.0, ((random >> 6) & 63) / 64.0)
			var ground := Vector3(world_x + offset.x,
					height + slope_x * offset.x + slope_z * offset.y, world_z + offset.y)
			if not _has_ground_below(chunk, ground):
				continue

			var roll := chance(world_x, world_z, 42)
			var threshold := 0.0
			for id: StringName in biome.undergrowth:
				threshold += biome.undergrowth[id]
				if roll < threshold:
					var prop := _make_prop(id, ground, normal, world_x, world_z, 2)
					if prop.definition.is_decoration():
						_add_decoration(chunk, id, prop.transform)
					else:
						chunk.props.append(prop)
					break
			if (biome.grass_density > 0.0 and height < SNOW_LINE - 8.0 and normal.y > 0.78
					and surface_material(world_x, world_z, height, 0.0, biome) == biome.surface):
				_add_grass(chunk, ground, normal, biome.grass_density, random)


func _add_grass(chunk: ChunkData, ground: Vector3, normal: Vector3,
		density: float, random: int) -> void:
	# Meadows are patchy: thick in places, thin in others.
	var amount := density * (1.0 + 0.9 * _patches.get_noise_2d(ground.x * 0.7 + 300.0, ground.z * 0.7))
	var count := int(amount + (random >> 12 & 255) / 256.0)
	for i in count:
		var h := hash_cell(random, i, 43)
		var offset := Vector2((h & 127) / 127.0 - 0.5, (h >> 7 & 127) / 127.0 - 0.5) * 1.2
		var place := ground + Vector3(offset.x,
				-(offset.x * normal.x + offset.y * normal.z) / normal.y - 0.03, offset.y)
		var size := 0.75 + (h >> 14 & 127) / 160.0
		var basis := Basis(Vector3.UP, (h >> 3 & 255) / 255.0 * TAU).scaled(Vector3(size, size, size))
		_add_decoration(chunk, &"grass", Transform3D(basis, place))


func _add_decoration(chunk: ChunkData, id: StringName, place: Transform3D) -> void:
	if not chunk.decorations.has(id):
		chunk.decorations[id] = []
	chunk.decorations[id].append(place)


func _make_prop(id: StringName, position: Vector3, normal: Vector3,
		cell_x: int, cell_z: int, layer: int) -> PlacedProp:
	var definition := Definitions.props[id]
	var random := hash_cell(cell_x, cell_z, 50 + layer)
	var prop := PlacedProp.new()
	# 28 bits per axis covers about 130 000 km, which is as good as infinite here.
	prop.id = ((cell_x + 0x8000000) << 32) | ((cell_z + 0x8000000) << 4) | layer
	prop.definition = definition
	prop.variant = random >> 16
	var size := lerpf(definition.scale_range.x, definition.scale_range.y, (random >> 5 & 255) / 255.0)
	var basis := Basis(Vector3.UP, (random >> 13 & 255) / 255.0 * TAU)
	if definition.tilt_with_ground:
		basis = Basis(Quaternion(Vector3.UP, normal)) * basis
	prop.transform = Transform3D(basis.scaled(Vector3.ONE * size),
			position - Vector3.UP * definition.sink * size)
	return prop


## False where a cave has opened at the surface.
func _has_ground_below(chunk: ChunkData, position: Vector3) -> bool:
	var x := clampi(int(position.x) - chunk.coord.x * 16, 0, 15)
	var z := clampi(int(position.z) - chunk.coord.y * 16, 0, 15)
	return chunk.density[ChunkData.index_of(x, int(position.y) - 1, z)] >= ChunkData.SURFACE


func _find_shrine() -> Vector3:
	var start := chance(0, 0, 31) * TAU
	for attempt in 300:
		var angle := start + attempt * 0.61
		var distance := 220.0 + attempt * 2.0
		var x := roundf(cos(angle) * distance)
		var z := roundf(sin(angle) * distance)
		var height := height_at(x, z)
		if height > SEA + 5 and height < SEA + 26:
			return Vector3(x, roundf(height), z)
	return Vector3(240.0, SEA + 6.0, 0.0)


func _filled(size: int, value: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(size)
	bytes.fill(value)
	return bytes
