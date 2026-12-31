class_name Brooks
extends RefCounted
## Small streams that run from springs down to the nearest river, lake or sea, and fall
## over ledges on their way.
##
## Each cell of the land has at most one spring, the best of several places tried. A brook never runs further than one cell
## beyond its own, so any place depends only on the nine cells around it. Brooks are traced
## when a place near them is first built and then kept. Worker threads share them, so all
## access to what is kept is locked.

const CELL: float = 220.0
const STEP: float = 4.0
const MAX_STEPS: int = 50
const MIN_LENGTH: int = 45
const ATTEMPTS: int = 14
## What one waterfall is worth, in metres of brook, when springs are compared.
const FALL_WORTH: float = 26.0
## Springs lie at least this high above the sea.
const MIN_RISE: float = 8.0
## The deepest cut a brook makes through land that is in its way.
const MAX_CUT: float = 3.2
const SINK: float = 0.22
## Drops at least this high, over ground at least this steep, become waterfalls.
const FALL_HEIGHT: float = 2.2
const FALL_STEEPNESS: float = 0.62
const POOL_LENGTH: int = 5
## A ledge this close to the spring has too little water behind it to fall from.
const MIN_RUN_UP: int = 9
const BANK_STEEPNESS: float = 1.1
## No ground further than this from the middle of a brook is changed.
const INFLUENCE: float = 7.0
## Where a waterfall leaves its ledge, as a share of the metre it falls over.
const LIP: float = 0.35

class Brook:
	## The middle of the surface, a metre apart, from the spring down.
	var points: PackedVector3Array
	var half_widths: PackedFloat32Array
	var depths: PackedFloat32Array
	## Numbers of the points where the water leaves a ledge. The next point is its foot.
	var falls: PackedInt32Array

	## How far it drops over the next metre, evened out, and without counting falls.
	func get_slope(i: int) -> float:
		var sum := 0.0
		var count := 0
		for k in range(maxi(i - 1, 0), mini(i + 1, points.size() - 1)):
			if k not in falls:
				sum += points[k].y - points[k + 1].y
				count += 1
		return sum / maxi(count, 1)

	func get_way(i: int) -> Vector3:
		var way := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		way.y = 0.0
		return way.normalized()

## The part of a brook that matters to one chunk: numbers of the points that begin a piece.
class Reach:
	var brook: Brook
	var pieces: PackedInt32Array

## What a brook does to one place.
class Contact:
	var distance: float = INF
	var level: float
	var half_width: float
	var depth: float

	func is_wet() -> bool:
		return distance < half_width

	func cut(height: float) -> float:
		if is_wet():
			var share := distance / half_width
			return minf(height, level - depth * (1.0 - share * share) - 0.04)
		return minf(height, level + (distance - half_width) * BANK_STEEPNESS)

var _owner: WeakRef
## Set only while the lock is held.
var _generator: TerrainGenerator
var _lock := Mutex.new()
var _traced: Dictionary[Vector2i, Brook] = {}
var _reaches: Dictionary[Vector2i, Array] = {}


func _init(generator: TerrainGenerator) -> void:
	# The generator owns this, so a counted reference back would keep both alive for ever.
	_owner = weakref(generator)


## The brooks that touch a chunk or the ground close around it.
func get_reaches(coord: Vector2i) -> Array[Reach]:
	_lock.lock()
	_generator = _owner.get_ref()
	var middle := Vector2i((Vector2(coord) * ChunkData.SIZE / CELL).floor())
	for z in range(-1, 2):
		for x in range(-1, 2):
			var cell := middle + Vector2i(x, z)
			if not _traced.has(cell):
				_traced[cell] = _trace(cell)
				if _traced[cell]:
					_index(_traced[cell])
	_generator = null
	var found: Array[Reach] = []
	found.assign(_reaches.get(coord, []))
	_lock.unlock()
	return found


## The brook of one cell, or null.
func get_brook(cell: Vector2i) -> Brook:
	get_reaches(Vector2i((Vector2(cell) * CELL / ChunkData.SIZE).ceil()))
	_lock.lock()
	var brook := _traced[cell]
	_lock.unlock()
	return brook


