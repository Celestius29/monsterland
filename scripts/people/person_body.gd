class_name PersonBody
extends Node3D
## A person's body: builds the figure, face, hair and clothes an Appearance asks for.
## Faces -Z. Everyone shares the same skeleton and clips, whatever their shape.

const MODELS: String = "res://assets/models/people/%s/%s.glb"
const TEXTURES: String = "res://assets/textures/people/%s"
## A new skeleton took the place of the old one. Whatever hangs on it must move across.
signal rebuilt(skeleton: Skeleton3D)

## Parts every body has.
const FEATURES: Array[String] = ["body", "eyes", "lashes", "teeth", "tongue"]
## Hip height the clips were recorded at, which is that of the broad body at rest.
const CLIP_FRAME: StringName = &"broad"

static var _frames: Dictionary[StringName, BodyFrame] = {}
static var _meshes: Dictionary[String, Mesh] = {}

var skeleton: Skeleton3D
var moves: AnimationPlayer
var appearance: Appearance

var _figure := Node3D.new()
var _tree: AnimationTree
var _pose: PersonPose
var _cloth: SpringBoneSimulator3D
var _skin: Skin
var _parts: Dictionary[String, MeshInstance3D] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}
var _rest_turns: Array[Basis] = []
var _built_frame: StringName
var _shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _init() -> void:
	# The models look along +Z, as glTF asks for.
	_figure.rotation.y = PI
	_figure.name = "Figure"
	add_child(_figure)


## Shows this person. Cheap when only a colour or a face changed.
func show_person(look: Appearance) -> void:
	appearance = look
	if _built_frame != look.frame:
		_build_frame(look.frame)
	var wanted: Array[String] = FEATURES.duplicate()
	for slot: LookPart.Slot in look.parts:
		var part := look.get_part(slot)
		if part and ResourceLoader.exists(MODELS % [look.frame, part.model]):
			wanted.append(part.model)
	for model: String in _parts.keys():
		if model not in wanted:
			_parts[model].queue_free()
			_parts.erase(model)
			for key: String in [model, model + "/trim", model + "/metal"]:
				_materials.erase(key)
	for model: String in wanted:
		if not _parts.has(model):
			_add_part(model)
	if _cloth:
		_cloth.active = look.parts.has(LookPart.Slot.CLOAK) or look.parts.get(LookPart.Slot.HAIR, &"") in [&"hair_long", &"hair_braid", &"hair_ponytail"]
	_shape(look)
	_colour(look)
	scale = Vector3.ONE * look.height


## A plain clip player, for stills and previews. People in the world use PersonAnimator.
func get_clip_player() -> AnimationPlayer:
	if not moves:
		moves = AnimationPlayer.new()
		moves.name = "Moves"
		_figure.add_child(moves)
		moves.add_animation_library(&"", PersonMoves.get_library())
	return moves


## Called by PersonAnimator. Keeps working when the body is rebuilt in another frame.
func attach_animator(tree: AnimationTree, pose: PersonPose) -> void:
	_tree = tree
	_pose = pose
	_tree.add_animation_library(&"", PersonMoves.get_library())
	if skeleton:
		_mount_animator()


func _mount_animator() -> void:
	_figure.add_child(_tree)
	_tree.active = true
	skeleton.add_child(_pose)
	_swing_cloth()


## Cloaks and long hair hang and swing by themselves.
func _swing_cloth() -> void:
	_cloth = SpringBoneSimulator3D.new()
	_cloth.name = "Cloth"
	_cloth.setting_count = 2
	for chain: Array in [["cape_0", "cape_3", 0.35, 5.5, 0.42], ["hair_0", "hair_2", 0.9, 4.0, 0.45]]:
		var i := 0 if chain[0] == "cape_0" else 1
		_cloth.set_root_bone_name(i, chain[0])
		_cloth.set_end_bone_name(i, chain[1])
		_cloth.set_extend_end_bone(i, true)
		_cloth.set_end_bone_length(i, 0.12)
		_cloth.set_stiffness(i, chain[2])
		_cloth.set_gravity(i, chain[3])
		_cloth.set_drag(i, chain[4])
		_cloth.set_radius(i, 0.03)
		_cloth.set_enable_all_child_collisions(i, true)
	skeleton.add_child(_cloth)
	for limb: Array in [["spine_02", 0.13, 0.44], ["thigh_l", 0.10, 0.46], ["thigh_r", 0.10, 0.46], ["calf_l", 0.08, 0.42], ["calf_r", 0.08, 0.42]]:
		var capsule := SpringBoneCollisionCapsule3D.new()
		capsule.bone_name = limb[0]
		capsule.radius = limb[1]
		capsule.height = limb[2]
		if limb[0] != "spine_02":
			capsule.position_offset = Vector3(0.0, limb[2] * 0.5, 0.0)
		_cloth.add_child(capsule)


func get_part_mesh(model: String) -> MeshInstance3D:
	return _parts.get(model)


