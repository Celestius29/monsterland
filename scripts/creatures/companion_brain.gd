class_name CompanionBrain
extends CreatureBrain
## Behaviour of the companion at the player's side. It follows, guards its place
## when told to stay, and helps in fights.

const LEASH: float = 24.0
const TELEPORT_DISTANCE: float = 38.0

var is_staying: bool = false

var _post: Vector3
var _idle_time: float = 0.0


func start() -> void:
	creature.set_team(Combatant.Team.PLAYER)
	creature.combatant.vitals.health_regeneration += creature.combatant.vitals.max_health * 0.008


func set_staying(should_stay: bool) -> void:
	is_staying = should_stay
	_post = creature.global_position
	target = null


func think() -> void:
	var player := creature.context.player
	var center := _post if is_staying else player.controller.global_position
	if target and target.body.global_position.distance_to(center) > LEASH:
		target = null
	if not target:
		target = _find_threat(center)
	if not is_staying and not target:
		_catch_up()


func steer(delta: float) -> void:
	_idle_time = 0.0 if target or creature.wish_speed > 0.0 else _idle_time + delta
	_settle_down()
	if target:
		fight(1.1)
		return
	creature.focus_point = Vector3.INF
	if is_staying:
		if go_to(_post, creature.state.get_speed() * 0.5, 0.8):
			creature.focus_point = creature.context.player.combatant.get_aim_point()
		return
	var player := creature.context.player.controller
	var distance := creature.global_position.distance_to(player.global_position)
	var side := Vector3.RIGHT.rotated(Vector3.UP, player.camera_controller.yaw)
	var place := player.global_position + side * (1.5 + creature.combatant.radius)
	var gap := 1.0 + creature.combatant.radius
	if creature.wish_speed == 0.0 and distance < 3.6 + gap:
		creature.focus_point = creature.context.player.combatant.get_aim_point()
		return
	# Match the player's pace when close, and hurry when far behind.
	var pace := clampf(distance / 5.0, 0.55, 1.5) * maxf(creature.state.get_speed(), 5.0)
	go_to(place, pace, gap)


## A companion that has nothing to do sits, then lies down, and naps in the end.
func _settle_down() -> void:
	if creature.model.animator.pose not in [BodyAnimator.Pose.NONE, BodyAnimator.Pose.SIT, BodyAnimator.Pose.LIE, BodyAnimator.Pose.SLEEP]:
		return
	if _idle_time > 45.0:
		creature.spend_time(BodyAnimator.Pose.SLEEP, 1.0)
	elif _idle_time > 18.0:
		creature.spend_time(BodyAnimator.Pose.LIE, 1.0)
	elif _idle_time > 5.0:
		creature.spend_time(BodyAnimator.Pose.SIT, 1.0)


func on_hit(hit: Hit) -> void:
	if not target and is_instance_valid(hit.source) and creature.combatant.can_harm(hit.source):
		target = hit.source


## Only creatures that are already fighting count as threats, so companions do not
## start fights of their own.
func _find_threat(center: Vector3) -> Combatant:
	var nearest: Combatant = null
	var best := 14.0
	for enemy: Combatant in creature.combatant.get_enemies_within(16.0):
		var other := enemy.body as Creature
		if not other or not other.brain.target or other.brain.target.team != Combatant.Team.PLAYER:
			continue
		var distance := enemy.body.global_position.distance_to(center)
		if distance < best:
			best = distance
			nearest = enemy
	return nearest


func _catch_up() -> void:
	var player := creature.context.player.controller
	if creature.global_position.distance_to(player.global_position) < TELEPORT_DISTANCE:
		return
	var behind := player.global_position + Vector3.BACK.rotated(Vector3.UP, player.camera_controller.yaw) * 3.0
	var ground := creature.context.world.ground_height(behind.x, behind.z)
	if not is_nan(ground):
		creature.global_position = Vector3(behind.x, ground + 0.5, behind.z)
		creature.velocity = Vector3.ZERO
		creature.reset_physics_interpolation()