## The nearest piece of water and how it lies, or null out of reach of any.
static func find_contact(reaches: Array[Reach], x: float, z: float) -> Contact:
	var at := Vector2(x, z)
	var best: Contact = null
	for reach: Reach in reaches:
		var brook := reach.brook
		for i: int in reach.pieces:
			var from := Vector2(brook.points[i].x, brook.points[i].z)
			var way := Vector2(brook.points[i + 1].x, brook.points[i + 1].z) - from
			var share := clampf((at - from).dot(way) / maxf(way.length_squared(), 0.0001), 0.0, 1.0)
			var distance := at.distance_to(from + way * share)
			if distance > INFLUENCE or best and distance >= best.distance:
				continue
			if not best:
				best = Contact.new()
			if i in brook.falls:
				share = 0.0 if share < LIP else 1.0
			best.distance = distance
			best.level = lerpf(brook.points[i].y, brook.points[i + 1].y, share)
			best.half_width = lerpf(brook.half_widths[i], brook.half_widths[i + 1], share)
			best.depth = lerpf(brook.depths[i], brook.depths[i + 1], share)
	return best


func _index(brook: Brook) -> void:
	for i in brook.points.size() - 1:
		var point := brook.points[i]
		var first := ChunkData.coord_at(point - Vector3(INFLUENCE + 2.0, 0, INFLUENCE + 2.0))
		var last := ChunkData.coord_at(point + Vector3(INFLUENCE + 2.0, 0, INFLUENCE + 2.0))
		for z in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				var coord := Vector2i(x, z)
				if not _reaches.has(coord):
					_reaches[coord] = []
				var here: Array = _reaches[coord]
				if here.is_empty() or (here.back() as Reach).brook != brook:
					var reach := Reach.new()
					reach.brook = brook
					here.append(reach)
				(here.back() as Reach).pieces.append(i)


func _trace(cell: Vector2i) -> Brook:
	var best: Brook = null
	var best_worth := 0.0
	for attempt in ATTEMPTS:
		var at := (Vector2(cell) + Vector2(
				0.1 + 0.8 * _generator.chance(cell.x * 16 + attempt, cell.y, 91),
				0.1 + 0.8 * _generator.chance(cell.x * 16 + attempt, cell.y, 92))) * CELL
		var column := _generator.sample(at.x, at.y)
		if column.height < ChunkData.SEA_LEVEL + MIN_RISE or column.height > TerrainGenerator.SNOW_LINE or column.biome.id == &"dunes":
			continue
		var way := _find_way(at, column.height)
		if way.size() * STEP >= MIN_LENGTH:
			var brook := _shape(way)
			if brook:
				var worth := brook.points.size() + minf(brook.falls.size(), 3) * FALL_WORTH
				if worth > best_worth:
					best_worth = worth
					best = brook
	return best


## Follows the slope down to open water. Empty if the water would be trapped or would
## run through somewhere it is not wanted.
func _find_way(at: Vector2, height: float) -> PackedVector2Array:
	var way := PackedVector2Array([at])
	var level := height
	var direction := Vector2.ZERO
	while way.size() < MAX_STEPS:
		if _is_kept_dry(at):
			return PackedVector2Array()
		var slope := Vector2(_height(at + Vector2(3, 0)) - _height(at - Vector2(3, 0)), _height(at + Vector2(0, 3)) - _height(at - Vector2(0, 3)))
		direction = direction.lerp(-slope.normalized(), 0.6).normalized()
		var next := at + direction * STEP
		height = _height(next)
		if direction == Vector2.ZERO or height > level + 0.4:
			# In a hollow. The water finds the lowest way out, if one is near.
			var out := _find_outlet(at, level)
			if not out.is_finite():
				return PackedVector2Array()
			var steps := maxi(ceili(at.distance_to(out) / STEP), 1)
			for i in range(1, steps):
				way.append(at.lerp(out, float(i) / steps))
			direction = (out - at).normalized()
			next = out
			height = _height(out)
		at = next
		way.append(at)
		level = minf(level, height)
		if height < ChunkData.SEA_LEVEL - 1.0:
			return way
	return PackedVector2Array()


