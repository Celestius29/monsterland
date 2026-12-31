class_name Landforms
extends RefCounted
## The shape of the land from terrain version 4 on: wide plains, uplands and mountain
## ranges, rivers of a steady width in valleys of their own, and single tall cliffs in
## place of stacked steps.
##
## Holds no mutable state after _init, so worker threads can share it.

const SEA: float = ChunkData.SEA_LEVEL
## Height of the land above the sea for each value of the noise that raises it.
const RISE: Array[Vector2] = [
	Vector2(-0.62, -16.0), Vector2(-0.40, -7.0), Vector2(-0.31, 1.0), Vector2(-0.22, 5.0),
	Vector2(0.06, 8.5), Vector2(0.24, 15.0), Vector2(0.50, 25.0)]
const CLIFF_HEIGHT: float = 13.0
## Half the width of the narrowest and the widest river.
const RIVER_WIDTHS := Vector2(4.0, 10.0)
## How far apart the noise is measured to turn it into a distance in metres.
const REACH: float = 5.0
## The least change of the noise per metre that still counts as a river.
const LEAST_CHANGE: float = 0.0007
## Metres on either side of the water's edge over which the bank rises.
const BANK: float = 1.6
const BANK_TOP: float = 0.8

var _land := FastNoiseLite.new()
var _hills := FastNoiseLite.new()
var _hilliness := FastNoiseLite.new()
var _ranges := FastNoiseLite.new()
var _ridges := FastNoiseLite.new()
var _bends := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _cliff_regions := FastNoiseLite.new()
var _rivers := FastNoiseLite.new()
var _lakes := FastNoiseLite.new()
var _dunes := FastNoiseLite.new()


func _init(world_seed: int) -> void:
	_configure(_land, world_seed, 31, 0.00095, 3)
	_configure(_hills, world_seed, 32, 0.0062, 4)
	# Valley floors stay smooth, and heights grow rougher the higher they are.
	_hills.fractal_weighted_strength = 0.7
	_configure(_hilliness, world_seed, 33, 0.0021, 2)
	_configure(_ranges, world_seed, 34, 0.0011, 2)
	_configure(_ridges, world_seed, 35, 0.0036, 5)
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_weighted_strength = 0.45
	_configure(_bends, world_seed, 36, 0.0036, 2)
	_configure(_detail, world_seed, 37, 0.05, 2)
	_configure(_cliff_regions, world_seed, 38, 0.0038, 2)
	_configure(_rivers, world_seed, 39, 0.00125, 3)
	_rivers.fractal_gain = 0.32
	_configure(_lakes, world_seed, 40, 0.0030, 2)
	_configure(_dunes, world_seed, 41, 0.011, 2)


## Fills in height, river, flow and openness.
func shape(column: TerrainGenerator.Column, x: float, z: float, hill_height: float, dune_height: float,
		cliffs: float, peaks: float) -> void:
	var bent_x := x + _bends.get_noise_2d(x, z) * 38.0
	var bent_z := z + _bends.get_noise_2d(x + 5200.0, z - 1300.0) * 38.0
	var height := SEA + _get_rise(_land.get_noise_2d(bent_x, bent_z))
	# Some country is nearly flat, some is all hills.
	var hilliness := lerpf(0.30, 1.25, smoothstep(-0.30, 0.38, _hilliness.get_noise_2d(x, z)))
	height += _hills.get_noise_2d(bent_x, bent_z) * hill_height * hilliness * 1.5
	if dune_height > 0.4:
		# Long ridges across the wind: the gentle side leads up to a sharp crest.
		var crest := 1.0 - absf(_dunes.get_noise_2d(bent_x, bent_z * 0.42)) * 1.9
		height += crest * absf(crest) * dune_height
	var range_share := smoothstep(0.10, 0.44, _ranges.get_noise_2d(x, z))
	if range_share > 0.0:
		var ridge := clampf(_ridges.get_noise_2d(bent_x, bent_z) * 0.5 + 0.5, 0.0, 1.0)
		height += range_share * (5.0 + ridge * sqrt(ridge) * 62.0 * peaks)
	height += _detail.get_noise_2d(x, z) * (0.28 + range_share * 1.3)
	height = _raise_cliffs(height, cliffs * smoothstep(-0.02, 0.26, _cliff_regions.get_noise_2d(x, z)),
			_cliff_regions.get_noise_2d(z + 900.0, x) * 9.0)

	column.openness = smoothstep(SEA - 0.5, SEA - 5.0, height)
	var basin := smoothstep(0.40, 0.58, _lakes.get_noise_2d(bent_x, bent_z)) * (1.0 - range_share)
	if basin > 0.0:
		basin *= smoothstep(20.0, 11.0, height - SEA)
		height = lerpf(height, SEA - 6.0, basin)
	column.height = _cut_river(column, x, z, height, basin)


