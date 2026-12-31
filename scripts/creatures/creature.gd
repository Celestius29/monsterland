class_name Creature
extends CharacterBody3D
## A creature that is present in the world. Carries out what its brain decides:
## moving, using abilities, being hurt and fainting.

signal fainted(creature: Creature, killer: Combatant)

const GRAVITY: float = 22.0
const ACCELERATION: float = 22.0
## How close someone must be for a rushing body to hit them.
const RUSH_CONTACT: float = 0.45
## An attack stops following its target this long before it lands, so that stepping aside
## at the right moment works.
const COMMIT_SECONDS: float = 0.20
## The body closes the last of the gap this long before a strike lands.
const STEP_SECONDS: float = 0.13
const STEP_LENGTH: float = 0.95
## Between one enemy's attack on the player and the next one's.
## Shrinks from the first to the second between levels 1 and 30.
const TURN_PAUSE := Vector2(1.35, 0.35)
const TURN_RESPONSE: float = 7.0
## Feet are only fitted to the ground where it can be seen.
const FOOTING_DISTANCE: float = 14.0
## Between one cry of pain and the next.
## Milliseconds before the same word is shown again.
const RATING_PAUSE: int = 1400
const CRY_PAUSE: float = 0.7

var context: GameContext
var state: CreatureState
var combatant: Combatant
var brain: CreatureBrain
var model := CreatureModel.new()
var sounds := CreatureSounds.new(self)

## Set by the brain each tick. Zero to stand still.
var wish_direction: Vector3
var wish_speed: float = 0.0
## The point the creature turns and looks at while standing, or INF for none.
var focus_point: Vector3 = Vector3.INF
## Above zero it flies this high over the ground.
var flight_height: float = 0.0
## Set once it has been befriended and is about to go.
var is_leaving: bool = false

var _collider := CollisionShape3D.new()
var _cooldowns: Array[float] = []
var _casting: AbilityDefinition
var _cast_time_left: float = 0.0
var _cast_target: Combatant
var _cast_aim: Vector3
var _has_stepped: bool = false
var _recovery_left: float = 0.0
var _name_plate := Label3D.new()
var _is_fainting: bool = false
var _pastime_left: float = 0.0
var _joy_left: float = 0.0
var _feet: PackedVector3Array
var _last_yaw: float = 0.0
var _unposed_time: float = 0.0
var _rush: Vector3
var _rush_left: float = 0.0
var _rush_ability: AbilityDefinition
var _rush_struck: Array[Combatant] = []
var _until_spark: float = 0.0
var _reeling: float = 0.0
var _last_rating: Elements.Rating = Elements.Rating.NONE
var _rated_at: int = 0
var _until_cry: float = 0.0


static func create(new_state: CreatureState, new_context: GameContext, new_brain: CreatureBrain) -> Creature:
	var creature := Creature.new()
	creature.state = new_state
	creature.context = new_context
	creature.brain = new_brain
	new_brain.creature = creature
	return creature


func _ready() -> void:
	name = "Creature_%d" % state.id
	collision_layer = PhysicsLayers.CREATURES
	collision_mask = PhysicsLayers.SOLID | PhysicsLayers.PLAYER | PhysicsLayers.CREATURES
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.35
	combatant = Combatant.create(self)
	combatant.hit_taken.connect(_on_hit_taken)
	combatant.shrugged_off.connect(_on_shrugged_off)
	combatant.died.connect(_on_died)
	combatant.afflicted.connect(_on_afflicted)
	combatant.rushed.connect(_on_rushed)
	combatant.staggered.connect(_on_staggered)
	combatant.statuses.changed.connect(_update_name_plate)
	add_child(model)
	add_child(_collider)
	_name_plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_plate.font_size = 34
	_name_plate.outline_size = 9
	_name_plate.pixel_size = 0.0008
	_name_plate.fixed_size = true
	_name_plate.visibility_range_end = 16.0
	add_child(_name_plate)
	refresh()
	combatant.vitals.health = maxf(state.health_share, 0.05) * combatant.vitals.max_health
	brain.start()


