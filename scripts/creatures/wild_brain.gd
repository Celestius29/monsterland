class_name WildBrain
extends CreatureBrain
## Behaviour of untamed creatures. Species set the temperament, and the
## individual's personality bends it.

enum Mode { REST, WANDER, FLEE, FIGHT, RETURN }

const HOME_RANGE: float = 14.0
const CHASE_RANGE: float = 30.0

var mode: Mode = Mode.REST
var home: Vector3

var _destination: Vector3
var _mode_time_left: float = 0.0


func start() -> void:
	home = creature.global_position
	creature.set_team(Combatant.Team.HOSTILE if _is_hostile() else Combatant.Team.WILD)
	_rest()


func think() -> void:
	if mode == Mode.FLEE or mode == Mode.RETURN:
		return
	var player := creature.context.player
	if mode == Mode.FIGHT:
		if not target or creature.global_position.distance_to(home) > CHASE_RANGE:
			target = null
			mode = Mode.RETURN
		elif _wants_to_escape():
			_flee_from(target.body.global_position)
		return
	if not player or not player.combatant.is_alive():
		return
	var distance := creature.combatant.get_distance_to(player.combatant)
	creature.focus_point = player.combatant.get_aim_point() if distance < 9.0 else Vector3.INF
	match creature.state.get_definition().temperament:
		CreatureDefinition.Temperament.HOSTILE:
			if distance < 18.0:
				_attack(player.combatant)
		CreatureDefinition.Temperament.TERRITORIAL:
			if distance < _get_territory() and not _is_trusting():
				_attack(player.combatant)
		CreatureDefinition.Temperament.SKITTISH:
			# Walking up slowly works. Running does not.
			var alarm := 7.0 if player.controller.is_sprinting else 2.6
			if distance < alarm * _get_shyness() and not _is_trusting():
				_flee_from(player.controller.global_position)


func steer(delta: float) -> void:
	_mode_time_left -= delta
	match mode:
		Mode.REST:
			stop()
			if _mode_time_left <= 0.0:
				_wander()
		Mode.WANDER:
			if go_to(_destination, creature.state.get_speed() * 0.32) or _mode_time_left <= 0.0:
				_rest()
		Mode.FLEE:
			if go_to(_destination, creature.state.get_speed() * 1.1, 1.0) or _mode_time_left <= 0.0:
				home = creature.global_position
				_rest()
		Mode.FIGHT:
			if target:
				fight()
		Mode.RETURN:
			creature.combatant.vitals.heal(creature.combatant.vitals.max_health * 0.15 * delta)
			if go_to(home, creature.state.get_speed() * 0.7, 2.0):
				_rest()


func on_hit(hit: Hit) -> void:
	if not is_instance_valid(hit.source):
		return
	creature.state.trust = maxf(creature.state.trust - 25.0, 0.0)
	var is_skittish := creature.state.get_definition().temperament == CreatureDefinition.Temperament.SKITTISH
	var is_brave := creature.state.personality in [
			CreatureState.Personality.BOLD, CreatureState.Personality.FIERCE]
	if is_skittish and not is_brave and creature.combatant.vitals.get_health_share() > 0.35:
		_flee_from(hit.source.body.global_position)
	else:
		# A cornered creature turns to fight.
		_attack(hit.source)


func calm() -> void:
	target = null
	creature.focus_point = Vector3.INF
	_rest()


func _attack(enemy: Combatant) -> void:
	if mode != Mode.FIGHT:
		creature.call_out()
	target = enemy
	mode = Mode.FIGHT


func _flee_from(danger: Vector3) -> void:
	var away := creature.global_position - danger
	away.y = 0.0
	away = away.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	_destination = creature.global_position + away * randf_range(12.0, 18.0)
	_mode_time_left = 5.0
	target = null
	if mode != Mode.FLEE:
		creature.call_out()
	mode = Mode.FLEE


func _rest() -> void:
	mode = Mode.REST
	_mode_time_left = randf_range(1.5, 6.0)


func _wander() -> void:
	mode = Mode.WANDER
	_mode_time_left = 9.0
	_destination = home + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, HOME_RANGE)


func _is_hostile() -> bool:
	return creature.state.get_definition().temperament == CreatureDefinition.Temperament.HOSTILE


func _is_trusting() -> bool:
	return creature.state.trust >= 35.0


func _wants_to_escape() -> bool:
	return (creature.state.personality == CreatureState.Personality.TIMID
			and creature.combatant.vitals.get_health_share() < 0.3)


func _get_shyness() -> float:
	match creature.state.personality:
		CreatureState.Personality.TIMID:
			return 1.6
		CreatureState.Personality.CURIOUS, CreatureState.Personality.BOLD:
			return 0.55
	return 1.0


func _get_territory() -> float:
	return 9.0 if creature.state.personality == CreatureState.Personality.FIERCE else 5.0
