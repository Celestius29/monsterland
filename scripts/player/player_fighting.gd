class_name PlayerFighting
extends Node
## How the player fights: light and heavy blows, combinations, guarding, turning blows
## aside, dodging, drawing a bow, and being knocked about.
##
## A blow lands where the weapon goes. While it strikes, the edge of the weapon as shown
## on screen is swept from tick to tick, and whoever it passes through is hit.

signal landed(move: AttackMove, struck: Combatant, damage: float)
signal parried(source: Combatant)
## A blow was dodged at the last moment.
signal slipped(source: Combatant)
signal finished(struck: Combatant)

enum Phase { NONE, ATTACK, DODGE, HURT, DRAW }

## Holding the button this long into a wind-up turns a light blow into a heavy one.
const HOLD_SECONDS: float = 0.17
## A combination is forgotten after this pause.
const COMBO_MEMORY: float = 0.6
const DODGE_SECONDS: float = 0.62
const DODGE_DISTANCE: float = 4.3
const DODGE_COST: float = 15.0
## Nothing can hit the player between these moments of a dodge.
const DODGE_SAFE := Vector2(0.03, 0.40)
## The weapon counts as touching anyone it passes this close to.
const MARGIN: float = 0.26
const SWEEP_STEPS: int = 6
const ASSIST_ANGLE: float = deg_to_rad(55.0)
const ASSIST_REACH: float = 3.4
const PITCH_LIMITS := Vector2(-0.62, 0.70)
const DRAW_SECONDS: float = 0.85
const HAND_POWER: float = 6.0
const HAND_STAMINA: float = 5.0
const PARRY_STAGGER: float = 1.6
## A blow that passes this early in a dodge was dodged at the last moment. The next one
## struck within OPENING_SECONDS finds a gap.
const SLIP_SECONDS: float = 0.26
const OPENING_SECONDS: float = 2.2
## Someone off balance with no more than this share of their health left can be finished.
const FINISH_SHARE: float = 0.34
const FINISH_POWER: float = 1.7
const FINISH_REACH: float = 2.4

var context: GameContext
var player: PlayerCharacter
var phase: Phase = Phase.NONE
var move: AttackMove
var is_guarding: bool = false
## From 0 to 1, how far the bow is drawn.
var draw: float = 0.0

var _item: ItemDefinition
var _style: WeaponStyle
var _action: PersonAction
var _time: float = 0.0
var _target: Combatant
var _direction: Vector3
var _combo: int = 0
var _since_attack: float = INF
var _is_next_wanted: bool = false
var _is_heavy: bool = false
var _has_stepped: bool = false
var _has_released: bool = false
var _struck: Array[Combatant] = []
var _edge: Array[Vector3] = []
## When the edge was last looked at, in seconds into the blow.
var _swept_to: float = 0.0
var _guard_time: float = 0.0
var _until_look: float = 0.0
var _is_threatened: bool = false
var _opening_left: float = 0.0
var _is_finishing: bool = false
var _trail := WeaponTrail.new()


func setup(new_context: GameContext, new_player: PlayerCharacter) -> void:
	context = new_context
	player = new_player
	player.controller.input.action_requested.connect(func(action: StringName) -> void:
		if action == &"dodge":
			dodge()
		elif action == &"crouch" and player.combatant.is_alive() and phase == Phase.NONE:
			player.controller.is_crouching = not player.controller.is_crouching)
	player.combatant.guarded.connect(_on_guarded)
	player.combatant.hit_taken.connect(_on_hit_taken)
	player.combatant.evaded.connect(_on_evaded)
	player.controller.climbed.connect(_on_climbed)
	add_child(_trail)


## Whether the hands are busy with a blow, a dodge or a stagger.
func is_busy() -> bool:
	return phase != Phase.NONE


func is_threatened() -> bool:
	return _is_threatened


static func get_style(item: ItemDefinition) -> WeaponStyle:
	return Definitions.styles[item.style if item and not item.style.is_empty() else &"fists"]


## The attack button went down with this in hand.
func press(item: ItemDefinition) -> void:
	if phase == Phase.ATTACK:
		# Remembered, and struck as soon as this blow lets go.
		_is_next_wanted = _get_time() > move.wind_up * 0.6
		return
	if phase != Phase.NONE:
		return
	_item = item
	_style = get_style(item)
	if _style.kind == WeaponStyle.Kind.SHOOTING:
		_begin_draw()
	else:
		_strike(_choose_move())


