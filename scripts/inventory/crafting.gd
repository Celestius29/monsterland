class_name Crafting
extends RefCounted
## Turns ingredients into items.

## Fires that do for work another fire is named for.
const STAND_INS: Dictionary[StringName, Array] = {&"campfire": [&"hearth", &"furnace", &"grill", &"stove", &"range"]}


static func get_recipes() -> Array[ItemDefinition]:
	var recipes: Array[ItemDefinition] = []
	for id: StringName in Definitions.items:
		if not Definitions.items[id].ingredients.is_empty():
			recipes.append(Definitions.items[id])
	recipes.sort_custom(func(a: ItemDefinition, b: ItemDefinition) -> bool:
		return a.category < b.category if a.category != b.category else a.display_name < b.display_name)
	return recipes


## Empty if it can be crafted, otherwise the reason to show the player.
static func get_obstacle(item: ItemDefinition, inventory: Inventory, stations: Array[StringName]) -> String:
	if item.ingredients.is_empty():
		return "Cannot be crafted"
	if not item.station.is_empty() and not has_station(item.station, stations):
		return "Needs a %s nearby" % Definitions.pieces[item.station].display_name.to_lower()
	if Cooking.pick(item.ingredients, inventory).is_empty():
		return "Missing materials"
	return ""


static func has_station(wanted: StringName, stations: Array[StringName]) -> bool:
	return wanted in stations or STAND_INS.get(wanted, []).any(func(other: StringName) -> bool: return other in stations)


static func craft(item: ItemDefinition, inventory: Inventory, stations: Array[StringName]) -> bool:
	if not get_obstacle(item, inventory, stations).is_empty():
		return false
	var before := inventory.to_data()
	var used := Cooking.pick(item.ingredients, inventory)
	for ingredient: StringName in used:
		inventory.remove(ingredient, used[ingredient])
	if inventory.add(item.id, item.crafted_amount) > 0:
		# No room for the result, so give everything back.
		inventory.load_data(before)
		return false
	return true
