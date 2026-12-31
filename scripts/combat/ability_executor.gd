class_name AbilityExecutor
extends RefCounted
## Carries out abilities once their wind-up is over.

## Strikes reach targets within this angle of the aim direction.
const STRIKE_ANGLE: float = deg_to_rad(48.0)
## What a strike can still touch, against the reach it is started from. The body closes
## the rest of the gap.
const CONTACT_SHARE: float = 0.62
const CONE_ANGLE: float = deg_to_rad(34.0)
## Angle between the projectiles of a volley.
const VOLLEY_STEP: float = 0.13


static func execute(ability: AbilityDefinition, user: Combatant, aim: Vector3, effects: CombatEffects,
		target_point: Vector3 = Vector3.INF, muzzle: Vector3 = Vector3.INF) -> void:
	# Where shots leave from: the end of a staff, or else the middle of the body.
	if not muzzle.is_finite():
		muzzle = user.get_aim_point() + _flat(aim) * user.radius
	var color := Elements.get_color(ability.element)
	if ability.kind not in [AbilityDefinition.Kind.STRIKE, AbilityDefinition.Kind.DASH, AbilityDefinition.Kind.PROJECTILE, AbilityDefinition.Kind.VOLLEY]:
		effects.context.play(StringName("cast_" + Elements.get_key(ability.element)), user.body.global_position, 0.9, -2.0)
	match ability.kind:
		AbilityDefinition.Kind.STRIKE:
			var target := find_strike_target(user, aim, ability.reach * CONTACT_SHARE + 0.15)
			if target:
				var blow := Hit.from_ability(ability, user, _flat(aim) * 4.0, Surroundings.get_favour(ability, effects.context, user.body))
				blow.is_close = true
				target.take_hit(blow)
				effects.burst(target.get_aim_point(), color, 8, 2.5, ability.element != Elements.Id.NONE)
		AbilityDefinition.Kind.PROJECTILE:
			effects.launch(ability, user, muzzle, aim)
		AbilityDefinition.Kind.BURST:
			effects.shock_wave(user.body.global_position, ability.radius, color)
			effects.burst(user.get_aim_point(), color, 40, 7.0)
			effects.context.play(&"slam", user.body.global_position, 1.1, -7.0)
			for enemy: Combatant in user.get_enemies_within(ability.radius):
				var push := (enemy.body.global_position - user.body.global_position).normalized() * 6.0
				enemy.take_hit(Hit.from_ability(ability, user, push + Vector3.UP * 2.0, Surroundings.get_favour(ability, effects.context, user.body)))
		AbilityDefinition.Kind.MEND:
			effects.shock_wave(user.body.global_position, ability.radius, color, 0.8)
			for node: Node in user.get_tree().get_nodes_in_group(Combatant.GROUP):
				var ally := node as Combatant
				if ally.team == user.team and ally.is_alive() and user.get_distance_to(ally) <= ability.radius:
					ally.vitals.heal(ability.power * (1.0 + user.attack / 40.0))
					effects.burst(ally.get_aim_point(), color, 12, 1.5)


		AbilityDefinition.Kind.DASH:
			_dash(ability, user, _flat(aim), effects)
		AbilityDefinition.Kind.CONE:
			effects.breathe(user.get_aim_point() + _flat(aim) * user.radius, aim, ability.reach, color)
			for enemy: Combatant in user.get_enemies_within(ability.reach):
				var toward := _flat(enemy.body.global_position - user.body.global_position)
				if _flat(aim).angle_to(toward) <= CONE_ANGLE and has_line_of_sight(user, enemy):
					enemy.take_hit(Hit.from_ability(ability, user, toward * 5.0, Surroundings.get_favour(ability, effects.context, user.body)))
		AbilityDefinition.Kind.VOLLEY:
			effects.context.play(StringName("cast_" + Elements.get_key(ability.element)), muzzle, 1.1, -3.0)
			for i in ability.count:
				var turn := (i - (ability.count - 1) * 0.5) * VOLLEY_STEP
				effects.launch(ability, user, muzzle, aim.rotated(Vector3.UP, turn), true)
		AbilityDefinition.Kind.WARD:
			user.raise_ward(ability.power * (1.0 + user.defence / 40.0), ability.seconds)
			effects.shroud(user, color, ability.seconds)
		AbilityDefinition.Kind.ZONE:
			var place := target_point if target_point.is_finite() else user.body.global_position + _flat(aim) * 5.0
			effects.taint_ground(ability, user, place)


static func has_line_of_sight(from: Combatant, to: Combatant) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from.get_aim_point(), to.get_aim_point(), PhysicsLayers.SOLID)
	return from.body.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Only starts the rush. The body then moves, and hits whoever it runs into.
static func _dash(ability: AbilityDefinition, user: Combatant, aim: Vector3, effects: CombatEffects) -> void:
	var distance := ability.reach
	var path := PhysicsRayQueryParameters3D.create(user.get_aim_point(), user.get_aim_point() + aim * distance, PhysicsLayers.SOLID)
	var wall := user.body.get_world_3d().direct_space_state.intersect_ray(path)
	if not wall.is_empty():
		distance = maxf(user.get_aim_point().distance_to(wall.position) - user.radius, 0.0)
	user.rushed.emit(aim * distance, ability)
	effects.context.play(&"swing_heavy" if user.radius > 0.4 else &"swing", user.body.global_position, 0.9, -4.0)


## Someone the user has run into in the course of a dash.
static func collide(ability: AbilityDefinition, user: Combatant, enemy: Combatant, way: Vector3, effects: CombatEffects) -> void:
	var blow := Hit.from_ability(ability, user, way * 6.0 + Vector3.UP * 2.0, Surroundings.get_favour(ability, effects.context, user.body))
	blow.is_close = true
	enemy.take_hit(blow)
	effects.burst(enemy.get_aim_point(), Elements.get_color(ability.element), 14, 4.0, ability.element != Elements.Id.NONE)


static func find_strike_target(user: Combatant, aim: Vector3, reach: float) -> Combatant:
	var best: Combatant = null
	var best_score := INF
	for enemy: Combatant in user.get_enemies_within(reach):
		var toward := enemy.body.global_position - user.body.global_position
		var angle := _flat(aim).angle_to(_flat(toward)) if _flat(toward) != Vector3.ZERO else 0.0
		if angle > STRIKE_ANGLE:
			continue
		var score := user.get_distance_to(enemy) + angle * 1.5
		if score < best_score:
			best_score = score
			best = enemy
	return best


static func _flat(direction: Vector3) -> Vector3:
	return Vector3(direction.x, 0.0, direction.z).normalized()
