class_name BiomeDefinition
extends Resource
## A climate zone. Terrain picks the biome whose climate is closest, and blends
## terrain shape between neighbours.

@export var id: StringName
@export var display_name: String

@export_group("Climate")
@export_range(-1.0, 1.0, 0.01) var temperature: float = 0.0
@export_range(-1.0, 1.0, 0.01) var humidity: float = 0.0

@export_group("Terrain")
@export var surface: TerrainMaterial.Id = TerrainMaterial.Id.GRASS
@export var filler: TerrainMaterial.Id = TerrainMaterial.Id.DIRT
@export var hill_height: float = 8.0

@export_group("Plants")
## Prop id of the main tree. Empty means none.
@export var tree: StringName
## Chance that each 5 x 5 m cell holds a tree.
@export_range(0.0, 1.0, 0.01) var tree_chance: float = 0.1
## Tufts of grass per square metre.
@export_range(0.0, 3.0, 0.05) var grass_density: float = 1.0
@export var grass_color: Color = Color(0.32, 0.42, 0.14)
## Prop or decoration id to chance per square metre.
@export var undergrowth: Dictionary[StringName, float] = {}

@export_group("Life")
## Species id to relative spawn weight.
@export var creatures: Dictionary[StringName, float] = {}
