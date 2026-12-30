class_name BuildGhost
extends Node3D
## A see-through preview of the piece about to be built.

var _piece: BuildPieceDefinition
var _material := StandardMaterial3D.new()


func _init() -> void:
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	hide()


func show_plan(piece: BuildPieceDefinition, plan: Settlement.Plan) -> void:
	if piece != _piece:
		_piece = piece
		for child: Node in get_children():
			child.queue_free()
		var model := Structure.make_model(piece)
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			(node as MeshInstance3D).material_overlay = _material
			(node as MeshInstance3D).transparency = 0.45
			(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(model)
	global_transform = plan.place
	_material.albedo_color = (
			Color(0.45, 0.85, 0.55, 0.32) if plan.obstacle.is_empty() else Color(0.95, 0.25, 0.15, 0.42))
	show()
