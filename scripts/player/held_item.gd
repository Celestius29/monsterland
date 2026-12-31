class_name HeldItem
extends Node3D
## The model of the selected item, in the hand of the body or in front of a
## first-person camera.

## Longest side of small items when carried.
const CARRIED_SIZE: float = 0.16
## The middle of a closed right hand, and how a tool stands in it. The hand's Y runs
## along the fingers, Z towards the thumb, and the palm looks along -X.
const GRIP := Vector3(-0.030, 0.082, 0.004)
const GRIP_TILT: float = 0.18

## Whether this hangs from a person's hand, rather than floating before a camera.
var is_in_hand: bool = false

## Held in the left hand, as a bow is.
var is_left: bool = false
## Where a weapon's tip is, from where it is held. Zero for anything that is no weapon.
var tip: Vector3

## Burns at the end of a torch, or null.
var fire: Fire

var shadow_setting: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func set_shadow_setting(setting: GeometryInstance3D.ShadowCastingSetting) -> void:
	shadow_setting = setting
	for part: Node in find_children("*", "GeometryInstance3D", true, false):
		(part as GeometryInstance3D).cast_shadow = setting


## The grip and the tip of what is held, in the world.
func get_edge(bare_length: float) -> Array[Vector3]:
	var from := global_transform * (GRIP * (Vector3(-1.0, 1.0, 1.0) if is_left else Vector3.ONE))
	if tip != Vector3.ZERO:
		return [from, global_transform * tip]
	return [from, global_transform * Vector3(0.0, 0.08 + bare_length, 0.0)]


func show_item(item: ItemDefinition) -> void:
	for child: Node in get_children():
		child.queue_free()
	tip = Vector3.ZERO
	fire = null
	if not item:
		return
	var model: Node3D = (load(item.model) as PackedScene).instantiate()
	ItemMaterials.apply(model, item.tint)
	add_child(model)
	for part: Node in model.find_children("*", "GeometryInstance3D"):
		(part as GeometryInstance3D).cast_shadow = shadow_setting
	if item.category in [ItemDefinition.Category.TOOL, ItemDefinition.Category.WEAPON]:
		# Tools stand upright in their file, with their edge towards -Z.
		if is_in_hand:
			var up := Vector3(0.0, sin(GRIP_TILT), cos(GRIP_TILT))
			model.basis = Basis(Vector3.LEFT, up, Vector3.LEFT.cross(up))
			model.position = GRIP
			if is_left:
				# The string is towards the archer, and the palm faces the other way.
				model.basis = Basis(Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT.cross(Vector3.BACK))
				model.position = GRIP * Vector3(-1.0, 1.0, 1.0)
			tip = model.transform * Vector3(0.0, ItemMaterials.get_bounds(model).end.y, 0.0)
			_set_alight(item, tip)
			return
		if item.light_energy > 0.0:
			# Held up, so that the flame is seen and not looked into.
			model.rotation = Vector3(-0.35, 0.0, 0.0)
			model.position = Vector3(0.10, -0.12, 0.0)
			_set_alight(item, model.transform * Vector3(0.0, ItemMaterials.get_bounds(model).end.y, 0.0))
			return
		model.rotation = Vector3(-1.25, 0.0, 0.0)
		return
	var bounds := ItemMaterials.get_bounds(model)
	var longest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	model.scale = Vector3.ONE * minf(CARRIED_SIZE / maxf(longest, 0.01), 1.0)
	model.position = (GRIP + Vector3(-0.035, 0.01, 0) if is_in_hand else Vector3(0, -0.04, -0.06)) - bounds.get_center() * model.scale.x


## Only the torch in the body's hand throws light, or there would be two in first person.
func _set_alight(item: ItemDefinition, at: Vector3) -> void:
	if item.light_energy <= 0.0:
		return
	fire = Fire.create(0.34, item.light_energy if is_in_hand else 0.0, Color(1.0, 0.62, 0.28), at, at + Vector3(0.0, 0.0, 0.12))
	# The one who holds it would stand in their own light.
	if fire.light:
		fire.light.shadow_enabled = false
	add_child(fire)
