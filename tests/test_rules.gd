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

func test_data_is_consistent() -> void:
	for item: ItemDefinition in Definitions.items.values():
		_check(ResourceLoader.exists(item.model), "%s has a model" % item.id)
		_check(ResourceLoader.exists("res://assets/textures/icons/items/%s.png" % item.id), "%s has an icon" % item.id)
		for ingredient: StringName in item.ingredients:
			_check(Definitions.items.has(ingredient), "%s uses known %s" % [item.id, ingredient])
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
			_check(next != null and next.lineage == creature.lineage and next.stage == creature.stage + 1, "%s evolves within its family" % creature.id)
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
	&"star_dust", &"halo_fragment", &"astralstone",  # Astral creatures.
	&"static_tuft", &"storm_crystal", &"tempeststone",  # Storms.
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
				can_make = can_make and known.has(ingredient)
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

func test_elements() -> void:
	var names: Array = Definitions.elements.values().map(func(element: ElementDefinition) -> String: return element.display_name)
	names.sort()
	_check_equal(names, ["Astral", "Ember", "Frost", "Gale", "Tempest", "Terra", "Tide", "Umbral", "Verdant"], "the nine elements by name")
	for id: Elements.Id in Definitions.elements:
		var element := Definitions.elements[id]
		_check_equal(element.strong_against.size(), 2, "%s is strong against two" % element.display_name)
		_check_equal(Elements.get_threats(id).size(), 2, "and wary of two")
		_check(element.status != null, "and leaves a status")
		for other: Elements.Id in element.strong_against:
			_check_equal(Elements.multiplier(id, other), Elements.STRONG, "%s beats %s" % [element.display_name, Elements.get_name_of(other)])
			if id not in Definitions.elements[other].strong_against:
				_check_equal(Elements.multiplier(other, id), Elements.WEAK, "and not the reverse")
		# Attacking and defending, no element comes out ahead of the others.
		var total := 0.0
		for other: Elements.Id in Definitions.elements:
			total += Elements.multiplier(id, other) - Elements.multiplier(other, id)
		_check_near(total, 0.0, 0.01, "%s is balanced" % element.display_name)
	_check_equal(Elements.multiplier(Elements.Id.UMBRAL, Elements.Id.ASTRAL), Elements.STRONG, "dark is dangerous to light")
	_check_equal(Elements.multiplier(Elements.Id.ASTRAL, Elements.Id.UMBRAL), Elements.STRONG, "and light to dark")
	_check_equal(Elements.multiplier(Elements.Id.NONE, Elements.Id.EMBER), 1.0, "plain is neutral")
	_check_equal(Elements.describe_matchups(Elements.Id.EMBER), "Strong against Verdant and Frost. Wary of Terra and Tide.", "matchups in words")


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
	var even := CombatRules.damage(10, 10, 10, Elements.Id.NONE, Elements.Id.NONE)
	_check_near(even, 10.0, 0.001, "equal attack and defence deal the listed power")
	_check(CombatRules.damage(10, 20, 10, 0, 0) > even, "attack helps")
	_check(CombatRules.damage(10, 10, 20, 0, 0) < even, "defence helps")
	_check(CombatRules.damage(0.1, 1, 500, 0, 0) >= 1.0, "a hit always does something")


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
	_check_equal([SoundPlayer.get_loop_bus(&"music_boss"), SoundPlayer.get_loop_bus(&"ambience_night"), SoundPlayer.get_loop_bus(&"fire")],
			[&"Music", &"Nature", &"Effects"], "loops are sorted")
	var settings := Settings.new(FOLDER + "/none.cfg")
	settings.music_volume = 0.0
	settings.effects_volume = 0.5
	settings.apply(get_viewport())
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "zero is silent")
	_check_near(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Effects")), -6.02, 0.05, "half is 6 dB quieter")
	settings.restore_sound()
	settings.apply(get_viewport())
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), "music returns")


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
