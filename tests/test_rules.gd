extends TestSuite
## Checks game rules and data that need no running world.
##
## Run: godot --headless --path . res://tests/test_rules.tscn

const FOLDER: String = "user://test_rules"

var _random := RandomNumberGenerator.new()


func _before_all() -> void:
	Definitions.load_all()
	_random.seed = 42
	DirAccess.make_dir_recursive_absolute(FOLDER)


# --- Data ---

## Every family of the roster, from its youngest form to its last. The names are fixed.
const ROSTER: Dictionary[Elements.Id, Array] = {
	Elements.Id.EMBER: ["Cindlet Pyremane Solflarion", "Ashclaw Scorchfang Volcaro Magmara", "Flarekit Emberlynx Ignivara Pyrosage Infernox"],
	Elements.Id.VERDANT: ["Mossling Mossback Elderbloom", "Sproutfawn Thornkin Bramblehart", "Vinelet Briarox Verdantyr Grovefather"],
	Elements.Id.TIDE: ["Rillet Torrusk Abyssail", "Marivex Pelagorn Thalassor Deepmaw", "Droplet Brookfin Reefstrider Leviathide"],
	Elements.Id.GALE: ["Zephkin Galecrest Tempestrix", "Skyrill Cloudrazor Aetherwing Skydrake", "Whiflet Cycloroc Vayurath Stormsoar Aetherion"],
	Elements.Id.TERRA: ["Pebblit Cragback Terragorn", "Dustram Sandmaw Dunecrusher Bastionmaw", "Shardlet Quartzorn Geolithar Obsidrake"],
	Elements.Id.FROST: ["Frostuft Hoarfen Glacielle", "Snowcalf Drifthorn Rimehorn", "Chillbit Cryowolf Borealisk Winterfang Nullglacier"],
	Elements.Id.TEMPEST: ["Voltkit Stormlynx Thundrake", "Sparkit Arcjaw Voltigris Stormrend", "Nimbuspry Tempestrel Fulgarion Squallrend Stormborn"],
	Elements.Id.UMBRAL: ["Gloamwisp Umbraclaw Noctyrr", "Murklet Dreadmaw Vesperax Eclipseon", "Shadefin Abyssveil Nullmourn Voidreaver"],
	Elements.Id.ASTRAL: ["Lumibud Solaryn Aurorion", "Starling Astralisk Celesthorn Radiarch", "Cometlet Nebulyn Galaxion Starlance Cosmiore"],
}


## All of them are in the game, in their places, and can be met or grown into.
func test_the_roster() -> void:
	var known: Dictionary[StringName, bool] = {}
	var count := 0
	var families: Array[StringName] = []
	var living := _get_living_species()
	for element: Elements.Id in ROSTER:
		_check_equal(ROSTER[element].size(), 3, "three families of %s" % Elements.get_name_of(element))
		for line: String in ROSTER[element]:
			var names := line.split(" ")
			count += names.size()
			var lineages: Array[StringName] = []
			for i in names.size():
				var id := StringName(names[i].to_lower())
				known[id] = true
				_check(Definitions.creatures.has(id), "%s is in the game" % id)
				if not Definitions.creatures.has(id):
					continue
				var form := Definitions.creatures[id]
				_check_equal(form.display_name, names[i], "its name")
				_check_equal(form.element, element, "%s has its element" % id)
				_check_equal(form.stage, i + 1, "%s has its place in the family" % id)
				_check(form.is_regular and not form.lineage.is_empty(), "%s can be befriended" % id)
				_check(id in living, "%s can be met, or grown into" % id)
				if form.lineage not in lineages:
					lineages.append(form.lineage)
			_check_equal(lineages.size(), 1, "%s are one family" % line)
			_check(not families.has(lineages[0]), "%s share it with nobody" % line)
			families.append(lineages[0])
	_check_equal(count, 102, "forms in the roster")
	_check_equal(families.size(), 27, "families in the roster")
	for form: CreatureDefinition in Definitions.creatures.values():
		_check(known.has(form.id) == form.is_regular, "%s is in the roster only if it is a companion" % form.id)


func test_data_is_consistent() -> void:
	for item: ItemDefinition in Definitions.items.values():
		_check(ResourceLoader.exists(item.model), "%s has a model" % item.id)
		_check(ResourceLoader.exists("res://assets/textures/icons/items/%s.png" % item.id), "%s has an icon" % item.id)
		for ingredient: StringName in item.ingredients:
			_check(not RecipeDefinition.get_example(ingredient).is_empty(), "%s uses known %s" % [item.id, ingredient])
		_check(item.station.is_empty() or Definitions.pieces.has(item.station), "%s station exists" % item.id)
		_check(item.piece.is_empty() or Definitions.pieces.has(item.piece), "%s piece exists" % item.id)
	for piece: BuildPieceDefinition in Definitions.pieces.values():
		var stands_in_a_village := Definitions.places.values().any(func(place: PlaceDefinition) -> bool:
			return place.pieces.has(piece.id)) or piece.id == &"waystone"
		_check(stands_in_a_village or Definitions.items.values().any(func(item: ItemDefinition) -> bool: return item.piece == piece.id),
				"%s can be made, or is found somewhere" % piece.id)
		_check(piece.box_centers.size() == piece.box_sizes.size() and piece.box_sizes.size() == piece.box_tilts.size(),
				"%s boxes match" % piece.id)
	for creature: CreatureDefinition in Definitions.creatures.values():
		_check(not creature.abilities.is_empty(), "%s can fight" % creature.id)
		_check(creature.passive != null, "%s has a passive" % creature.id)
		_check(ResourceLoader.exists(creature.model), "%s has a model" % creature.id)
		_check(ResourceLoader.exists("res://assets/textures/icons/creatures/%s.png" % creature.id), "%s has an icon" % creature.id)
		for path: EvolutionPath in creature.evolutions:
			var next: CreatureDefinition = Definitions.creatures.get(path.into)
			_check(next != null and next.lineage == creature.lineage and next.stage > creature.stage, "%s evolves within its family" % creature.id)
			_check(path.biome.is_empty() or Definitions.get_biome(path.biome) != null, "%s evolves in a known biome" % creature.id)
			for item: StringName in path.items:
				_check(Definitions.items.has(item), "%s evolves with known %s" % [creature.id, item])
		if creature.evolutions.size() > 1:
			_check(creature.evolutions.all(func(path: EvolutionPath) -> bool: return not path.calling.is_empty()), "%s explains its choice" % creature.id)
		for entry: LootEntry in creature.loot:
			_check(Definitions.items.has(entry.item) and entry.least <= entry.most, "%s leaves known %s" % [creature.id, entry.item])
	for prop: PropDefinition in Definitions.props.values():
		for item: StringName in prop.drops:
			_check(Definitions.items.has(item), "%s drops known %s" % [prop.id, item])
	for biome: BiomeDefinition in Definitions.biomes:
		for creature: StringName in biome.creatures.keys() + biome.shore_creatures.keys():
			_check(Definitions.creatures.has(creature) and Definitions.creatures[creature].stage == 1, "%s hosts the known family %s" % [biome.id, creature])


## Starting from bare hands, everything must be reachable.
## Everything that really lives in the world: whatever the biomes hold, what it grows
## into, and the Warden.
func _get_living_species() -> Array[StringName]:
	var living: Array[StringName] = [&"hollow_warden"]
	for biome: BiomeDefinition in Definitions.biomes:
		for table: Dictionary[StringName, float] in [biome.creatures, biome.shore_creatures, biome.mobs, biome.shore_mobs]:
			for species: StringName in table:
				if species not in living:
					living.append(species)
	for species: StringName in living:  # Grows while it is walked.
		for path: EvolutionPath in Definitions.creatures[species].evolutions:
			if path.into not in living:
				living.append(path.into)
	return living


func test_mobs_are_kept_apart_from_creatures() -> void:
	var count := 0
	for creature: CreatureDefinition in Definitions.creatures.values():
		if creature.mob:
			count += 1
			_check(creature.lineage.is_empty() and not creature.is_regular, "%s cannot be befriended" % creature.id)
			_check(creature.mob.fewest <= creature.mob.most, "%s has a sensible group size" % creature.id)
	_check(count >= 14, "there are enemies and wildlife (%d)" % count)
	for biome: BiomeDefinition in Definitions.biomes:
		for species: StringName in biome.creatures:
			_check(Definitions.creatures[species].mob == null, "%s is not listed as a creature" % species)
		var kinds := biome.mobs.keys().map(func(id: StringName) -> int: return Definitions.creatures[id].mob.kind)
		_check(MobProfile.Kind.WILDLIFE in kinds and MobProfile.Kind.ENEMY in kinds, "%s has wildlife and enemies" % biome.id)


