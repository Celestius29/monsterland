extends TestSuite
## Checks how the traveller's body moves: feet that stay where they stand, tools that both
## hands hold, and ledges that can be climbed and those that cannot.

const GREYBOX_SCENE := preload("res://scenes/world/Greybox.tscn")
## The middle of an open floor. Blocks are built around it.
const OPEN_FLOOR := Vector3(-20.0, 0.05, 22.0)
const TICK: float = 1.0 / 60.0

var _main: Node3D
var _player: PlayerController
var _model: PlayerModel
## Where the bones ended up after PersonPose had its say, in the skeleton's space.
var _bones: Dictionary[String, Transform3D] = {}


# --- Walking and running ---

func test_gaits_are_there_and_repeat() -> void:
	var last := {"speed": 0.0, "stride": 0.0}
	for gait: Dictionary in PersonAnimator.GAITS:
		var clip := PersonMoves.get_library().get_animation(gait["clip"]) if PersonMoves.get_library().has_animation(gait["clip"]) else null
		_check(clip != null, "%s is in the library" % gait["clip"])
		if not clip:
			continue
		_check(clip.length > 0.3 and clip.get_track_count() > 20, "%s moves the whole body" % gait["clip"])
		_check(gait["speed"] > last["speed"] and gait["stride"] > last["stride"], "%s is faster and longer than the one before" % gait["clip"])
		var thigh := clip.find_track(NodePath("Skeleton3D:thigh_l"), Animation.TYPE_ROTATION_3D)
		var gap := clip.rotation_track_interpolate(thigh, 0.0).angle_to(clip.rotation_track_interpolate(thigh, clip.length))
		_check(gap < 0.12, "%s ends where it begins (%.2f rad apart)" % [gait["clip"], gap])
		last = gait


## A foot on the ground must move back exactly as fast as the body moves on.
func test_standing_feet_do_not_slide() -> void:
	# In a sprint a foot is down for only a twentieth of a second.
	for entry: Array in [[1.0, 0.16], [1.3, 0.16], [1.6, 0.16], [2.0, 0.16], [2.6, 0.16], [3.1, 0.16], [3.8, 0.16], [4.5, 0.16], [6.0, 0.20], [7.4, 0.36]]:
		var speed: float = entry[0]
		var slide := _measure_slide(speed)
		_check(slide < entry[1], "at %.1f m/s a standing foot slides little (%.0f %% of the way)" % [speed, slide * 100.0])


func test_the_back_stays_up() -> void:
	for speed: float in [1.3, 3.1, 4.5, 7.4]:
		var animator := _model.animator
		_model.set_process(false)
		animator.speed = speed
		var lean := 0.0
		var count := 0
		for i in 150:
			animator.update(TICK)
			if i > 60:
				var spine := _raw("neck_01") - _raw("pelvis")
				lean += atan2(spine.z, spine.y)
				count += 1
		_check(lean / count > -0.05 and lean / count < (0.32 if speed < 5.0 else 0.48), "at %.1f m/s the back leans %.0f degrees" % [speed, rad_to_deg(lean / count)])


func test_legs_go_where_the_body_goes() -> void:
	_model.set_physics_process(false)
	for entry: Array in [[0.0, 0.0, false], [PI * 0.5, 1.0, false], [-PI * 0.5, -1.0, false], [PI, 0.0, true]]:
		_model.animator.speed = 2.0
		_model.animator.heading = entry[0]
		await _frames_for(0.6)
		var across := _bones["thigh_l"].origin - _bones["thigh_r"].origin
		var hips := atan2(-across.z, across.x)
		var chest := _bones["upperarm_l"].origin - _bones["upperarm_r"].origin
		_check_equal(signf(snappedf(hips, 0.5)), float(entry[1]), "heading %.1f, hips turned %.2f" % [entry[0], hips])
		_check(absf(atan2(-chest.z, chest.x)) < 0.55, "and the chest still looks ahead")
		_check_equal(_model.animator._is_backing, entry[2], "backwards only when going back")


