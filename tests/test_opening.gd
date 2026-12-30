extends WorldSuite
## Plays what a new player meets first: the keeper's camp, the hamlet, and a kitchen.
##
## Run: godot --headless --path . res://tests/test_opening.tscn -- --shard=1/2


func test_one_starter_for_good() -> void:
	_context.party.members.clear()
	_player.starter = &""
	_check(not _context.starters.is_open() or _context.objectives.get_count(&"met_maren") > 0, "nobody chooses before meeting Maren")
	_context.objectives.notify(&"met_maren")
	_check(_context.starters.is_open(), "then the choice is open")
	var strengths: Array[float] = []
	for i in Starters.SPECIES.size():
		var state := Starters.make_state(i)
		_check_equal(state.level, Starters.LEVEL, "%s starts at the same level" % state.species)
		_check(not state.get_definition().abilities.is_empty() and state.get_definition().passive != null, "%s can fight" % state.species)
		strengths.append(state.get_max_health() * state.get_attack() * state.get_defence())
	_check(strengths.max() < strengths.min() * 1.6, "none is far stronger than another %s" % [strengths])
	_check(_context.starters.choose(1), "one can be chosen")
	_check_equal(_context.party.members.size(), 1, "it joins")
	_check(_context.party.active != null, "and comes along at once")
	_check(not _context.starters.choose(0), "a second cannot")
	await _restart()
	_check_equal(_player.starter, &"mossling", "the choice is remembered")
	_check_equal(_context.party.members.size(), 1, "it is still there")
	_check(not _context.starters.is_open() and not _context.starters.choose(2), "and there is no second one after loading")


func test_first_capture_is_kind() -> void:
	_lead_to(&"lesson_find")
	await _go_to(_context.places[TerrainGenerator.CAMP].global_place() + Vector3(0, 0.5, 5))
	await _until(func() -> bool: return is_instance_valid(_context.guide.lesson_creature), 5.0)
	var pebblit := _context.guide.lesson_creature
	_check(is_instance_valid(pebblit), "a young creature is near")
	var charm := Definitions.items[&"bond_charm"]
	var chance := _context.spawner.get_bond_chance(pebblit, charm)
	_check(chance >= 0.55, "the first charm has a fair chance (%.2f)" % chance)
	for i in 3:
		_context.spawner.bond_failed.emit(pebblit)
	_check(_context.spawner.get_bond_chance(pebblit, charm) >= 0.95, "and after some bad luck it is nearly certain")
	var other := _context.spawner.spawn(&"rimehorn", 14, pebblit.global_position + Vector3.UP)
	_check(_context.spawner.get_bond_chance(other, charm) < 0.55, "others are as hard as ever")
	other.queue_free()
	_context.spawner.bond(pebblit)
	_check(not _context.guide.is_first_capture(), "the help ends with the lesson")


func test_lessons_can_be_put_off() -> void:
	_lead_to(&"lesson_wood")
	_context.guide.set_paused(true)
	await _restart()
	_check(_context.objectives.is_paused, "a pause is remembered")
	_check_equal(_context.objectives.get_current().id, &"lesson_wood", "and so is the lesson")
	_context.cycle.time_of_day = 15.0
	await _ticks(3)
	_check_equal(_context.cycle.pace, 1.0, "time passes as usual")
	_context.guide.set_paused(false)
	await _ticks(3)
	_check(_context.cycle.pace < 0.5, "dusk waits for those who learn")


func test_every_mark_is_somewhere() -> void:
	for step: ObjectiveDefinition in _context.objectives._steps:
		if step.is_lesson and not step.mark.is_empty() and step.mark not in [&"creature", &"berries"]:
			_check(_context.guide.get_mark(step.mark).is_finite(), "%s points at %s" % [step.id, step.mark])


# --- People ---

