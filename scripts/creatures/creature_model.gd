class_name CreatureModel
extends Node3D
## The visible body of one creature.

const FUR_DISTANCE: float = 22.0

var animator: BodyAnimator

var _meshes: Array[MeshInstance3D] = []
var _genes: Vector4
var _has_fur: bool = true
var _flash: float = 0.0


func setup(state: CreatureState) -> void:
	for child: Node in get_children():
		child.free()
	_meshes.clear()
	var definition := state.get_definition()
	var scene: Node3D = (load(definition.model) as PackedScene).instantiate()
	add_child(scene)
	scale = Vector3.ONE * state.size
	_genes = Vector4(state.hue, 1.0, definition.fur_length, 0.0)
	for node: Node in scene.find_children("*", "MeshInstance3D"):
		var mesh := node as MeshInstance3D
		CreatureMaterials.apply(mesh, true)
		_meshes.append(mesh)
	_apply_genes()
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
	animator = BodyAnimator.new(skeleton, definition.collision_height * 0.5)


func update_look(delta: float, camera_distance: float) -> void:
	# Fur is ten extra layers per body, and cannot be made out from afar.
	var wants_fur := camera_distance < FUR_DISTANCE
	if wants_fur != _has_fur:
		_has_fur = wants_fur
		for mesh: MeshInstance3D in _meshes:
			CreatureMaterials.apply(mesh, wants_fur)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 4.0, 0.0)
		_apply_genes()


func flash() -> void:
	_flash = 1.0
	_apply_genes()


func _apply_genes() -> void:
	_genes.w = _flash
	for mesh: MeshInstance3D in _meshes:
		mesh.set_instance_shader_parameter(&"genes", _genes)
