class_name Npc
extends CharacterBody3D
## Somebody who lives in a settled place. Walks its ways between spots and does there
## what the hour, the trade and the mood suggest. DailyLife makes the choices.
##
## The ways are clear of buildings and nobody can build or dig on them, so people follow
## them exactly and only feel for the ground, which cannot get anyone stuck.

enum State { STANDING, WALKING, SETTLING, BUSY }

const PACE: float = 1.35
const RUN: float = 3.9
const TURN_RESPONSE: float = 6.0
## Seconds to step from the way onto a chair or into a bed.
const SETTLE_SECONDS: float = 0.8
## How near the player must be for people to be posed at all, and in full.
const SEEN_DISTANCE: float = 130.0
const CLOSE_DISTANCE: float = 22.0
const GREET_DISTANCE: float = 5.0
const GREET_PAUSE: float = 75.0
const DANGER_DISTANCE: float = 22.0

var definition: NpcDefinition
var place: SettledPlace
var context: GameContext
var body := PersonBody.new()
var animator: PersonAnimator
var life: DailyLife
var state: State = State.STANDING
var spot: StringName
var kind: StringName = &"stand"
var is_talking: bool = false
var is_afraid: bool = false

var _hand := BoneAttachment3D.new()
var _held := HeldItem.new()
var _line := Label3D.new()
var _mark := Label3D.new()
var _way: PackedVector3Array
var _seconds_left: float = 0.0
var _from: Transform3D
var _settling: float = 0.0
var _until_greeting: float = 0.0
var _until_beat: float = 0.0
var _until_care: float = 0.0
var _unposed: float = 0.0
var _line_left: float = 0.0
var _is_speaking: bool = false


static func create(new_definition: NpcDefinition, new_place: SettledPlace, new_context: GameContext) -> Npc:
	var npc := Npc.new()
	npc.definition = new_definition
	npc.place = new_place
	npc.context = new_context
	npc.life = DailyLife.new(npc)
	return npc


func _ready() -> void:
	name = String(definition.id).to_pascal_case()
	top_level = true
	collision_layer = PhysicsLayers.CREATURES
	collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.30
	shape.height = 1.75
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.88
	add_child(collider)
	add_child(body)
	_hand.add_child(_held)
	body.rebuilt.connect(_mount_hand)
	body.show_person(Appearance.from_data(definition.appearance))
	animator = PersonAnimator.new(body)
	animator.stepped.connect(func(_is_left: bool) -> void: Footsteps.play(context, self, global_position, false, 1.0, -14.0, 20.0))
	for label: Label3D in [_line, _mark]:
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.fixed_size = true
		label.pixel_size = 0.0008
		label.outline_size = 10
		label.hide()
		add_child(label)
	_line.font_size = 34
	_line.width = 620.0
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_line.position.y = body.get_eye_height() + 0.32
	_mark.font_size = 76
	_mark.text = "!"
	_mark.modulate = UiTheme.ACCENT
	_mark.position.y = body.get_eye_height() + 0.42
	settle_now()


func _exit_tree() -> void:
	if not _hand.get_parent():
		_hand.queue_free()


## Puts them where they would be at this hour, for when nobody saw them get there.
func settle_now() -> void:
	life.choose()
	_way = []
	global_transform = place.get_spot(spot)
	_arrive()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var distance := _get_player_distance()
	if distance > SEEN_DISTANCE:
		body.hide()
		# Out of sight only the hours matter.
		_seconds_left -= delta
		if _seconds_left <= 0.0 and not is_talking:
			settle_now()
		return
	body.show()
	_until_care -= delta
	if _until_care <= 0.0:
		_until_care = 0.5
		_look_out(distance)
	if not is_talking:
		_live(delta)
	_unposed += delta
	var pace := 1 if distance < CLOSE_DISTANCE else (2 if distance < 45.0 else 5)
	if (Engine.get_physics_frames() + get_instance_id()) % pace == 0:
		_pose(_unposed, distance)
		_unposed = 0.0