func test_overhunted_land_yields_less() -> void:
	var spawner := CreatureSpawner.new()
	var key := spawner._get_hunting_key(&"feral_boar", Vector3.ZERO)
	_check_equal(spawner.get_yield_share(&"feral_boar", Vector3.ZERO), 1.0, "fresh land gives everything")
	spawner._hunted[key] = 4.0
	_check_near(spawner.get_yield_share(&"feral_boar", Vector3.ZERO), 1.0 / 3.0, 0.01, "after four, a third")
	_check_equal(spawner.get_yield_share(&"feral_boar", Vector3(500, 0, 0)), 1.0, "elsewhere is untouched")
	var copy := CreatureSpawner.new()
	copy.load_data(spawner.to_data())
	_check_near(copy.get_yield_share(&"feral_boar", Vector3.ZERO), 1.0 / 3.0, 0.01, "it is saved")
	for i in 41:
		copy.pass_hour()
	_check_equal(copy.get_yield_share(&"feral_boar", Vector3.ZERO), 1.0, "the land recovers")
	copy.free()
	spawner.free()


## Items whose only source is still to come. Take one out when its source exists.
const AWAITING: Array[StringName] = [
	&"abyss_scale", &"ancient_fragment", &"blight_sap",  # Great guardians.
]


func test_every_item_can_be_obtained() -> void:
	var living := _get_living_species()
	var known: Dictionary[StringName, bool] = {&"earth": true, &"stone": true}
	var tiers: Dictionary[StringName, int] = {}
	var has_grown := true
	while has_grown:
		var before := known.size()
		for species: StringName in living:
			for entry: LootEntry in Definitions.creatures[species].loot:
				known[entry.item] = true
		for prop: PropDefinition in Definitions.props.values():
			if prop.is_harvestable() and tiers.get(prop.preferred_tool, 0) >= prop.required_tier:
				for item: StringName in prop.drops:
					known[item] = true
		for item: ItemDefinition in Crafting.get_recipes():
			var can_make := item.station.is_empty() or known.has(item.station)
			for ingredient: StringName in item.ingredients:
				can_make = can_make and known.keys().any(func(id: StringName) -> bool: return RecipeDefinition.fits(ingredient, id))
			if can_make:
				known[item.id] = true
				if not item.tool.is_empty():
					tiers[item.tool] = maxi(tiers.get(item.tool, 0), item.tier)
		for person: NpcDefinition in Definitions.people.values():
			for item: StringName in person.goods:
				known[item] = true
			for line: Dictionary in person.dialogue.values().filter(func(line: Variant) -> bool: return line is Dictionary):
				for said: Dictionary in [line] + Array(line.get("choices", [])):
					for order: String in str(said.get("do", "")).split("; ", false):
						if order.begins_with("give:"):
							known[StringName(order.trim_prefix("give:").get_slice(" ", 0))] = true
		for quest: QuestDefinition in Definitions.quests.values():
			for item: StringName in quest.rewards:
				known[item] = true
		if known.has(&"furnace"):
			for item: ItemDefinition in Definitions.items.values():
				if known.has(item.id) and not item.smelts_into.is_empty():
					known[item.smelts_into] = true
		for recipe: RecipeDefinition in Definitions.recipes.values():
			if _can_be_cooked(recipe, known):
				known[recipe.id] = true
				known[Cooking.FAILURE] = true
		has_grown = known.size() > before
	for item: StringName in Definitions.items:
		_check(known.has(item) != (item in AWAITING), "%s can be obtained, or is listed as awaiting its source" % item)


static func _can_be_cooked(recipe: RecipeDefinition, known: Dictionary[StringName, bool]) -> bool:
	return (Cooking.METHODS.keys().any(func(station: StringName) -> bool: return Cooking.can_cook(recipe, station))
			and recipe.ingredients.keys().all(func(ingredient: StringName) -> bool:
				return known.keys().any(func(item: StringName) -> bool: return RecipeDefinition.fits(ingredient, item))))


# --- Cooking ---

func test_every_dish_is_distinct_and_can_be_learned() -> void:
	var lessons: Array[StringName] = []
	for quest: QuestDefinition in Definitions.quests.values():
		lessons.append_array(quest.teaches)
	for item: ItemDefinition in Definitions.items.values():
		if not item.teaches.is_empty():
			lessons.append(item.teaches)
	for person: NpcDefinition in Definitions.people.values():
		for part: String in var_to_str(person.dialogue).split("learn:").slice(1):
			lessons.append(StringName(part.get_slice("\"", 0).get_slice(";", 0)))
	for id: StringName in lessons:
		_check(Definitions.recipes.has(id), "%s is taught and exists" % id)
	for recipe: RecipeDefinition in Definitions.recipes.values():
		_check(Definitions.items.has(recipe.id), "%s is a dish" % recipe.id)
		if recipe.discovery == RecipeDefinition.Discovery.TAUGHT:
			_check(recipe.id in lessons, "someone teaches %s" % recipe.id)
		_check(recipe.ingredients.size() <= Cooking.MOST_KINDS, "%s fits in a pan" % recipe.id)
		if recipe.discovery != RecipeDefinition.Discovery.TRIED:
			continue
		var kinds: Array[StringName] = []
		for ingredient: StringName in recipe.ingredients:
			for item: ItemDefinition in Definitions.items.values():
				if Cooking.is_ingredient(item) and item.id not in kinds and RecipeDefinition.fits(ingredient, item.id):
					kinds.append(item.id)
					break
		var station: StringName = Cooking.METHODS.keys().filter(func(id: StringName) -> bool: return Cooking.can_cook(recipe, id))[0]
		_check(kinds.size() == recipe.ingredients.size() and Cooking.find_match(kinds, station) == recipe,
				"trying %s makes %s" % [kinds, recipe.id])


func test_gathering_ingredients() -> void:
	var soup := Definitions.recipes[&"vegetable_soup"]
	var bag := Inventory.new()
	_check(Cooking.gather(soup, bag).is_empty(), "nothing comes from an empty bag")
	for ingredient: StringName in soup.ingredients:
		for item: ItemDefinition in Definitions.items.values():
			if Cooking.is_ingredient(item) and bag.count(item.id) == 0 and RecipeDefinition.fits(ingredient, item.id):
				bag.add(item.id, soup.ingredients[ingredient])
				break
	var used := Cooking.gather(soup, bag)
	var total := 0
	for item: StringName in used:
		total += used[item]
		_check(bag.count(item) >= used[item], "no more %s is used than there is" % item)
	var wanted := 0
	for amount: int in soup.ingredients.values():
		wanted += amount
	_check_equal(total, wanted, "exactly enough is used")
	_check(Cooking.gather(soup, bag, 2).is_empty(), "there is not enough for two")


func test_watching_the_pan() -> void:
	var recipe := Definitions.recipes[&"grilled_fish"]
	var careful := CookingSession.create(recipe, 0, _random)
	var careless := CookingSession.create(recipe, 0, _random)
	var hasty := CookingSession.create(recipe, 0, _random)
	for i in 4000:
		if careful.wants_stir() or careful.heat > (careful.done_from + careful.done_to) * 0.5:
			careful.press()
		if hasty.heat > CookingSession.EARLIEST_OFF:
			hasty.press()
		careful.update(0.01)
		careless.update(0.01)
		hasty.update(0.01)
	_check_equal(careful.get_result(), CookingSession.Result.PERFECT, "care is rewarded")
	_check_equal(careless.get_result(), CookingSession.Result.BURNT, "forgotten food burns")
	_check_equal(hasty.get_result(), CookingSession.Result.UNDERDONE, "hasty food is raw")
	for result: CookingSession.Result in CookingSession.Result.values():
		_check(CookingSession.get_portions(result, 1) >= 1, "there is always something to eat")


func test_food_does_not_pile_up() -> void:
	var food := Nourishment.new()
	var meals := Definitions.items.values().filter(func(item: ItemDefinition) -> bool:
		return item.boost != Nourishment.Boost.NONE and not item.is_drink)
	var drinks := Definitions.items.values().filter(func(item: ItemDefinition) -> bool:
		return item.boost != Nourishment.Boost.NONE and item.is_drink)
	_check(meals.size() >= 20 and drinks.size() >= 3, "there are meals and drinks with effects")
	for item: ItemDefinition in meals + drinks:
		food.take(item)
		_check(food.get_strength(item.boost, item.resists) > 0.0, "%s does something" % item.id)
		_check(not item.describe().is_empty(), "%s says what it does" % item.id)
	_check_equal(food.get_portions().size(), 2, "one meal and one drink at most")
	var copy := Nourishment.new()
	copy.load_data(bytes_to_var(var_to_bytes(food.to_data())))
	_check_equal(copy.get_portions().size(), 2, "both are saved")
	_check_near(copy.meal.seconds_left, food.meal.seconds_left, 0.01, "with the time that is left")
	food.update(100000.0)
	_check(food.get_portions().is_empty(), "every effect ends")


func test_tastes_differ() -> void:
	var foods := Definitions.items.values().filter(func(item: ItemDefinition) -> bool:
		return item.category == ItemDefinition.Category.FOOD and item.trust > 0.0)
	var profiles: Dictionary[String, bool] = {}
	for element: Elements.Id in Tastes.LOVED:
		var profile := ""
		for food: ItemDefinition in foods:
			profile += str(Tastes.get_liking(element, food))
		_check(str(Tastes.Liking.LOVES) in profile, "%s loves something" % Elements.get_name_of(element))
		profiles[profile] = true
		_check(Tastes.get_liking(element, Definitions.items[&"sunberry"]) != Tastes.Liking.DISLIKES, "sunberries please everyone")
	_check_equal(profiles.size(), Tastes.LOVED.size(), "no two elements share a taste")


