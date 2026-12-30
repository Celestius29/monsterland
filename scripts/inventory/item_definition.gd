class_name ItemDefinition
extends Resource
## Static description of one kind of item.

enum Category { RESOURCE, TOOL, WEAPON, FOOD, CHARM, PIECE, EVOLUTION }
enum Rarity { COMMON, UNCOMMON, RARE, ANCIENT }

const RARITY_NAMES: Array[String] = ["Common", "Uncommon", "Rare", "Ancient"]
const RARITY_COLORS: Array[Color] = [
	Color(0.80, 0.77, 0.70), Color(0.56, 0.76, 0.48), Color(0.45, 0.68, 0.92), Color(0.94, 0.74, 0.36)]

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category: Category = Category.RESOURCE
@export_range(1, 999) var max_stack: int = 99
@export_file("*.glb") var model: String
@export var rarity: Rarity = Rarity.COMMON
## What it is worth in coins. Merchants pay less and ask more. Zero cannot be traded.
@export var value: int = 0
## Colours a shared model, such as the nine evolution stones.
@export var tint: Color = Color.WHITE
## An evolution stone works on creatures of this element.
@export var element: Elements.Id = Elements.Id.NONE

@export_group("Tool")
@export var tool: StringName
@export_range(0, 5) var tier: int = 0
## Multiplies harvesting speed on things this tool is made for.
@export var work_speed: float = 1.0

@export_group("Weapon")
## How it is swung. One of the styles in data/styles, or empty for bare hands.
@export var style: StringName
@export var damage: float = 0.0
@export var reach: float = 2.6
@export var cooldown: float = 0.55
@export var stamina_cost: float = 8.0
## Used by staffs instead of a swing.
@export var ability: AbilityDefinition

@export_group("Food")
@export var health_restored: float = 0.0
@export var stamina_restored: float = 0.0
## How much a wild creature warms to you when fed this.
@export var trust: float = 0.0

@export_group("Building")
@export var piece: StringName

@export_group("Recipe")
## Item id to amount. Empty means it cannot be crafted.
@export var ingredients: Dictionary[StringName, int] = {}
@export var crafted_amount: int = 1
## Station that must be nearby, or empty for none.
@export var station: StringName