## Applies the state after it changed: level, species or size.
func refresh() -> void:
	var definition := state.get_definition()
	model.setup(state)
	sounds.listen_to(model.animator)
	_feet = model.animator.get_rest_feet()
	var shape := CapsuleShape3D.new()
	shape.radius = definition.collision_radius * state.size
	shape.height = maxf(definition.collision_height * state.size, shape.radius * 2.0)
	_collider.shape = shape
	_collider.position.y = shape.height * 0.5
	combatant.vitals.set_max_health(state.get_max_health())
	combatant.attack = state.get_attack()
	combatant.defence = state.get_defence()
	combatant.element = definition.element
	combatant.passive = definition.passive
	combatant.vitals.health_regeneration = 0.0
	if definition.passive:
		combatant.vitals.health_regeneration = combatant.vitals.max_health * definition.passive.regeneration
	combatant.aim_height = shape.height * 0.55
	combatant.radius = shape.radius
	combatant.toughness = definition.toughness if definition.toughness > 0.0 else 0.5 + shape.radius * 1.5
	_cooldowns.clear()
	for ability: AbilityDefinition in definition.abilities:
		_cooldowns.append(randf_range(0.3, 1.2))
	_name_plate.position.y = shape.height + 0.45
	_update_name_plate()


func _physics_process(delta: float) -> void:
	if _is_fainting or not context.world.is_ready_at(global_position):
		return
	for i in _cooldowns.size():
		_cooldowns[i] = maxf(_cooldowns[i] - delta, 0.0)
	combatant.vitals.update(delta)
	combatant.is_night = context.cycle.is_night()
	_reeling -= delta
	combatant.is_open = is_reeling()
	_until_cry -= delta
	sounds.update(delta)
	if is_reeling():
		wish_speed = 0.0
	else:
		brain.update(delta)
	_update_cast(delta)
	_move(delta)
	_animate(delta)
	if global_position.y < -10.0:
		queue_free()


## Knocked off balance: it neither moves nor strikes.
func is_reeling() -> bool:
	return _reeling > 0.0


func is_casting() -> bool:
	return _casting != null


## Getting over an attack it has just made.
func is_recovering() -> bool:
	return _recovery_left > 0.0


func is_rushing() -> bool:
	return _rush_left > 0.0


func can_use(index: int) -> bool:
	return not is_casting() and not is_reeling() and not is_recovering() and index < _cooldowns.size() and _cooldowns[index] <= 0.0


## Starts an ability. It takes effect after its wind-up.
func use_ability(index: int, target: Combatant) -> bool:
	if not can_use(index):
		return false
	var ability := state.get_definition().abilities[index]
	if not _is_my_turn(ability, target):
		return false
	_casting = ability
	_cast_time_left = _casting.wind_up
	_cast_target = target
	_cooldowns[index] = _casting.cooldown
	_cast_aim = -model.global_basis.z
	_has_stepped = false
	model.animator.strike(_casting)
	call_out(&"attack", 0.0 if _casting.kind == AbilityDefinition.Kind.DASH else -4.0)
	if combatant.team != Combatant.Team.PLAYER:
		if _casting.kind == AbilityDefinition.Kind.BURST:
			context.effects.warn(global_position, _casting.radius, _casting.wind_up)
		elif _casting.kind == AbilityDefinition.Kind.ZONE and target:
			context.effects.warn(target.body.global_position, _casting.radius, _casting.wind_up)
	return true


## Against the player, enemies do not all strike at once. The strong ones leave less room.
func _is_my_turn(ability: AbilityDefinition, target: Combatant) -> bool:
	if not context.player or target != context.player.combatant or brain is WardenBrain:
		return true
	if ability.kind in [AbilityDefinition.Kind.MEND, AbilityDefinition.Kind.WARD]:
		return true
	return target.claim_attack(1 + int(state.level >= 14) + int(state.level >= 26), ability.wind_up + lerpf(TURN_PAUSE.x, TURN_PAUSE.y, clampf((state.level - 1) / 29.0, 0.0, 1.0)))


## Shows for a moment that it has noticed someone, or means to attack.
func show_mark(text: String, color: Color) -> void:
	context.effects.show_number(global_position + Vector3.UP * (_name_plate.position.y + 0.15), text, color, 72)


## Sits, eats, plays or sleeps for a while. Moving or fighting ends it.
func spend_time(pose: BodyAnimator.Pose, seconds: float) -> void:
	model.animator.pose = pose
	_pastime_left = seconds


