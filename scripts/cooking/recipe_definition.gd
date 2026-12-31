class_name RecipeDefinition
extends Resource
## How one dish is made. The dish itself is the item with the same id.

enum Discovery {
	KNOWN,  ## Everyone knows it.
	TRIED,  ## Found by putting the right things together.
	TAUGHT,  ## Only somebody who knows it, or a written note, can teach it.
}

const ANY: String = "any:"

@export var id: StringName
## What it is cooked on: fire, grill, pot, stove, oven or range.
@export var method: StringName
## Ingredient to amount. "any:herb" takes everything with that tag.
@export var ingredients: Dictionary[StringName, int] = {}
## Seconds from cold to done.
@export var seconds: float = 8.0
@export var discovery: Discovery = Discovery.KNOWN
## Nudges the player towards a dish they have not found yet.
@export var hint: String


func get_dish() -> ItemDefinition:
	return Definitions.items[id]


## Whether one kind of item can stand for one line of the ingredients.
static func fits(ingredient: StringName, item: StringName) -> bool:
	if ingredient.begins_with(ANY):
		return StringName(ingredient.trim_prefix(ANY)) in Definitions.items[item].tags
	return ingredient == item


## An item to picture an ingredient with.
static func get_example(ingredient: StringName) -> StringName:
	for id: StringName in Definitions.items:
		if fits(ingredient, id):
			return id
	return &""


static func get_ingredient_name(ingredient: StringName) -> String:
	if ingredient.begins_with(ANY):
		return "Any " + ingredient.trim_prefix(ANY)
	return Definitions.items[ingredient].display_name
