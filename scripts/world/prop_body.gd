class_name PropBody
extends StaticBody3D
## Collision for one harvestable prop. Only exists close to the player.

var prop: PlacedProp


## Nothing blocks the way further out than `half_width`, where the thing ends for the eye.
static func create(new_prop: PlacedProp, half_width: float) -> PropBody:
	var body := PropBody.new()
	body.prop = new_prop
	body.collision_layer = PhysicsLayers.PLANTS if new_prop.definition.is_walkable else PhysicsLayers.PROPS
	body.collision_mask = 0
	var definition := new_prop.definition
	var size := new_prop.transform.basis.get_scale().x
	var collider := CollisionShape3D.new()
	if definition.collision_box != Vector3.ZERO:
		var box := BoxShape3D.new()
		box.size = definition.collision_box * size
		collider.shape = box
		collider.basis = new_prop.transform.basis.orthonormalized()
		collider.position = collider.basis.y * box.size.y * 0.5
	else:
		var shape := CapsuleShape3D.new()
		# Small plants stay easy to aim at. Nobody bumps into those.
		var radius := definition.collision_radius if definition.is_walkable else minf(definition.collision_radius, half_width)
		shape.radius = radius * size
		shape.height = maxf(definition.collision_height * size, shape.radius * 2.0)
		collider.shape = shape
		# Lower the rounded end into the ground so the player cannot step onto it.
		collider.position.y = shape.height * 0.5 - (0.3 if definition.collision_height > 2.0 else 0.0)
	body.add_child(collider)
	body.position = new_prop.transform.origin
	return body
