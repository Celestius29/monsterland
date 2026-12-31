class_name Projectile
extends Node3D
## A glowing shot. Checks its whole path each tick, so it cannot skip through
## thin targets.

var velocity: Vector3
var gravity: float = 0.0
## An ability's blow, or plain damage where there is none.
var ability: AbilityDefinition
var favour: float = 1.0
var power: float
var element: Elements.Id
var source: Combatant
var lifetime: float = 3.0
var stagger: float = 0.15
## Points along its path, and stays where it lands.
var is_arrow: bool = false
## Called with the collider and position instead of dealing damage, if set.
var on_hit: Callable
var effects: CombatEffects


func _physics_process(delta: float) -> void:
	velocity.y -= gravity * delta
	if is_arrow and velocity.length_squared() > 0.1:
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT)
	var from := global_position
	var to := from + velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if from.y > ChunkBuild.WATER_HEIGHT and to.y <= ChunkBuild.WATER_HEIGHT and effects.context.water and effects.context.world.is_in_water(to):
		effects.context.water.splash(Vector3(to.x, ChunkBuild.WATER_HEIGHT, to.z), 0.3)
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
			var push := velocity.normalized() * 3.0
			var blow := Hit.from_ability(ability, source, push, favour) if ability else Hit.create(power, element, source, push)
			blow.stagger = stagger
			blow.point = global_position
			target.take_hit(blow)
		if is_arrow:
			_land(target)
			return
		effects.burst(global_position, Elements.get_color(element), 14, 3.0)
		if not target:
			# Whoever was struck makes this sound itself.
			effects.context.play(StringName("strike_" + Elements.get_key(element)), global_position, 1.1, -7.0)
	queue_free()


## Stays in the ground for a while, or drops from whoever it struck.
func _land(struck: Combatant) -> void:
	set_physics_process(false)
	effects.show_impact(global_position, -velocity.normalized(), 0.6, false)
	effects.context.play(&"arrow_hit", global_position, 1.0, -4.0)
	if struck:
		queue_free()
		return
	global_position += velocity.normalized() * 0.12
	get_tree().create_timer(12.0, false).timeout.connect(queue_free)
