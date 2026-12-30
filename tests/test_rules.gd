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
		_check(Definitions.items.values().any(func(item: ItemDefinition) -> bool: return item.piece == piece.id),
				"%s can be made" % piece.id)
		_check(piece.box_centers.size() == piece.box_sizes.size() and piece.box_sizes.size() == piece.box_tilts.size(),
				"%s boxes match" % piece.id)
	for creature: CreatureDefinition in Definitions.creatures.values():
		_check(not creature.abilities.is_empty(), "%s can fight" % creature.id)
		_check(creature.evolves_into.is_empty() or Definitions.creatures.has(creature.evolves_into), "%s evolution exists" % creature.id)
		for item: StringName in creature.drops:
			_check(Definitions.items.has(item), "%s drops known %s" % [creature.id, item])
	for prop: PropDefinition in Definitions.props.values():
		for item: StringName in prop.drops:
			_check(Definitions.items.has(item), "%s drops known %s" % [prop.id, item])
	for biome: BiomeDefinition in Definitions.biomes:
		for creature: StringName in biome.creatures:
			_check(Definitions.creatures.has(creature), "%s hosts known %s" % [biome.id, creature])


## Starting from bare hands, everything must be reachable.
func test_every_item_can_be_obtained() -> void:
	var known: Dictionary[StringName, bool] = {&"earth": true, &"stone": true}
	var tiers: Dictionary[StringName, int] = {}
	var has_grown := true
	while has_grown:
		var before := known.size()
		for creature: CreatureDefinition in Definitions.creatures.values():
			for item: StringName in creature.drops:
				known[item] = true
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
		has_grown = known.size() > before
	for item: StringName in Definitions.items:
		_check(known.has(item), "%s can be obtained" % item)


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
	for attacker: int in Elements.STRENGTHS:
		for defender: int in Elements.STRENGTHS[attacker]:
			_check_equal(Elements.multiplier(attacker, defender), Elements.STRONG, "%s beats %s" % [Elements.NAMES[attacker], Elements.NAMES[defender]])
			if attacker != defender:
				_check_equal(Elements.multiplier(defender, attacker), Elements.WEAK, "and not the reverse")
	_check_equal(Elements.multiplier(Elements.Id.NONE, Elements.Id.EMBER), 1.0, "plain is neutral")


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
	var health := state.get_max_health()
	_check(not state.evolve(), "too young to evolve")
	while state.level < 12:
		state.gain_experience(100)
	_check(state.get_max_health() > health, "levels raise health")
	var genes := state.genes.duplicate()
	health = state.get_max_health()
	_check(state.evolve(), "evolves at the right level")
	_check_equal(state.species, &"pyremane", "becomes the next form")
	_check_equal(state.genes, genes, "keeps its genes")
	_check(state.get_max_health() > health, "is stronger")
	state.gain_experience(10000000)
	_check_equal(state.level, CreatureState.MAX_LEVEL, "levels stop at the maximum")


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
		var spawn := generator.find_spawn_position()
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
	var objectives := Objectives.new()
	var done: Array[StringName] = []
	objectives.completed.connect(func(objective: ObjectiveDefinition) -> void: done.append(objective.id))
	objectives.notify(&"build:workbench")
	_check(done.is_empty(), "later steps wait")
	objectives.notify(&"collect:wood", 20)
	_check_equal(done, [&"wood", &"bench"] as Array[StringName], "early work counts")
	var copy := Objectives.new()
	copy.load_data(bytes_to_var(var_to_bytes(objectives.to_data())))
	_check_equal(copy.current, objectives.current, "progress is restored")


func test_player_levels() -> void:
	var progress := PlayerProgress.new()
	var health := progress.get_max_health()
	progress.gain_experience(5000)
	_check(progress.level > 5 and progress.get_max_health() > health, "experience raises the level")
	_check(progress.experience < progress.get_experience_to_next(), "the rest carries over")
