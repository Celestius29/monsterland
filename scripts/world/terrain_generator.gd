class_name TerrainGenerator
extends RefCounted
## Builds the world from a seed. The same seed and place always give the same
## result. Holds no mutable state after _init, so worker threads can share it.
##
## Worlds remember which version shaped them, because what players dug is stored as
## differences from the generated ground. Never change what an old version returns.

const LATEST_VERSION: int = 3
const SEA: int = ChunkData.SEA_LEVEL
const SNOW_LINE: float = 88.0
const TREE_CELL: int = 5
## Rough width of a patch of food plants.
const CROP_PATCH: float = 11.0
const PADDED: int = ChunkData.SIZE + 3
const SHRINE_RADIUS: float = 13.0
const TERRACE_HEIGHT: float = 9.0
## From version 3, people live here: a keeper's camp beside the start, and a hamlet.
const CAMP: StringName = &"keepers_camp"
const HAMLET: StringName = &"greenvale_hamlet"
## The climate of Greenvale Meadow.
const HOME_CLIMATE := Vector2(0.0, -0.02)
const CAMP_DISTANCE: float = 24.0
const ROAD_STEP: float = 9.0
## One waystone in each cell of this many metres, this many cells out from the start.
const STONE_CELL: float = 300.0
const STONE_CELLS: int = 4

## Surface height, biome and slope at one point.
class Column:
	var height: float
	var biome: BiomeDefinition

var world_seed: int
var version: int
## Centre of the Warden's arena, on the ground.
var shrine_position: Vector3
## Where a new player wakes.
var spawn_position: Vector3
## Settled places, by id. Empty in older worlds.
var sites: Dictionary[StringName, WorldSite] = {}
## The way from the camp to the hamlet, as pairs of ends.
var road: PackedVector2Array
## Waystones by cell of the land around the start. Empty in older worlds.
var waystones: Dictionary[Vector2i, Vector3] = {}
var _road_bounds: Rect2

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
var _warp := FastNoiseLite.new()
var _lakes := FastNoiseLite.new()
var _dunes := FastNoiseLite.new()
var _cliff_regions := FastNoiseLite.new()
var _crags := FastNoiseLite.new()

var _climates: PackedVector2Array
## Middle of the mild country around the first camp, from terrain version 3 on.
var _home := Vector2.INF
var _hill_heights: PackedFloat32Array
var _dune_heights: PackedFloat32Array
var _cliffs: PackedFloat32Array
var _peaks: PackedFloat32Array


func _init(new_seed: int, new_version: int = LATEST_VERSION) -> void:
	world_seed = new_seed
	version = new_version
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
	_configure(_warp, 12, 0.006, 2)
	_configure(_lakes, 13, 0.0034, 2)
	_configure(_dunes, 14, 0.011, 2)
	_configure(_cliff_regions, 15, 0.0045, 2)
	_configure(_crags, 16, 0.16, 3)
	for biome: BiomeDefinition in Definitions.biomes:
		_climates.append(Vector2(biome.temperature, biome.humidity))
		_hill_heights.append(biome.hill_height)
		_dune_heights.append(biome.dune_height)
		_cliffs.append(biome.cliffs)
		_peaks.append(biome.peaks)
	shrine_position = _find_shrine()
	spawn_position = _find_spawn()
	if version >= 3:
		# The first few hundred metres are green, whatever the wider climate.
		_home = Vector2(spawn_position.x, spawn_position.z)
		spawn_position = _find_spawn(_home)
		_settle_land()
		_place_waystones()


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

	_fill_ground(chunk, heights, biomes, floori(lowest) - 6, ceili(highest) + 4)
	_carve_caves(chunk, origin, heights)
	chunk.rebuild_all_tops()
	chunk.grass_colors = get_grass_colors(Rect2(origin, Vector2(ChunkData.SIZE, ChunkData.SIZE)))
	_place_trees(chunk, origin)
	_place_undergrowth(chunk, origin, heights, biomes)
	return chunk


