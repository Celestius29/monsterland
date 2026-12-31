class_name BuildPieceDefinition
extends Resource
## Static description of something that can be built.

enum Snap {
	CELL,  ## Fills a 2 x 2 m cell: floors, roofs, stairs.
	EDGE,  ## Stands on the edge between two cells: walls, fences.
	FREE,  ## Goes anywhere: furniture and lights.
}

@export var id: StringName
@export var display_name: String
@export_file("*.glb") var model: String
## Stone sounds different under a boot than wood.
@export var is_stone: bool = false
@export var snap: Snap = Snap.CELL
## Collision boxes: one centre, size and tilt (degrees around X) each.
@export var box_centers: PackedVector3Array
@export var box_sizes: PackedVector3Array
@export var box_tilts: PackedFloat32Array
## What standing near it, or interacting with it, provides.
@export var station: StringName
## Colours the cloth or paint on a shared model.
@export var tint: Color = Color.WHITE
## How large its fire burns. Zero has none.
@export var flames: float = 0.0
## Where its flames stand.
@export var flames_offset: Vector3 = Vector3(0.0, 0.22, 0.0)
@export var light_energy: float = 0.0
@export var light_color: Color = Color(1.0, 0.72, 0.42)
@export var light_offset: Vector3
## How much it adds to the settlement's comfort.
@export var comfort: int = 1
