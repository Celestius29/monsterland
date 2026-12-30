class_name WorldSite
extends RefCounted
## Where the generator has made level ground for a place.

## How far the level ground takes to become the land around it.
const SLOPE: float = 20.0
const PATH_WIDTH: float = 1.15

var definition: PlaceDefinition
## Middle of the place, on the ground, turned so that +Z is the way in.
var place: Transform3D
## Trodden ground in the world, as pairs of ends.
var paths: PackedVector2Array
var patches: PackedVector3Array


static func create(plan: PlaceDefinition, at: Vector3, yaw: float) -> WorldSite:
	var site := WorldSite.new()
	site.definition = plan
	site.place = Transform3D(Basis(Vector3.UP, yaw), at)
	for end: Vector2 in plan.paths:
		var world := site.place * Vector3(end.x, 0.0, end.y)
		site.paths.append(Vector2(world.x, world.z))
	for patch: Vector3 in plan.patches:
		var world := site.place * Vector3(patch.x, 0.0, patch.y)
		site.patches.append(Vector3(world.x, world.z, patch.z))
	return site


func get_distance(x: float, z: float) -> float:
	return Vector2(x - place.origin.x, z - place.origin.z).length()


## From 0, untouched land, to 1, level with the place.
func get_flatness(x: float, z: float) -> float:
	var away := get_distance(x, z) - definition.radius
	return smoothstep(SLOPE, 1.0, away) if away < SLOPE else 0.0


## Whether a point is on a path or bare earth. `wobble` makes the edges uneven.
func is_trodden(x: float, z: float, wobble: float) -> bool:
	if get_distance(x, z) > definition.radius + 4.0:
		return false
	var at := Vector2(x, z)
	for patch: Vector3 in patches:
		if at.distance_to(Vector2(patch.x, patch.y)) < patch.z + wobble:
			return true
	return is_near_line(at, paths, PATH_WIDTH + wobble)


static func is_near_line(at: Vector2, ends: PackedVector2Array, reach: float) -> bool:
	for i in range(0, ends.size(), 2):
		if Geometry2D.get_closest_point_to_segment(at, ends[i], ends[i + 1]).distance_to(at) < reach:
			return true
	return false
