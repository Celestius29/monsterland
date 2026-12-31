class_name HeldItem
extends Node3D
## The model of the selected item, in a person's hand.

## Longest side of small items when carried.
const CARRIED_SIZE: float = 0.16
## The middle of a closed right hand, and how a tool stands in it. The hand's Y runs
## along the fingers, Z towards the thumb, and the palm looks along -X.
const GRIP := Vector3(-0.030, 0.082, 0.004)
const GRIP_TILT: float = 0.18

## The edge leads towards the knuckles. In the file it points along +X.
static var _hold := Basis(Vector3.LEFT, Vector3(0.0, sin(GRIP_TILT), cos(GRIP_TILT)),
		Vector3.LEFT.cross(Vector3(0.0, sin(GRIP_TILT), cos(GRIP_TILT)))) * Basis(Vector3.UP, -PI * 0.5)

## Off for a second copy of the same torch, or it would shine twice.
var gives_light: bool = true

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


## How a tool stands in the right hand: X its edge, Y along the handle.
static func get_hold() -> Basis:
	return _hold


## How people carry this while they walk.
static func get_carry(item: ItemDefinition) -> PersonPose.Carry:
	if not item or item.category not in [ItemDefinition.Category.TOOL, ItemDefinition.Category.WEAPON] or item.light_energy > 0.0:
		return PersonPose.Carry.NONE
	match item.style:
		&"bow":
			return PersonPose.Carry.NONE
		&"staff":
			return PersonPose.Carry.UPRIGHT
		&"axe", &"heavy":
			return PersonPose.Carry.SHOULDER
	return PersonPose.Carry.LOW


## From the grip to the far end of a tool, in metres. Zero for anything else.
func get_length() -> float:
	return tip.distance_to(GRIP) if tip != Vector3.ZERO else 0.0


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
		model.basis = _hold
		model.position = GRIP
		if is_left:
			# The string is towards the archer, and the palm faces the other way.
			model.basis = Basis(Vector3.RIGHT, Vector3.BACK, Vector3.RIGHT.cross(Vector3.BACK))
			model.position = GRIP * Vector3(-1.0, 1.0, 1.0)
		tip = model.transform * Vector3(0.0, ItemMaterials.get_bounds(model).end.y, 0.0)
		_set_alight(item, tip)
		return
	var bounds := ItemMaterials.get_bounds(model)
	var longest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	model.scale = Vector3.ONE * minf(CARRIED_SIZE / maxf(longest, 0.01), 1.0)
	model.position = GRIP + Vector3(-0.035, 0.01, 0.0) - bounds.get_center() * model.scale.x


func _set_alight(item: ItemDefinition, at: Vector3) -> void:
	if item.light_energy <= 0.0:
		return
	fire = Fire.create(0.34, item.light_energy if gives_light else 0.0, Color(1.0, 0.62, 0.28), at, at + Vector3(0.0, 0.0, 0.12))
	# The one who holds it would stand in their own light.
	if fire.light:
		fire.light.shadow_enabled = false
	add_child(fire)