func test_steps_match_the_stride() -> void:
	_model.set_process(false)
	var steps: Array[bool] = []
	_model.animator.stepped.connect(func(is_left: bool) -> void: steps.append(is_left))
	_model.animator.speed = 4.5
	for i in 240:
		_model.animator.update(TICK)
	var expected := 4.0 * 4.5 / 2.68 * 2.0
	_check_near(steps.size(), expected, 2.0, "steps in four seconds of running")
	var is_alternating := true
	for i in range(1, steps.size()):
		is_alternating = is_alternating and steps[i] != steps[i - 1]
	_check(is_alternating, "left and right take turns")


# --- Things in the hands ---

func test_carrying_on_the_way() -> void:
	for entry: Array in [[&"iron_sword", "below the chin"], [&"stone_shovel", "off the ground"], [&"iron_axe", "over the shoulder"], [&"lumen_staff", "upright"]]:
		var item := _find_item(entry[0])
		_model.show_item(item)
		_model.animator.speed = 4.5
		await _frames_for(0.7)
		var lowest := INF
		var highest := -INF
		for i in 40:
			await get_tree().process_frame
			var tip := _tip()
			lowest = minf(lowest, tip.y)
			highest = maxf(highest, tip.y)
		_check(lowest > 0.03, "%s stays off the ground (%.2f m)" % [item.id, lowest])
		if HeldItem.get_carry(item) == PersonPose.Carry.LOW:
			_check(highest < _bones["neck_01"].origin.y, "%s stays below the face (%.2f m)" % [item.id, highest])
		elif HeldItem.get_carry(item) == PersonPose.Carry.UPRIGHT:
			_check(lowest > _bones["neck_01"].origin.y, "%s stands upright" % item.id)
	_check_equal(HeldItem.get_carry(null), PersonPose.Carry.NONE, "empty hands just swing")


## Digging, mining and chopping: both hands stay on the handle, and the head of the tool
## comes down on the beat.
func test_work_takes_both_hands() -> void:
	for entry: Array in [[&"dig", &"stone_shovel"], [&"mine", &"stone_pickaxe"], [&"chop", &"stone_axe"]]:
		var stroke := WorkStroke.get_stroke(entry[0])
		_model.show_item(_find_item(entry[1]))
		_model.aim_pitch = stroke.pitch
		_model.animator.speed = 0.0
		await _frames_for(0.4)
		_model.act(stroke.make_action())
		var start := Vector3.INF
		var at_contact := Vector3.INF
		var widest := 0.0
		while _model.animator.action_time < stroke.length - 0.3:
			await get_tree().process_frame
			var time := _model.animator.action_time
			if time > 0.22:
				var handle := _tip() - _grip()
				var hand := _bones["hand_l"] * (HeldItem.GRIP * Vector3(-1.0, 1.0, 1.0))
				var along := clampf((hand - _grip()).dot(handle.normalized()), 0.0, handle.length())
				widest = maxf(widest, hand.distance_to(_grip() + handle.normalized() * along))
			if start == Vector3.INF:
				start = _tip()
			if time >= stroke.contact and at_contact == Vector3.INF:
				at_contact = _tip()
		_check(widest < 0.09, "%s: the left hand stays on the handle (%.2f m off)" % [entry[0], widest])
		_check(at_contact.z > 0.6, "%s: the head reaches out to the work (%.2f m)" % [entry[0], at_contact.z])
		if entry[0] == &"dig":
			_check(at_contact.y < 0.25, "dig: the blade goes into the ground (%.2f m)" % at_contact.y)
		_check(stroke.contact > 0.2 and stroke.contact < stroke.length * 0.7, "%s: a wind-up before it, a recovery after" % entry[0])
		await _frames_for(0.8)
		_check(not _model.animator.is_acting(), "%s: and it ends" % entry[0])