## What cooking everything the merchants have in a day, perfectly, one dish at a time and
## selling it back would earn. It may pay for the work, but must not be a mint.
func test_no_money_from_nothing() -> void:
	var stock: Dictionary[StringName, int] = {}
	for person: NpcDefinition in Definitions.people.values():
		for item: StringName in person.goods:
			stock[item] = stock.get(item, 0) + person.goods[item]
			_check(floori(Definitions.items[item].value * Trading.BUY_SHARE) < Definitions.items[item].value, "%s sells back at a loss" % item)
	var gains: Array[int] = []
	for recipe: RecipeDefinition in Definitions.recipes.values():
		var left := stock.duplicate()
		var gain := 0
		var sold := 0
		while true:
			var cost := 0
			for ingredient: StringName in recipe.ingredients:
				var fitting := left.keys().filter(func(item: StringName) -> bool:
					return left[item] >= recipe.ingredients[ingredient] and RecipeDefinition.fits(ingredient, item))
				fitting.sort_custom(func(a: StringName, b: StringName) -> bool: return Definitions.items[a].value < Definitions.items[b].value)
				if fitting.is_empty():
					cost = -1
					break
				cost += Definitions.items[fitting[0]].value * recipe.ingredients[ingredient]
				left[fitting[0]] -= recipe.ingredients[ingredient]
			if cost < 0:
				break
			var income := 0
			for i in CookingSession.get_portions(CookingSession.Result.PERFECT, 1):
				income += maxi(floori(recipe.get_dish().value * Trading.BUY_SHARE * maxf(1.0 - Trading.GLUT * sold, Trading.LEAST_SHARE)), 1)
				sold += 1
			if income <= cost:
				break
			gain += income - cost
		gains.append(gain)
		_check(gain <= 25, "%s earns little in a day (%d)" % [recipe.id, gain])
	_check(gains.reduce(func(a: int, b: int) -> int: return a + b) < 120, "nor do all of them, even if the goods were not shared (%s)" % [gains])


# --- Inventory and crafting ---

func test_inventory_stacks_and_limits() -> void:
	var bag := Inventory.new(2)
	_check_equal(bag.add(&"wood", 150), 0, "two stacks hold 150")
	_check_equal(bag.add(&"wood", 100), 52, "the rest does not fit")
	_check_equal(bag.count(&"wood"), 198, "nothing is created or lost")
	_check(not bag.remove(&"wood", 199), "cannot remove more than there is")
	_check_equal(bag.count(&"wood"), 198, "a failed removal takes nothing")
	_check(bag.remove(&"wood", 198), "can remove everything")
	_check(bag.slots[0].is_empty() and bag.slots[1].is_empty(), "slots are empty again")
	_check_equal(bag.add(&"no_such_item", 5), 5, "unknown items are refused")
	_check_equal(bag.add(&"wood", -5), -5, "negative amounts are ignored")


func test_inventory_moves() -> void:
	var bag := Inventory.new(4)
	bag.add(&"wood", 60)
	bag.add(&"stone", 10)
	bag.move(0, 1)
	_check(bag.slots[0].item == &"stone" and bag.slots[1].amount == 60, "different items swap")
	bag.move(1, 3)
	bag.add(&"wood", 60)
	_check_equal(bag.count(&"wood"), 120, "total is right")
	bag.move(1, 3)
	_check_equal(bag.count(&"wood"), 120, "merging keeps the total")
	bag.move(3, 3)
	_check_equal(bag.count(&"wood"), 120, "moving onto itself does nothing")


func test_crafting() -> void:
	var bag := Inventory.new(3)
	var axe := Definitions.items[&"stone_axe"]
	_check(not Crafting.craft(axe, bag, []), "needs materials")
	bag.add(&"wood", 2)
	bag.add(&"stone", 2)
	bag.add(&"fibre", 1)
	_check(Crafting.craft(axe, bag, []), "crafts with exact materials")
	_check(bag.count(&"stone_axe") == 1 and bag.count(&"wood") == 0, "materials become the tool")
	var iron := Definitions.items[&"iron_ingot"]
	bag.add(&"iron_ore", 4)
	bag.add(&"wood", 4)
	_check(not Crafting.craft(iron, bag, []), "smelting needs a hearth")
	_check(not Crafting.craft(iron, bag, []) and bag.count(&"iron_ore") == 4, "nothing is used up")
	_check(not Crafting.craft(iron, bag, [&"hearth"]), "a full bag stops crafting")
	_check(bag.count(&"iron_ore") == 4 and bag.count(&"wood") == 4, "materials are given back")


# --- Combat ---

## The canonical chart, written out here a second time so that a slip in the data shows.
const CHART_ORDER: Array[Elements.Id] = [Elements.Id.EMBER, Elements.Id.VERDANT, Elements.Id.TIDE, Elements.Id.GALE,
		Elements.Id.TERRA, Elements.Id.FROST, Elements.Id.TEMPEST]
const CHART: Array[Array] = [
	[0, 10, -10, -2, -4, 8, -3],
	[-10, 0, 8, -3, 5, -7, -2],
	[10, -8, 0, 2, 6, -3, -5],
	[2, 4, -2, 0, 5, -5, -10],
	[5, -5, -6, -4, 0, 3, 10],
	[-8, 7, 3, 5, -3, 0, -4],
	[3, 2, 7, 10, -10, 4, 0]]


func test_elements() -> void:
	var names: Array = Definitions.elements.values().map(func(element: ElementDefinition) -> String: return element.display_name)
	names.sort()
	_check_equal(names, ["Astral", "Ember", "Frost", "Gale", "Tempest", "Terra", "Tide", "Umbral", "Verdant"], "the nine elements by name")
	for element: ElementDefinition in Definitions.elements.values():
		_check(element.status != null, "%s leaves a status" % element.display_name)


func test_the_chart_of_seven() -> void:
	for row in 7:
		for column in 7:
			var attacker := CHART_ORDER[row]
			var defender := CHART_ORDER[column]
			_check(Elements.has_matchup(attacker, defender), "the chart covers this pair")
			_check_equal(Elements.get_effectiveness(attacker, defender), CHART[row][column],
					"%s against %s" % [Elements.get_name_of(attacker), Elements.get_name_of(defender)])
	# Directions that differ, and must not be swapped.
	_check_equal(Elements.get_damage_factor(Elements.Id.EMBER, Elements.Id.TIDE), 0.0, "fire does nothing to water")
	_check_equal(Elements.get_damage_factor(Elements.Id.TIDE, Elements.Id.EMBER), 2.0, "water drowns fire")
	_check_equal(Elements.get_damage_factor(Elements.Id.TIDE, Elements.Id.TERRA), 1.6, "water wears stone away")
	_check_equal(Elements.get_damage_factor(Elements.Id.TERRA, Elements.Id.TIDE), 0.4, "stone sinks in water")
	_check_equal(Elements.get_damage_factor(Elements.Id.GALE, Elements.Id.EMBER), 1.1, "wind fans fire")
	_check_equal(Elements.get_damage_factor(Elements.Id.EMBER, Elements.Id.GALE), 0.9, "fire is blown about")


func test_umbral_and_astral_stand_outside() -> void:
	for outside: Elements.Id in [Elements.Id.UMBRAL, Elements.Id.ASTRAL]:
		_check(Definitions.elements[outside].effectiveness.is_empty(), "%s has no row" % Elements.get_name_of(outside))
		for other: Elements.Id in Definitions.elements:
			_check(not Elements.has_matchup(outside, other) and not Elements.has_matchup(other, outside), "and no value with any other")
			_check_equal(Elements.get_rating(outside, other), Elements.Rating.NONE, "it is not even called neutral")
	_check(not Elements.has_matchup(Elements.Id.NONE, Elements.Id.EMBER), "neither has a plain blow")
	_check(not Elements.has_matchup(Elements.Id.EMBER, Elements.Id.NONE), "nor someone without an element")


func test_damage_tiers() -> void:
	var expected := {10: 2.0, 9: 2.0, 8: 1.6, 7: 1.6, 6: 1.6, 5: 1.3, 4: 1.3, 3: 1.3, 2: 1.1, 1: 1.1, 0: 1.0,
			-1: 0.9, -2: 0.9, -3: 0.7, -4: 0.7, -5: 0.7, -6: 0.4, -7: 0.4, -8: 0.4, -9: 0.2, -10: 0.0}
	for effectiveness: int in expected:
		_check_near(Elements.get_tier_factor(effectiveness), expected[effectiveness], 0.0001, "effectiveness %d" % effectiveness)
	var ratings := {10: "Super effective", 6: "Super effective", 5: "Effective", 1: "Effective", 0: "Neutral", -1: "Resisted",
			-5: "Resisted", -6: "Strongly resisted", -9: "Strongly resisted", -10: "Immune"}
	for effectiveness: int in ratings:
		_check_equal(Elements.RATING_NAMES[Elements.rate(effectiveness)], ratings[effectiveness], "what %d is called" % effectiveness)
	_check("Verdant ×2, Frost ×1.6" in Elements.describe_matchups(Elements.Id.EMBER), "matchups in words, with their multipliers")
	_check("Tide ×0." in Elements.describe_matchups(Elements.Id.EMBER), "down to nothing")
	_check("Outside" in Elements.describe_matchups(Elements.Id.UMBRAL), "and Umbral says it has none")