func dodge() -> void:
	var controller := player.controller
	if not player.combatant.is_alive() or controller.is_swimming or not controller.is_on_floor() or phase in [Phase.DODGE, Phase.HURT]:
		return
	if phase == Phase.ATTACK and _get_time() > move.wind_up * 0.7 and _get_time() < move.wind_up + move.strike:
		return
	if not player.combatant.vitals.use_stamina(DODGE_COST):
		context.post("Out of breath.")
		return
	_leave()
	phase = Phase.DODGE
	var way := controller.get_wish()
	if way.is_zero_approx():
		way = -controller.get_facing()
	way = way.normalized()
	controller.is_crouching = false
	controller.lunge(way * DODGE_DISTANCE, DODGE_SECONDS * 0.9)
	controller.face(way, DODGE_SECONDS)
	_action = PersonAction.create(&"Roll", 0.05, 1.12, DODGE_SECONDS)
	_action.is_whole = true
	_action.fade_in = 0.06
	_action.fade_out = 0.16
	_time = 0.0
	controller.model.act(_action)
	context.play(&"roll", controller.global_position, 1.0, -6.0)
	context.objectives.notify(&"dodged")


## Lets go of whatever is going on, as when falling or changing hands.
func cancel() -> void:
	_leave()
	player.controller.model.animator.stop()
	player.controller.end_lunge()


func _physics_process(delta: float) -> void:
	if not player.combatant.is_alive():
		return
	_since_attack += delta
	_opening_left -= delta
	_time += delta
	_guard(delta)
	_watch_for_threats(delta)
	match phase:
		Phase.ATTACK:
			_follow_attack()
		Phase.DODGE:
			player.combatant.is_evading = _time > DODGE_SAFE.x and _time < DODGE_SAFE.y
			if _time >= DODGE_SECONDS:
				_leave()
		Phase.HURT:
			if _time >= _action.get_length() * 0.8:
				_leave()
		Phase.DRAW:
			_follow_draw(delta)
	var model := player.controller.model
	if phase in [Phase.NONE, Phase.DODGE, Phase.HURT] and not player.actions.is_working():
		model.aim_pitch = _get_camera_pitch() if is_guarding else 0.0
	model.animator.stance_goal = 1.0 if is_guarding or _is_threatened and _is_armed() else 0.0
	var is_both := phase == Phase.ATTACK or phase == Phase.NONE and (is_guarding or _is_threatened)
	model.animator.pose.hands_apart = get_style(player.get_selected_item()).hands_apart if is_both and _is_armed() else 0.0


func _process(delta: float) -> void:
	var is_fast := false
	if phase == Phase.ATTACK and _is_armed() and _style.kind == WeaponStyle.Kind.MELEE:
		var now := _get_time()
		is_fast = now > move.wind_up * 0.92 and now < move.wind_up + move.strike + 0.03
		_trail.strength = 0.16 + 0.07 * move.power
	var is_first_person := player.controller.camera_controller.mode == CameraController.Mode.FIRST_PERSON
	var held := player.hand_view.held_item if is_first_person else player.controller.model.held_item
	_trail.follow(held.get_edge(0.1), is_fast, delta)


# --- Blows ---

func _choose_move() -> AttackMove:
	_is_finishing = false
	var controller := player.controller
	var prey := _find_target()
	if prey and _can_finish(prey):
		_combo = 0
		_is_finishing = true
		var last: AttackMove = _style.heavy.duplicate()
		last.power *= FINISH_POWER
		last.step = maxf(last.step, FINISH_REACH)
		return last
	var wish := controller.get_wish()
	if controller.is_sprinting and _style.dash:
		return _style.dash
	if _since_attack > COMBO_MEMORY:
		_combo = 0
	if _style.retreat and _combo == 0 and wish.dot(_get_camera_forward()) < -0.55:
		return _style.retreat
	var next := _style.combo[_combo % _style.combo.size()]
	_combo += 1
	return next


func _can_finish(prey: Combatant) -> bool:
	return (_style.heavy != null and _style.kind == WeaponStyle.Kind.MELEE and prey.is_open
			and prey.vitals.health <= prey.vitals.max_health * FINISH_SHARE
			and player.combatant.get_distance_to(prey) <= FINISH_REACH)