func sample(x: float, z: float) -> Column:
	if version == 1:
		return _sample_version_1(x, z)
	var column := _sample_version_2(x, z)
	for site: WorldSite in sites.values():
		var flatness := site.get_flatness(x, z)
		if flatness > 0.0:
			column.height = lerpf(column.height, site.place.origin.y, flatness)
	return column


## Colour of living ground at the four corners of an area.
func get_grass_colors(area: Rect2) -> PackedColorArray:
	var colors := PackedColorArray()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := area.position + area.size * corner
		var climate := _get_climate(at.x, at.y)
		var sum := Color(0, 0, 0, 0)
		for i in _climates.size():
			var closeness := 1.0 / (climate.distance_squared_to(_climates[i]) + 0.01)
			sum += Definitions.biomes[i].grass_color * closeness * closeness * closeness
		colors.append(sum / sum.a)
	return colors


func _sample_version_1(x: float, z: float) -> Column:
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


## Adds to version 1: bent instead of evenly round landforms, lakes, wind-blown
## dunes, terraces that end in cliffs, and higher, sharper mountains.
## Warmth and moisture at a point.
func _get_climate(x: float, z: float) -> Vector2:
	var climate := Vector2(_temperature.get_noise_2d(x, z), _humidity.get_noise_2d(x, z)) * 2.2
	if not _home.is_finite():
		return climate
	var mildness := smoothstep(440.0, 270.0, _home.distance_to(Vector2(x, z)))
	return climate.lerp(HOME_CLIMATE, mildness * 0.9)


func _sample_version_2(x: float, z: float) -> Column:
	var climate := _get_climate(x, z)
	# A little unevenness makes one climate fray into the next.
	var fray := Vector2(_patches.get_noise_2d(x, z), _patches.get_noise_2d(z + 700.0, x)) * 0.045
	var best := 0
	var best_distance := INF
	var hill_height := 0.0
	var dune_height := 0.0
	var cliffs := 0.0
	var peaks := 0.0
	var weight_sum := 0.0
	for i in _climates.size():
		var frayed := (climate + fray).distance_squared_to(_climates[i])
		if frayed < best_distance:
			best_distance = frayed
			best = i
		var closeness := 1.0 / (climate.distance_squared_to(_climates[i]) + 0.01)
		var weight := closeness * closeness * closeness
		hill_height += _hill_heights[i] * weight
		dune_height += _dune_heights[i] * weight
		cliffs += _cliffs[i] * weight
		peaks += _peaks[i] * weight
		weight_sum += weight
	hill_height /= weight_sum
	dune_height /= weight_sum
	cliffs /= weight_sum
	peaks /= weight_sum

	var bent_x := x + _warp.get_noise_2d(x, z) * 55.0
	var bent_z := z + _warp.get_noise_2d(x + 5200.0, z - 1300.0) * 55.0
	var height := SEA + 7.5 + _continent.get_noise_2d(bent_x, bent_z) * 34.0
	height += _hills.get_noise_2d(bent_x, bent_z) * hill_height * 1.15
	if dune_height > 0.4:
		# Long ridges across the wind: the gentle side leads up to a sharp crest.
		var crest := 1.0 - absf(_dunes.get_noise_2d(bent_x, bent_z * 0.42)) * 1.9
		height += crest * absf(crest) * dune_height

	var region := smoothstep(0.10, 0.46, _mountain_regions.get_noise_2d(x, z))
	if region > 0.0:
		var ridge := clampf(_mountains.get_noise_2d(bent_x, bent_z) * 0.5 + 0.5, 0.0, 1.0)
		var spur := clampf(_mountains.get_noise_2d(bent_z * 2.3, bent_x * 2.3) * 0.5 + 0.5, 0.0, 1.0)
		height += region * (7.0 + (ridge * ridge * 62.0 + spur * ridge * 16.0) * peaks)
	height += _detail.get_noise_2d(x, z) * (0.45 + region * 2.0)

	cliffs *= smoothstep(-0.05, 0.28, _cliff_regions.get_noise_2d(x, z))
	if cliffs > 0.02 and height > SEA + 3.0:
		var level := (height - SEA) / TERRACE_HEIGHT
		var stepped := floorf(level) + smoothstep(0.74, 0.95, level - floorf(level))
		height = lerpf(height, SEA + stepped * TERRACE_HEIGHT + 0.6, cliffs * smoothstep(3.0, 7.0, height - SEA))

	if height > SEA - 4.0:
		var width := 0.10 + maxf(height - SEA, 0.0) * 0.0065
		var bank := smoothstep(0.014, width, absf(_rivers.get_noise_2d(bent_x, bent_z)))
		height = lerpf(SEA - 3.5, height, bank)
		var basin := smoothstep(0.34, 0.56, _lakes.get_noise_2d(bent_x, bent_z)) * (1.0 - region)
		height = lerpf(height, SEA - 6.5, basin)
	if shrine_position != Vector3.ZERO:
		var distance := Vector2(x - shrine_position.x, z - shrine_position.z).length()
		var flat := smoothstep(SHRINE_RADIUS + 14.0, SHRINE_RADIUS + 1.0, distance)
		height = lerpf(height, shrine_position.y, flat)

	var column := Column.new()
	column.height = clampf(height, 6.0, ChunkData.HEIGHT - 10.0)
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
	if _is_trodden(x, z, wobble) and height > SEA:
		return TerrainMaterial.Id.DIRT
	if height < SEA + 1.2 + wobble:
		return TerrainMaterial.Id.SAND if height > SEA - 5.0 else TerrainMaterial.Id.GRAVEL
	if slope > 1.05 + wobble * 0.35:
		return TerrainMaterial.Id.ROCK
	if height > SNOW_LINE + wobble * 9.0:
		return TerrainMaterial.Id.SNOW
	if slope > 0.72 + wobble * 0.3 or wobble > 0.62:
		return biome.filler
	return biome.surface