func test_a_bare_hand_reaches_the_plant() -> void:
	_model.show_item(null)
	for height: float in [0.35, 1.3]:
		var plant := _model.body.skeleton.global_transform * Vector3(-0.05, height, 0.6)
		_model.reach_for = plant
		var stroke := WorkStroke.get_stroke(&"pick")
		_model.act(stroke.make_action())
		while _model.animator.action_time < stroke.contact + 0.03:
			await get_tree().process_frame
		var hand := _model.body.skeleton.global_transform * (_bones["hand_r"] * Vector3(0.0, 0.14, 0.0))
		_check(hand.distance_to(plant) < 0.24, "the hand comes to a plant %.2f m up (%.2f m off)" % [height, hand.distance_to(plant)])
		await _frames_for(0.8)
	_model.reach_for = Vector3.INF


func test_heavy_weapons_take_both_hands() -> void:
	for entry: Array in [[&"stone_hammer", true], [&"iron_sword", false]]:
		var item := _find_item(entry[0])
		_check_equal(PlayerFighting.get_style(item).hands_apart > 0.0, entry[1], "%s in both hands" % entry[0])


## The first-person hands hold what is held, wherever the view turns.
func test_own_arms_hold_the_tool() -> void:
	var view := HandView.new()
	_player.camera_controller.camera.add_child(view)
	view.show_person(FacePresets.make_default())
	for entry: Array in [[&"iron_sword", &""], [&"stone_hammer", &"guard"], [&"stone_shovel", &"dig"], [&"stone_pickaxe", &"mine"]]:
		var item := _find_item(entry[0])
		view.show_item(item)
		view.is_guarding = entry[1] == &"guard"
		await _frames_for(0.7)
		var beat := 0.0
		if entry[1] not in [&"", &"guard"]:
			var stroke := WorkStroke.get_stroke(entry[1])
			view.follow(stroke.make_action())
			beat = stroke.contact
		await _frames_for(maxf(beat, 0.05))
		var edge := view.held_item.get_edge(0.0)
		var eye := _player.camera_controller.camera.global_transform.affine_inverse()
		var grip := eye * edge[0]
		_check(grip.z < -0.25 and grip.z > -1.0 and absf(grip.x) < 0.6, "%s is held in front of the eyes (%.2v)" % [entry[0], grip])
		if entry[1] != &"":
			var skeleton := view.arms._body.skeleton
			var left := skeleton.global_transform * _read_bone(skeleton, "hand_l") * (HeldItem.GRIP * Vector3(-1.0, 1.0, 1.0))
			var handle := (edge[1] - edge[0]).normalized()
			var off := (left - edge[0]) - handle * (left - edge[0]).dot(handle)
			_check(off.length() < 0.12, "%s: the left hand is on it too (%.2f m off)" % [entry[0], off.length()])
	view.queue_free()


# --- Climbing ---

func test_climbing_a_ledge() -> void:
	var block := _add_block(Vector3(0, 1.1, -4.5), Vector3(4, 2.2, 12))
	var count := [0]
	_player.climbed.connect(func() -> void: count[0] += 1)
	await _jump_at_the_block()
	_check_equal(count[0], 1, "a ledge 2.2 m up is taken hold of")
	_check(_player.global_position.y > 2.1 and _player.is_on_floor(), "and stood on (%.2f m)" % _player.global_position.y)
	_check(not _player.climb.is_climbing(), "and the climb is over")
	block.queue_free()


func test_what_cannot_be_climbed() -> void:
	for entry: Array in [[Vector3(4, 3.3, 3), 0.0, "too high"], [Vector3(4, 2.2, 0.10), 0.0, "too thin to stand on"], [Vector3(4, 1.6, 8), 58.0, "too steep on top"]]:
		var size: Vector3 = entry[0]
		var block := _add_block(Vector3(0, size.y * 0.5, 1.5 - size.z * 0.5), size)
		block.rotation_degrees.x = entry[1]
		await _jump_at_the_block()
		_check(_player.global_position.y < 1.4, "a wall that is %s stops them (%.2f m)" % [entry[2], _player.global_position.y])
		block.queue_free()
		await _ticks(2)