func _strike(new_move: AttackMove) -> bool:
	var cost := (_item.stamina_cost if _item and _item.stamina_cost > 0.0 else HAND_STAMINA) * new_move.stamina
	if not player.combatant.vitals.use_stamina(cost):
		context.post("Out of breath.")
		_leave()
		return false
	phase = Phase.ATTACK
	is_guarding = false
	move = new_move
	_is_heavy = move == _style.heavy or _is_finishing
	_is_next_wanted = false
	_has_stepped = false
	_has_released = false
	_struck.clear()
	# Where the weapon is now, so that not even a very slow first frame skips the blow.
	_edge = _get_edge()
	_swept_to = 0.0
	_since_attack = 0.0
	_aim()
	_action = move.make_action()
	_time = 0.0
	var controller := player.controller
	controller.is_crouching = false
	controller.action_factor = 0.30 if _is_heavy else 0.45
	controller.face(_direction, move.get_length())
	controller.model.act(_action)
	return true


## Turns to whoever is in front, or else to where the camera looks.
func _aim() -> void:
	_target = _find_target()
	_direction = _get_camera_forward()
	var pitch := _get_camera_pitch()
	if _target:
		var chest := player.combatant.get_aim_point()
		var offset := _target.get_aim_point() - chest
		_direction = (offset * Vector3(1, 0, 1)).normalized()
		pitch = atan2(offset.y, Vector2(offset.x, offset.z).length() + 0.5)
	player.controller.model.aim_pitch = clampf(pitch, PITCH_LIMITS.x, PITCH_LIMITS.y)


func _find_target() -> Combatant:
	var pointed := player.actions.target.get_creature()
	var best: Combatant = null
	var best_score := INF
	var forward := _get_camera_forward()
	for enemy: Combatant in player.combatant.get_enemies_within(ASSIST_REACH):
		# Never turns by itself towards an animal that means no harm.
		var is_pointed := pointed != null and enemy == pointed.combatant
		if enemy.team != Combatant.Team.HOSTILE and not is_pointed:
			continue
		var offset := (enemy.body.global_position - player.controller.global_position) * Vector3(1, 0, 1)
		var angle := forward.angle_to(offset.normalized()) if offset.length() > 0.1 else 0.0
		if angle > ASSIST_ANGLE:
			continue
		var score := player.combatant.get_distance_to(enemy) + angle * 2.0 - (2.0 if is_pointed else 0.0)
		if score < best_score:
			best_score = score
			best = enemy
	return best


func _follow_attack() -> void:
	var now := _get_time()
	# Still holding the button near the end of the wind-up means a heavy blow.
	if (not _is_heavy and _style.heavy and move != _style.dash and now >= minf(HOLD_SECONDS, move.wind_up * 0.85)
			and _swept_to < move.wind_up and not _has_released and player.controller.input.is_primary_held):
		if player.combatant.vitals.stamina >= _get_cost() * _style.heavy.stamina:
			_combo = 0
			_is_finishing = false
			_strike(_style.heavy)
			return
	if not _has_stepped and now >= move.wind_up * 0.55:
		_has_stepped = true
		_step_in()
	if now >= move.wind_up and not _has_released:
		_has_released = true
		_release()
	_sweep(now)
	if now >= move.wind_up + move.strike:
		_since_attack = 0.0
		var is_open := now >= move.wind_up + move.strike + move.recovery * 0.42
		if is_open and _is_next_wanted:
			_strike(_choose_move())
		elif is_open and not player.controller.get_wish().is_zero_approx() or now >= move.get_length() - 0.05:
			_leave()


## The moment the blow goes off: its sound, and the spell of a staff.
func _release() -> void:
	var at := player.controller.global_position
	if _style.kind == WeaponStyle.Kind.CASTING and _item.ability:
		var spell: AbilityDefinition = _item.ability.duplicate()
		spell.power *= move.power
		var tip := player.controller.model.held_item.get_edge(_style.bare_length)[1]
		# In first person, and against a wall, the body's middle is the safer place.
		if player.controller.camera_controller.mode == CameraController.Mode.FIRST_PERSON or tip.distance_to(player.combatant.get_aim_point()) > 1.6:
			tip = player.combatant.get_aim_point() + _get_camera_forward() * 0.5
		var way := (player.actions.get_aim_point() - tip).normalized()
		AbilityExecutor.execute(spell, player.combatant, way, context.effects, Vector3.INF, tip)
		return
	context.play(_style.swing_sound, at + Vector3.UP, move.swing_pitch, -6.0 + 2.0 * (move.power - 1.0))


