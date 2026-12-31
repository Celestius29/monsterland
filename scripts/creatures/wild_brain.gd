class_name WildBrain
extends CreatureBrain
## Behaviour of untamed creatures. Species set the temperament, and the
## individual's personality bends it.

enum Mode { REST, WANDER, FLEE, FIGHT, RETURN, SEARCH }

const HOME_RANGE: float = 14.0
const CHASE_RANGE: float = 26.0
const SIGHT: float = 13.0
## Seconds after losing sight of someone before it goes to look, and how long it looks.
const LOSE_SECONDS: float = 3.0
const SEARCH_SECONDS: float = 7.0
## Having given up on someone, it leaves them be for a while.
const TRUCE_SECONDS: float = 14.0
## Seconds it keeps trying to reach a target it cannot see, or its home.
const PERSISTENCE: float = 7.0
## A sleeper wakes when someone is this close, or runs within the second distance.
const WAKE_DISTANCES := Vector2(2.4, 8.0)

var mode: Mode = Mode.REST
var home: Vector3
var senses: Senses

var _destination: Vector3
var _mode_time_left: float = 0.0
var _out_of_reach: float = 0.0
var _truce_left: float = 0.0


func start() -> void:
	home = creature.global_position
	senses = Senses.new(creature)
	senses.sight = SIGHT
	creature.set_team(Combatant.Team.HOSTILE if _is_hostile() else Combatant.Team.WILD)
	_rest()


func think() -> void:
	if mode == Mode.FLEE or mode == Mode.RETURN:
		return
	var player := creature.context.player
	if mode == Mode.FIGHT:
		if target:
			senses.observe(target, THINK_INTERVAL, true)
		if not target or creature.global_position.distance_to(home) > CHASE_RANGE or _is_shut_out():
			target = null
			_go_home()
		elif _wants_to_escape():
			_flee_from(target.body.global_position)
		elif senses.unnoticed > LOSE_SECONDS:
			_search()
		return
	if not player or not player.combatant.is_alive():
		return
	senses.observe(player.combatant, THINK_INTERVAL, mode == Mode.SEARCH)
	if mode == Mode.SEARCH:
		if senses.unnoticed < 0.1:
			_attack(player.combatant)
		return
	var distance := creature.combatant.get_distance_to(player.combatant)
	if creature.is_doing(BodyAnimator.Pose.SLEEP):
		if distance > (WAKE_DISTANCES.y if player.controller.is_sprinting else WAKE_DISTANCES.x):
			return
		_rest(false)
	creature.focus_point = player.combatant.get_aim_point() if distance < 9.0 else Vector3.INF
	match creature.state.get_definition().temperament:
		CreatureDefinition.Temperament.HOSTILE:
			if senses.is_aware and _truce_left <= 0.0:
				_attack(player.combatant)
		CreatureDefinition.Temperament.TERRITORIAL:
			if distance < _get_territory() and senses.is_aware and _truce_left <= 0.0 and not _is_trusting():
				_attack(player.combatant)
		CreatureDefinition.Temperament.SKITTISH:
			# Walking up slowly works. Running does not.
			var alarm := 7.0 if player.controller.is_sprinting else 2.6
			if distance < alarm * _get_shyness() and not _is_trusting():
				_flee_from(player.controller.global_position)


func steer(delta: float) -> void:
	_mode_time_left -= delta
	_truce_left -= delta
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
		Mode.SEARCH:
			_look_for_them()
		Mode.RETURN:
			creature.combatant.vitals.heal(creature.combatant.vitals.max_health * 0.15 * delta)
			if go_to(home, creature.state.get_speed() * 0.7, 2.0):
				_rest()
			elif _mode_time_left <= 0.0:
				home = creature.global_position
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


## Goes to where they were last, and looks about.
func _search() -> void:
	target = null
	mode = Mode.SEARCH
	_mode_time_left = SEARCH_SECONDS
	_destination = senses.last_known
	creature.show_mark("?", Color(1.0, 0.86, 0.45))