## Whether open sea lies close by.
func is_coast(x: float, z: float) -> bool:
	return _land.get_noise_2d(x, z) < -0.24


func _get_rise(land: float) -> float:
	for i in range(1, RISE.size()):
		if land < RISE[i].x:
			var share := clampf(inverse_lerp(RISE[i - 1].x, RISE[i].x, land), 0.0, 1.0)
			return lerpf(RISE[i - 1].y, RISE[i].y, share)
	return RISE[RISE.size() - 1].y


## Gathers the climb of a slope into one face, with gentler ground above and below.
func _raise_cliffs(height: float, strength: float, shift: float) -> float:
	if strength < 0.02 or height < SEA + 3.0:
		return height
	var level := (height - SEA + shift) / CLIFF_HEIGHT
	var part := level - floorf(level)
	var stepped := floorf(level) + part * 0.22 + 0.78 * smoothstep(0.62, 0.80, part)
	return lerpf(height, SEA + stepped * CLIFF_HEIGHT - shift, minf(strength, 0.94) * smoothstep(3.0, 8.0, height - SEA))


## Rivers follow the lines on which their noise is zero. Dividing by how fast it changes
## gives the distance in metres, so a river keeps its width wherever it runs.
func _cut_river(column: TerrainGenerator.Column, x: float, z: float, height: float, basin: float) -> float:
	var river := _rivers.get_noise_2d(x, z)
	column.river = river
	if height < SEA - 4.0 or absf(river) > 0.42:
		return height
	var change := Vector2(_rivers.get_noise_2d(x + REACH, z) - river, _rivers.get_noise_2d(x, z + REACH) - river).length() / REACH
	var distance := absf(river) / maxf(change, LEAST_CHANGE)
	var half_width := lerpf(RIVER_WIDTHS.x, RIVER_WIDTHS.y, smoothstep(-0.3, 0.3, _hilliness.get_noise_2d(x + 3100.0, z)))
	column.flow = smoothstep(half_width + 5.0, half_width * 0.6, distance) * (1.0 - column.openness) * (1.0 - smoothstep(0.0, 0.5, basin))
	var over := maxf(height - SEA, 0.0)
	var valley := 16.0 + over * 2.4
	var beyond := distance - half_width - BANK
	if beyond >= valley:
		return height
	var share := clampf(beyond / valley, 0.0, 1.0)
	var beside := lerpf(minf(SEA + BANK_TOP, height), height, share * share * (3.0 - 2.0 * share))
	if beyond >= 0.0:
		return beside
	var deepest := SEA - lerpf(1.7, 3.4, smoothstep(RIVER_WIDTHS.x, RIVER_WIDTHS.y, half_width))
	var bed := lerpf(deepest, SEA - 0.5, smoothstep(0.0, 1.0, distance / half_width))
	return minf(beside, lerpf(bed, beside, smoothstep(half_width - BANK, half_width + BANK, distance)))


static func _configure(noise: FastNoiseLite, world_seed: int, salt: int, frequency: float, octaves: int) -> void:
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = (world_seed * 31 + salt * 7919) & 0x7fffffff
	noise.frequency = frequency
	noise.fractal_octaves = octaves