## Turns to whoever talks to them, unless they are sitting comfortably.
func begin_talk() -> void:
	is_talking = true
	_line.hide()
	if state != State.BUSY or not Activity.KINDS[kind].get("is_whole", false):
		state = State.STANDING
		_stop_activity()


func end_talk() -> void:
	is_talking = false
	_is_speaking = false
	if state == State.STANDING:
		_seconds_left = 1.0


## Moves the mouth while a line is being read.
func speak(is_speaking: bool) -> void:
	_is_speaking = is_speaking
	if is_speaking and state == State.STANDING:
		animator.play(Activity.make_action(&"talk"))
	elif state == State.STANDING:
		animator.stop()


func is_asleep() -> bool:
	return state == State.BUSY and Activity.KINDS[kind].get("is_asleep", false)


## Something said in passing, above their head.
func say(text: String, seconds: float = 4.0) -> void:
	_line.text = text
	_line.modulate.a = 1.0
	_line.show()
	_line_left = seconds
	_is_speaking = true


## Shows that they have something to tell the player.
func set_marked(is_marked: bool) -> void:
	_mark.visible = is_marked and not _line.visible


func get_eye_point() -> Vector3:
	return global_position + Vector3.UP * (body.get_eye_height() + body.position.y)


func _live(delta: float) -> void:
	match state:
		State.STANDING:
			_seconds_left -= delta
			if _seconds_left <= 0.0:
				_set_out()
		State.WALKING:
			_walk(delta)
		State.SETTLING:
			_settling = minf(_settling + delta / SETTLE_SECONDS, 1.0)
			var to := place.get_spot(spot)
			var share := smoothstep(0.0, 1.0, _settling)
			global_transform = _from.interpolate_with(to, share)
			if _settling >= 1.0:
				_arrive()
		State.BUSY:
			_seconds_left -= delta
			_keep_busy(delta)
			if _seconds_left <= 0.0 or life.is_time_to_leave():
				_set_out()


func _set_out() -> void:
	var before := spot
	var was_busy := state == State.BUSY
	life.choose()
	if was_busy and spot == before:
		if _seconds_left > 0.0:
			_arrive()
			return
	_stop_activity()
	_way = place.find_way(global_position, spot)
	state = State.WALKING


## How long the thing just chosen will last. Set by DailyLife.
func intend(new_spot: StringName, new_kind: StringName, seconds: float) -> void:
	spot = new_spot
	kind = new_kind
	_seconds_left = seconds
	place.take(spot, self)


func _walk(delta: float) -> void:
	if _way.is_empty():
		_from = global_transform
		_settling = 0.0
		state = State.SETTLING
		return
	var offset := _way[0] - global_position
	offset.y = 0.0
	var pace := RUN if is_afraid else PACE * life.pace
	# The last stretch belongs to settling, so nobody walks through the chair.
	if offset.length() < (0.9 if _way.size() == 1 else 0.35):
		_way.remove_at(0)
		return
	var direction := offset.normalized()
	var player := context.player.controller
	var gap := player.global_position - global_position
	gap.y = 0.0
	if gap.length() < 1.1 and gap.normalized().dot(direction) > 0.3:
		# Steps around the player instead of pushing.
		direction = (direction + gap.normalized().rotated(Vector3.UP, PI * 0.5)).normalized()
		pace *= 0.6
	animator.speed = pace
	var next := global_position + direction * pace * delta
	next.y = _feel_ground(next, delta)
	global_position = next
	_turn_to(direction, delta)


func _feel_ground(at: Vector3, delta: float) -> float:
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, at + Vector3.DOWN * 1.5, PhysicsLayers.WORLD | PhysicsLayers.STRUCTURES)
	var found := get_world_3d().direct_space_state.intersect_ray(ray)
	if found.is_empty():
		return at.y
	return lerpf(at.y, (found["position"] as Vector3).y, 1.0 - exp(-16.0 * delta))


