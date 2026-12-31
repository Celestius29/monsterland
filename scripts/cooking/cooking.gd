class_name Cooking
extends RefCounted
## What can be cooked where, and which ingredients are used for it.

## Piece that can be cooked on to what it is good for.
const METHODS: Dictionary[StringName, Array] = {
	&"campfire": [&"fire"], &"grill": [&"fire", &"grill"], &"pot": [&"pot"], &"stove": [&"fire", &"pot", &"stove"],
	&"oven": [&"oven"], &"range": [&"fire", &"grill", &"pot", &"stove", &"oven", &"range"]}
const FAILURE: StringName = &"odd_stew"
const MOST_KINDS: int = 4
## Times a dish has to turn out well before it no longer needs watching.
const MASTERY: int = 3


static func can_cook(recipe: RecipeDefinition, station: StringName) -> bool:
	return recipe.method in METHODS.get(station, [])


## Everything this station can make, easiest first.
static func get_recipes(station: StringName) -> Array[RecipeDefinition]:
	var recipes: Array[RecipeDefinition] = []
	for recipe: RecipeDefinition in Definitions.recipes.values():
		if can_cook(recipe, station):
			recipes.append(recipe)
	recipes.sort_custom(func(a: RecipeDefinition, b: RecipeDefinition) -> bool:
		return a.seconds < b.seconds if a.seconds != b.seconds else a.id < b.id)
	return recipes


## Which items from the bag to use, or empty if something is missing. Named ingredients
## are set aside first, and open ones then take whatever there is most of.
static func gather(recipe: RecipeDefinition, inventory: Inventory, batches: int = 1) -> Dictionary[StringName, int]:
	return pick(recipe.ingredients, inventory, batches)


static func pick(ingredients: Dictionary[StringName, int], inventory: Inventory, batches: int = 1) -> Dictionary[StringName, int]:
	var used: Dictionary[StringName, int] = {}
	var open: Array[StringName] = []
	for ingredient: StringName in ingredients:
		if ingredient.begins_with(RecipeDefinition.ANY):
			open.append(ingredient)
			continue
		used[ingredient] = ingredients[ingredient] * batches
		if inventory.count(ingredient) < used[ingredient]:
			return {}
	for ingredient: StringName in open:
		var needed := ingredients[ingredient] * batches
		var choices := get_choices(ingredient, inventory)
		choices.sort_custom(func(a: StringName, b: StringName) -> bool:
			return inventory.count(a) - used.get(a, 0) > inventory.count(b) - used.get(b, 0))
		for item: StringName in choices:
			var taken := mini(needed, inventory.count(item) - used.get(item, 0))
			if taken > 0:
				used[item] = used.get(item, 0) + taken
				needed -= taken
		if needed > 0:
			return {}
	return used


static func get_choices(ingredient: StringName, inventory: Inventory) -> Array[StringName]:
	var choices: Array[StringName] = []
	for slot: Inventory.Slot in inventory.slots:
		if not slot.is_empty() and slot.item not in choices and RecipeDefinition.fits(ingredient, slot.item):
			choices.append(slot.item)
	return choices


static func count_available(ingredient: StringName, inventory: Inventory) -> int:
	var total := 0
	for item: StringName in get_choices(ingredient, inventory):
		total += inventory.count(item)
	return total


## Can be thrown into a pot to see what happens.
static func is_ingredient(item: ItemDefinition) -> bool:
	return item.category == ItemDefinition.Category.FOOD and not item.tags.is_empty() and &"dish" not in item.tags


## The dish that exactly these kinds of ingredient make here, or null.
static func find_match(kinds: Array[StringName], station: StringName) -> RecipeDefinition:
	var best: RecipeDefinition = null
	var fewest_open := 99
	for recipe: RecipeDefinition in get_recipes(station):
		if recipe.ingredients.size() != kinds.size() or not _pairs_up(recipe.ingredients.keys(), kinds):
			continue
		var open := recipe.ingredients.keys().filter(func(id: StringName) -> bool: return id.begins_with(RecipeDefinition.ANY)).size()
		if open < fewest_open:
			fewest_open = open
			best = recipe
	return best


## Whether every kind can stand for an ingredient of its own.
static func _pairs_up(ingredients: Array, kinds: Array[StringName]) -> bool:
	if ingredients.is_empty():
		return true
	var first: StringName = ingredients[0]
	for kind: StringName in kinds:
		if RecipeDefinition.fits(first, kind):
			var rest := kinds.duplicate()
			rest.erase(kind)
			if _pairs_up(ingredients.slice(1), rest):
				return true
	return false
