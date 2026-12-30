class_name TargetFinder
extends RefCounted
## Finds what the player is pointing at.

const REACH: float = 4.6

class Target:
	var point: Vector3
	var normal: Vector3
	var collider: CollisionObject3D
	var is_in_reach: bool = false

	func get_prop() -> PlacedProp:
		return (collider as PropBody).prop if collider is PropBody else null

	func get_creature() -> Creature:
		return collider as Creature

	func get_person() -> Npc:
		return collider as Npc

	func get_structure() -> Structure:
		return collider as Structure

	func is_ground() -> bool:
		return collider != null and collider.collision_layer == PhysicsLayers.WORLD


## Casts from the camera, starting beside the player so that nothing behind the
## player can be picked. Always returns a target; its collider may be null.
static func find(player: PlayerController, distance: float = REACH) -> Target:
	var camera := player.camera_controller.camera
	var forward := -camera.global_basis.z
	var head := player.global_position + Vector3.UP * 1.5
	var from := camera.global_position + forward * maxf((head - camera.global_position).dot(forward), 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + forward * distance,
			PhysicsLayers.SOLID | PhysicsLayers.CREATURES | PhysicsLayers.PLANTS)
	var contact := player.get_world_3d().direct_space_state.intersect_ray(query)
	var target := Target.new()
	target.point = from + forward * distance
	target.normal = Vector3.UP
	if not contact.is_empty():
		target.point = contact["position"]
		target.normal = contact["normal"]
		target.collider = contact["collider"]
		target.is_in_reach = target.point.distance_to(head) <= REACH + 0.6
	return target