## How high the eyes are above the ground.
func get_eye_height() -> float:
	return skeleton.get_bone_global_rest(skeleton.find_bone("eye_l")).origin.y * scale.y


func set_shadow_setting(setting: GeometryInstance3D.ShadowCastingSetting) -> void:
	_shadow = setting
	for part: MeshInstance3D in _parts.values():
		part.cast_shadow = setting


static func get_frame(id: StringName) -> BodyFrame:
	if not _frames.has(id):
		_frames[id] = load("res://data/people/%s.tres" % id)
	return _frames[id]


func _build_frame(id: StringName) -> void:
	_built_frame = id
	if _tree and _tree.get_parent():
		_figure.remove_child(_tree)
		skeleton.remove_child(_pose)
	moves = null
	_cloth = null
	if skeleton:
		# Hands and what they hold are not ours to throw away.
		for child: Node in skeleton.get_children():
			if child is BoneAttachment3D:
				skeleton.remove_child(child)
	for child: Node in _figure.get_children():
		_figure.remove_child(child)
		child.queue_free()
	_parts.clear()
	_materials.clear()
	var scene: Node = (load(MODELS % [id, "body"]) as PackedScene).instantiate()
	var sample: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	_skin = sample.skin.duplicate()
	sample.free()
	skeleton.get_parent().remove_child(skeleton)
	skeleton.owner = null
	scene.free()
	skeleton.name = "Skeleton3D"
	_figure.add_child(skeleton)
	_rest_turns.clear()
	for bone in skeleton.get_bone_count():
		_rest_turns.append(skeleton.get_bone_global_rest(bone).basis)
	if _tree:
		_mount_animator()
	rebuilt.emit(skeleton)


func _add_part(model: String) -> void:
	var path := MODELS % [_built_frame, model]
	if not _meshes.has(path):
		var scene: Node = (load(path) as PackedScene).instantiate()
		_meshes[path] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	var part := MeshInstance3D.new()
	part.name = model
	part.mesh = _meshes[path]
	part.skin = _skin
	part.cast_shadow = _shadow
	# Limbs swing outside the box the mesh was measured in.
	part.extra_cull_margin = 0.6
	skeleton.add_child(part)
	part.skeleton = NodePath("..")
	_parts[model] = part
	var look_part: LookPart = Definitions.looks.get(StringName(model))
	var material := PersonMaterials.make(model, _built_frame, look_part)
	_materials[model] = material
	for surface in part.mesh.get_surface_count():
		var label := (part.mesh as ArrayMesh).surface_get_name(surface)
		if label in ["trim", "metal"]:
			var fitting := PersonMaterials.make_fitting(label, look_part)
			_materials[model + "/" + label] = fitting
			part.set_surface_override_material(surface, fitting)
		else:
			part.set_surface_override_material(surface, material)


## Moves the joints along with the flesh, so knees bend at the knee in every body.
func _shape(look: Appearance) -> void:
	var frame := get_frame(look.frame)
	var places := frame.measure(look.shapes)
	var rests: Array[Transform3D] = []
	rests.resize(skeleton.get_bone_count())
	for i in frame.bones.size():
		var bone := skeleton.find_bone(frame.bones[i])
		rests[bone] = Transform3D(_rest_turns[bone], places[i])
	for bone in skeleton.get_bone_count():
		var above := skeleton.get_bone_parent(bone)
		skeleton.set_bone_rest(bone, rests[bone] if above < 0 else rests[above].affine_inverse() * rests[bone])
	for bind in _skin.get_bind_count():
		_skin.set_bind_pose(bind, rests[skeleton.find_bone(_skin.get_bind_name(bind))].affine_inverse())
	skeleton.reset_bone_poses()
	var clip_frame := get_frame(CLIP_FRAME)
	var hips := clip_frame.bones.find("pelvis")
	skeleton.motion_scale = places[frame.bones.find("pelvis")].y / clip_frame.places[hips].y
	for part: MeshInstance3D in _parts.values():
		for index in part.mesh.get_blend_shape_count() if part.mesh is ArrayMesh else 0:
			part.set_blend_shape_value(index, look.shapes.get((part.mesh as ArrayMesh).get_blend_shape_name(index), 0.0))


func _colour(look: Appearance) -> void:
	var worn := Vector4i.ZERO
	for slot: LookPart.Slot in look.parts:
		var part := look.get_part(slot)
		if part and part.cover >= 0 and _parts.has(part.model):
			worn[part.cover >> 3] |= 1 << (part.cover & 7)
	for model: String in _materials:
		_materials[model].set_shader_parameter(&"worn", worn)
	PersonMaterials.colour_skin(_materials["body"], look)
	_materials["eyes"].set_shader_parameter(&"iris", look.eye_color)
	for slot: LookPart.Slot in look.parts:
		var part := look.get_part(slot)
		if part and _materials.has(part.model):
			PersonMaterials.colour_part(_materials[part.model], part, look)
