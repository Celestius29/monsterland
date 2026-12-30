class_name Creature
extends CharacterBody3D
## A creature that is present in the world. Carries out what its brain decides:
## moving, using abilities, being hurt and fainting.

signal fainted(creature: Creature, killer: Combatant)

const GRAVITY: float = 22.0
const ACCELERATION: float = 22.0
const TURN_RESPONSE: float = 7.0

var context: GameContext
var state: CreatureState
var combatant: Combatant
var brain: CreatureBrain
var model := CreatureModel.new()

## Set by the brain each tick. Zero to stand still.
var wish_direction: Vector3
var wish_speed: float = 0.0
## The point the creature turns and looks at while standing, or INF for none.
var focus_point: Vector3 = Vector3.INF

var _collider := CollisionShape3D.new()
var _cooldowns: Array[float] = []
var _casting: AbilityDefinition
var _cast_time_left: float = 0.0
var _cast_target: Combatant
var _name_plate := Label3D.new()
var _is_fainting: bool = false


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
	combatant.died.connect(_on_died)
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
	var shape := CapsuleShape3D.new()
	shape.radius = definition.collision_radius * state.size
	shape.height = maxf(definition.collision_height * state.size, shape.radius * 2.0)
	_collider.shape = shape
	_collider.position.y = shape.height * 0.5
	combatant.vitals.set_max_health(state.get_max_health())
	combatant.attack = state.get_attack()
	combatant.defence = state.get_defence()
	combatant.element = definition.element
	combatant.aim_height = shape.height * 0.55
	combatant.radius = shape.radius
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
	brain.update(delta)
	_update_cast(delta)
	_move(delta)
	_animate(delta)
	if global_position.y < -10.0:
		queue_free()


func is_casting() -> bool:
	return _casting != null


func can_use(index: int) -> bool:
	return not is_casting() and index < _cooldowns.size() and _cooldowns[index] <= 0.0


## Starts an ability. It takes effect after its wind-up.
func use_ability(index: int, target: Combatant) -> bool:
	if not can_use(index):
		return false
	_casting = state.get_definition().abilities[index]
	_cast_time_left = _casting.wind_up
	_cast_target = target
	_cooldowns[index] = _casting.cooldown
	model.animator.strike(_casting.wind_up + 0.25)
	if _casting.kind == AbilityDefinition.Kind.BURST and combatant.team != Combatant.Team.PLAYER:
		context.effects.warn(global_position, _casting.radius, _casting.wind_up)
	return true


func call_out(volume: float = -4.0) -> void:
	var definition := state.get_definition()
	context.play(StringName("call_%d" % definition.voice), global_position, definition.voice_pitch / state.size, volume)


func set_team(team: Combatant.Team) -> void:
	combatant.team = team
	_update_name_plate()


func _update_cast(delta: float) -> void:
	if not _casting:
		return
	_cast_time_left -= delta
	var aim := -model.global_basis.z
	if is_instance_valid(_cast_target):
		focus_point = _cast_target.get_aim_point()
		aim = focus_point - combatant.get_aim_point()
	if _cast_time_left <= 0.0:
		var ability := _casting
		_casting = null
		AbilityExecutor.execute(ability, combatant, aim.normalized(), context.effects)


func _move(delta: float) -> void:
	var definition := state.get_definition()
	var goal := wish_direction * wish_speed
	if is_casting():
		goal *= 0.15
	var horizontal := Vector3(velocity.x, 0, velocity.z).move_toward(goal, ACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	var is_swimming := context.world.is_in_water(global_position + Vector3.UP * combatant.aim_height)
	if definition.hovers:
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
	if horizontal.length() < 0.6 or is_casting():
		facing = focus_point - global_position if focus_point.is_finite() else Vector3.ZERO
	facing.y = 0.0
	if facing.length_squared() > 0.01:
		var angle := atan2(-facing.x, -facing.z)
		model.rotation.y = lerp_angle(model.rotation.y, angle, 1.0 - exp(-TURN_RESPONSE * delta))


func _animate(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	model.update_look(delta, camera.global_position.distance_to(global_position) if camera else 0.0)
	var look := Vector2.ZERO
	if focus_point.is_finite():
		var local := model.global_basis.inverse() * (focus_point - combatant.get_aim_point())
		look.x = clampf(atan2(-local.x, -local.z), -1.1, 1.1)
		look.y = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.6)
	var speed := Vector2(velocity.x, velocity.z).length()
	var is_airborne := not is_on_floor() and not state.get_definition().hovers and absf(velocity.y) > 2.5
	model.animator.update(delta, speed, is_airborne, look)


func _on_hit_taken(amount: float, hit: Hit) -> void:
	velocity += hit.push / maxf(state.size * combatant.radius * 4.0, 1.0)
	model.flash()
	var multiplier := Elements.multiplier(hit.element, combatant.element)
	var color := Color(1, 0.96, 0.88)
	if multiplier > 1.0:
		color = Color(1.0, 0.72, 0.25)
	elif multiplier < 1.0:
		color = Color(0.68, 0.70, 0.74)
	context.effects.show_number(global_position + Vector3.UP * _name_plate.position.y,
			str(ceili(amount)), color, 52 if multiplier > 1.0 else 40)
	context.play(&"hit", global_position, 1.1, -3.0)
	_update_name_plate.call_deferred()
	brain.on_hit(hit)


func _on_died(killer: Combatant) -> void:
	_is_fainting = true
	state.health_share = 0.0
	collision_layer = 0
	_name_plate.hide()
	call_out(0.0)
	fainted.emit(self, killer)
	var tween := create_tween()
	tween.tween_property(model, "rotation:z", PI * 0.48, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(1.4)
	tween.tween_property(model, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _update_name_plate() -> void:
	var bars := roundi(combatant.vitals.get_health_share() * 10.0)
	var health := "" if bars >= 10 else "\n" + "■".repeat(bars) + "□".repeat(10 - bars)
	_name_plate.text = "%s  %d%s" % [state.get_display_name(), state.level, health]
	match combatant.team:
		Combatant.Team.PLAYER:
			_name_plate.modulate = Color(0.72, 0.92, 0.72)
		Combatant.Team.HOSTILE:
			_name_plate.modulate = Color(1.0, 0.66, 0.58)
		_:
			_name_plate.modulate = Color(0.95, 0.93, 0.88)
