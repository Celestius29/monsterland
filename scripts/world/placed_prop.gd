class_name PlacedProp
extends RefCounted
## One harvestable prop standing in the world. The id is the same every time the
## world is generated, so a save only has to list the ids that are gone.

var id: int
var definition: PropDefinition
## Picks one of the definition's meshes, modulo how many there are.
var variant: int
var transform: Transform3D