func _step_in() -> void:
	var length := move.step
	if length > 0.0 and is_instance_valid(_target):
		# Closes the gap, but never runs into them.
		length = clampf(player.combatant.get_distance_to(_target) - 0.35, 0.0, move.step * 1.5)
	elif length > 0.0 and player.controller.get_wish().is_zero_approx():
		length *= 0.45
	if absf(length) > 0.05 and player.controller.is_on_floor():
		player.controller.lunge(_direction * length, move.wind_up * 0.45 + move.strike)


func _sweep(now: float) -> void:
	var edge := _get_edge()
	var before := _edge
	var since := _swept_to
	_edge = edge
	_swept_to = now
	if before.is_empty() or now < move.wind_up or _style.kind == WeaponStyle.Kind.CASTING and not _is_near_any():
		return
	# After a slow frame the whole strike may lie between two looks, and still counts.
	if since > move.wind_up + move.strike + 0.05:
		if move.slam_radius > 0.0 and not _struck.has(null):
			_slam(edge[1])
		return
	# Two looks far apart say little about the way between them, so then the reach decides.
	var is_blurred := now - since > move.strike * 0.4
	for enemy: Combatant in player.combatant.get_enemies_within(4.5):
		if _struck.has(enemy):
			continue
		var touch := _find_touch(before, edge, enemy)
		if not touch.is_finite() and is_blurred and _is_in_reach(enemy, before, edge):
			touch = enemy.get_aim_point()
		if touch.is_finite() and AbilityExecutor.has_line_of_sight(player.combatant, enemy):
			_struck.append(enemy)
			_hit(enemy, touch, 1.0)


## Whether someone in front is as near as the weapon came, counting the step that goes with it.
func _is_in_reach(enemy: Combatant, before: Array[Vector3], now: Array[Vector3]) -> bool:
	var chest := player.combatant.get_aim_point()
	var reach := maxf(chest.distance_to(before[1]), chest.distance_to(now[1]))
	var offset := (enemy.body.global_position - player.controller.global_position) * Vector3(1, 0, 1)
	return offset.normalized().dot(_direction) > 0.7 and offset.length() <= reach + maxf(move.step, 0.0) + enemy.radius + MARGIN


## Where the moving edge meets a body, or INF. Low animals count up to hip height, or a
## sword swung by someone standing would pass over them.
func _find_touch(before: Array[Vector3], now: Array[Vector3], enemy: Combatant) -> Vector3:
	var foot := enemy.body.global_position
	var top := maxf(enemy.aim_height * 1.8, 1.0)
	var low := foot + Vector3.UP * minf(enemy.radius, top * 0.5)
	var high := foot + Vector3.UP * maxf(top - enemy.radius, top * 0.55)
	for i in SWEEP_STEPS + 1:
		var share := float(i) / SWEEP_STEPS
		var near := Geometry3D.get_closest_points_between_segments(
				before[0].lerp(now[0], share), before[1].lerp(now[1], share), low, high)
		if near[0].distance_to(near[1]) <= enemy.radius + MARGIN:
			return near[0].lerp(near[1], 0.4)
	return Vector3.INF


func _hit(enemy: Combatant, at: Vector3, share: float) -> void:
	var power := _item.damage if _item and _item.damage > 0.0 else HAND_POWER
	var way := (enemy.body.global_position - player.controller.global_position) * Vector3(1, 0, 1)
	var blow := Hit.create(power * move.power * share, Elements.Id.NONE, player.combatant, way.normalized() * move.push)
	blow.is_close = true
	blow.is_sure = _opening_left > 0.0
	blow.stagger = move.stagger * share
	blow.point = at
	var dealt := enemy.take_hit(blow)
	_opening_left = 0.0
	var is_last := not enemy.is_alive()
	if _is_finishing and is_last:
		finished.emit(enemy)
	var is_first := _struck.size() <= 1
	if is_first:
		var model := player.controller.model
		model.animator.hit_stop = clampf(0.045 + 0.035 * move.power, 0.0, 0.20 if is_last else 0.14)
		player.controller.camera_controller.kick(randf_range(-0.004, 0.004) * move.power, -0.008 * move.power)
	context.effects.show_impact(at, way.normalized(), move.power, _is_edged())
	context.play(&"impact_blade" if _is_edged() else &"impact_blunt", at, clampf(1.15 - 0.10 * move.power, 0.8, 1.1), -4.0 + move.power)
	landed.emit(move, enemy, dealt)


