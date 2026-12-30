class_name WardenBrain
extends CreatureBrain
## The Hollow Warden. It fights inside its arena in three phases, adding a spread
## of bolts and then summoned wisps as its health drops.

signal phase_changed(phase: int)

const SLAM: int = 0
const VOLLEY: int = 1
const ARENA_LIMIT: float = 34.0

var arena_center: Vector3
var phase: int = 1

var _summon_time_left: float = 0.0


func start() -> void:
	creature.set_team(Combatant.Team.HOSTILE)


func think() -> void:
	var player := creature.context.player
	if not target and player.combatant.is_alive():
		target = player.combatant
	var share := creature.combatant.vitals.get_health_share()
	var new_phase := 3 if share < 0.35 else (2 if share < 0.7 else 1)
	if new_phase > phase:
		phase = new_phase
		phase_changed.emit(phase)
		creature.context.play(&"warden_roar", creature.global_position, 1.0, 6.0)
		creature.context.effects.shock_wave(creature.global_position, 12.0, Color(0.45, 0.85, 1.0), 0.9)
		_summon_time_left = 1.0


func steer(delta: float) -> void:
	if not target:
		stop()
		return
	creature.focus_point = target.get_aim_point()
	var distance := creature.combatant.get_distance_to(target)
	if creature.can_use(SLAM) and distance < 5.0:
		creature.use_ability(SLAM, target)
	elif phase >= 2 and creature.can_use(VOLLEY) and distance > 4.0:
		if creature.use_ability(VOLLEY, target):
			_fire_side_bolts()
	var speed := creature.state.get_speed() * (1.0 + 0.25 * (phase - 1))
	if distance > 2.0:
		go_to(target.body.global_position, speed, 0.5)
	else:
		stop()
	if phase >= 3:
		_summon_time_left -= delta
		if _summon_time_left <= 0.0:
			_summon_time_left = 14.0
			_summon_wisps()


## The ability itself fires the middle bolt. These are the other four.
func _fire_side_bolts() -> void:
	var ability := creature.state.get_definition().abilities[VOLLEY]
	await creature.get_tree().create_timer(ability.wind_up).timeout
	if not is_instance_valid(creature) or not creature.combatant.is_alive() or not is_instance_valid(target):
		return
	var from := creature.combatant.get_aim_point()
	var aim := (target.get_aim_point() - from).normalized()
	for angle: float in [-0.36, -0.18, 0.18, 0.36]:
		creature.context.effects.launch(ability, creature.combatant, from, aim.rotated(Vector3.UP, angle))


func _summon_wisps() -> void:
	for i in 2:
		var angle := randf() * TAU
		var at := arena_center + Vector3(cos(angle), 0.0, sin(angle)) * 9.0 + Vector3.UP
		var wisp := creature.context.spawner.spawn(&"gloamwisp", maxi(creature.state.level - 6, 1), at)
		wisp.brain.target = target
		creature.context.effects.burst(at, Elements.get_color(Elements.Id.UMBRAL), 24, 3.0)
