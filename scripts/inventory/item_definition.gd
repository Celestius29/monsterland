class_name ItemDefinition
extends Resource
## Static description of one kind of item.

enum Category { RESOURCE, TOOL, WEAPON, FOOD, CHARM, PIECE, EVOLUTION, NOTE }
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
## What it is, or what went into it, such as herb, fish or dish.
@export var tags: Array[StringName] = []
## What it goes on doing once eaten.
@export var boost: Nourishment.Boost = Nourishment.Boost.NONE
@export var boost_strength: float = 0.0
@export var boost_seconds: float = 0.0
@export var is_drink: bool = false
## The element a RESISTANCE boost keeps out.
@export var resists: Elements.Id = Elements.Id.NONE

@export_group("Charm")
## Added to the chance of a charm.
@export var bond_bonus: float = 0.0

@export_group("Building")
@export var piece: StringName

@export_group("Recipe")
## Item id to amount. Empty means it cannot be crafted.
@export var ingredients: Dictionary[StringName, int] = {}
@export var crafted_amount: int = 1
## Has to be learned before it can be made.
@export var is_secret: bool = false
## Station that must be nearby, or empty for none.
@export var station: StringName

@export_group("Fire")
## Seconds one of these keeps a furnace burning. Zero is no fuel.
@export var burn_seconds: float = 0.0
## What a furnace makes of one of these, and how long that takes.
@export var smelts_into: StringName
@export var smelt_seconds: float = 0.0
## Lights the way while it is held.
@export var light_energy: float = 0.0

@export_group("Note")
## The recipe this note teaches.
@export var teaches: StringName


## Whether eating it does anything at all.
func is_edible() -> bool:
	return category == Category.FOOD and (health_restored > 0.0 or stamina_restored > 0.0 or boost != Nourishment.Boost.NONE)


## Everything worth knowing, for tooltips.
func describe() -> String:
	var lines := PackedStringArray([KeyBindings.fill_in(description)])
	if category == Category.FOOD:
		if not is_edible():
			lines.append("Needs cooking")
		elif health_restored > 0.0 or stamina_restored > 0.0:
			lines.append("Restores %d health, %d stamina" % [roundi(health_restored), roundi(stamina_restored)])
		if boost != Nourishment.Boost.NONE:
			lines.append("%s for %s" % [Nourishment.describe(self), Nourishment.describe_time(boost_seconds)])
	if not smelts_into.is_empty():
		lines.append("A furnace turns it into %s" % Definitions.items[smelts_into].display_name.to_lower())
	if burn_seconds > 0.0:
		lines.append("Burns for %d seconds in a furnace" % roundi(burn_seconds))
	return "\n".join(lines)