## A dry, gentle place for a new player, as near to a point as possible.
func _find_spawn(center := Vector2.ZERO) -> Vector3:
	var fallback := Vector3(center.x, height_at(center.x, center.y), center.y)
	for ring in 60:
		for step in 8:
			var angle := step * TAU / 8.0 + ring * 0.7
			var x := center.x + cos(angle) * ring * 10.0
			var z := center.y + sin(angle) * ring * 10.0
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
			if (column.biome.trees.is_empty() or roll >= column.biome.tree_chance
					or column.height < SEA + 1.8 or column.height > SNOW_LINE - 4.0
					or is_near_shrine(x, z, 3.0) or is_settled(x, z, 5.0) or _is_on_road(x, z, 2.6) or is_near_waystone(x, z, 4.0)):
				continue
			if absf(height_at(x + 1.0, z) - column.height) + absf(height_at(x, z + 1.0) - column.height) > 1.3:
				continue
			trees.append(_make_prop(_pick_tree(column.biome, cell_x, cell_z), Vector3(x, column.height, z),
					Vector3.UP, cell_x, cell_z, 1))
	return trees


## Kinds of tree gather in groves instead of being mixed evenly.
func _pick_tree(biome: BiomeDefinition, cell_x: int, cell_z: int) -> StringName:
	var total := 0.0
	for id: StringName in biome.trees:
		total += biome.trees[id]
	var grove := _patches.get_noise_2d(cell_x * 0.9 + 90.0, cell_z * 0.9) * 0.5 + 0.5
	var roll := fposmod(lerpf(chance(cell_x, cell_z, 23), grove, 0.55), 1.0) * total
	for id: StringName in biome.trees:
		roll -= biome.trees[id]
		if roll < 0.0:
			return id
	return biome.trees.keys()[0]


func is_near_shrine(x: float, z: float, margin: float) -> bool:
	return Vector2(x - shrine_position.x, z - shrine_position.z).length() < SHRINE_RADIUS + margin


## Whether a point is within a place where people live.
func is_settled(x: float, z: float, margin: float = 0.0) -> bool:
	for site: WorldSite in sites.values():
		if site.get_distance(x, z) < site.definition.radius + margin:
			return true
	return false


func is_near_waystone(x: float, z: float, margin: float) -> bool:
	if waystones.is_empty():
		return false
	var stone: Vector3 = waystones.get(Vector2i(floori(x / STONE_CELL), floori(z / STONE_CELL)), Vector3.INF)
	return stone.is_finite() and Vector2(stone.x - x, stone.z - z).length() < margin


