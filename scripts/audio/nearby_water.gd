class_name NearbyWater
extends RefCounted
## The nearest flowing, still and open water, for what it sounds like.

const REACH: float = 44.0
const STEP: float = 4.0
const MIN_CURRENT: float = 0.3
const MIN_OPENNESS: float = 0.55

var flowing: Vector3
var still: Vector3
var sea: Vector3
var flowing_distance: float = INF
var still_distance: float = INF
var sea_distance: float = INF
var brook: Vector3
var brook_distance: float = INF
## The foot of the nearest waterfall, and how high that is.
var fall: Vector3
var fall_distance: float = INF
var fall_height: float = 0.0


func look_around(world: TerrainWorld, from: Vector3) -> void:
	flowing_distance = INF
	still_distance = INF
	sea_distance = INF
	_look_for_brooks(world, from)
	var reach := int(REACH / STEP)
	for row in range(-reach, reach + 1):
		for column in range(-reach, reach + 1):
			var point := Vector3(from.x + column * STEP, ChunkBuild.WATER_HEIGHT, from.z + row * STEP)
			var distance := point.distance_to(from)
			if distance > REACH or distance >= maxf(maxf(flowing_distance, still_distance), sea_distance) or not world.has_water(point.x, point.z):
				continue
			if world.get_openness(point.x, point.z) > MIN_OPENNESS:
				if distance < sea_distance:
					sea_distance = distance
					sea = point
			elif world.get_current(point.x, point.z).length() > MIN_CURRENT:
				if distance < flowing_distance:
					flowing_distance = distance
					flowing = point
			elif distance < still_distance:
				still_distance = distance
				still = point


func _look_for_brooks(world: TerrainWorld, from: Vector3) -> void:
	brook_distance = INF
	fall_distance = INF
	var seen: Array[Brooks.Brook] = []
	for z in range(-2, 3):
		for x in range(-2, 3):
			for reach: Brooks.Reach in world.get_brooks_at(from + Vector3(x, 0, z) * ChunkData.SIZE):
				if reach.brook in seen:
					continue
				seen.append(reach.brook)
				for point: Vector3 in reach.brook.points:
					var distance := point.distance_to(from)
					if distance < brook_distance:
						brook_distance = distance
						brook = point
				for i: int in reach.brook.falls:
					var foot := reach.brook.points[i + 1]
					if foot.distance_to(from) < fall_distance:
						fall_distance = foot.distance_to(from)
						fall = foot
						fall_height = reach.brook.points[i].y - foot.y