func test_statuses() -> void:
	var statuses := StatusEffects.new()
	var vitals := Vitals.new()
	var burning := Definitions.elements[Elements.Id.EMBER].status
	_check(statuses.apply(burning), "catches fire")
	statuses.apply(burning)
	_check_equal(statuses.get_active().size(), 1, "the same status does not stack")
	for i in 100:
		statuses.update(0.05, vitals)
	_check(vitals.health < 95.0 and vitals.health > 80.0, "burning costs health (%.1f)" % vitals.health)
	_check(statuses.get_active().is_empty(), "and ends")
	_check(not statuses.apply(burning), "with a pause before it can return")
	statuses = StatusEffects.new()
	vitals.health = 9.0
	for i in 200:
		statuses.apply(burning)
		statuses.update(0.05, vitals)
	_check(vitals.is_alive(), "fire alone does not finish anyone")
	statuses.apply(Definitions.elements[Elements.Id.FROST].status)
	_check(statuses.get_speed_factor() < 1.0, "cold slows")


func test_damage() -> void:
	_check_near(CombatRules.damage(10, 0, 10, 10), 10.0, 0.001, "equal attack and defence deal the listed power")
	_check(CombatRules.damage(10, 0, 20, 10) > 10.0, "attack helps")
	_check(CombatRules.damage(10, 0, 10, 20) < 10.0, "defence helps")
	_check(CombatRules.damage(0.1, 0, 1, 500) >= 1.0, "a hit always does something")
	_check_near(CombatRules.damage(6, 10, 10, 10, 1.6), 22.0, 0.001, "the chart counts once, and only for the elemental part")
	_check_near(CombatRules.damage(6, 10, 10, 10, 0.0), 6.0, 0.001, "force gets through where the element does not")
	_check_equal(CombatRules.damage(0, 10, 10, 10, 0.0), 0.0, "and without force there is nothing")
	_check_near(CombatRules.damage(6, 10, 10, 10, 1.6, 0.0, CombatRules.CRITICAL), 33.0, 0.001, "a critical blow raises the sum")
	_check_near(CombatRules.damage(6, 10, 10, 40, 1.6), 11.0, 0.001, "armour lowers the sum")
	_check_near(CombatRules.damage(6, 10, 10, 40, 1.6, 0.0, CombatRules.CRITICAL), 16.5, 0.001, "both at once")
	_check_near(CombatRules.damage(6, 10, 10, 10, 1.6, 0.25), 18.0, 0.001, "resistance is taken from the element alone")
	_check_near(CombatRules.damage(0, 10, 10, 10, 1.0, 5.0), 2.0, 0.001, "and never keeps out everything")


func test_hits_are_split() -> void:
	var plain := Hit.create(20.0, Elements.Id.NONE, null)
	plain.split(0.3)
	_check(plain.physical == 20.0 and plain.elemental == 0.0, "a plain blow is all force")
	for ability_id: StringName in [&"cinder_dash", &"spark_spit", &"nip", &"stone_toss"]:
		var ability: AbilityDefinition = load("res://data/abilities/%s.tres" % ability_id)
		var hit := Hit.from_ability(ability, null, Vector3.ZERO)
		_check_near(hit.physical + hit.elemental, ability.power, 0.001, "%s keeps its power" % ability_id)
		_check_near(hit.physical, ability.power * ability.physical_share, 0.001, "and its share of force")
		var favoured := Hit.from_ability(ability, null, Vector3.ZERO, 1.3)
		_check_near(favoured.physical, hit.physical, 0.001, "a good place does not make it heavier")
		_check_near(favoured.elemental, hit.elemental * 1.3, 0.001, "only its element is stronger")


func test_statuses_follow_the_chart() -> void:
	var body := CharacterBody3D.new()
	add_child(body)
	var target := Combatant.create(body)
	target.element = Elements.Id.VERDANT
	_check_near(target.get_status_chance(Elements.Id.EMBER, 0.4), 0.5, 0.001, "overwhelming fire catches more easily")
	_check_near(target.get_status_chance(Elements.Id.FROST, 0.4), 0.46, 0.001, "strong cold a little more")
	_check_near(target.get_status_chance(Elements.Id.GALE, 0.4), 0.4, 0.001, "effective wind as usual")
	_check_near(target.get_status_chance(Elements.Id.VERDANT, 0.4), 0.4, 0.001, "its own element as usual")
	_check(target.get_status_chance(Elements.Id.TIDE, 0.4) < 0.2, "water hardly takes hold")
	_check_near(target.get_status_chance(Elements.Id.UMBRAL, 0.4), 0.4, 0.001, "shadow is not in the chart")
	_check_equal(target.get_status_chance(Elements.Id.EMBER, 0.95), 1.0, "never above certain")
	target.element = Elements.Id.TIDE
	_check_equal(target.get_status_chance(Elements.Id.EMBER, 1.0), 0.0, "and immunity keeps it out")
	for i in 40:
		target.take_hit(Hit.create(1.0, Elements.Id.EMBER, null, Vector3.ZERO, 1.0))
	_check(target.statuses.get_active().is_empty() and target.vitals.get_health_share() == 1.0, "forty flames leave no mark on water")
	var told := [0]
	target.shrugged_off.connect(func(_hit: Hit) -> void: told[0] += 1)
	target.take_hit(Hit.create(10.0, Elements.Id.EMBER, null))
	_check_equal(told[0], 1, "which is said")
	var ram := Hit.create(20.0, Elements.Id.EMBER, null)
	ram.split(0.5)
	_check_near(target.take_hit(ram), 10.0, 0.01, "but a burning ram still weighs what it weighs")
	body.queue_free()


func test_resistance_leaves_the_chart_alone() -> void:
	var body := CharacterBody3D.new()
	add_child(body)
	var target := Combatant.create(body)
	target.element = Elements.Id.VERDANT
	var before := target.take_hit(Hit.create(10.0, Elements.Id.FROST, null))
	target.passive = Definitions.creatures[&"frostuft"].passive.duplicate()
	target.passive.resistances = {Elements.Id.FROST: 0.25} as Dictionary[Elements.Id, float]
	_check_near(target.take_hit(Hit.create(10.0, Elements.Id.FROST, null)), before * 0.75, 0.01, "a passive keeps some of it out")
	target.resistances[Elements.Id.FROST] = 0.25
	_check_near(target.take_hit(Hit.create(10.0, Elements.Id.FROST, null)), before * 0.5, 0.01, "and a meal some more")
	_check_near(target.take_hit(Hit.create(10.0, Elements.Id.NONE, null)), 10.0, 0.01, "neither helps against force")
	_check_equal(Elements.get_effectiveness(Elements.Id.FROST, Elements.Id.VERDANT), 7, "the chart still says the same")
	target.is_open = true
	var blow := Hit.create(10.0, Elements.Id.NONE, null)
	blow.is_close = true
	_check_near(target.take_hit(blow), 15.0, 0.01, "off balance, a close blow is critical")
	body.queue_free()


func test_favoured_places() -> void:
	var favoured := 0
	for file: String in ResourceLoader.list_directory("res://data/abilities"):
		var ability: AbilityDefinition = load("res://data/abilities/" + file)
		if ability.favoured_in.is_empty():
			_check_equal(ability.favour_bonus, 0.0, "%s gains nothing anywhere" % file)
		else:
			favoured += 1
			_check(ability.favoured_in in Surroundings.ALL and ability.favour_bonus > 0.0, "%s names a real place" % file)
		_check(ability.element != Elements.Id.NONE or ability.physical_share == 1.0, "%s is force if it is plain" % file)
	_check(favoured >= 10 and favoured < 30, "some abilities draw on their surroundings, most do not (%d)" % favoured)
	_check_equal(Surroundings.get_favour(load("res://data/abilities/tidal_rush.tres"), null, null), 1.0, "and none without a world")


func test_vitals() -> void:
	var vitals := Vitals.new()
	var deaths := [0]
	vitals.depleted.connect(func() -> void: deaths[0] += 1)
	_check(not vitals.use_stamina(101), "cannot spend more stamina than there is")
	_check(vitals.use_stamina(60), "can spend stamina")
	vitals.update(0.1)
	_check_near(vitals.stamina, 40.0, 0.01, "stamina waits before returning")
	for i in 20:
		vitals.update(0.1)
	_check(vitals.stamina > 60.0, "stamina returns")
	vitals.damage(500)
	vitals.damage(500)
	_check_equal(deaths[0], 1, "dies once")
	vitals.heal(50)
	_check_equal(vitals.health, 0.0, "healing does not revive")


# --- Creatures ---

