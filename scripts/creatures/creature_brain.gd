class_name CreatureBrain
extends RefCounted
## Decides what a creature wants to do. This base covers what wild creatures and
## companions have in common: picking abilities and closing in on a target.

const THINK_INTERVAL: float = 0.25
const RANGED: Array[AbilityDefinition.Kind] = [AbilityDefinition.Kind.PROJECTILE, AbilityDefinition.Kind.VOLLEY]

var creature: Creature
var target: Combatant

var _think_time_left: float = randf() * THINK_INTERVAL


## Called once the creature is in the world.
func start() -> void:
	pass


## Called several times a second, for decisions.
func think() -> void:
	pass


## Called every physics tick, for steering.
func steer(_delta: float) -> void:
	pass


func on_hit(_hit: Hit) -> void:
	pass


func update(delta: float) -> void:
	if target and (not is_instance_valid(target) or not target.is_alive()):
		target = null
	_think_time_left -= delta
	if _think_time_left <= 0.0:
		_think_time_left = THINK_INTERVAL
		think()
	steer(delta)


func stop() -> void:
	creature.wish_speed = 0.0


func go_to(point: Vector3, speed: float, arrive_within: float = 0.5) -> bool:
	var offset := point - creature.global_position
	offset.y = 0.0
	if offset.length() <= arrive_within:
		stop()
		return true
	creature.wish_direction = _avoid_water(offset.normalized())
	creature.wish_speed = speed
	return false


## Closes in, circles at a comfortable distance and uses whatever is ready.
func fight(delta_speed: float = 1.0) -> void:
	creature.focus_point = target.get_aim_point()
	var distance := creature.combatant.get_distance_to(target)
	var abilities := creature.state.get_definition().abilities
	# Prefer the last, strongest ability that fits the distance.
	for i in range(abilities.size() - 1, -1, -1):
		if creature.can_use(i) and is_in_range(abilities[i], distance) and _wants(abilities[i]):
			creature.use_ability(i, target)
			break
	var preferred := 0.7
	if not creature.can_use(0) and abilities.any(func(ability: AbilityDefinition) -> bool: return ability.kind in RANGED):
		preferred = 5.0
	var speed := creature.state.get_speed() * delta_speed
	if distance > preferred + 0.4:
		go_to(target.body.global_position, speed, 0.1)
	elif distance < preferred - 1.5:
		creature.wish_direction = _avoid_water((creature.global_position - target.body.global_position).normalized())
		creature.wish_speed = speed * 0.6
	else:
		var around := (target.body.global_position - creature.global_position).cross(Vector3.UP).normalized()
		creature.wish_direction = around if creature.state.id % 2 == 0 else -around
		creature.wish_speed = speed * 0.35


func is_in_range(ability: AbilityDefinition, distance: float) -> bool:
	match ability.kind:
		AbilityDefinition.Kind.STRIKE:
			return distance <= ability.reach * 0.85
		AbilityDefinition.Kind.BURST:
			return distance <= ability.radius * 0.75
		AbilityDefinition.Kind.PROJECTILE, AbilityDefinition.Kind.ZONE:
			return distance <= ability.reach and has_clear_shot()
		AbilityDefinition.Kind.VOLLEY:
			return distance <= ability.reach * 0.6 and has_clear_shot()
		AbilityDefinition.Kind.DASH:
			return distance > 1.5 and distance <= ability.reach * 0.9 and has_clear_shot()
		AbilityDefinition.Kind.CONE:
			return distance <= ability.reach * 0.7
		AbilityDefinition.Kind.WARD:
			return distance <= 9.0
	return true


func has_clear_shot() -> bool:
	var query := PhysicsRayQueryParameters3D.create(creature.combatant.get_aim_point(),
			target.get_aim_point(), PhysicsLayers.SOLID)
	return creature.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _wants(ability: AbilityDefinition) -> bool:
	match ability.kind:
		AbilityDefinition.Kind.MEND:
			return _is_help_needed(ability.radius)
		AbilityDefinition.Kind.WARD:
			return creature.combatant.ward <= 0.0 and creature.combatant.vitals.get_health_share() < 0.85
	return true


func _is_help_needed(radius: float) -> bool:
	for node: Node in creature.get_tree().get_nodes_in_group(Combatant.GROUP):
		var ally := node as Combatant
		if (ally.team == creature.combatant.team and ally.is_alive() and ally.vitals.get_health_share() < 0.6
				and creature.combatant.get_distance_to(ally) <= radius):
			return true
	return false


## Land creatures turn along the shore instead of wading into deep water.
func _avoid_water(direction: Vector3) -> Vector3:
	if creature.state.get_definition().element == Elements.Id.TIDE or creature.state.get_definition().hovers:
		return direction
	var world := creature.context.world
	if world.is_in_water(creature.global_position + Vector3.UP * 0.2):
		return direction
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var candidate := direction.rotated(Vector3.UP, turn)
		var ahead := creature.global_position + candidate * 1.8
		var ground := world.ground_height(ahead.x, ahead.z)
		if is_nan(ground) or ground > ChunkBuild.WATER_HEIGHT - 0.5:
			return candidate
	return -direction