func _look_for_them() -> void:
	if go_to(_destination, creature.state.get_speed() * 0.6, 1.5):
		var angle := creature.model.rotation.y + sin(_mode_time_left * 1.7) * 1.4
		creature.focus_point = creature.combatant.get_aim_point() + Vector3.FORWARD.rotated(Vector3.UP, angle) * 4.0
	if _mode_time_left <= 0.0:
		_go_home()


func _go_home() -> void:
	senses.forget()
	_truce_left = TRUCE_SECONDS
	creature.focus_point = Vector3.INF
	mode = Mode.RETURN
	_mode_time_left = PERSISTENCE * 2.0


## True once something solid has stood between it and its target for a while.
func _is_shut_out() -> bool:
	if creature.combatant.get_distance_to(target) < 3.5 or has_clear_shot():
		_out_of_reach = 0.0
		return false
	_out_of_reach += THINK_INTERVAL
	return _out_of_reach > PERSISTENCE


func _attack(enemy: Combatant) -> void:
	_out_of_reach = 0.0
	senses.alert(enemy.body.global_position)
	if mode != Mode.FIGHT:
		creature.call_out(&"warn")
		if enemy.team == Combatant.Team.PLAYER:
			creature.show_mark("!", Color(1.0, 0.42, 0.30))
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
		creature.call_out(&"warn", -7.0)
	mode = Mode.FLEE


func _rest(may_settle: bool = true) -> void:
	mode = Mode.REST
	_mode_time_left = randf_range(1.5, 6.0)
	creature.spend_time(BodyAnimator.Pose.NONE, 0.0)
	if may_settle and randf() < 0.65:
		_settle()


## Chooses something to do on the spot. What a creature likes depends on the hour and on
## its personality.
func _settle() -> void:
	var state := creature.state
	var cycle := creature.context.cycle
	var is_bedtime := _keeps_hours() and cycle != null and cycle.is_night() != state.get_definition().is_nocturnal
	if is_bedtime and randf() < 0.8:
		_mode_time_left = randf_range(25.0, 60.0)
		creature.spend_time(BodyAnimator.Pose.SLEEP, _mode_time_left)
		return
	var likes: Dictionary[BodyAnimator.Pose, float] = {
		BodyAnimator.Pose.EAT: 3.0, BodyAnimator.Pose.SIT: 2.0, BodyAnimator.Pose.LIE: 1.5,
		BodyAnimator.Pose.SHAKE: 0.7, BodyAnimator.Pose.CALL: 0.5, BodyAnimator.Pose.PLAY: 0.6,
	}
	match state.personality:
		CreatureState.Personality.CURIOUS, CreatureState.Personality.BOLD:
			likes[BodyAnimator.Pose.PLAY] = 2.5
		CreatureState.Personality.TIMID:
			likes[BodyAnimator.Pose.LIE] = 3.0
			likes[BodyAnimator.Pose.CALL] = 0.1
		CreatureState.Personality.FIERCE:
			likes[BodyAnimator.Pose.CALL] = 1.6
	var poses := likes.keys()
	var pick := randf() * float(likes.values().reduce(func(sum: float, value: float) -> float: return sum + value))
	for pose: BodyAnimator.Pose in poses:
		pick -= likes[pose]
		if pick <= 0.0:
			var is_brief := pose in [BodyAnimator.Pose.SHAKE, BodyAnimator.Pose.CALL]
			_mode_time_left = randf_range(0.9, 1.4) if is_brief else randf_range(4.0, 12.0)
			creature.spend_time(pose, _mode_time_left)
			if pose == BodyAnimator.Pose.CALL:
				creature.call_out(&"howl" if creature.state.get_definition().is_nocturnal == creature.context.cycle.is_night() and randf() < 0.3 else &"idle", -6.0)
			return


## Whether it sleeps the night, or the day, away.
func _keeps_hours() -> bool:
	return true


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