func test_creature_state_survives_saving() -> void:
	var state := CreatureState.create_wild(&"rillet", 9, _random)
	state.nickname = "Pip"
	state.trust = 40.0
	state.id = 77
	state.parents = [3, 4]
	var copy := CreatureState.from_data(bytes_to_var(var_to_bytes(state.to_data())))
	_check_equal(copy.to_data(), state.to_data(), "every field is restored")
	_check(CreatureState.from_data({"species": "gone"}) == null, "unknown species are skipped")


func test_levels_and_evolution() -> void:
	var state := CreatureState.create_wild(&"cindlet", 1, _random)
	var place := EvolutionPlace.new()
	var path := state.get_definition().evolutions[0]
	var health := state.get_max_health()
	_check(not state.evolve(path, place), "too young to evolve")
	while state.level < 12:
		state.gain_experience(100)
	_check(state.get_max_health() > health, "levels raise health")
	var genes := state.genes.duplicate()
	health = state.get_max_health()
	_check(state.evolve(path, place), "evolves at the right level")
	_check_equal(state.species, &"pyremane", "becomes the next form")
	_check_equal(state.genes, genes, "keeps its genes")
	_check(state.get_max_health() > health, "is stronger")
	_check(not state.evolve(path, place), "a path of another form does nothing")
	state.gain_experience(10000000)
	_check_equal(state.level, CreatureState.MAX_LEVEL, "levels stop at the maximum")


func test_evolution_stones() -> void:
	var place := EvolutionPlace.new()
	var state := CreatureState.create_wild(&"cindlet", 3, _random)
	var path := state.get_definition().evolutions[0]
	_check(state.evolve(path, place, true), "a stone stands in for the level")
	_check_equal(state.level, 3, "and gives no levels")
	# Everything else a path can ask for still counts.
	var strict := EvolutionPath.new()
	strict.into = &"pyremane"
	strict.level = 30
	strict.bond = 50
	strict.hour = EvolutionPath.Hour.NIGHT
	strict.biome = &"dunes"
	strict.items = {&"resin": 2}
	state = CreatureState.create_wild(&"cindlet", 3, _random)
	_check_equal(strict.get_obstacles(state, place).size(), 5, "every condition is named")
	_check_equal(strict.get_obstacles(state, place, true).size(), 4, "a stone only answers the level")
	state.bond = 50
	place.is_night = true
	place.biome = &"dunes"
	place.inventory = Inventory.new()
	place.inventory.add(&"resin", 2)
	_check(strict.get_obstacles(state, place, true).is_empty(), "and helps once the rest is met")
	for element: ElementDefinition in Definitions.elements.values():
		var stones := Definitions.items.values().filter(func(item: ItemDefinition) -> bool:
			return item.category == ItemDefinition.Category.EVOLUTION and item.element == element.id)
		_check_equal(stones.size(), 1, "%s has one stone" % element.display_name)


func test_loot() -> void:
	var table: Array[LootEntry] = []
	for values: Array in [[&"resin", 0.5, 1, 3], [&"emberstone", 0.01, 1, 1]]:
		var entry := LootEntry.new()
		entry.item = values[0]
		entry.chance = values[1]
		entry.least = values[2]
		entry.most = values[3]
		table.append(entry)
	var rolls := 20000
	var resin := 0
	var stones := 0
	for i in rolls:
		var found := LootEntry.roll(table, _random)
		if found.has(&"resin"):
			resin += 1
			if found[&"resin"] < 1 or found[&"resin"] > 3:
				_check(false, "amounts stay in range")
		stones += found.get(&"emberstone", 0)
	_check_near(float(resin) / rolls, 0.5, 0.02, "common things are common")
	_check_near(float(stones) / rolls, 0.01, 0.004, "stones are rare")
	_check(LootEntry.roll(table, _random, 0.0).is_empty(), "an exhausted place yields nothing")
	for creature: CreatureDefinition in Definitions.creatures.values():
		for entry: LootEntry in creature.loot:
			if Definitions.items[entry.item].category == ItemDefinition.Category.EVOLUTION:
				_check(entry.chance <= 0.01 and creature.stage > 1, "%s hardly ever leaves a stone" % creature.id)


func test_wild_creatures_grow_up() -> void:
	_check_equal(CreatureSpawner.grow_up(&"cindlet", 5, _random), &"cindlet", "young at a low level")
	var grown := 0
	for i in 200:
		grown += int(CreatureSpawner.grow_up(&"cindlet", 20, _random) == &"pyremane")
	_check(grown > 90 and grown < 170, "most are grown at a high one (%d of 200)" % grown)


func test_old_saves_are_upgraded() -> void:
	var save := WorldSave.create("Old world", 5, FOLDER)
	var creature := CreatureState.create_wild(&"rillet", 10, _random)
	var entry := creature.to_data()
	entry.erase("bond")
	save.write({"party": {"members": [entry], "resting": [], "selected": 0}, "player": {}})
	save.data.erase("version")
	save.write({})
	var opened := WorldSave.open(save.folder)
	_check_equal(opened.data["version"], SaveMigration.LATEST, "an old world is brought up to date")
	_check_near(opened.data["party"]["members"][0]["bond"], 25.0, 0.01, "companions have earned a bond")
	_check(FileAccess.file_exists(save.folder + "/world.dat.v1"), "the original is kept")
	opened.write({"version": SaveMigration.LATEST + 1})
	_check(WorldSave.open(save.folder) == null, "a world from a newer game is left alone")


func test_breeding() -> void:
	var a := CreatureState.create_wild(&"pyremane", 14, _random)
	var b := CreatureState.create_wild(&"cindlet", 6, _random)
	a.id = 1
	b.id = 2
	_check(not CreatureState.get_breeding_obstacle(a, a).is_empty(), "needs two parents")
	_check(not CreatureState.get_breeding_obstacle(a, CreatureState.create_wild(&"rillet", 9, _random)).is_empty(), "lineages must match")
	_check_equal(CreatureState.get_breeding_obstacle(a, b), "", "one lineage can breed")
	a.genes = {&"vigour": 31, &"might": 31, &"hide": 31, &"swiftness": 31}
	b.genes = {&"vigour": 0, &"might": 0, &"hide": 0, &"swiftness": 0}
	var from_a := 0
	var from_b := 0
	for i in 200:
		var child := CreatureState.breed(a, b, _random)
		for gene: StringName in child.genes:
			var value := child.genes[gene]
			if value < 0 or value > CreatureState.MAX_GENE:
				_check(false, "gene %d is in range" % value)
			from_a += int(value >= 28)
			from_b += int(value <= 7)
		if child.species != &"cindlet" or not child.is_egg() or child.generation != 2:
			_check(false, "children are eggs of the youngest form")
	_check_equal(from_a + from_b, 800, "every gene comes from a parent, give or take a mutation")
	_check(from_a > 300 and from_b > 300, "both parents contribute (%d, %d)" % [from_a, from_b])


func test_bonding() -> void:
	var state := CreatureState.create_wild(&"mossling", 3, _random)
	var healthy := BondRules.get_charm_chance(state, 1.0)
	_check(BondRules.get_charm_chance(state, 0.1) > healthy, "worn down creatures are easier")
	state.trust = 60
	_check(BondRules.get_charm_chance(state, 1.0) > healthy, "trusting creatures are easier")
	state.trust = 100
	_check(BondRules.joins_freely(state), "full trust needs no charm")
	var warden := CreatureState.create_wild(&"hollow_warden", 14, _random)
	warden.trust = 100
	_check(BondRules.get_charm_chance(warden, 0.01) == 0.0 and not BondRules.joins_freely(warden), "the Warden cannot be bonded")


# --- Files and world generation ---

func test_safe_file_recovers() -> void:
	var path := FOLDER + "/file.dat"
	_check_equal(SafeFile.write(path, {"value": 1}), OK, "writes")
	_check_equal(SafeFile.write(path, {"value": 2}), OK, "overwrites")
	_check_equal(SafeFile.read(path), {"value": 2}, "reads the newest version")
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	file.seek(40)
	file.store_8(255)
	file.close()
	_check_equal(SafeFile.read(path), {"value": 1}, "falls back to the previous version when damaged")
	_check_equal(SafeFile.read(FOLDER + "/missing.dat"), {}, "a missing file is empty")


func test_settings_are_kept() -> void:
	var path := FOLDER + "/settings.cfg"
	var settings := Settings.new(path)
	settings.volume = 0.35
	settings.quality = Settings.Quality.HIGH
	settings.invert_y = true
	settings.music_volume = 0.2
	settings.is_sprint_toggled = true
	KeyBindings.change(settings.keys, &"interact", _key(KEY_K))
	settings.save()
	var loaded := Settings.new(path)
	_check(is_equal_approx(loaded.volume, 0.35) and loaded.quality == Settings.Quality.HIGH and loaded.invert_y, "settings are restored")
	_check(is_equal_approx(loaded.music_volume, 0.2) and loaded.is_sprint_toggled, "new settings are restored")
	_check_equal(KeyBindings.get_code(&"interact", loaded.keys), "key:%d" % KEY_K, "changed keys are restored")
	_check_equal(KeyBindings.get_code(&"summon", loaded.keys), "key:%d" % KEY_F, "other keys stay")
	loaded.restore_controls()
	_check(loaded.keys.is_empty() and not loaded.invert_y and is_equal_approx(loaded.volume, 0.35), "controls are reset alone")


