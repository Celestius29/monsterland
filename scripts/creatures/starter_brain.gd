class_name StarterBrain
extends CreatureBrain
## One of the keeper's young creatures, waiting to be chosen. It potters about its spot,
## and comes to look when the player is near.

const RANGE: float = 1.7

var home: Vector3

var _time_left: float = 0.0
var _destination: Vector3


func start() -> void:
	home = creature.global_position
	_destination = home
	creature.set_team(Combatant.Team.PLAYER)


func think() -> void:
	var player := creature.context.player
	var offset := player.controller.global_position - creature.global_position
	creature.focus_point = player.combatant.get_aim_point() if offset.length() < 8.0 else Vector3.INF


func steer(delta: float) -> void:
	_time_left -= delta
	if creature.wish_speed > 0.0 or creature.global_position.distance_to(_destination) > 0.9:
		if go_to(_destination, creature.state.get_speed() * 0.3, 0.4) or _time_left < -4.0:
			stop()
			_destination = creature.global_position
	if _time_left > 0.0:
		return
	_time_left = randf_range(3.0, 8.0)
	if randf() < 0.45:
		_destination = home + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.3, RANGE)
		creature.wish_speed = 0.1
		return
	# Each shows what it is like.
	var likes: Array = {
		CreatureState.Personality.CURIOUS: [BodyAnimator.Pose.PLAY, BodyAnimator.Pose.SHAKE, BodyAnimator.Pose.SIT],
		CreatureState.Personality.GENTLE: [BodyAnimator.Pose.LIE, BodyAnimator.Pose.SIT, BodyAnimator.Pose.EAT],
	}.get(creature.state.personality, [BodyAnimator.Pose.PLAY, BodyAnimator.Pose.CALL, BodyAnimator.Pose.SHAKE])
	var pose: BodyAnimator.Pose = likes[randi() % likes.size()]
	creature.spend_time(pose, _time_left - 0.4)
	if pose == BodyAnimator.Pose.CALL:
		creature.call_out(&"happy", -10.0)