func _slam(at: Vector3) -> void:
	_struck.append(null)
	at.y = player.controller.global_position.y
	context.effects.shock_wave(at, move.slam_radius, Color(0.62, 0.54, 0.42), 0.35)
	context.effects.burst(at, Color(0.40, 0.33, 0.24), 26, 4.0, false)
	context.play(&"slam", at, 1.2, -6.0)
	player.controller.camera_controller.kick(0.004, -0.02)
	for enemy: Combatant in player.combatant.get_enemies_within(move.slam_radius + 2.0):
		if not _struck.has(enemy) and enemy.body.global_position.distance_to(at) <= move.slam_radius + enemy.radius:
			_struck.append(enemy)
			_hit(enemy, enemy.get_aim_point(), 0.6)


# --- Guarding ---

func _guard(delta: float) -> void:
	var item := player.get_selected_item()
	var style := get_style(item)
	# A torch is set down with the button that guards.
	var can_guard := item != null and _is_armed() and style.block_share > 0.0 and item.piece.is_empty()
	var wants := (can_guard and player.controller.input.is_secondary_held and phase == Phase.NONE
			and player.combatant.vitals.stamina > 1.0 and not player.controller.is_swimming)
	if wants and not is_guarding:
		_guard_time = 0.0
		player.controller.is_crouching = false
	elif not wants and is_guarding and phase == Phase.NONE:
		player.controller.action_factor = 1.0
	_guard_time += delta
	is_guarding = wants
	if wants:
		player.controller.action_factor = 0.5
	player.controller.is_facing_camera = wants or phase == Phase.DRAW
	player.controller.model.animator.guard_goal = 1.0 if wants else 0.0
	var combatant := player.combatant
	combatant.guard_share = style.block_share if wants else 0.0
	combatant.guard_facing = _get_camera_forward()
	combatant.is_parrying = wants and _guard_time <= style.parry_window


func _on_guarded(hit: Hit, prevented: float, is_parry: bool) -> void:
	var model := player.controller.model
	var at: Vector3 = model.held_item.get_edge(0.1)[0].lerp(model.held_item.get_edge(0.1)[1], 0.5)
	context.effects.show_impact(at, -_get_camera_forward(), 1.2 if is_parry else 0.6, true)
	if is_parry:
		context.play(&"parry", at, 1.0, 0.0)
		player.controller.camera_controller.kick(0.0, 0.012)
		model.animator.hit_stop = 0.10
		if is_instance_valid(hit.source) and hit.is_close:
			hit.source.shake_balance(PARRY_STAGGER)
			parried.emit(hit.source)
		return
	context.play(&"block", at, 1.0, -2.0)
	player.controller.camera_controller.kick(0.0, 0.008)
	player.controller.velocity += hit.push * 0.35
	var vitals := player.combatant.vitals
	var cost := prevented * get_style(player.get_selected_item()).block_cost
	if not vitals.use_stamina(cost):
		vitals.use_stamina(vitals.stamina)
		context.post("Your guard breaks.")
		_reel(&"Hit_Knockback", 0.8, 0.7)


## Dodging early costs breath. Dodging at the last moment gives it back, with an opening.
func _on_evaded(hit: Hit) -> void:
	if phase != Phase.DODGE or _time > SLIP_SECONDS or _opening_left > OPENING_SECONDS - 0.5:
		return
	var vitals := player.combatant.vitals
	vitals.stamina = minf(vitals.stamina + DODGE_COST, vitals.max_stamina)
	_opening_left = OPENING_SECONDS
	context.play(&"parry", player.controller.global_position + Vector3.UP, 1.5, -12.0)
	if is_instance_valid(hit.source):
		slipped.emit(hit.source)


func _on_climbed() -> void:
	cancel()
	var climb := PersonAction.create(&"ClimbUp_1m", 0.02, 0.60, LedgeClimb.SECONDS)
	climb.is_whole = true
	climb.fade_in = 0.10
	climb.fade_out = 0.16
	player.controller.model.act(climb)
	context.play(&"roll", player.controller.global_position + Vector3.UP, 1.25, -12.0)


# --- Being hurt ---

