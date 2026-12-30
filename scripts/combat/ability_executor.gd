class_name AbilityExecutor
extends RefCounted
## Carries out abilities once their wind-up is over.

## Strikes reach targets within this angle of the aim direction.
const STRIKE_ANGLE: float = deg_to_rad(65.0)


static func execute(ability: AbilityDefinition, user: Combatant, aim: Vector3, effects: CombatEffects) -> void:
	var color := Elements.COLORS[ability.element]
	match ability.kind:
		AbilityDefinition.Kind.STRIKE:
			var target := find_strike_target(user, aim, ability.reach)
			if target:
				target.take_hit(Hit.create(ability.power, ability.element, user, _flat(aim) * 4.0))
				effects.burst(target.get_aim_point(), color, 8, 2.5, ability.element != Elements.Id.NONE)
		AbilityDefinition.Kind.PROJECTILE:
			effects.launch(ability, user, user.get_aim_point() + _flat(aim) * user.radius, aim)
		AbilityDefinition.Kind.BURST:
			effects.shock_wave(user.body.global_position, ability.radius, color)
			effects.burst(user.get_aim_point(), color, 40, 7.0)
			effects.context.play(&"slam", user.body.global_position, 1.3, -4.0)
			for enemy: Combatant in user.get_enemies_within(ability.radius):
				var push := (enemy.body.global_position - user.body.global_position).normalized() * 6.0
				enemy.take_hit(Hit.create(ability.power, ability.element, user, push + Vector3.UP * 2.0))
		AbilityDefinition.Kind.MEND:
			effects.shock_wave(user.body.global_position, ability.radius, color, 0.8)
			for node: Node in user.get_tree().get_nodes_in_group(Combatant.GROUP):
				var ally := node as Combatant
				if ally.team == user.team and ally.is_alive() and user.get_distance_to(ally) <= ability.radius:
					ally.vitals.heal(ability.power * (1.0 + user.attack / 40.0))
					effects.burst(ally.get_aim_point(), color, 12, 1.5)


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