func is_doing(pose: BodyAnimator.Pose) -> bool:
	return model.animator.pose == pose


## Shows delight, with narrowed eyes and a wagging tail.
func rejoice(seconds: float) -> void:
	_joy_left = maxf(_joy_left, seconds)


## A creature that has just been befriended celebrates, then goes into its charm. It no
## longer takes part in the world while it does.
func leave_happily() -> void:
	combatant.remove_from_group(Combatant.GROUP)
	brain = CreatureBrain.new()
	brain.creature = self
	wish_speed = 0.0
	focus_point = context.player.combatant.get_aim_point()
	collision_layer = 0
	_name_plate.hide()
	is_leaving = true
	rejoice(3.0)
	spend_time(BodyAnimator.Pose.CELEBRATE, 3.0)
	var tween := create_tween()
	tween.tween_interval(1.6)
	tween.tween_property(model, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## Something that is not present cannot be seen, struck or walked into.
func set_present(is_present: bool) -> void:
	visible = is_present
	collision_layer = PhysicsLayers.CREATURES if is_present else 0
	if is_present:
		combatant.add_to_group(Combatant.GROUP)
	else:
		combatant.remove_from_group(Combatant.GROUP)


## `kind` is idle, happy, warn, attack, hurt or howl.
func call_out(kind: StringName = &"idle", volume: float = -4.0) -> void:
	sounds.call_out(kind, volume)


func set_team(team: Combatant.Team) -> void:
	combatant.team = team
	_update_name_plate()


func _update_cast(delta: float) -> void:
	_recovery_left -= delta
	if not _casting:
		return
	_cast_time_left -= delta
	var is_close := _casting.kind in [AbilityDefinition.Kind.STRIKE, AbilityDefinition.Kind.DASH]
	if is_instance_valid(_cast_target) and not (is_close and _cast_time_left < COMMIT_SECONDS):
		focus_point = _cast_target.get_aim_point()
		_cast_aim = (focus_point - combatant.get_aim_point()).normalized()
	if _casting.kind == AbilityDefinition.Kind.STRIKE and not _has_stepped and _cast_time_left <= STEP_SECONDS:
		_has_stepped = true
		_step_in()
	if _cast_time_left <= 0.0:
		var ability := _casting
		_casting = null
		_recovery_left = ability.recovery
		var place := _cast_target.body.global_position if is_instance_valid(_cast_target) else Vector3.INF
		AbilityExecutor.execute(ability, combatant, _cast_aim, context.effects, place)


## The last stride of a bite or a blow.
func _step_in() -> void:
	if not is_instance_valid(_cast_target):
		return
	var gap := combatant.get_distance_to(_cast_target) - 0.25
	if gap > 0.05:
		_rush_ability = null
		_rush = (_cast_aim * Vector3(1, 0, 1)).normalized() * minf(gap, STEP_LENGTH) / STEP_SECONDS
		_rush_left = STEP_SECONDS


## Whoever a rushing body runs into is hit once.
func _follow_rush(delta: float) -> void:
	if not _rush_ability:
		return
	_until_spark -= delta
	if _until_spark <= 0.0 and _rush_ability.element != Elements.Id.NONE:
		_until_spark = 0.06
		context.effects.burst(combatant.get_aim_point(), Elements.get_color(_rush_ability.element), 6, 1.4)
	for enemy: Combatant in combatant.get_enemies_within(RUSH_CONTACT):
		if not _rush_struck.has(enemy):
			_rush_struck.append(enemy)
			AbilityExecutor.collide(_rush_ability, combatant, enemy, _rush.normalized(), context.effects)


func _move(delta: float) -> void:
	var definition := state.get_definition()
	var goal := wish_direction * wish_speed * combatant.statuses.get_speed_factor()
	if is_casting():
		goal *= 0.15
	elif is_recovering():
		goal *= 0.35
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(goal, ACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if _rush_left > 0.0:
		_follow_rush(delta)
		_rush_left -= delta
		horizontal = _rush
		velocity.x = _rush.x
		velocity.z = _rush.z
	var is_swimming := context.world.is_in_water(global_position + Vector3.UP * combatant.aim_height)
	if flight_height > 0.0:
		var below := context.world.ground_height(global_position.x, global_position.z)
		velocity.y = move_toward(velocity.y, clampf((below + flight_height - global_position.y) * 2.0, -5.0, 6.0), 16.0 * delta)
	elif definition.hovers:
		var ground := context.world.ground_height(global_position.x, global_position.z)
		var wanted := ground + 0.35 + sin(Time.get_ticks_msec() * 0.002 + state.id) * 0.15
		velocity.y = clampf((wanted - global_position.y) * 4.0, -5.0, 5.0)
	elif is_swimming:
		velocity.y = move_toward(velocity.y, 1.6, 14.0 * delta)
	elif is_on_floor():
		# Hop over low obstacles instead of walking against them.
		if is_on_wall() and wish_speed > 0.5:
			velocity.y = 6.4
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	var facing := horizontal
	if is_rushing() or is_recovering() and _rush_ability:
		facing = _rush
	elif is_casting():
		facing = _cast_aim
	elif horizontal.length() < 0.6:
		facing = focus_point - global_position if focus_point.is_finite() else Vector3.ZERO
	facing.y = 0.0
	if facing.length_squared() > 0.01:
		var angle := atan2(-facing.x, -facing.z)
		model.rotation.y = lerp_angle(model.rotation.y, angle, 1.0 - exp(-TURN_RESPONSE * delta))


func _animate(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var distance := camera.global_position.distance_to(global_position) if camera else 0.0
	# Movement far away is too small to see, so distant bodies are posed less often.
	var pace := 1 if distance < 16.0 else (2 if distance < 30.0 else 4)
	_unposed_time += delta
	if (Engine.get_physics_frames() + get_instance_id()) % pace != 0:
		return
	delta = _unposed_time
	_unposed_time = 0.0
	model.update_look(delta, distance)
	var look := Vector2.ZERO
	if focus_point.is_finite():
		var local := model.global_basis.inverse() * (focus_point - combatant.get_aim_point())
		look.x = clampf(atan2(-local.x, -local.z), -1.1, 1.1)
		look.y = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.6)
	var speed := Vector2(velocity.x, velocity.z).length()
	var is_airborne := flight_height > 0.0 or not is_on_floor() and not state.get_definition().hovers and absf(velocity.y) > 2.5
	var animator := model.animator
	_pastime_left -= delta
	if _pastime_left <= 0.0 or wish_speed > 0.0 or is_casting():
		animator.pose = BodyAnimator.Pose.NONE
	if is_doing(BodyAnimator.Pose.SLEEP):
		look = Vector2.ZERO
	_joy_left = maxf(_joy_left - delta, 0.0)
	animator.joy = move_toward(animator.joy, 1.0 if _joy_left > 0.0 else 0.0, delta * 3.0)
	animator.alarm = move_toward(animator.alarm, 1.0 if brain.target else 0.0, delta * 3.0)
	model.excitement = move_toward(model.excitement, 1.0 if is_casting() else (0.35 if brain.target else 0.0), delta * 3.0)
	var turn := wrapf(model.rotation.y - _last_yaw, -PI, PI) / delta
	_last_yaw = model.rotation.y
	animator.lean = lerpf(animator.lean, clampf(turn * 0.06 * minf(speed / 4.0, 1.0), -0.35, 0.35), 1.0 - exp(-6.0 * delta))
	_find_footing(delta, camera != null and is_on_floor()
			and camera.global_position.distance_squared_to(global_position) < FOOTING_DISTANCE * FOOTING_DISTANCE)
	animator.update(delta, speed, is_airborne, look)


## Measures how far the ground under each foot is above or below the body's own height.
func _find_footing(delta: float, is_near: bool) -> void:
	var space := get_world_3d().direct_space_state
	for i in _feet.size():
		var offset := 0.0
		if is_near:
			var at := model.to_global(_feet[i])
			at.y = global_position.y
			var reach := combatant.aim_height * 1.6
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * reach, at + Vector3.DOWN * reach * 0.6, PhysicsLayers.SOLID)
			var found := space.intersect_ray(ray)
			if not found.is_empty():
				offset = (found.position.y - at.y) / state.size
		model.animator.foot_offsets[i] = lerpf(model.animator.foot_offsets[i], offset, 1.0 - exp(-14.0 * delta))


func _on_hit_taken(amount: float, hit: Hit) -> void:
	velocity += hit.push / maxf(state.size * combatant.radius * 4.0, 1.0)
	model.flash()
	var rating := Elements.get_rating(hit.element, combatant.element)
	var is_strong := rating == Elements.Rating.SUPER_EFFECTIVE or hit.is_critical
	context.effects.show_number(global_position + Vector3.UP * _name_plate.position.y,
			str(ceili(amount)) + ("!" if hit.is_critical else ""), Elements.RATING_COLORS[rating], 52 if is_strong else 40)
	_show_rating(rating)
	context.play(StringName("strike_" + Elements.get_key(hit.element)), hit.point if hit.point.is_finite() else combatant.get_aim_point(), 1.0, -5.0)
	if _until_cry <= 0.0:
		_until_cry = CRY_PAUSE
		call_out(&"hurt", -3.0)
	_update_name_plate.call_deferred()
	brain.on_hit(hit)


func _on_shrugged_off(hit: Hit) -> void:
	_show_rating(Elements.Rating.IMMUNE)
	model.flash()
	brain.on_hit(hit)


## Says how well an element worked, but not on every tick of a burning floor.
func _show_rating(rating: Elements.Rating) -> void:
	var now := Time.get_ticks_msec()
	if rating == Elements.Rating.NONE or rating == _last_rating and now - _rated_at < RATING_PAUSE:
		return
	_last_rating = rating
	_rated_at = now
	context.effects.show_number(global_position + Vector3.UP * (_name_plate.position.y + 0.34),
			Elements.RATING_NAMES[rating], Elements.RATING_COLORS[rating], 30)


func _on_rushed(path: Vector3, ability: AbilityDefinition) -> void:
	var length := path.length()
	if is_instance_valid(_cast_target):
		# Carries on a little beyond where its target stood.
		length = minf(length, combatant.get_distance_to(_cast_target) + _cast_target.radius + combatant.radius + 1.6)
	_rush = path.normalized() * ability.projectile_speed
	_rush_left = length / ability.projectile_speed
	_rush_ability = ability
	_rush_struck.clear()
	_recovery_left += _rush_left
	if ability.motion == AbilityDefinition.Motion.POUNCE and is_on_floor() and flight_height <= 0.0:
		velocity.y = GRAVITY * _rush_left * 0.5


func _on_staggered(seconds: float) -> void:
	_reeling = seconds
	_casting = null
	_rush_left = 0.0
	model.animator.reel(seconds)
	context.effects.show_number(global_position + Vector3.UP * (_name_plate.position.y + 0.25), "Staggered", Color(1.0, 0.86, 0.5), 34)


func _on_afflicted(status: StatusDefinition) -> void:
	if status.interrupts:
		_casting = null
		model.animator.stop_strike()
	context.effects.show_number(global_position + Vector3.UP * (_name_plate.position.y + 0.25),
			status.display_name, Color(0.86, 0.90, 1.0), 34)


func _on_died(killer: Combatant) -> void:
	_is_fainting = true
	state.health_share = 0.0
	collision_layer = 0
	_name_plate.hide()
	call_out(&"hurt", 0.0)
	fainted.emit(self, killer)
	var tween := create_tween()
	tween.tween_property(model, "rotation:z", PI * 0.48, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(1.4)
	tween.tween_property(model, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _update_name_plate() -> void:
	var bars := roundi(combatant.vitals.get_health_share() * 10.0)
	var health := "" if bars >= 10 else "\n" + "■".repeat(bars) + "□".repeat(10 - bars)
	var element := state.get_definition().element
	var kind := "" if element == Elements.Id.NONE else "\n" + Elements.get_name_of(element)
	if not combatant.statuses.get_active().is_empty():
		kind += ", " + combatant.statuses.describe().to_lower()
	_name_plate.text = "%s  %d%s%s" % [state.get_display_name(), state.level, kind, health]
	match combatant.team:
		Combatant.Team.PLAYER:
			_name_plate.modulate = Color(0.72, 0.92, 0.72)
		Combatant.Team.HOSTILE:
			_name_plate.modulate = Color(1.0, 0.66, 0.58)
		_:
			_name_plate.modulate = Color(0.95, 0.93, 0.88)
