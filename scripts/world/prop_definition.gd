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

@export_group("Harvesting")
## Zero means decoration: it cannot be touched or collided with.
@export var collision_radius: float = 0.0
@export var collision_height: float = 0.0
## Seconds of work by hand. Zero means it cannot be harvested.
@export var hardness: float = 0.0
@export var preferred_tool: StringName
@export var required_tier: int = 0
## Item id to amount.
@export var drops: Dictionary[StringName, int] = {}


func is_harvestable() -> bool:
	return hardness > 0.0


func is_decoration() -> bool:
	return collision_radius <= 0.0
