class_name BiomeDefinition
extends Resource
## A climate zone. Terrain picks the biome whose climate is closest, and blends
## terrain shape between neighbours.

@export var id: StringName
## What the whole climate is, such as volcanic. See Surroundings.
@export var surroundings: Array[StringName] = []
@export var display_name: String

@export_group("Climate")
@export_range(-1.0, 1.0, 0.01) var temperature: float = 0.0
@export_range(-1.0, 1.0, 0.01) var humidity: float = 0.0

@export_group("Terrain")
@export var surface: TerrainMaterial.Id = TerrainMaterial.Id.GRASS
@export var filler: TerrainMaterial.Id = TerrainMaterial.Id.DIRT
@export var hill_height: float = 8.0
## Height of wind-blown ridges. The rest of this group is used from version 2.
@export_range(0.0, 20.0, 0.5) var dune_height: float = 0.0
## How strongly slopes break into terraces with cliffs between them.
@export_range(0.0, 1.0, 0.01) var cliffs: float = 0.0
## Multiplies the height of mountains.
@export_range(0.0, 2.0, 0.05) var peaks: float = 1.0

@export_group("Plants")
## Prop id of each kind of tree to how common it is.
@export var trees: Dictionary[StringName, float] = {}
## Chance that each 5 x 5 m cell holds a tree.
@export_range(0.0, 1.0, 0.01) var tree_chance: float = 0.1
## Tufts of grass per square metre.
@export_range(0.0, 3.0, 0.05) var grass_density: float = 1.0
@export var grass_color: Color = Color(0.32, 0.42, 0.14)
## Prop or decoration id to chance per square metre.
@export var undergrowth: Dictionary[StringName, float] = {}
## Plants and rocks added later. Worlds from version 1 only get the ones without
## collision, so that no boulder appears inside a finished house.
@export var added_undergrowth: Dictionary[StringName, float] = {}
## Food plant to the share of the land's patches that hold it. Used from version 3.
@export var crops: Dictionary[StringName, float] = {}
## The same for the water's edge.
@export var shore_crops: Dictionary[StringName, float] = {}

## Coal and the like, in worlds from version 4 on.
@export var seams: Dictionary[StringName, float] = {}

@export_group("Water")
@export var water_color: Color = Color(0.10, 0.22, 0.17)
## Metres after which most of what lies below is lost.
@export_range(0.5, 12.0, 0.1) var water_clarity: float = 3.2

@export_group("Life")
## Levels that what lives here is above the usual for its distance.
@export_range(0.0, 10.0, 0.5) var danger: float = 0.0
## Youngest form of each family that lives here, to relative spawn weight.
@export var creatures: Dictionary[StringName, float] = {}
## The same for families that keep to the water's edge.
@export var shore_creatures: Dictionary[StringName, float] = {}
## Animals and enemies that cannot be befriended, to relative spawn weight.
@export var mobs: Dictionary[StringName, float] = {}
@export var shore_mobs: Dictionary[StringName, float] = {}

@export_group("Sound")
## Sounds that go on all day, to their volume in decibels.
@export var day_ambience: Dictionary[StringName, float] = {}
@export var night_ambience: Dictionary[StringName, float] = {}
## Single sounds from somewhere out in the land, to how common each is.
@export var day_calls: Dictionary[StringName, float] = {}
@export var night_calls: Dictionary[StringName, float] = {}