func test_people_keep_their_days() -> void:
	var hamlet: SettledPlace = _context.places[TerrainGenerator.HAMLET]
	await _go_to(hamlet.global_place() + Vector3.UP)
	_check(hamlet.people.size() >= 5, "people live in the hamlet")
	_context.cycle.time_of_day = 2.0
	for person: Npc in hamlet.people:
		person.settle_now()
	await _ticks(5)
	_check(hamlet.people.filter(func(person: Npc) -> bool: return person.is_asleep()).size() >= hamlet.people.size() - 1, "they sleep at night")
	_context.cycle.time_of_day = 9.0
	var before: Dictionary[Npc, Vector3] = {}
	for person: Npc in hamlet.people:
		before[person] = person.global_position
	var farthest := [0.0]
	var last := before.duplicate()
	await _until(func() -> bool:
		for person: Npc in hamlet.people:
			farthest[0] = maxf(farthest[0], last[person].distance_to(person.global_position))
			last[person] = person.global_position
		return hamlet.people.all(func(person: Npc) -> bool: return person.global_position.distance_to(before[person]) > 1.0), 40.0)
	var moved := hamlet.people.filter(func(person: Npc) -> bool: return person.global_position.distance_to(before[person]) > 1.0).size()
	_check(moved >= hamlet.people.size() - 1, "they get up and go to work (%d of %d)" % [moved, hamlet.people.size()])
	_check(farthest[0] < 0.6, "on foot, not by magic (%.2f m in a step)" % farthest[0])


## Follows every branch of what everyone can say.
func test_conversations_hold_together() -> void:
	const VERBS: Array[String] = ["event", "give", "quest", "finish", "learn", "heal", "pay", "rest", "trade", "starter", "cook"]
	for person: NpcDefinition in Definitions.people.values():
		var talk := person.dialogue
		for entry: Dictionary in talk["start"]:
			_check(talk.has(entry["go"]), "%s starts with a known line" % person.id)
		_check(not talk["start"][-1].has("if"), "%s always has something to say" % person.id)
		for node: String in talk:
			if node == "start":
				continue
			_check(not (talk[node]["say"] as Array).is_empty(), "%s says something in %s" % [person.id, node])
			for part: Dictionary in [talk[node]] + Array(talk[node].get("choices", [])):
				var next: String = part.get("go", "")
				_check(next.is_empty() or talk.has(next), "%s: %s leads to %s" % [person.id, node, next])
				Dialogue.holds(_context, part.get("if", ""))
				for order: String in str(part.get("do", "")).split("; ", false):
					_check(order.get_slice(":", 0) in VERBS, "%s: %s is an order" % [person.id, order])
		for item: StringName in person.goods:
			_check(Definitions.items.has(item), "%s sells known %s" % [person.id, item])


func test_trading() -> void:
	var merchant := _find_merchant()
	var item: StringName = merchant.goods.keys()[0]
	_empty_bag()
	_player.coins = 10000
	var price := _context.trading.get_price(merchant, item)
	_check(_context.trading.buy(merchant, item), "something can be bought")
	_check_equal(_player.coins, 10000 - price, "for its price")
	_check_equal(_player.inventory.count(item), 1, "and is in the bag")
	_check(_context.trading.get_price(merchant, item) >= price, "the next is no cheaper")
	while _context.trading.get_stock(merchant, item) > 0:
		_check(_context.trading.buy(merchant, item), "until it is gone")
	_check(not _context.trading.buy(merchant, item), "sold out is sold out")
	_player.coins = 0
	var other: StringName = merchant.goods.keys()[1]
	_check(not _context.trading.buy(merchant, other), "no coins, no goods")
	await _restart()
	_check_equal(_context.trading.get_stock(merchant, item), 0, "loading does not fill the shelves")
	_context.cycle.day_number += 1
	_check(_context.trading.get_stock(merchant, item) > 0, "the next day does")
	_context.cycle.day_number -= 1


