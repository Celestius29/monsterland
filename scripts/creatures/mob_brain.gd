class_name MobBrain
extends WildBrain
## Behaviour of animals and enemies that cannot be befriended. Resting, wandering, fleeing
## and going home work as for wild creatures. What makes one mind an intruder, and how it
## fights, comes from its MobProfile.

## How many of a pack attack at once. The others circle.
const PACK_FRONT: int = 2
const WARNING_SECONDS: float = 1.5
const LINGER_SECONDS: float = 1.4
const LIGHT_REACH: float = 9.0
const LEAVE_RANGE: float = 46.0

var profile: MobProfile
## Everyone it lives with, itself included. Shared by all of them.
var group: Array[MobBrain] = [self]
var is_hidden: bool = false

## What each tactic is timing at the moment, such as a warning or a retreat.
var _countdown: float = 0.0
var _is_warning: bool = false
var _linger: float = 0.0
var _until_trail: float = 1.0


func start() -> void:
	profile = creature.state.get_definition().mob
	home = creature.global_position
	creature.set_team(Combatant.Team.WILD)
	_rest()
	if profile.tactic == MobProfile.Tactic.AMBUSH:
		_hide(true)


func think() -> void:
	if mode == Mode.FLEE or mode == Mode.RETURN:
		return
	if mode == Mode.FIGHT:
		_reconsider()
		return
	if profile.kind == MobProfile.Kind.WILDLIFE:
		var hunter := _find_hunter()
		if hunter:
			_scatter(hunter.global_position)
			return
	var intruder := _find_intruder()
	if not intruder:
		_is_warning = false
		_linger = 0.0
		if profile.tactic == MobProfile.Tactic.PACK and mode == Mode.REST and randf() < 0.04:
			_course_prey()
		return
	var distance := creature.combatant.get_distance_to(intruder)
	if creature.is_doing(BodyAnimator.Pose.SLEEP) and distance > WAKE_DISTANCES.x * (3.0 if _is_running(intruder) else 1.0):
		return
	creature.focus_point = intruder.get_aim_point() if distance < profile.sight * 0.7 else Vector3.INF
	_mind(intruder, distance)


func steer(delta: float) -> void:
	_countdown = maxf(_countdown - delta, 0.0)
	if creature.flight_height > 0.0 and mode != Mode.FLEE:
		creature.flight_height = 0.0
	if mode != Mode.FIGHT or not target:
		super.steer(delta)
		return
	match profile.tactic:
		MobProfile.Tactic.PACK:
			_fight_in_pack()
		MobProfile.Tactic.SWARM:
			_dart()
		MobProfile.Tactic.CREEP:
			fight()
			_foul_the_ground(delta)
		MobProfile.Tactic.STORM:
			_keep_away(8.0)
		_:
			fight()


func on_hit(hit: Hit) -> void:
	if not is_instance_valid(hit.source):
		return
	if is_hidden:
		_hide(false)
	match profile.tactic:
		MobProfile.Tactic.GRAZE:
			_scatter(hit.source.body.global_position)
		MobProfile.Tactic.STARTLE:
			_lash_out(hit.source)
		_:
			_rouse(hit.source)


# --- Noticing ---

## What it does about someone it has noticed but is not fighting yet.
func _mind(intruder: Combatant, distance: float) -> void:
	var reach := profile.patience * (2.0 if _is_running(intruder) else 1.0)
	match profile.tactic:
		MobProfile.Tactic.GRAZE:
			if distance < reach:
				if creature.state.get_definition().temperament == CreatureDefinition.Temperament.SKITTISH:
					_scatter(intruder.body.global_position)
				elif not creature.is_doing(BodyAnimator.Pose.LIE):
					# Too slow to run, and armoured enough not to need to.
					_rest(false)
					_mode_time_left = 6.0
					creature.spend_time(BodyAnimator.Pose.LIE, 6.0)
		MobProfile.Tactic.CHARGE:
			_warn_off(intruder, distance)
		MobProfile.Tactic.PACK:
			if distance < profile.patience and (_count_group() > 1 or distance < 6.0):
				_rouse(intruder)
			elif _count_group() > 1:
				# Follows at the edge of sight.
				mode = Mode.WANDER
				_mode_time_left = 2.0
				_destination = intruder.body.global_position + _get_place_around(intruder, profile.patience * 0.9)
		MobProfile.Tactic.STARTLE:
			if distance < profile.patience and _is_running(intruder):
				_lash_out(intruder)
		MobProfile.Tactic.GUARD:
			_linger = _linger + THINK_INTERVAL if distance < profile.patience else 0.0
			if _linger >= LINGER_SECONDS:
				_rouse(intruder)
		MobProfile.Tactic.AMBUSH:
			if not _is_in_light(intruder.body.global_position) and _countdown <= 0.0:
				_strike_from_nowhere(intruder)
		_:
			if distance < profile.patience:
				_rouse(intruder)