func _on_hit_taken(amount: float, hit: Hit) -> void:
	var share := amount / player.combatant.vitals.max_health
	player.controller.camera_controller.kick(randf_range(-0.02, 0.02), 0.02 + share * 0.08)
	var model := player.controller.model
	model.animator.pose.jolt(model.body.skeleton.global_basis.orthonormalized().inverse() * (hit.push * Vector3(1, 0, 1)).normalized() * clampf(share * 5.0, 0.25, 1.0))
	if not player.combatant.is_alive() or share < 0.05:
		return
	# A heavy blow under way is not stopped by a scratch, and neither is a dodge.
	if phase == Phase.DODGE or phase == Phase.ATTACK and _is_heavy and share < 0.25:
		return
	if share >= 0.24:
		_reel(&"Hit_Knockback", 0.75, 0.55)
		player.controller.lunge(hit.push.normalized() * 1.6, 0.4)
	else:
		_reel(&"Hit_Head" if randf() < 0.4 else &"Hit_Chest", 0.34, 0.33)


func _reel(clip: StringName, to: float, seconds: float) -> void:
	_leave()
	phase = Phase.HURT
	_time = 0.0
	_action = PersonAction.create(clip, 0.0, to, seconds)
	_action.fade_in = 0.05
	player.controller.action_factor = 0.55
	player.controller.model.act(_action)


# --- The bow ---

func _begin_draw() -> void:
	if player.inventory.count(&"arrow") <= 0:
		context.post("No arrows.")
		return
	phase = Phase.DRAW
	draw = 0.0
	player.controller.action_factor = 0.45
	player.controller.is_crouching = false
	context.play(&"bow_draw", player.controller.global_position, 1.0, -8.0)


func _follow_draw(delta: float) -> void:
	var model := player.controller.model
	draw = move_toward(draw, 1.0, delta / DRAW_SECONDS)
	model.aim_pitch = clampf(_get_camera_pitch(), -1.0, 1.0)
	model.animator.pose.bow_draw = smoothstep(0.0, 1.0, draw)
	if player.controller.input.is_primary_held:
		return
	if draw > 0.25 and player.inventory.remove(&"arrow", 1):
		var power := _item.damage * lerpf(0.35, 1.0, draw * draw)
		var from := player.combatant.get_aim_point() + Vector3.UP * 0.22 + _get_camera_forward() * 0.6
		context.effects.shoot_arrow(player.combatant, from, player.actions.get_aim_point(), power, lerpf(22.0, 46.0, draw), draw)
		player.combatant.vitals.use_stamina(minf(_item.stamina_cost, player.combatant.vitals.stamina))
		context.play(&"bow_shot", from, 1.0, -4.0)
		player.controller.camera_controller.kick(0.0, 0.006)
	_leave()


# --- Shared ---

func _leave() -> void:
	phase = Phase.NONE
	draw = 0.0
	_target = null
	player.combatant.is_evading = false
	player.controller.action_factor = 1.0
	player.controller.model.animator.pose.bow_draw = -1.0


func _get_cost() -> float:
	return _item.stamina_cost if _item and _item.stamina_cost > 0.0 else HAND_STAMINA


## Seconds into the blow as it is shown, which pauses for a moment on contact.
func _get_time() -> float:
	var animator := player.controller.model.animator
	return animator.action_time if animator.action == _action else _time


func _is_armed() -> bool:
	var item := player.get_selected_item()
	return item != null and item.category in [ItemDefinition.Category.WEAPON, ItemDefinition.Category.TOOL]


func _is_edged() -> bool:
	return _item != null and _style.id in [&"blade", &"dagger", &"axe"]


func _is_near_any() -> bool:
	return not player.combatant.get_enemies_within(1.6).is_empty()


## Hilt and tip of whatever strikes, as shown on screen.
func _get_edge() -> Array[Vector3]:
	return _get_left_fist() if move.is_left_hand else player.controller.model.held_item.get_edge(_style.bare_length)


func _get_left_fist() -> Array[Vector3]:
	var skeleton := player.controller.model.body.skeleton
	var hand := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("hand_l"))
	return [hand.origin, hand * Vector3(0.0, 0.08 + _style.bare_length, 0.0)]


func _get_camera_forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, player.controller.camera_controller.yaw)


func _get_camera_pitch() -> float:
	return clampf(player.controller.camera_controller.pitch * 0.8, PITCH_LIMITS.x, PITCH_LIMITS.y)


## Stands ready while something nearby means harm.
func _watch_for_threats(delta: float) -> void:
	_until_look -= delta
	if _until_look > 0.0:
		return
	_until_look = 0.3
	_is_threatened = false
	for enemy: Combatant in player.combatant.get_enemies_within(14.0):
		if enemy.team == Combatant.Team.HOSTILE:
			_is_threatened = true
			return
