class_name HeldItem
extends Node3D
## The model of the selected item, in the hand of the body or in front of a
## first-person camera.

## Longest side of small items when carried.
const CARRIED_SIZE: float = 0.24

var shadow_setting: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func show_item(item: ItemDefinition) -> void:
	for child: Node in get_children():
		child.queue_free()
	if not item:
		return
	var model: Node3D = (load(item.model) as PackedScene).instantiate()
	ItemMaterials.apply(model, item.tint)
	add_child(model)
	for part: Node in model.find_children("*", "GeometryInstance3D"):
		(part as GeometryInstance3D).cast_shadow = shadow_setting
	if item.category in [ItemDefinition.Category.TOOL, ItemDefinition.Category.WEAPON]:
		# Tools stand upright in their file. Tip them forward out of the fist.
		model.rotation = Vector3(-1.25, 0.0, 0.0)
		return
	var bounds := ItemMaterials.get_bounds(model)
	var longest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	model.scale = Vector3.ONE * minf(CARRIED_SIZE / maxf(longest, 0.01), 1.0)
	model.position = Vector3(0, -0.04, -0.06) - bounds.get_center() * model.scale.x