func test_no_climbing_into_a_low_roof() -> void:
	var block := _add_block(Vector3(0, 1.1, -4.5), Vector3(4, 2.2, 12))
	var roof := _add_block(Vector3(0, 3.4, -4.5), Vector3(4, 0.4, 12))
	await _jump_at_the_block()
	_check(_player.global_position.y < 1.6, "there is no room up there (%.2f m)" % _player.global_position.y)
	block.queue_free()
	roof.queue_free()


func test_no_climbing_without_wanting_to() -> void:
	var block := _add_block(Vector3(0, 1.1, -4.5), Vector3(4, 2.2, 12))
	await _place(OPEN_FLOOR + Vector3(0, 0, 2.1))
	await _tap(KEY_SPACE)
	await _ticks(70)
	_check(_player.global_position.y < 0.3, "a jump on the spot stays a jump")
	block.queue_free()


# --- Helpers ---

func _before_each() -> void:
	_main = GREYBOX_SCENE.instantiate()
	add_child(_main)
	_player = _main.player
	_model = PlayerModel.new()
	_model.position = Vector3(40, 60, 40)
	add_child(_model)
	_bones.clear()
	var skeleton := _model.body.skeleton
	skeleton.skeleton_updated.connect(func() -> void:
		for bone: String in ["pelvis", "neck_01", "thigh_l", "thigh_r", "upperarm_l", "upperarm_r", "hand_l", "hand_r"]:
			_bones[bone] = skeleton.get_bone_global_pose(skeleton.find_bone(bone)))
	await _place(OPEN_FLOOR)


func _after_each() -> void:
	_main.queue_free()
	_model.queue_free()
	await get_tree().process_frame


func _place(at: Vector3) -> void:
	_player.teleport(at)
	await _ticks(15)


## Runs at a block that stands with its face at z = 1.5, and jumps in front of it.
func _jump_at_the_block() -> void:
	await _place(OPEN_FLOOR + Vector3(0, 0, 3.2))
	_hold(KEY_W)
	await _ticks(12)
	await _tap(KEY_SPACE)
	await _ticks(90)
	_release(KEY_W)
	await _ticks(20)


func _add_block(at: Vector3, size: Vector3) -> StaticBody3D:
	var block := StaticBody3D.new()
	block.collision_layer = PhysicsLayers.SOLID
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = size
	block.add_child(shape)
	block.position = OPEN_FLOOR + at
	_main.add_child(block)
	return block


func _find_item(id: StringName) -> ItemDefinition:
	_check(Definitions.items.has(id), "there is a %s" % id)
	return Definitions.items[id]


## Both in the skeleton's space, as the hand holds them after PersonPose.
func _grip() -> Vector3:
	return _bones["hand_r"] * HeldItem.GRIP


func _tip() -> Vector3:
	return _bones["hand_r"] * _model.held_item.tip


func _raw(bone: String) -> Vector3:
	var skeleton := _model.body.skeleton
	return skeleton.get_bone_global_pose(skeleton.find_bone(bone)).origin


static func _read_bone(skeleton: Skeleton3D, bone: String) -> Transform3D:
	for child: Node in skeleton.get_children():
		if child is BoneAttachment3D and (child as BoneAttachment3D).bone_name == bone:
			return (child as BoneAttachment3D).transform
	return Transform3D.IDENTITY


## The share of the way that a foot on the ground is dragged along, for the worse foot.
func _measure_slide(speed: float) -> float:
	var animator := _model.animator
	_model.set_process(false)
	animator.speed = speed
	for i in 90:
		animator.update(TICK)
	var worst := 0.0
	for foot: String in ["ball_l", "ball_r"]:
		var places: PackedVector3Array = []
		for i in 180:
			animator.update(TICK)
			places.append(_raw(foot))
		var lowest := INF
		for place: Vector3 in places:
			lowest = minf(lowest, place.y)
		var dragged := 0.0
		var gone := 0.0
		for i in range(1, places.size()):
			if places[i].y < lowest + 0.012 and places[i - 1].y < lowest + 0.012:
				dragged += absf(places[i].z - places[i - 1].z + speed * TICK)
				gone += speed * TICK
		worst = maxf(worst, dragged / maxf(gone, 0.001))
	return worst
