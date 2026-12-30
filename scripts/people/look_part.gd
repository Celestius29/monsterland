class_name LookPart
extends Resource
## One thing a person can wear or grow: a hairstyle, a beard, brows or a garment.

enum Slot { HAIR, BEARD, BROWS, SHIRT, OUTER, TROUSERS, BOOTS, GLOVES, CLOAK, BELT, JEWELLERY }

@export var id: StringName
@export var display_name: String
@export var slot: Slot
## The model's name. Both bodies have their own fitted copy.
@export var model: String
## Shown in this order.
@export var order: int = 0
## Which garment bit hides the skin beneath, or -1.
@export var cover: int = -1
## Offered when a traveller is created. The rest is found or made.
@export var is_starting: bool = true

@export_group("Cloth")
@export var fabric: StringName
@export var weave_scale: float = 8.0
@export var roughness: float = 0.9
@export var sheen: float = 0.0
@export_range(0.0, 1.0) var fold_strength: float = 1.0
@export var color := Color(0.5, 0.45, 0.4)
## Straps, laces and edges, and buckles and clasps.
@export var trim := Color(0.16, 0.10, 0.065)
@export var metal := Color(0.55, 0.43, 0.24)
## Colours that suit it.
@export var dyes: PackedColorArray

@export_group("Hair")
## Shades the shaved scalp under short hair by this much.
@export var scalp: float = 0.9
@export var cut: float = 0.36