func _find_outlet(from: Vector2, level: float) -> Vector2:
	for reach: float in [8.0, 14.0, 22.0]:
		var best := Vector2.INF
		var best_cost := INF
		for i in 12:
			var to := from + Vector2.from_angle(i * TAU / 12.0) * reach
			var end := _height(to)
			if end > level - 0.3:
				continue
			var ridge := maxf(_height(from.lerp(to, 0.33)), _height(from.lerp(to, 0.66)))
			if ridge > level + MAX_CUT - 0.6:
				continue
			var cost := ridge + end * 0.5
			if cost < best_cost:
				best_cost = cost
				best = to
		if best.is_finite():
			return best
	return Vector2.INF


func _shape(way: PackedVector2Array) -> Brook:
	for turn in 2:
		var smooth := way.duplicate()
		for i in range(1, way.size() - 1):
			smooth[i] = way[i] * 0.5 + (way[i - 1] + way[i + 1]) * 0.25
		way = smooth
	var brook := Brook.new()
	var level := INF
	var count := 0
	var total := (way.size() - 1) * STEP
	for i in way.size() - 1:
		var steps := maxi(roundi(way[i].distance_to(way[i + 1])), 1)
		for part in steps:
			var at := way[i].lerp(way[i + 1], float(part) / steps)
			var side := (way[i + 1] - way[i]).normalized().orthogonal()
			# Bends of its own, fading out at both ends.
			at += side * sin(count * 0.21 + way[0].x) * 0.9 * minf(minf(count, total - count) / 12.0, 1.0)
			var ground := _height(at)
			if ground - level > MAX_CUT:
				return null
			level = maxf(minf(level, ground - SINK), ChunkBuild.WATER_HEIGHT - 0.06)
			brook.points.append(Vector3(at.x, level, at.y))
			var grown := clampf(count / total, 0.0, 1.0)
			brook.half_widths.append((0.55 + 0.95 * grown) * (1.0 + 0.22 * sin(count * 0.37)) * clampf(count / 5.0, 0.4, 1.0))
			brook.depths.append(0.24 + 0.24 * grown)
			count += 1
			if level < ChunkBuild.WATER_HEIGHT and ground < ChunkData.SEA_LEVEL - 0.8:
				break
	_find_falls(brook)
	_begin_below_first_ledge(brook)
	return brook if brook.points.size() >= MIN_LENGTH else null


## Gathers each steep stretch into one drop, by cutting its foot back to its ledge.
func _find_falls(brook: Brook) -> void:
	var i := 0
	while i < brook.points.size() - 1:
		var foot := i
		while foot < brook.points.size() - 1 and brook.points[foot].y - brook.points[foot + 1].y > FALL_STEEPNESS:
			foot += 1
		var drop := brook.points[i].y - brook.points[foot].y
		if drop < FALL_HEIGHT:
			i = maxi(foot, i + 1)
			continue
		var level := brook.points[foot].y
		for k in range(i + 1, foot):
			brook.points[k].y = level
		for k in range(i + 1, mini(i + 1 + POOL_LENGTH, brook.points.size())):
			var share := sin((k - i) / float(POOL_LENGTH + 1) * PI)
			brook.half_widths[k] = maxf(brook.half_widths[k], lerpf(1.1, 1.3 + drop * 0.14, share))
			brook.depths[k] = maxf(brook.depths[k], lerpf(0.45, minf(0.6 + drop * 0.07, 1.1), share))
		for k in range(maxi(i - 3, 0), i + 1):
			brook.half_widths[k] = maxf(brook.half_widths[k], 0.95)
		brook.falls.append(i)
		i = foot + 1


## Water that would fall right from its spring comes out at the foot of the cliff instead.
func _begin_below_first_ledge(brook: Brook) -> void:
	while not brook.falls.is_empty() and brook.falls[0] < MIN_RUN_UP:
		var foot := brook.falls[0] + 1
		brook.points = brook.points.slice(foot)
		brook.half_widths = brook.half_widths.slice(foot)
		brook.depths = brook.depths.slice(foot)
		var left := PackedInt32Array()
		for i in range(1, brook.falls.size()):
			left.append(brook.falls[i] - foot)
		brook.falls = left


func _is_kept_dry(at: Vector2) -> bool:
	return (_generator.is_settled(at.x, at.y, 14.0) or _generator.is_near_shrine(at.x, at.y, 26.0)
			or _generator.is_near_waystone(at.x, at.y, 12.0))


func _height(at: Vector2) -> float:
	return _generator.height_at(at.x, at.y)