func test_quests_from_start_to_end() -> void:
	var log := _context.quests
	for i in 3:  # Some follow others.
		for quest: QuestDefinition in Definitions.quests.values():
			if not log.can_accept(quest.id):
				continue
			_empty_bag()
			log.accept(quest.id)
			_check_equal(log.get_status(quest.id), QuestLog.Status.OPEN, "%s is open" % quest.id)
			_check(not log.finish(quest.id), "%s cannot be handed in yet" % quest.id)
			for item: StringName in quest.items:
				_player.inventory.add(item, quest.items[item])
			if not quest.event.is_empty():
				_context.objectives.notify(quest.event, quest.amount)
			var coins := _player.coins
			_check(log.finish(quest.id), "%s can be finished" % quest.id)
			_check_equal(_player.coins, coins + quest.coins, "%s pays" % quest.id)
			_check(quest.teaches.all(func(id: StringName) -> bool: return _player.knows(id)), "%s teaches" % quest.id)
			_check(not log.can_accept(quest.id), "%s is done once" % quest.id)
	_check_equal(log.get_done().size(), Definitions.quests.size(), "all of them can be done")
	await _restart()
	_check_equal(_context.quests.get_done().size(), Definitions.quests.size(), "and stay done")


func test_waystones_show_the_land() -> void:
	var at := _context.landmarks.find_nearest_new(_body.global_position)
	_check(at.is_finite(), "there is a waystone to find")
	await _go_to(at + Vector3(3, 1, 0))
	await _until(func() -> bool: return not _context.landmarks._stones.is_empty(), 4.0)
	var seen := _context.landmarks.seen.size()
	var stone: Structure = _context.landmarks._stones.values()[0]
	_context.landmarks.touch(stone)
	_check(_context.landmarks.seen.size() > seen, "it shows the country around it")
	var found := _context.landmarks.found.size()
	_context.landmarks.touch(stone)
	_check_equal(_context.landmarks.found.size(), found, "once")
	await _restart()
	_check_equal(_context.landmarks.found.size(), found, "and is remembered")


# --- Food ---

func test_cooking_at_the_fire() -> void:
	var fire := _context.settlement.find_nearest_station(_body.global_position, Cooking.METHODS.keys())
	_check(fire != null, "there is a fire at the camp")
	_empty_bag()
	_player.inventory.add(&"river_fish", 3)
	_context.player.actions.cooking_opened.emit(fire)
	await _ticks(3)
	var screen: CookingScreen = _main.find_children("*", "CookingScreen", true, false)[0]
	_check(screen.is_visible_in_tree(), "the pan is out")
	var recipe := Definitions.recipes[&"grilled_fish"]
	screen._cook(recipe)
	_check(screen.is_cooking(), "the fish is on")
	var used := 3 - _player.inventory.count(&"river_fish")
	_check_equal(used, recipe.ingredients.values()[0], "and out of the bag")
	var session := screen._session
	for i in 4000:
		if session.is_over:
			break
		if session.wants_stir() or session.heat > (session.done_from + session.done_to) * 0.5:
			session.press()
		await get_tree().process_frame
	await _until(func() -> bool: return _player.inventory.count(&"grilled_fish") > 0, 4.0)
	_check_equal(_player.inventory.count(&"grilled_fish"), 2, "a good pan gives two")
	_main.find_children("*", "GameUi", true, false)[0].close()
	_give(&"grilled_fish", 0, 2)
	_player.combatant.vitals.health = 40.0
	_player.actions._use_food(Definitions.items[&"grilled_fish"])
	await _until(func() -> bool: return _player.inventory.count(&"grilled_fish") == 1, 3.0)
	_check(_player.combatant.vitals.health > 45.0, "it does good")
	_check(_player.nourishment.meal != null, "and goes on doing good")
	await _restart()
	_check(_player.nourishment.meal != null, "even after a restart")
	_check(_player.get_cooking_skill() > 0 or _player.cooked.get(&"grilled_fish", 0) > 0, "practice is remembered")


func test_raw_food_and_notes() -> void:
	_give(&"raw_meat", 0, 1)
	_player.combatant.vitals.health = 40.0
	await _player.actions._use_food(Definitions.items[&"raw_meat"])
	_check_equal(_player.inventory.count(&"raw_meat"), 1, "nobody eats raw meat")
	var note := Definitions.items[&"note_honey_cake"]
	_player.inventory.slots[0].item = &""
	_player.inventory.slots[0].amount = 0
	_give(note.id, 0, 2)
	_check(not _player.knows(&"honey_cake"), "a dish is unknown")
	_player.actions._read_note(note)
	_check(_player.knows(&"honey_cake"), "until its note is read")
	_player.actions._read_note(note)
	_check_equal(_player.inventory.count(note.id), 1, "a second note is not wasted")


