class_name PropDefinition
extends Resource
## Something that stands on the terrain: a tree, a rock, a bush or a small plant.

@export var id: StringName
@export var display_name: String
## Scenes to take meshes from. Every mesh in every scene is one variant.
@export var models: Array[String] = []
@export var scale_range: Vector2 = Vector2(0.9, 1.1)
## How far the model is sunk into the ground, before scaling.
@export var sink: float = 0.0
@export var tilt_with_ground: bool = false
@export_range(0.0, 500.0, 1.0) var visible_distance: float = 0.0
@export var casts_shadow: bool = true
## Multiplies the model's own colours. Used for ore veins.
@export var tint: Color = Color.WHITE
@export var glow: Color = Color.BLACK
## Share of the upper sides covered in snow. Only for models with shared leaves.
@export_range(0.0, 1.0, 0.05) var snow_cover: float = 0.0

## Colour of the veins that run through a rock. Black without an alpha has none.
@export var vein: Color = Color(0, 0, 0, 0)

@export_group("Harvesting")
## Zero means decoration: it cannot be touched or collided with.
@export var collision_radius: float = 0.0
@export var collision_height: float = 0.0
## Used instead of an upright capsule for things that lie down. Size in metres
## before scaling, standing on the ground.
@export var collision_box: Vector3 = Vector3.ZERO
## Seconds of work by hand. Zero means it cannot be harvested.
@export var hardness: float = 0.0
@export var preferred_tool: StringName
@export var required_tier: int = 0
## Item id to amount.
@export var drops: Dictionary[StringName, int] = {}
## Days until it can be picked again. Zero never comes back.
@export var regrows_after: int = 0
## What stands there until then, or empty for nothing.
@export var picked_form: StringName
## This is what is left after picking.
@export var is_picked: bool = false
## Low enough to walk through.
@export var is_walkable: bool = false
## Plants per square metre where it grows in patches.
@export var patch_density: float = 0.0


func is_harvestable() -> bool:
	return hardness > 0.0


func is_decoration() -> bool:
	return collision_radius <= 0.0
