class_name WeaponStyle
extends Resource
## How a kind of weapon is used.

enum Kind { MELEE, CASTING, SHOOTING }

@export var id: StringName
@export var display_name: String
@export var kind: Kind = Kind.MELEE
## Struck one after another while the blows keep coming.
@export var combo: Array[AttackMove]
## From holding the button.
@export var heavy: AttackMove
## While sprinting, and while stepping back.
@export var dash: AttackMove
@export var retreat: AttackMove
## Share of a blow that a raised guard takes away. Zero cannot block.
@export_range(0.0, 1.0, 0.01) var block_share: float = 0.0
## Seconds after raising the guard in which a blow is turned aside completely.
@export var parry_window: float = 0.0
## Stamina a blocked blow costs, for each point of damage kept out.
@export var block_cost: float = 0.9
## Sound of a blow through the air.
@export var swing_sound: StringName = &"swing"
## How far up the handle the left hand joins in, in metres. Zero is for one hand.
@export var hands_apart: float = 0.0
## Length used without a weapon model, as for fists.
@export var bare_length: float = 0.12
