class_name Projectile
extends Node3D
## A glowing shot. Checks its whole path each tick, so it cannot skip through
## thin targets.

var velocity: Vector3
var gravity: float = 0.0
var power: float
var status_chance: float = 0.0
var element: Elements.Id
var source: Combatant
var lifetime: float = 3.0
## Called with the collider and position instead of dealing damage, if set.
var on_hit: Callable
var effects: CombatEffects


func _physics_process(delta: float) -> void:
	velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	var query := PhysicsRayQueryParameters3D.create(from, to,
			PhysicsLayers.SOLID | PhysicsLayers.CREATURES | PhysicsLayers.PLAYER)
	if is_instance_valid(source):
		query.exclude = [source.body.get_rid()]
	query.hit_from_inside = true
	var contact := get_world_3d().direct_space_state.intersect_ray(query)
	if contact.is_empty():
		global_position = to
		return
	var target := Combatant.of(contact["collider"])
	if target and not on_hit.is_valid() and not (is_instance_valid(source) and source.can_harm(target)):
		# Friends do not stop each other's shots.
		global_position = to
		return
	global_position = contact["position"]
	if on_hit.is_valid():
		on_hit.call(target, global_position)
	else:
		if target:
			target.take_hit(Hit.create(power, element, source, velocity.normalized() * 3.0, status_chance))
		effects.burst(global_position, Elements.get_color(element), 14, 3.0)
		effects.context.play(&"impact", global_position, 1.5, -8.0)
	queue_free()