## High, dry, gentle ground is best, where a stone can be seen from afar.
func _place_waystones() -> void:
	var middle := Vector2i(floori(spawn_position.x / STONE_CELL), floori(spawn_position.z / STONE_CELL))
	var found: Dictionary[Vector2i, Vector3] = {}
	for cell_z in range(middle.y - STONE_CELLS, middle.y + STONE_CELLS + 1):
		for cell_x in range(middle.x - STONE_CELLS, middle.x + STONE_CELLS + 1):
			var best := Vector3.INF
			var best_score := -INF
			for i in 6:
				var x := roundf((cell_x + 0.12 + 0.76 * chance(cell_x * 8 + i, cell_z, 71)) * STONE_CELL)
				var z := roundf((cell_z + 0.12 + 0.76 * chance(cell_x * 8 + i, cell_z, 72)) * STONE_CELL)
				var height := height_at(x, z)
				if height < SEA + 2.0 or is_settled(x, z, 30.0) or is_near_shrine(x, z, 30.0) or _is_on_road(x, z, 4.0):
					continue
				var slope := 0.0
				for side: Vector2 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
					slope = maxf(slope, absf(height_at(x + side.x, z + side.y) - height))
				if slope > 1.1:
					continue
				var score := height * 0.12 - slope * 3.0
				if score > best_score:
					best_score = score
					best = Vector3(x, height, z)
			if best.is_finite():
				found[Vector2i(cell_x, cell_z)] = best
	# Set in one go, because the search above must not see half of them.
	waystones = found


func _is_on_road(x: float, z: float, reach: float) -> bool:
	var at := Vector2(x, z)
	return _road_bounds.has_point(at) and WorldSite.is_near_line(at, road, reach)


func _is_trodden(x: float, z: float, wobble: float) -> bool:
	if _is_on_road(x, z, WorldSite.PATH_WIDTH + wobble * 0.7):
		return true
	for site: WorldSite in sites.values():
		if site.is_trodden(x, z, wobble * 0.6):
			return true
	return false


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
			# From version 2, steep rock is uneven, with ledges and small overhangs.
			var roughness := smoothstep(0.95, 1.7, slope) * 2.3 if version > 1 else 0.0
			var filler := surface
			if surface == biomes[i].surface:
				filler = biomes[i].filler
			if height < SEA:
				chunk.water[z * ChunkData.SIZE + x] = 1
			var cell := from * ChunkData.AREA + z * ChunkData.SIZE + x
			for y in range(from, to):
				var depth := height - y
				if roughness > 0.0:
					depth += _crags.get_noise_3d(origin.x + x, y * 1.6, origin.y + z) * roughness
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
			if height < SEA + 3 or is_near_shrine(origin.x + x, origin.y + z, 6.0) or is_settled(origin.x + x, origin.y + z, 8.0) or is_near_waystone(origin.x + x, origin.y + z, 6.0):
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
			var is_shore := version > 2 and height >= SEA - 0.6 and height < SEA + 1.0
			if (height < SEA + 1.0 and not is_shore) or is_near_shrine(world_x, world_z, 1.0):
				continue
			var is_kept := is_settled(world_x, world_z, 3.0) or _is_on_road(world_x, world_z, 2.0) or is_near_waystone(world_x, world_z, 3.0)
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

			if is_shore:
				if not is_kept:
					_place_crop(chunk, biome.shore_crops, ground, normal, world_x, world_z)
				continue
			var id := _pick_undergrowth(biome, chance(world_x, world_z, 42))
			var grass_density := biome.grass_density
			if version > 2 and id.is_empty():
				# Low plants would be lost in tall grass.
				if not is_kept and _place_crop(chunk, biome.crops, ground, normal, world_x, world_z):
					grass_density *= 0.25
			elif not id.is_empty():
				var prop := _make_prop(id, ground, normal, world_x, world_z, 2)
				if prop.definition.is_decoration():
					if not is_kept or not _is_trodden(world_x, world_z, 0.6):
						_add_decoration(chunk, id, prop.transform)
				elif is_kept:
					pass
				elif version == 1 or _settle(prop, ground):
					chunk.props.append(prop)
			if (biome.grass_density > 0.0 and height < SNOW_LINE - 8.0 and normal.y > 0.78
					and surface_material(world_x, world_z, height, 0.0, biome) == biome.surface):
				_add_grass(chunk, ground, normal, grass_density, random)