func test_picked_plants_grow_back() -> void:
	var bush := _find_prop(func(prop: PlacedProp) -> bool: return prop.definition.regrows_after > 0)
	_check(bush != null, "something edible grows near the start")
	if not bush:
		return
	var at := bush.transform.origin
	var is_there := func() -> bool:
		return _context.world.get_props_near(at, 0.6).any(func(prop: PlacedProp) -> bool: return prop.id == bush.id and prop.definition == bush.definition)
	_context.world.remove_prop(bush)
	_check(not is_there.call(), "%s is picked" % bush.definition.id)
	await _restart()
	await _ticks(20)
	_check(not is_there.call(), "a restart does not bring it back")
	_context.world.today += bush.definition.regrows_after
	_context.world._regrow()
	_check(is_there.call(), "a few days do")


func test_a_chest_keeps_things() -> void:
	var spot := await _find_open_ground()
	await _go_to(spot + Vector3(0, 0.2, 3))
	_build(&"storage_chest", spot, Vector3.UP, null)
	var chest := _nearest_chest(spot)
	_check(chest != null and chest.contents != null, "a chest can be built")
	_empty_bag()
	_give(&"wood", 0, 50)
	_player.inventory.send(0, chest.contents)
	_check(_player.inventory.count(&"wood") == 0 and chest.contents.count(&"wood") == 50, "a stack goes across")
	chest.contents.send(0, _player.inventory)
	_check(_player.inventory.count(&"wood") == 50, "and back")
	_player.inventory.send(0, chest.contents)
	await _restart()
	chest = _nearest_chest(spot)
	_check(chest != null and chest.contents.count(&"wood") == 50, "and is there after a restart")


func test_favourite_food() -> void:
	var state := _add_companion(&"cindlet", 5)
	_context.party.summon(state)
	await _ticks(10)
	var before := state.bond
	_check(_context.party.care_for_active(Definitions.items[&"roast_meat"]), "a cindlet takes meat")
	_check(state.bond > before, "and is glad of it")
	_check(_context.party.active.combatant.is_in_high_spirits(), "a treat lifts its spirits")
	_check(not _context.party.care_for_active(Definitions.items[&"milk"]), "it does not want milk")
	_context.party.recall()
	state.health_share = 0.0
	_empty_bag()
	_player.inventory.add(&"milk", 1)
	_check(_context.party.find_food_for(state) == null, "nothing here for it")
	_player.inventory.add(&"roast_meat", 1)
	_check(_context.party.nurse(state, _context.party.find_food_for(state)), "a fallen companion can be fed")
	_check(state.health_share > 0.0, "and gets up again")


# --- Helpers ---

func _restart() -> void:
	_check(_game.save_game(), "the world is saved")
	var folder := _game.save.folder
	_main._close_game()
	await get_tree().process_frame
	await _start(WorldSave.open(folder))
	_context.spawner.is_enabled = false


## Skips ahead to one lesson.
func _lead_to(lesson: StringName) -> void:
	var objectives := _context.objectives
	objectives._counts.clear()
	objectives.has_skipped = false
	objectives.is_paused = false
	for i in objectives._steps.size():
		if objectives._steps[i].id == lesson:
			objectives.current = i


func _empty_bag() -> void:
	for slot: Inventory.Slot in _player.inventory.slots:
		slot.item = &""
		slot.amount = 0


func _find_merchant() -> NpcDefinition:
	for person: NpcDefinition in Definitions.people.values():
		if person.goods.size() > 2:
			return person
	return null


func _nearest_chest(at: Vector3) -> Structure:
	for structure: Structure in _context.settlement.get_structures():
		if structure.contents and structure.global_position.distance_to(at) < 3.0:
			return structure
	return null