## A charging animal says so first. Whoever steps back is left alone.
func _warn_off(intruder: Combatant, distance: float) -> void:
	if distance > profile.patience * 1.25:
		_is_warning = false
	elif not _is_warning and distance < profile.patience:
		_is_warning = true
		_countdown = WARNING_SECONDS
		_rest(false)
		_mode_time_left = WARNING_SECONDS + 0.5
		creature.spend_time(BodyAnimator.Pose.SHAKE, WARNING_SECONDS)
		creature.call_out(-2.0)
	elif _is_warning and _countdown <= 0.0:
		_rouse(intruder)


func _find_intruder() -> Combatant:
	var nearest: Combatant = null
	var best := profile.sight
	for node: Node in creature.get_tree().get_nodes_in_group(Combatant.GROUP):
		var other := node as Combatant
		if other.team != Combatant.Team.PLAYER or not other.is_alive():
			continue
		var distance := creature.combatant.get_distance_to(other)
		if distance < best:
			best = distance
			nearest = other
	return nearest


func _find_hunter() -> Creature:
	for other: Creature in creature.context.spawner.get_wild():
		var habits := other.state.get_definition().mob
		if (habits and habits.tactic == MobProfile.Tactic.PACK
				and other.global_position.distance_to(creature.global_position) < profile.sight * 0.8):
			return other
	return null


func _course_prey() -> void:
	for other: Creature in creature.context.spawner.get_wild():
		var habits := other.state.get_definition().mob
		if habits and habits.kind == MobProfile.Kind.WILDLIFE and other.global_position.distance_to(creature.global_position) < 40.0:
			for member: MobBrain in _get_group():
				member.mode = Mode.WANDER
				member._mode_time_left = 7.0
				member._destination = other.global_position
			creature.call_out()
			return


func _is_running(who: Combatant) -> bool:
	var player := creature.context.player
	return player != null and who == player.combatant and player.controller.is_sprinting


func _is_in_light(point: Vector3) -> bool:
	return profile.fears_light and creature.context.settlement.is_lit(point, LIGHT_REACH)


# --- Fighting ---

func _rouse(enemy: Combatant) -> void:
	for member: MobBrain in _get_group():
		if member.mode != Mode.FIGHT:
			member._attack(enemy)
			member.creature.set_team(Combatant.Team.HOSTILE)
	_is_warning = false


func _reconsider() -> void:
	var is_lost := not target or creature.global_position.distance_to(target.body.global_position) > profile.sight * 2.0 + 6.0
	if is_lost or creature.global_position.distance_to(home) > LEAVE_RANGE or _is_shut_out():
		_give_up()
	elif creature.combatant.vitals.get_health_share() < profile.retreat_share:
		if profile.tactic == MobProfile.Tactic.PACK:
			creature.call_out(0.0)
		creature.set_team(Combatant.Team.WILD)
		_flee_from(target.body.global_position)
	elif profile.tactic == MobProfile.Tactic.AMBUSH:
		if _is_in_light(creature.global_position):
			creature.combatant.vitals.damage(creature.combatant.vitals.max_health * 0.03)
			_slip_away()
		elif _countdown <= 0.0 and not creature.is_casting():
			_slip_away()


func _give_up() -> void:
	target = null
	_go_home()
	creature.focus_point = Vector3.INF
	creature.set_team(Combatant.Team.WILD)
	if profile.tactic == MobProfile.Tactic.AMBUSH:
		_hide(true)


## The first two close in. The rest hold a ring, and step up when a place is free.
func _fight_in_pack() -> void:
	var members := _get_group()
	members.sort_custom(func(a: MobBrain, b: MobBrain) -> bool:
		return a.creature.combatant.get_distance_to(target) < b.creature.combatant.get_distance_to(target))
	if members.find(self) < PACK_FRONT:
		fight(1.05)
		return
	creature.focus_point = target.get_aim_point()
	go_to(target.body.global_position + _get_place_around(target, 5.5), creature.state.get_speed() * 0.8, 0.6)


## A place on a ring around someone, a different one for each of the group.
func _get_place_around(someone: Combatant, distance: float) -> Vector3:
	var index := maxi(group.find(self), 0)
	var from := home - someone.body.global_position
	var angle := atan2(from.x, from.z) + TAU * index / maxf(group.size(), 1.0) + Time.get_ticks_msec() * 0.0002
	return Vector3(sin(angle), 0.0, cos(angle)) * distance