func _arrive() -> void:
	state = State.BUSY
	animator.speed = 0.0
	var how := Activity.KINDS[kind]
	var action := Activity.make_action(kind)
	if action:
		animator.play(action)
	else:
		animator.stop()
	body.position.y = how.get("rise", 0.0)
	animator.pose.is_asleep = how.get("is_asleep", false)
	_held.show_item(Definitions.items.get(how.get("item", &"")))
	# Rings when the hammer lands, and not before.
	_until_beat = action.stroke.contact if action and action.stroke else float(how.get("beat", 0.0))


func _stop_activity() -> void:
	animator.stop()
	animator.speed = 0.0
	animator.pose.is_asleep = false
	animator.pose.bite_goal = 0.0
	body.position.y = 0.0
	_held.show_item(null)


func _keep_busy(delta: float) -> void:
	var how := Activity.KINDS[kind]
	if how.has("beat"):
		_until_beat -= delta
		if _until_beat <= 0.0:
			_until_beat += how["beat"]
			context.play(how["sound"], global_position, randf_range(0.95, 1.06), -9.0)
	if how.has("bites"):
		animator.pose.bite_goal = 1.0 if fmod(_seconds_left, 3.4) < 0.8 else 0.0


## Notices danger, and the player.
func _look_out(distance: float) -> void:
	var was_afraid := is_afraid
	is_afraid = false
	for node: Node in get_tree().get_nodes_in_group(Combatant.GROUP):
		var other := node as Combatant
		if other.team == Combatant.Team.HOSTILE and other.body is Creature and other.is_alive() and other.body.global_position.distance_to(global_position) < DANGER_DISTANCE:
			is_afraid = true
			break
	if is_afraid and not was_afraid and not is_asleep():
		say(life.get_cry())
		_seconds_left = 0.0
	if distance < GREET_DISTANCE and _until_greeting <= 0.0 and not is_talking and not is_asleep() and not is_afraid:
		_until_greeting = GREET_PAUSE
		if not definition.greetings.is_empty():
			say(definition.greetings[randi() % definition.greetings.size()])


func _pose(delta: float, distance: float) -> void:
	_until_greeting -= delta
	_line_left -= delta
	if _line.visible and _line_left <= 0.0:
		_line.hide()
		_is_speaking = is_talking and _is_speaking
	var pose := animator.pose
	pose.look_goal = Vector2.ZERO
	var is_seated: bool = state == State.BUSY and Activity.KINDS[kind].get("is_whole", false)
	if not is_asleep() and distance < 7.0:
		var local := global_basis.inverse() * (context.player.combatant.get_aim_point() + Vector3.UP * 0.25 - get_eye_point())
		var angle := atan2(-local.x, -local.z)
		if absf(angle) < 1.9:
			pose.look_goal = Vector2(clampf(angle, -1.0, 1.0), clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.5))
	if is_talking and not is_seated:
		_turn_to(context.player.controller.global_position - global_position, delta)
	# Lips move in syllables of uneven strength.
	var time := Time.get_ticks_msec() * 0.001
	pose.mouth = absf(sin(time * 9.0)) * (0.35 + 0.35 * sin(time * 2.3 + 1.0)) if _is_speaking else 0.0
	if state == State.STANDING:
		animator.speed = 0.0
	animator.update(delta)


func _turn_to(direction: Vector3, delta: float) -> void:
	direction.y = 0.0
	if direction.length_squared() > 0.001:
		rotation = Vector3(0.0, lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-TURN_RESPONSE * delta)), 0.0)


func _get_player_distance() -> float:
	return context.player.controller.global_position.distance_to(global_position) if context.player else INF


func _mount_hand(skeleton: Skeleton3D) -> void:
	if _hand.get_parent():
		_hand.get_parent().remove_child(_hand)
	skeleton.add_child(_hand)
	_hand.bone_name = "hand_r"