func test_every_changeable_action_exists() -> void:
	for group: Dictionary in KeyBindings.GROUPS.values():
		for action: StringName in group:
			_check(InputMap.has_action(action) and InputMap.action_get_events(action).size() == 1, "%s has one key" % action)
			_check(KeyBindings.get_code_text(KeyBindings.get_code(action, {})).length() > 0, "%s has a key name" % action)


func test_changing_keys() -> void:
	var keys: Dictionary[StringName, String] = {}
	_check_equal(KeyBindings.change(keys, &"interact", _key(KEY_K)), "", "a free key is taken silently")
	var message := KeyBindings.change(keys, &"interact", _key(KEY_W))
	_check("Forward" in message and "K" in message, "a swap is announced (%s)" % message)
	_check_equal(KeyBindings.get_code(&"move_forward", keys), "key:%d" % KEY_K, "the other action takes the old key")
	KeyBindings.change(keys, &"interact", _key(KEY_K))
	KeyBindings.change(keys, &"interact", _key(KEY_E))
	_check_equal(keys, {} as Dictionary[StringName, String], "defaults are not stored")

	for refused: Array in [[&"interact", _key(KEY_ESCAPE)], [&"move_left", _button(MOUSE_BUTTON_WHEEL_UP)],
			[&"inventory", _button(MOUSE_BUTTON_LEFT)], [&"zoom_in", _key(KEY_W)], [&"primary_action", _key(KEY_TAB)]]:
		_check(not KeyBindings.change(keys, refused[0], refused[1]).is_empty() and keys.is_empty(),
				"%s refuses %s" % [refused[0], refused[1].as_text()])
	KeyBindings.change(keys, &"summon", _button(MOUSE_BUTTON_XBUTTON1))
	_check_equal(KeyBindings.get_code_text(keys[&"summon"]), "Mouse 4", "side buttons can be used")


func test_damaged_keys_are_dropped() -> void:
	var cleaned := KeyBindings.clean({&"jump": "key:%d" % KEY_J, &"sprint": "rubbish", &"interact": 5,
			&"inventory": "mouse:1", &"unknown": "key:65", &"summon": "key:%d" % KEY_ESCAPE, &"dismantle": "mouse:77"})
	_check_equal(cleaned, {&"jump": "key:%d" % KEY_J} as Dictionary[StringName, String], "only valid keys are kept")


func test_hints_follow_the_keys() -> void:
	_check_equal(KeyBindings.fill_in("Press {interact}. {primary_action} or {primary_action}"),
			"Press E. Left click or left click", "keys are filled in")
	KeyBindings.apply({&"interact": "key:%d" % KEY_K})
	_check_equal(KeyBindings.fill_in("{interact} rest"), "K rest", "hints use the changed key")
	KeyBindings.apply({})
	_check_equal(KeyBindings.fill_in("{interact} rest"), "E rest", "and the default again")
	for objective: String in ResourceLoader.list_directory("res://data/objectives"):
		var hint: String = load("res://data/objectives/" + objective).hint
		_check(not "{" in KeyBindings.fill_in(hint) and not "_" in KeyBindings.fill_in(hint), "%s names real actions" % objective)


func test_sounds_use_their_volume() -> void:
	for bus: StringName in SoundPreview.SOUNDS:
		_check(AudioServer.get_bus_index(bus) >= 0, "%s bus exists" % bus)
	_check_equal([SoundPlayer.get_loop_bus(&"music_boss"), SoundPlayer.get_loop_bus(&"ambience_cold"), SoundPlayer.get_loop_bus(&"water_river"), SoundPlayer.get_loop_bus(&"fire")],
			[&"Music", &"Nature", &"Nature", &"World"], "loops are sorted")
	_check_equal(AudioServer.get_bus_send(AudioServer.get_bus_index(&"World")), &"Effects", "sounds of the world follow the volume of effects")
	var settings := Settings.new(FOLDER + "/none.cfg")
	settings.music_volume = 0.0
	settings.effects_volume = 0.5
	settings.apply(get_viewport())
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "zero is silent")
	_check_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects")), -6.02, 0.05, "half is 6 dB quieter")
	settings.restore_sound()
	settings.apply(get_viewport())
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "music returns")


## Names of sounds are only text, so a misspelt one would be silent without an error.
func test_every_sound_exists() -> void:
	var asked := RegEx.create_from_string("(?:context\\.play|sounds\\.play|sounds\\.play_at|UiSounds\\.play|_play_body)\\((?:.*? if .*? else )?&\"([a-z_]+)\"")
	var found := 0
	for folder: String in DirAccess.get_directories_at("res://scripts"):
		for file: String in DirAccess.get_files_at("res://scripts/" + folder):
			if file.ends_with(".gd"):
				for hit: RegExMatch in asked.search_all(FileAccess.get_file_as_string("res://scripts/%s/%s" % [folder, file])):
					found += 1
					_check(SoundBank.has(hit.get_string(1)), "%s plays %s" % [file, hit.get_string(1)])
	_check(found > 40, "found where sounds are played (%d)" % found)
	for table: Dictionary in [Ambience.CAVE_CALLS, Ambience.VILLAGE_CALLS, Ambience.WATER_CALLS, Ambience.SEA_CALLS]:
		for sound: StringName in table:
			_check(SoundBank.has(sound), "%s can be heard far off" % sound)
	for sound: StringName in [&"ambience_cave", &"ambience_underwater", &"ambience_dawn", &"ambience_frogs", &"ambience_highland",
			&"water_river", &"water_shore", &"water_surf", &"water_brook", &"water_fall", &"fire", &"pan", &"buzz", &"music_menu"] + MusicDirector.SONGS.values() + CreatureSounds.PASTIMES.values():
		_check(SoundBank.has(sound), "%s exists" % sound)
	for style: WeaponStyle in Definitions.styles.values():
		_check(SoundBank.has(style.swing_sound), "%s has a swing" % style.id)
	for how: Dictionary in Activity.KINDS.values():
		_check(not how.has("sound") or SoundBank.has(how["sound"]), "work has its sound")


func test_each_place_sounds_different() -> void:
	var seen: Array[Array] = []
	for biome: BiomeDefinition in Definitions.biomes:
		var sounds := [biome.day_ambience.keys(), biome.night_ambience.keys(), biome.day_calls.keys(), biome.night_calls.keys()]
		for list: Array in sounds:
			_check(not list.is_empty(), "%s is never without sound" % biome.id)
			for sound: StringName in list:
				_check(SoundBank.has(sound), "%s: %s exists" % [biome.id, sound])
		_check(sounds not in seen and sounds[0] != sounds[1], "%s has its own sound, by day and by night" % biome.id)
		seen.append(sounds)
	for material: TerrainMaterial.Id in Footsteps.GROUND:
		var surface := Footsteps.GROUND[material]
		_check(SoundBank.count(StringName("step_" + surface)) >= 3 and SoundBank.count(StringName("run_" + surface)) >= 3, "%s has steps to choose from" % surface)
	for surface: String in ["wood", "mud", "water"]:
		_check(SoundBank.count(StringName("step_" + surface)) >= 3 and SoundBank.count(StringName("run_" + surface)) >= 3, "%s has steps" % surface)
	_check_equal(Footsteps.GROUND.size(), TerrainMaterial.COUNT, "every kind of ground has steps")


func test_creatures_have_their_own_voices() -> void:
	var voices: Dictionary[StringName, bool] = {}
	for creature: CreatureDefinition in Definitions.creatures.values():
		voices[creature.voice] = true
		_check(SoundBank.has(StringName("voice_%s_idle" % creature.voice)), "%s has a voice" % creature.id)
		for kind: StringName in [&"idle", &"happy", &"warn", &"attack", &"hurt", &"howl"]:
			_check(SoundBank.has(CreatureSounds.get_voice(creature, kind)), "%s can call out: %s" % [creature.id, kind])
		_check(SoundBank.has(StringName("voice_%s_hurt" % creature.voice)), "%s cries when hurt" % creature.id)
	_check(voices.size() >= 18, "there are many voices (%d)" % voices.size())
	for element: Elements.Id in Elements.Id.values():
		var key := Elements.get_key(element)
		_check(SoundBank.has(StringName("cast_" + key)) and SoundBank.has(StringName("strike_" + key)), "%s attacks can be heard" % key)
		_check(element == Elements.Id.NONE or SoundBank.has(StringName("aura_" + key)), "%s is in the voice" % key)
	_check_equal(CreatureSounds.get_voice(Definitions.creatures[&"razor_wolf"], &"howl"), &"voice_wolf_howl", "wolves howl")


func test_recordings_vary() -> void:
	var last: AudioStream = null
	for i in 30:
		var stream := SoundBank.pick(&"chop")
		_check(stream != null and stream != last, "never the same recording twice in a row")
		last = stream
	_check_equal(SoundBank.pick(&"no_such_sound"), null, "an unknown sound is silent")
	var loop := SoundBank.pick_loop(&"water_river") as AudioStreamOggVorbis
	_check(loop.loop and not (SoundBank.pick(&"water_river") as AudioStreamOggVorbis).loop, "only the copy goes round")
	var weights: Dictionary[StringName, float] = {&"a": 1.0, &"b": 3.0}
	_check_equal([Ambience.choose(weights, 0.0), Ambience.choose(weights, 0.24), Ambience.choose(weights, 0.26), Ambience.choose(weights, 1.0)], [&"a", &"a", &"b", &"b"], "common calls are heard more often")


