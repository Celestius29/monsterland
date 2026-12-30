class_name ItemDefinition
extends Resource
## Static description of one kind of item.

enum Category { RESOURCE, TOOL, WEAPON, FOOD, CHARM, PIECE }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var category: Category = Category.RESOURCE
@export_range(1, 999) var max_stack: int = 99
@export_file("*.glb") var model: String

@export_group("Tool")
@export var tool: StringName
@export_range(0, 5) var tier: int = 0
## Multiplies harvesting speed on things this tool is made for.
@export var work_speed: float = 1.0

@export_group("Weapon")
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