func _dart() -> void:
	creature.focus_point = target.get_aim_point()
	if _countdown > 0.0:
		var away := creature.global_position - target.body.global_position
		away.y = 0.0
		creature.wish_direction = away.normalized().rotated(Vector3.UP, 0.8 if creature.state.id % 2 == 0 else -0.8)
		creature.wish_speed = creature.state.get_speed()
		return
	var was_casting := creature.is_casting()
	fight()
	if creature.is_casting() and not was_casting:
		_countdown = randf_range(1.0, 1.7)


func _keep_away(wanted: float) -> void:
	fight()
	var offset := creature.global_position - target.body.global_position
	offset.y = 0.0
	if offset.length() < wanted:
		creature.wish_direction = offset.normalized()
		creature.wish_speed = creature.state.get_speed() * 0.7
	elif offset.length() < wanted + 5.0:
		creature.wish_direction = offset.cross(Vector3.UP).normalized() * (1.0 if creature.state.id % 2 == 0 else -1.0)
		creature.wish_speed = creature.state.get_speed() * 0.4


func _foul_the_ground(delta: float) -> void:
	_until_trail -= delta
	if _until_trail > 0.0:
		return
	_until_trail = 2.2
	for ability: AbilityDefinition in creature.state.get_definition().abilities:
		if ability.kind == AbilityDefinition.Kind.ZONE:
			creature.context.effects.taint_ground(ability, creature.combatant, creature.global_position)
			return


# --- Ambush ---

func _strike_from_nowhere(enemy: Combatant) -> void:
	var behind := enemy.body.global_transform.basis.z
	var player := creature.context.player
	if player and enemy == player.combatant:
		behind = Vector3.BACK.rotated(Vector3.UP, player.controller.camera_controller.yaw)
	_appear_near(enemy, behind.rotated(Vector3.UP, randf_range(-0.7, 0.7)), 4.5)
	_rouse(enemy)
	_countdown = randf_range(5.0, 8.0)


## Goes out like a lamp, and comes back from another side.
func _slip_away() -> void:
	var enemy := target
	_hide(true)
	target = null
	mode = Mode.REST
	_mode_time_left = 30.0
	_countdown = randf_range(1.6, 3.0)
	creature.set_team(Combatant.Team.WILD)
	if enemy:
		home = creature.global_position


func _appear_near(enemy: Combatant, direction: Vector3, distance: float) -> void:
	var at := enemy.body.global_position + direction.normalized() * distance
	var ground := creature.context.world.ground_height(at.x, at.z)
	if not is_nan(ground) and absf(ground - enemy.body.global_position.y) < 4.0:
		creature.global_position = Vector3(at.x, ground + 0.4, at.z)
		creature.reset_physics_interpolation()
	home = creature.global_position
	_hide(false)


func _hide(should_hide: bool) -> void:
	if is_hidden == should_hide:
		return
	is_hidden = should_hide
	creature.set_present(not should_hide)
	creature.context.effects.burst(creature.combatant.get_aim_point(), Elements.get_color(Elements.Id.UMBRAL), 26, 2.4)
	if not should_hide:
		creature.call_out()


# --- Running away ---

func _lash_out(enemy: Combatant) -> void:
	if creature.can_use(1):
		creature.use_ability(1, enemy)
	for member: MobBrain in _get_group():
		member._flee_from(enemy.body.global_position)


func _scatter(danger: Vector3) -> void:
	for member: MobBrain in _get_group():
		if member.mode != Mode.FLEE:
			member._flee_from(danger)


func _flee_from(danger: Vector3) -> void:
	super._flee_from(danger)
	if profile.can_fly:
		var away := (creature.global_position - danger) * Vector3(1, 0, 1)
		_destination = creature.global_position + away.normalized().rotated(Vector3.UP, randf_range(-0.4, 0.4)) * 48.0
		_mode_time_left = 9.0
		creature.flight_height = randf_range(7.0, 12.0)
	elif profile.kind == MobProfile.Kind.WILDLIFE:
		_destination = creature.global_position + (_destination - creature.global_position) * 1.6


func _get_group() -> Array[MobBrain]:
	var alive: Array[MobBrain] = []
	for member: MobBrain in group:
		if is_instance_valid(member.creature) and member.creature.combatant and member.creature.combatant.is_alive():
			alive.append(member)
	return alive


func _count_group() -> int:
	return _get_group().size()
