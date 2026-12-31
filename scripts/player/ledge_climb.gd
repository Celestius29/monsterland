class_name LedgeClimb
extends RefCounted
## Finds a ledge in front of a body that is in the air, and carries the body up onto it.
## Also the way out of a pit that is a little too deep to jump from.

## How high above the feet a ledge may be.
const LOWEST: float = 0.50
const HIGHEST: float = 1.55
## Metres ahead of the body's middle at which a wall is felt, and at which the top is stood on.
const FEEL: float = 0.75
const LANDING: float = 0.62
const FLATNESS: float = 0.72
const SECONDS: float = 0.62
const SOLID: int = PhysicsLayers.SOLID

## The rim that the hands hold, in the world.
var rim: Vector3
var way: Vector3

var _body: CharacterBody3D
var _shape: CollisionShape3D
var _from: Vector3
var _to: Vector3
var _time: float = INF


func _init(body: CharacterBody3D, shape: CollisionShape3D) -> void:
	_body = body
	_shape = shape


func is_climbing() -> bool:
	return _time < SECONDS


## From 0 to 1, how much of the climb is behind.
func get_progress() -> float:
	return clampf(_time / SECONDS, 0.0, 1.0)


func cancel() -> void:
	_time = INF


## Takes hold of a ledge that lies in this direction, if there is one to stand on.
func try_start(direction: Vector3) -> bool:
	var ahead := (direction * Vector3(1.0, 0.0, 1.0)).normalized()
	if ahead.is_zero_approx():
		return false
	var feet := _body.global_position
	var wall := _cast(feet + Vector3.UP * LOWEST, feet + Vector3.UP * LOWEST + ahead * FEEL)
	if wall.is_empty() or absf(wall["normal"].y) > 0.6 or ahead.dot(wall["normal"]) > -0.4:
		return false
	var near: Vector3 = wall["position"]
	var stand := near + ahead * LANDING * 0.5
	var top := _cast(Vector3(stand.x, feet.y + HIGHEST + 0.25, stand.z), Vector3(stand.x, feet.y + LOWEST, stand.z))
	if top.is_empty() or top["normal"].y < FLATNESS or top["position"].y - feet.y > HIGHEST:
		return false
	var goal: Vector3 = top["position"] + Vector3.UP * 0.05
	# Room to stand, there and on the way up.
	if not _is_free(goal) or not _is_free(Vector3(feet.x, goal.y, feet.z)):
		return false
	_from = feet
	_to = goal
	way = ahead
	rim = Vector3(near.x, top["position"].y, near.z)
	_time = 0.0
	return true


## First up, then over the rim.
func advance(delta: float) -> void:
	_time += delta
	var share := get_progress()
	var up := smoothstep(0.0, 0.72, share)
	var over := smoothstep(0.42, 1.0, share)
	_body.global_position = Vector3(lerpf(_from.x, _to.x, over), lerpf(_from.y, _to.y, up), lerpf(_from.z, _to.z, over))


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from, to, SOLID, [_body.get_rid()])
	return _body.get_world_3d().direct_space_state.intersect_ray(ray)


func _is_free(feet: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _shape.shape
	query.transform = Transform3D(Basis.IDENTITY, feet + _shape.position + Vector3.UP * 0.02)
	query.margin = -0.04
	query.collision_mask = SOLID
	query.exclude = [_body.get_rid()]
	return _body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()
