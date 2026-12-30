class_name CreatureModel
extends Node3D
## The visible body of one creature.

## Beyond these distances the coat has fewer layers, then none.
const FULL_COAT_DISTANCE: float = 9.0
const FUR_DISTANCE: float = 26.0

var animator: BodyAnimator
## Makes embers, crystals and markings burn brighter, from 0 to 1.
var excitement: float = 0.0

var _meshes: Array[MeshInstance3D] = []
var _genes: Vector4
var _coat: CreatureMaterials.Coat = CreatureMaterials.Coat.FULL
var _last_position: Vector3
var _drag: Vector3
var _drag_speed: Vector3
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
		CreatureMaterials.apply(mesh, _coat)
		_meshes.append(mesh)
	_apply_genes()
	var skeleton: Skeleton3D = scene.find_children("*", "Skeleton3D")[0]
	animator = BodyAnimator.new(skeleton, definition.collision_height * 0.5)


func update_look(delta: float, camera_distance: float) -> void:
	# Each layer of fur is another copy of the body, and cannot be made out from afar.
	var margin := 1.5 if _coat == CreatureMaterials.Coat.FULL else 0.0
	var coat := CreatureMaterials.Coat.BARE
	if camera_distance < FULL_COAT_DISTANCE + margin:
		coat = CreatureMaterials.Coat.FULL
	elif camera_distance < FUR_DISTANCE:
		coat = CreatureMaterials.Coat.SPARSE
	if coat != _coat:
		_coat = coat
		for mesh: MeshInstance3D in _meshes:
			CreatureMaterials.apply(mesh, coat)
	if coat != CreatureMaterials.Coat.BARE and delta > 0.0:
		_trail_hair(delta)
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 4.0, 0.0)
		_apply_genes()


## Loose hair is dragged against the way the body moves, and swings when it stops.
func _trail_hair(delta: float) -> void:
	var step := minf(delta, 0.05)
	var velocity := (global_position - _last_position) / delta
	_last_position = global_position
	if velocity.length_squared() > 900.0:
		velocity = Vector3.ZERO  # It was moved there, it did not run.
	var wanted := (global_basis.inverse() * -velocity * 0.16).limit_length(0.9)
	_drag_speed += ((wanted - _drag) * 90.0 - _drag_speed * 9.0) * step
	_drag += _drag_speed * step
	for mesh: MeshInstance3D in _meshes:
		mesh.set_instance_shader_parameter(&"sway", Vector4(_drag.x, _drag.y, _drag.z, excitement))


func flash() -> void:
	_flash = 1.0
	animator.flinch()
	_apply_genes()


func _apply_genes() -> void:
	_genes.w = _flash
	for mesh: MeshInstance3D in _meshes:
		mesh.set_instance_shader_parameter(&"genes", _genes)