## Food grows in patches of one kind. The land is split into ragged pieces, and a few of
## them hold something. Returns true inside a patch of low plants.
func _place_crop(chunk: ChunkData, crops: Dictionary[StringName, float], ground: Vector3,
		normal: Vector3, x: int, z: int) -> bool:
	if normal.y < 0.80:
		return false
	var patch_x := floori((x + _patches.get_noise_2d(x * 4.0, z * 4.0) * 7.0) / CROP_PATCH)
	var patch_z := floori((z + _patches.get_noise_2d(x * 4.0 + 500.0, z * 4.0) * 7.0) / CROP_PATCH)
	var roll := chance(patch_x, patch_z, 81)
	for id: StringName in crops:
		roll -= crops[id]
		if roll < 0.0:
			var definition := Definitions.props[id]
			if chance(x, z, 82) < definition.patch_density:
				chunk.props.append(_make_prop(id, ground, normal, x, z, 2))
			return definition.is_walkable and definition.patch_density > 0.02
	return false


## Empty for most places. Later additions come last, so earlier plants stay put.
func _pick_undergrowth(biome: BiomeDefinition, roll: float) -> StringName:
	for id: StringName in biome.undergrowth:
		roll -= biome.undergrowth[id]
		if roll < 0.0:
			return id
	for id: StringName in biome.added_undergrowth:
		roll -= biome.added_undergrowth[id]
		if roll < 0.0:
			return id if version > 1 or Definitions.props[id].is_decoration() else &""
	return &""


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


## Beds a solid prop into the ground under its whole footprint, so that no side of
## it hangs in the air. False where the ground is too steep or broken to hold it.
func _settle(prop: PlacedProp, ground: Vector3) -> bool:
	var definition := prop.definition
	var size := prop.transform.basis.get_scale().x
	var reach := maxf(definition.collision_radius,
			maxf(definition.collision_box.x, definition.collision_box.z) * 0.5) * size
	if reach < 0.7:
		return true
	var east := height_at(ground.x + reach, ground.z)
	var west := height_at(ground.x - reach, ground.z)
	var south := height_at(ground.x, ground.z + reach)
	var north := height_at(ground.x, ground.z - reach)
	var normal := Vector3(west - east, 2.0 * reach, north - south).normalized()
	if normal.y < 0.76:
		return false
	# How far the ground bends away from the plane the prop stands on.
	var gap := maxf(maxf(ground.y - (east + west) * 0.5, ground.y - (south + north) * 0.5), 0.0)
	if gap > definition.collision_height * size * 0.5:
		return false
	if definition.tilt_with_ground:
		var turn := Basis(Vector3.UP, (prop.variant >> 2 & 255) / 255.0 * TAU)
		prop.transform.basis = (Basis(Quaternion(Vector3.UP, normal)) * turn).scaled(Vector3.ONE * size)
	else:
		# Upright things show their lower side, so they stand on the lowest edge.
		gap = maxf(gap, ground.y - minf(minf(east, west), minf(south, north)))
	prop.transform.origin.y -= gap
	return true


## False where a cave has opened at the surface.
func _has_ground_below(chunk: ChunkData, position: Vector3) -> bool:
	var x := clampi(int(position.x) - chunk.coord.x * 16, 0, 15)
	var z := clampi(int(position.z) - chunk.coord.y * 16, 0, 15)
	return chunk.density[ChunkData.index_of(x, int(position.y) - 1, z)] >= ChunkData.SURFACE