func _key(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event


func _button(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	return event


func test_generator_is_deterministic() -> void:
	var first := TerrainGenerator.new(1234)
	var second := TerrainGenerator.new(1234)
	var other := TerrainGenerator.new(4321)
	var differences := 0
	for coord: Vector2i in [Vector2i.ZERO, Vector2i(-7, 12)]:
		var a := first.generate(coord)
		var b := second.generate(coord)
		_check(a.density == b.density and a.materials == b.materials, "same seed, same ground")
		_check_equal(a.props.map(func(prop: PlacedProp) -> int: return prop.id),
				b.props.map(func(prop: PlacedProp) -> int: return prop.id), "same seed, same plants")
		differences += int(a.density != other.generate(coord).density)
	_check(differences > 0, "another seed gives other ground")
	_check_equal(first.shrine_position, second.shrine_position, "the shrine stays in place")


## What players dug is stored as differences from the generated ground, so the
## ground of existing worlds must never change. Fingerprints are from version 0.6.0.
func test_old_worlds_keep_their_ground() -> void:
	var expected := {7: "49925dc0470e2771e8c7ea01b047db48", 1234: "a0fe06630f0ddea253ad6187f7f90659",
			99: "e999712e556d26f18f980da7a3f151de"}
	for world_seed: int in expected:
		var generator := TerrainGenerator.new(world_seed, 1)
		var heights := PackedStringArray()
		for i in 400:
			heights.append("%.2f" % generator.height_at(((i * 7919) % 6001) - 3000.0, ((i * 104729) % 6007) - 3000.0))
		_check_equal(",".join(heights).md5_text(), expected[world_seed], "version 1 ground of seed %d" % world_seed)
	var old_chunk := TerrainGenerator.new(7, 1).generate(Vector2i(28, 21))
	for prop: PlacedProp in old_chunk.props:
		_check(not prop.definition.id in [&"crag", &"great_boulder", &"cliff_shelf"], "no new rocks in old worlds")


## Players' worlds made with these versions must look the same for ever.
func test_any_coal_will_do() -> void:
	var torch := Definitions.items[&"torch"]
	var bag := Inventory.new()
	bag.add(&"wood", 3)
	bag.add(&"fibre", 3)
	_check(not Crafting.craft(torch, bag, []), "a torch needs something that burns")
	bag.add(&"charcoal", 1)
	_check(Crafting.craft(torch, bag, []), "charcoal will do")
	bag.add(&"coal", 1)
	_check(Crafting.craft(torch, bag, []), "and so will coal")
	_check_equal([bag.count(&"torch"), bag.count(&"charcoal"), bag.count(&"coal"), bag.count(&"wood")], [4, 0, 0, 1], "one of each is used")
	var charcoal := Definitions.items[&"charcoal"]
	bag.add(&"wood", 5)
	_check(not Crafting.get_obstacle(charcoal, bag, []).is_empty(), "charring needs a fire")
	for fire: StringName in [&"campfire", &"hearth", &"furnace"]:
		_check(Crafting.get_obstacle(charcoal, bag, [fire]).is_empty(), "a %s will do" % fire)


func test_a_furnace_burns_fuel() -> void:
	var furnace := Furnace.new()
	var slots := furnace.slots
	_check(not slots.accepts(FurnaceSlots.INPUT, &"stone") and not slots.accepts(FurnaceSlots.FUEL, &"iron_ore"), "it is particular")
	_check_equal(slots.add(&"stone", 5), 5, "stone neither melts nor burns")
	slots.add(&"iron_ore", 10)
	furnace.advance(60.0)
	_check_equal(slots.count(&"iron_ore"), 10, "nothing happens without fuel")
	_check(not furnace.get_obstacle().is_empty() and not furnace.is_burning(), "and it says so")
	slots.add(&"coal", 1)
	furnace.advance(1.0)
	_check(furnace.is_burning() and slots.count(&"coal") == 0, "a lump of coal catches")
	furnace.advance(500.0)
	var melt := Definitions.items[&"iron_ore"].smelt_seconds
	var expected := int(Definitions.items[&"coal"].burn_seconds / melt)
	_check_equal(slots.count(&"iron_ingot"), expected, "it melts for as long as the coal lasts")
	_check_equal(slots.count(&"iron_ore"), 10 - expected, "one lump of ore each")
	_check(not furnace.is_burning(), "then it goes out")
	# What was half done is kept, also in small steps and through saving.
	slots.add(&"charcoal", 2)
	for i in 100:
		furnace.advance(0.05)
	var twin := Furnace.new()
	twin.slots.load_data(slots.to_data())
	twin.load_data(furnace.to_data())
	furnace.advance(20.0)
	twin.advance(20.0)
	_check_equal(twin.slots.to_data(), slots.to_data(), "a loaded furnace goes on where it was")
	_check(absf(twin.burn_left - furnace.burn_left) < 0.01, "with the same fire")
	furnace.free()
	twin.free()


func test_wood_becomes_charcoal() -> void:
	var furnace := Furnace.new()
	var slots := furnace.slots
	_check_equal(slots.add(&"wood", 20), 0, "a stack of wood fits")
	_check_equal([slots.slots[0].amount, slots.slots[1].amount], [10, 10], "half to char, half to burn")
	furnace.advance(1000.0)
	_check_equal(slots.count(&"charcoal"), 10, "all of it becomes charcoal")
	_check(slots.count(&"wood") > 0, "and fuel is left, as none is wasted on an empty furnace")
	var bag := Inventory.new()
	bag.add(&"stone", 3)
	bag.swap_with(0, slots, FurnaceSlots.INPUT)
	_check(bag.count(&"stone") == 3 and slots.count(&"stone") == 0, "stone cannot be dragged in")
	slots.send(FurnaceSlots.RESULT, bag)
	_check_equal(bag.count(&"charcoal"), 10, "the charcoal comes out")
	furnace.free()


func test_coal_lies_in_every_land() -> void:
	for biome: BiomeDefinition in Definitions.biomes:
		_check(biome.seams.has(&"coal_seam"), "%s has coal" % biome.id)
	var generator := TerrainGenerator.new(7)
	var old := TerrainGenerator.new(7, 3)
	var seams := 0
	for i in 100:
		var coord := Vector2i(i % 10 - 5, i / 10 - 5)
		seams += generator.generate(coord).props.filter(func(prop: PlacedProp) -> bool: return prop.definition.id == &"coal_seam").size()
		if i < 10:
			_check(old.generate(coord).props.all(func(prop: PlacedProp) -> bool: return prop.definition.id != &"coal_seam"), "none appears in older worlds")
	_check(seams >= 5, "some of it is near the start (%d)" % seams)


func test_every_old_version_is_kept() -> void:
	var expected: Dictionary[int, String] = {2: "1b2334545f6ef8008b21262f9f896d29", 3: "c2f2c10554907b3e8280a393c34c4bd8"}
	for version: int in expected:
		var generator := TerrainGenerator.new(7, version)
		var parts := PackedStringArray()
		for i in 6:
			var chunk := generator.generate(Vector2i(i * 11 - 30, 24 - i * 9))
			parts.append(chunk.density.hex_encode().md5_text() + chunk.materials.hex_encode().md5_text())
			for prop: PlacedProp in chunk.props:
				parts.append(String(prop.definition.id))
		_check_equal(",".join(parts).md5_text(), expected[version], "version %d land" % version)


## Caves used to break through level ground and leave pits nobody could climb out of.
func test_level_ground_has_no_pits() -> void:
	for world_seed: int in [7, 716189]:
		var generator := TerrainGenerator.new(world_seed)
		var open := 0
		var level := 0
		for i in 40:
			var chunk := generator.generate(Vector2i((i % 8) * 5 - 20, (i / 8) * 7 - 14))
			for z in range(1, ChunkData.SIZE, 2):
				for x in range(1, ChunkData.SIZE, 2):
					var at := Vector2(chunk.coord * ChunkData.SIZE) + Vector2(x, z)
					var height := generator.height_at(at.x, at.y)
					var slope := absf(generator.height_at(at.x + 1, at.y) - height) + absf(generator.height_at(at.x, at.y + 1) - height)
					if slope > 0.35 or height < TerrainGenerator.SEA + 1.0:
						continue
					level += 1
					if chunk.density[ChunkData.index_of(x, int(height) - 2, z)] < ChunkData.SURFACE:
						open += 1
		_check(level > 300, "seed %d has level ground (%d places)" % [world_seed, level])
		_check_equal(open, 0, "seed %d has no open pits in it" % world_seed)


func test_brooks_run_down_to_open_water() -> void:
	_check_equal(TerrainGenerator.new(7, 2).brooks, null, "older worlds have no brooks")
	var brook_count := 0
	var fall_count := 0
	for world_seed: int in [7, 2024]:
		var generator := TerrainGenerator.new(world_seed)
		var twin := TerrainGenerator.new(world_seed)
		for i in 16:
			var cell := Vector2i(i % 4 - 2, i / 4 - 2)
			var brook := generator.brooks.get_brook(cell)
			# Asked for in another order, so that nothing depends on what came before.
			var other := twin.brooks.get_brook(Vector2i(1 - cell.x, 1 - cell.y)) if i < 8 else null
			_check(other == null or other.points.size() > 0, "a brook has a course")
			if not brook:
				continue
			brook_count += 1
			fall_count += brook.falls.size()
			var again := twin.brooks.get_brook(cell)
			_check(again != null and again.points == brook.points, "the same seed has the same brooks")
			var is_downhill := true
			var is_sunk := true
			for k in brook.points.size() - 1:
				is_downhill = is_downhill and brook.points[k + 1].y <= brook.points[k].y + 0.001
				is_sunk = is_sunk and brook.points[k].y <= maxf(generator.height_at(brook.points[k].x, brook.points[k].z), ChunkBuild.WATER_HEIGHT)
			_check(is_downhill, "water never runs uphill")
			_check(is_sunk, "water never stands above its banks")
			var mouth := brook.points[-1]
			_check(mouth.y < ChunkData.SEA_LEVEL + 0.8 and generator.height_at(mouth.x, mouth.z) < ChunkData.SEA_LEVEL + 1.0, "it ends in open water (%.1f)" % mouth.y)
			for fall: int in brook.falls:
				_check(fall >= Brooks.MIN_RUN_UP and brook.points[fall].y - brook.points[fall + 1].y >= Brooks.FALL_HEIGHT - 0.01, "water reaches a fall before it drops")
	_check(brook_count >= 10 and fall_count >= 4, "there are brooks and waterfalls (%d and %d)" % [brook_count, fall_count])


func test_brooks_lie_in_their_beds() -> void:
	var generator := TerrainGenerator.new(7)
	var home := Vector2i((Vector2(generator.spawn_position.x, generator.spawn_position.z) / Brooks.CELL).floor())
	var brook: Brooks.Brook = null
	for i in 9:
		var found := generator.brooks.get_brook(home + Vector2i(i % 3 - 1, i / 3 - 1))
		if found and not found.falls.is_empty():
			brook = found
	_check(brook != null, "there is a waterfall near the start")
	if not brook:
		return
	var covered := 0
	var looked := 0
	for i in range(6, brook.points.size() - 6, 5):
		var point := brook.points[i]
		var chunk := generator.generate(ChunkData.coord_at(point))
		var x := roundi(point.x) & 15
		var z := roundi(point.z) & 15
		if ChunkData.coord_at(point.round()) != chunk.coord:
			continue
		looked += 1
		covered += int(chunk.tops[z * ChunkData.SIZE + x] > ceili(point.y))
		for prop: PlacedProp in chunk.props:
			var contact := Brooks.find_contact(chunk.brooks, prop.transform.origin.x, prop.transform.origin.z)
			if contact and prop.definition.collision_height > 2.0:
				_check(not contact.is_wet(), "no %s stands in the water" % prop.definition.id)
	_check(looked > 5 and covered == 0, "no ground covers the water (%d of %d)" % [covered, looked])


func test_boulders_rest_on_the_ground() -> void:
	var generator := TerrainGenerator.new(7, TerrainGenerator.LATEST_VERSION)
	var big := 0
	var hanging := 0
	for step in 40:
		var chunk := generator.generate(Vector2i(step * 5 - 100, step * 3 - 60))
		for prop: PlacedProp in chunk.props:
			var reach := prop.definition.collision_radius * prop.transform.basis.get_scale().x
			if not prop.definition.tilt_with_ground or reach < 1.0:
				continue
			big += 1
			for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var edge := prop.transform.origin + prop.transform.basis.orthonormalized() * side * reach
				if edge.y > generator.height_at(edge.x, edge.z) + 0.4:
					hanging += 1
	_check(big > 10, "there are large boulders to look at (%d)" % big)
	_check_equal(hanging, 0, "no large boulder hangs over empty air")


func test_terrain_version_is_remembered() -> void:
	var root := "user://test_versions"
	var save := WorldSave.create("Version", 5, root)
	_check_equal(WorldSave.open(save.folder).get_terrain_version(), TerrainGenerator.LATEST_VERSION, "new worlds use the latest terrain")
	save.data.erase("terrain_version")
	save.write({})
	_check_equal(WorldSave.open(save.folder).get_terrain_version(), 1, "older worlds keep the first terrain")
	OS.move_to_trash(ProjectSettings.globalize_path(root))


func test_climates_grow_known_plants() -> void:
	for biome: BiomeDefinition in Definitions.biomes:
		_check(not biome.trees.is_empty(), "%s has trees" % biome.id)
		var ids: Array[StringName] = biome.trees.keys()
		ids.append_array(biome.undergrowth.keys())
		ids.append_array(biome.added_undergrowth.keys())
		for id: StringName in ids:
			_check(Definitions.props.has(id), "%s grows known %s" % [biome.id, id])
		for id: StringName in biome.trees:
			_check(ResourceLoader.exists("res://assets/textures/foliage/distant_%s.png" % id), "%s can be seen from afar" % id)


func test_chunk_borders_match() -> void:
	var generator := TerrainGenerator.new(99)
	for i in 40:
		var x := i * 37.3 - 700.0
		_check(absf(generator.height_at(x, 50.0) - generator.height_at(x + 0.01, 50.0)) < 0.5, "height is continuous")


func test_every_world_has_a_fair_start() -> void:
	for world_seed in range(1, 9):
		var generator := TerrainGenerator.new(world_seed)
		var spawn := generator.spawn_position
		_check(spawn.y > ChunkData.SEA_LEVEL, "seed %d starts on dry land" % world_seed)
		var distance := Vector2(spawn.x - generator.shrine_position.x, spawn.z - generator.shrine_position.z).length()
		_check(distance > 60.0 and distance < 1500.0, "seed %d has a shrine in reach (%d m)" % [world_seed, distance])


# --- Building and objectives ---

func test_build_grid() -> void:
	var floor_piece := Definitions.pieces[&"timber_floor"]
	var wall := Definitions.pieces[&"timber_wall"]
	var place := BuildGrid.get_place(floor_piece, Vector3(-0.4, 10.1, 3.2), 10.0, 0)
	_check_near(place.origin.distance_to(Vector3(-1, 10, 3)), 0.0, 0.001, "floors fill the cell, also below zero")
	var edge := BuildGrid.get_place(wall, Vector3(1.0, 10.1, 1.9), 10.0, 0)
	_check_near(edge.origin.distance_to(Vector3(1, 10, 2)), 0.0, 0.001, "walls stand on the nearest edge")
	var side := BuildGrid.get_place(wall, Vector3(1.9, 10.1, 1.0), 10.0, 0)
	_check(absf(side.basis.x.dot(Vector3.BACK)) > 0.99, "walls on the other edges turn")
	var stacked := Structure.create(1, wall, edge)
	var roof := BuildGrid.get_place(Definitions.pieces[&"thatch_roof"], Vector3(1.0, 11.0, 1.9), 10.0, 0, stacked)
	_check_near(roof.origin.y, 12.5, 0.001, "a roof goes on top of the wall pointed at")
	stacked.free()


func test_objectives_count_early_work() -> void:
	var objectives := Objectives.new(false)
	_check(objectives.is_teaching(), "the lessons come first")
	objectives.skip_lessons()
	_check_equal(objectives.get_current().id, &"wood", "without people, all of them can be skipped")
	var done: Array[StringName] = []
	objectives.completed.connect(func(objective: ObjectiveDefinition) -> void: done.append(objective.id))
	objectives.notify(&"build:workbench")
	_check(done.is_empty(), "later steps wait")
	objectives.notify(&"collect:wood", 20)
	_check_equal(done, [&"wood", &"bench"] as Array[StringName], "early work counts")
	var copy := Objectives.new(false)
	copy.load_data(bytes_to_var(var_to_bytes(objectives.to_data())))
	_check_equal(copy.current, objectives.current, "progress is restored")


func test_skipping_keeps_the_essentials() -> void:
	var objectives := Objectives.new()
	objectives.notify(&"looked", 6)
	_check_equal(objectives.get_past_lessons().size(), 1, "a finished lesson can be read again")
	objectives.skip_lessons()
	_check_equal(objectives.get_current().id, &"lesson_maren", "meeting the keeper stays")
	objectives.notify(&"met_maren")
	_check_equal(objectives.get_current().id, &"lesson_starter", "and so does the first companion")
	var copy := Objectives.new()
	copy.load_data(bytes_to_var(var_to_bytes(objectives.to_data())))
	copy.notify(&"starter")
	_check(not copy.is_teaching() and copy.get_current().id == &"wood", "after a restart the rest stay skipped")


func test_player_levels() -> void:
	var progress := PlayerProgress.new()
	var health := progress.get_max_health()
	progress.gain_experience(5000)
	_check(progress.level > 5 and progress.get_max_health() > health, "experience raises the level")
	_check(progress.experience < progress.get_experience_to_next(), "the rest carries over")
