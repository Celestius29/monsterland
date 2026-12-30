class_name PlaceDefinition
extends Resource
## The plan of a settlement: what stands where, where its people can walk, and where the
## ground is trodden bare. Positions are in metres from its middle; the way in is at +Z.

@export var id: StringName
@export var display_name: String
## The ground is level this far from the middle.
@export var radius: float = 20.0
## What stands here: ids of building pieces, and where.
@export var pieces: Array[StringName] = []
@export var piece_places: Array[Transform3D] = []
## Named places to stand, sit, sleep or pass through. People face -Z of each.
@export var spots: Dictionary[StringName, Transform3D] = {}
## Pairs of spots with a clear way between them, as "one two".
@export var links: PackedStringArray
## Trodden paths, as pairs of ends.
@export var paths: PackedVector2Array
## Bare earth, as (x, z, radius).
@export var patches: PackedVector3Array
## Crops and garden plants, by food model, and where they stand.
@export var plants: Dictionary[StringName, Array] = {}