## Picks level, dry land for the camp and the hamlet, and draws the road between them.
func _settle_land() -> void:
	var camp := _find_level_land(Vector2(spawn_position.x, spawn_position.z), CAMP_DISTANCE, CAMP_DISTANCE + 12.0, 9.0)
	var to_spawn := Vector2(spawn_position.x, spawn_position.z) - Vector2(camp.x, camp.z)
	var hamlet := _find_level_land(Vector2(camp.x, camp.z), 135.0, 250.0, 32.0)
	var to_camp := Vector2(camp.x, camp.z) - Vector2(hamlet.x, hamlet.z)
	sites[CAMP] = WorldSite.create(Definitions.places[CAMP], camp, atan2(to_spawn.x, to_spawn.y))
	sites[HAMLET] = WorldSite.create(Definitions.places[HAMLET], hamlet, atan2(to_camp.x, to_camp.y))
	_draw_road(Vector2(camp.x, camp.z), sites[HAMLET])


## The gentlest land between two distances from a point. The way there counts as well.
func _find_level_land(from: Vector2, nearest: float, farthest: float, reach: float) -> Vector3:
	var start_height := height_at(from.x, from.y)
	var best := Vector3(from.x + nearest, maxf(height_at(from.x + nearest, from.y), SEA + 3.0), from.y)
	var best_cost := INF
	var turn := chance(3, 7, 61) * TAU
	for ring in 4:
		for step in 18:
			var direction := Vector2.from_angle(turn + step * TAU / 18.0 + ring * 0.17)
			var at := from + direction * lerpf(nearest, farthest, ring / 3.0)
			if is_near_shrine(at.x, at.y, reach + 45.0):
				continue
			var middle := height_at(at.x, at.y)
			var total := middle
			var lowest := middle
			var highest := middle
			for i in 12:
				var side := at + Vector2.from_angle(i * TAU / 12.0) * reach * (1.0 if i % 2 else 0.55)
				var height := height_at(side.x, side.y)
				total += height
				lowest = minf(lowest, height)
				highest = maxf(highest, height)
			var cost := (highest - lowest) + ring * 0.8
			if lowest < SEA + 2.0:
				cost += 25.0 + (SEA + 2.0 - lowest) * 4.0
			if biome_at(at.x, at.y).id != &"meadow":
				cost += 6.0
			var before := start_height
			for i in range(1, 11):
				var stop := from.lerp(at, i / 10.0)
				var height := height_at(stop.x, stop.y)
				cost += maxf(absf(height - before) - 3.0, 0.0) * 1.2 + (5.0 if height < SEA + 1.0 else 0.0)
				before = height
			if cost < best_cost:
				best_cost = cost
				best = Vector3(roundf(at.x), roundf(maxf(total / 13.0, SEA + 3.0)), roundf(at.y))
	return best


## A track that bends a little, and goes round water where it can.
func _draw_road(from: Vector2, hamlet: WorldSite) -> void:
	var gate := hamlet.place * Vector3(0.0, 0.0, hamlet.definition.radius - 2.0)
	var to := Vector2(gate.x, gate.z)
	var steps := maxi(int(from.distance_to(to) / ROAD_STEP), 2)
	var across := (to - from).normalized().orthogonal()
	var before := from
	var drift := 0.0
	for i in range(1, steps + 1):
		var share := float(i) / steps
		var at := to
		if i < steps:
			var best := INF
			for option in range(-4, 5):
				var aside := drift + option * 2.0
				var spot := from.lerp(to, share) + across * aside
				var height := height_at(spot.x, spot.y)
				var cost := absf(height - height_at(before.x, before.y)) + absf(aside) * 0.10 * (1.0 + share * 2.0) + absf(option) * 0.25
				cost += maxf(SEA + 1.5 - height, 0.0) * 8.0 + _patches.get_noise_2d(spot.x, spot.y) * 0.8
				if cost < best:
					best = cost
					at = spot
			drift = (at - from.lerp(to, share)).dot(across)
			# Comes back to the gate in time.
			drift *= clampf((steps - i) / 4.0, 0.0, 1.0)
			at = from.lerp(to, share) + across * drift
		road.append(before)
		road.append(at)
		before = at
	_road_bounds = Rect2(from, Vector2.ZERO)
	for end: Vector2 in road:
		_road_bounds = _road_bounds.expand(end)
	_road_bounds = _road_bounds.grow(4.0)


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
