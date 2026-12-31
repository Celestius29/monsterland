extends WorldSuite
## Plays a real world through input events and game systems.
##
## Run: godot --headless --path . res://tests/test_game.tscn -- --shard=1/4

# --- World ---

func test_player_stands_on_the_ground() -> void:
	await _ticks(60)
	_check(_body.is_on_floor(), "player is on the floor")
	_check_near(_body.global_position.y, _ground(_body.global_position), 0.4, "feet are at ground height")


func test_walking_with_keys() -> void:
	var before := _body.global_position
	_hold(KEY_W)
	await _ticks(60)
	_release(KEY_W)
	_check(_body.global_position.distance_to(before) > 2.0, "W walks across the terrain")


func test_dig_and_fill() -> void:
	var spot := (await _find_open_ground()).floor()  # Heights are read at whole metres.
	var before := _ground(spot)
	var result := _context.world.dig(Vector3(spot.x, before, spot.z), 1.15)
	_check(result["volume"] > 0.5, "ground is removed (%.2f)" % result["volume"])
	_check(_ground(spot) < before - 0.5, "the surface sinks")
	_context.world.raise(Vector3(spot.x, before, spot.z), 1.15, TerrainMaterial.Id.DIRT)
	_check(_ground(spot) > before - 0.3, "the surface rises again")
	_check_equal(_context.world.dig(_context.world.generator.shrine_position, 1.0)["volume"] > 0.0
			and not _context.world.is_protected(_context.world.generator.shrine_position, 1.0), false, "the shrine is protected")


func test_digging_with_the_mouse() -> void:
	var spot := await _find_open_ground()
	await _go_to(spot + Vector3(0, 0.3, 0))
	_give(&"iron_shovel", 0)
	_body.camera_controller.set_mode(CameraController.Mode.FIRST_PERSON)
	_body.camera_controller.pitch = -0.9
	var earth := _player.inventory.count(&"earth") + _player.inventory.count(&"stone")
	await _ticks(5)
	_press(MOUSE_BUTTON_LEFT, true)
	await _ticks(70)
	var doing := _describe_player()
	_press(MOUSE_BUTTON_LEFT, false)
	_check(_player.inventory.count(&"earth") + _player.inventory.count(&"stone") > earth, "holding the button digs up earth: %s" % doing)


func test_felling_a_tree() -> void:
	var tree := _find_prop(func(prop: PlacedProp) -> bool: return prop.definition.preferred_tool == &"axe" and prop.definition.collision_height > 2.0)
	_check(tree != null, "there is a tree near the start")
	if not tree:
		return
	await _stand_before(tree.transform.origin, 1.7)
	_give(&"iron_axe", 0)
	var wood := _player.inventory.count(&"wood")
	_press(MOUSE_BUTTON_LEFT, true)
	await _ticks(75)
	var doing := _describe_player()
	_press(MOUSE_BUTTON_LEFT, false)
	_check(_player.inventory.count(&"wood") > wood, "the tree gives wood: %s" % doing)
	_check(not _context.world.get_props_near(tree.transform.origin, 0.5).has(tree), "the tree is gone")


func test_ore_needs_a_pickaxe() -> void:
	var ore := Definitions.props[&"iron_boulder"]
	_check(not Harvesting.get_obstacle(ore, null).is_empty(), "bare hands cannot mine ore")
	_check(not Harvesting.get_obstacle(ore, Definitions.items[&"iron_axe"]).is_empty(), "an axe cannot mine ore")
	_check_equal(Harvesting.get_obstacle(ore, Definitions.items[&"stone_pickaxe"]), "", "a stone pickaxe can")


func test_swimming() -> void:
	var lake := _find_water()
	_check(lake.is_finite(), "there is water in reach")
	if not lake.is_finite():
		return
	await _go_to(lake, false)
	await _ticks(150)
	_check(_body.is_swimming, "player swims")
	_check_near(_body.global_position.y + 1.45, ChunkBuild.WATER_HEIGHT, 0.45, "player floats at the surface")


# --- Building and crafting ---

func test_water_answers_a_touch() -> void:
	var lake := _find_water()
	if not lake.is_finite():
		return
	var water := _context.water
	for i in WaterEffects.TOUCH_COUNT:
		water.touches[i].z = 100.0
	await _go_to(Vector3(lake.x, ChunkBuild.WATER_HEIGHT + 2.5, lake.z), false)
	# Fish make rings of their own, so only those close by count.
	var is_struck := func() -> bool: return water.touches.any(func(ring: Vector4) -> bool:
		return ring.z < 1.5 and ring.w > 0.4 and Vector2(ring.x - lake.x, ring.y - lake.z).length() < 1.5)
	await _until(is_struck, 4.0)
	_check(is_struck.call(), "falling in makes a ring where the water was struck")
	_check_equal(Footsteps.get_surface(_context, _body, Vector3(lake.x, ChunkBuild.WATER_HEIGHT - 0.5, lake.z)), &"water", "the lake is heard as water")
	var before := water.touches.duplicate()
	_hold(KEY_W)
	await _ticks(100)
	_release(KEY_W)
	_check(water.touches != before, "swimming leaves rings behind")
	var near := NearbyWater.new()
	near.look_around(_context.world, _body.global_position)
	_check(minf(near.still_distance, minf(near.flowing_distance, near.sea_distance)) < 8.0, "the nearest water is found")


func test_returning_to_safety() -> void:
	_player.respawn_position = _home
	await _go_to(_home + Vector3(30, 3, 0), false)
	var carried := _player.inventory.to_data()
	_main.ui.open(_main.ui.pause_menu)
	await _ticks(2)
	var button: Button = _main.ui.pause_menu.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.text == "Return to safety")[0]
	button.pressed.emit()
	_check(_body.global_position.distance_to(_home) > 10.0, "one press only asks")
	button.pressed.emit()
	await _ticks(20)
	_check(_body.global_position.distance_to(_home) < 3.0, "the second takes the player back")
	_check_equal(_player.inventory.to_data(), carried, "with everything they carry")
	_check(_main.ui.current == null, "and the menu closes")


func test_a_brook_can_be_waded() -> void:
	var generator := _context.world.generator
	var home := Vector2i((Vector2(_body.global_position.x, _body.global_position.z) / Brooks.CELL).floor())
	var brook: Brooks.Brook = null
	for i in 9:
		var found := generator.brooks.get_brook(home + Vector2i(i % 3 - 1, i / 3 - 1))
		if found and (not brook or found.falls.size() > brook.falls.size()):
			brook = found
	_check(brook != null, "a brook runs near the start")
	if not brook:
		return
	var at := brook.points[brook.falls[0] + 9 if not brook.falls.is_empty() else brook.points.size() / 2]
	await _go_to(at + Vector3.UP * 0.4)
	var feet := _body.global_position
	_check(feet.distance_to(at) < 2.0 and feet.y < _context.world.get_brook_level(at.x, at.z) + 0.1, "one stands in it, not on it (%.2f)" % (feet.y - at.y))
	_check(not _body.is_swimming, "it is too shallow to swim in")
	_check_equal(Footsteps.get_surface(_context, _body, Vector3(at.x, at.y - 0.1, at.z)), &"water", "steps splash")
	var near := NearbyWater.new()
	near.look_around(_context.world, feet)
	_check(near.brook_distance < 3.0, "the brook is heard")
	if not brook.falls.is_empty():
		_check(near.fall_distance < 14.0 and near.fall_height > 2.0, "so is the waterfall (%.1f m off)" % near.fall_distance)


func test_the_place_changes_what_is_heard() -> void:
	var ambience: Ambience = _game.ambience
	var open := ambience.get_layers(_body.global_position)
	_check(not open.is_empty() and not open.has(&"ambience_cave"), "the land is heard in the open")
	ambience.enclosure = 1.0
	_check_equal(ambience.get_layers(_body.global_position).keys(), [&"ambience_cave"], "only the cave is heard in a cave")
	Acoustics.set_enclosure(1.0)
	var bus := AudioServer.get_bus_index(&"World")
	_check(AudioServer.is_bus_effect_enabled(bus, Acoustics.ECHO), "caves echo")
	ambience.enclosure = 0.0
	ambience.is_underwater = true
	_check_equal(ambience.get_layers(_body.global_position).keys(), [&"ambience_underwater"], "only the water is heard in the water")
	Acoustics.set_underwater(true)
	_check(AudioServer.is_bus_effect_enabled(bus, Acoustics.MUFFLE), "water muffles")
	ambience.is_underwater = false
	Acoustics.reset()
	_check(not AudioServer.is_bus_effect_enabled(bus, Acoustics.MUFFLE) and not AudioServer.is_bus_effect_enabled(bus, Acoustics.ECHO), "both end")
	var post := _on_ground(_body.global_position)
	_check(Footsteps.get_surface(_context, _body, post) in Footsteps.GROUND.values() + [&"mud"], "bare ground has steps")


func test_building_a_shelter() -> void:
	var spot := await _find_open_ground()
	await _go_to(spot + Vector3(0, 0.3, 3.5))
	var settlement := _context.settlement
	var before := settlement.get_structures().size()
	var aim := Vector3(spot.x, _ground(spot), spot.z)
	var floor_plan := _build(&"timber_floor", aim, Vector3.UP, null)
	_check_equal(floor_plan.obstacle, "", "floor can be built")
	var cell := floor_plan.place.origin
	_check(cell.y >= aim.y - 0.1, "floor is not buried")
	var again := settlement.plan(Definitions.pieces[&"timber_floor"], cell + Vector3(0.6, 0.2, 0), Vector3.UP, null, 0, 0.0)
	_check_near(again.place.origin.distance_to(cell), 2.0, 0.01, "the next floor goes beside it")
	var wall := _build(&"timber_wall", cell + Vector3(0, 0.2, -0.9), Vector3.UP, settlement.get_structures()[-1])
	_check_equal(wall.obstacle, "", "wall can be built")
	_check_near(wall.place.origin.distance_to(cell + Vector3(0, 0, -1)), 0.0, 0.01, "wall stands on the floor's edge")
	var roof := _build(&"thatch_roof", wall.place.origin + Vector3(0, 1.4, 0.1), Vector3.BACK, settlement.get_structures()[-1])
	_check_near(roof.place.origin.y, cell.y + 2.5, 0.01, "roof rests on the wall")
	_check_equal(settlement.get_structures().size(), before + 3, "three pieces stand")
	var item := settlement.dismantle(settlement.get_structures()[-1])
	_check_equal(item, &"thatch_roof", "taking it down gives the piece back")


func test_building_with_the_mouse() -> void:
	var spot := await _find_open_ground()
	await _go_to(spot + Vector3(0, 0.3, 0))
	_give(&"workbench", 0)
	_body.camera_controller.set_mode(CameraController.Mode.FIRST_PERSON)
	_body.camera_controller.pitch = -0.55
	await _ticks(5)
	_check(_player.actions.ghost.visible, "a preview is shown")
	var before := _context.settlement.get_structures().size()
	await _click(MOUSE_BUTTON_LEFT)
	await _ticks(3)
	_check_equal(_context.settlement.get_structures().size(), before + 1, "a click builds it")
	_check_equal(_player.inventory.slots[0].is_empty(), true, "and uses the item up")
	_check(&"workbench" in _context.settlement.get_stations_near(_body.global_position), "the station is in reach")


func test_hearth_rest_and_comfort() -> void:
	var spot := await _find_open_ground()
	await _go_to(spot + Vector3(0, 0.3, 0))
	var place := Transform3D(Basis.IDENTITY, _on_ground(spot + Vector3(2.5, 0, 0)))
	var hearth := _context.settlement.build(Definitions.pieces[&"hearth"], place)
	_check(_context.settlement.get_comfort(spot) > 0, "a hearth makes a home")
	_player.combatant.vitals.damage(50)
	_context.cycle.time_of_day = 23.0
	var day := _context.cycle.day_number
	_player.actions.rest_at(hearth)
	_check_near(_context.cycle.time_of_day, 6.5, 0.1, "sleeping ends in the morning")
	_check_equal(_context.cycle.day_number, day + 1, "of the next day")
	_check_equal(_player.combatant.vitals.get_health_share(), 1.0, "and heals")
	_check(_player.respawn_position.distance_to(place.origin) < 3.0, "the player wakes here from now on")


# --- Creatures and combat ---

func test_sword_hurts_a_creature() -> void:
	var creature := await _spawn(&"pebblit", 3, 1.9)
	_give(&"iron_sword", 0)
	_look_at(creature.combatant.get_aim_point())
	await _ticks(5)
	var before := creature.combatant.vitals.health
	await _click(MOUSE_BUTTON_LEFT)
	await _ticks(20)
	_check(creature.combatant.vitals.health < before, "a click strikes: %s" % _describe_player())
	await _ticks(30)
	_check(creature.brain.target == _player.combatant, "and it fights back")


func test_creature_hurts_the_player() -> void:
	var creature := await _spawn(&"torrusk", 6, 2.5)
	creature.brain.target = _player.combatant
	(creature.brain as WildBrain).mode = WildBrain.Mode.FIGHT
	_player.combatant.vitals.health_regeneration = 0.0
	var hits := [0]
	_player.combatant.hit_taken.connect(func(_amount: float, _hit: Hit) -> void: hits[0] += 1)
	await _until(func() -> bool: return hits[0] > 0, 5.0)
	_check(hits[0] > 0, "an angry creature hurts the player")


func test_staff_shoots() -> void:
	var creature := await _spawn(&"mossling", 5, 7.0)
	creature.set_physics_process(false)
	_give(&"lumen_staff", 0)
	_look_at(creature.combatant.get_aim_point())
	await _ticks(5)
	var before := creature.combatant.vitals.health
	await _click(MOUSE_BUTTON_LEFT)
	await _ticks(60)
	_check(creature.combatant.vitals.health < before, "the bolt hits at a distance")


func test_skittish_creature_flees() -> void:
	var creature := await _spawn(&"cindlet", 3, 2.0, CreatureState.Personality.TIMID)
	var before := creature.global_position.distance_to(_body.global_position)
	await _until(func() -> bool: return creature.global_position.distance_to(_body.global_position) > before + 3.0, 5.0)
	_check(creature.global_position.distance_to(_body.global_position) > before + 3.0, "it runs away")


func test_feeding_wins_a_friend() -> void:
	var creature := await _spawn(&"mossling", 2, 2.2, CreatureState.Personality.GENTLE)
	creature.set_physics_process(false)
	_player.inventory.load_data([])
	_player.inventory.add(&"sunberry", 20)
	_player.select(0)
	var before := _context.party.members.size() + _context.party.resting.size()
	for i in 6:
		if not is_instance_valid(creature) or creature.is_queued_for_deletion() or creature.is_leaving:
			break
		_look_at(creature.combatant.get_aim_point())
		await _ticks(3)
		await _click(MOUSE_BUTTON_RIGHT)
		await _ticks(52)
	_check_equal(_context.party.members.size() + _context.party.resting.size(), before + 1, "it joins after a few berries")
	_check(_player.inventory.count(&"sunberry") < 20, "berries are used up")


func test_creatures_sleep_and_wake() -> void:
	_context.cycle.time_of_day = 0.5
	var creature := await _spawn(&"pebblit", 2, 7.0, CreatureState.Personality.GENTLE)
	var brain := creature.brain as WildBrain
	for i in 40:  # Whether it settles is left to chance.
		brain._rest()
		if creature.is_doing(BodyAnimator.Pose.SLEEP):
			break
	await _ticks(40)
	_check(creature.is_doing(BodyAnimator.Pose.SLEEP), "a day creature sleeps at night")
	_check(creature.model.animator.get_weight(BodyAnimator.Pose.SLEEP) > 0.9, "and lies down to do so")
	creature.combatant.take_hit(Hit.create(1.0, Elements.Id.NONE, _player.combatant))
	await _ticks(10)
	_check(not creature.is_doing(BodyAnimator.Pose.SLEEP), "being hit wakes it")


func test_feet_meet_the_ground() -> void:
	var creature := await _spawn(&"cindlet", 2, 3.0, CreatureState.Personality.BOLD)
	creature.brain = CreatureBrain.new()
	creature.brain.creature = creature
	var spot := creature.global_position
	_context.world.raise(Vector3(spot.x + 0.55, _ground(spot), spot.z), 0.8, TerrainMaterial.Id.DIRT)
	await _ticks(50)
	var lowest := 9.0
	var highest := -9.0
	for offset: float in creature.model.animator.foot_offsets:
		lowest = minf(lowest, offset)
		highest = maxf(highest, offset)
	_check(highest - lowest > 0.02, "feet stand at different heights on a slope (%.3f)" % (highest - lowest))


func test_charm_bonds() -> void:
	var creature := await _spawn(&"pebblit", 1, 5.0)
	creature.set_physics_process(false)
	creature.state.trust = 99.0
	creature.combatant.vitals.damage(creature.combatant.vitals.max_health * 0.9)
	_give(&"bond_charm", 0, 5)
	var before := _context.party.members.size() + _context.party.resting.size()
	for i in 4:
		if not is_instance_valid(creature) or creature.is_queued_for_deletion() or creature.is_leaving:
			break
		_look_at(creature.combatant.get_aim_point())
		await _ticks(3)
		await _click(MOUSE_BUTTON_RIGHT)
		await _ticks(58)
	_check_equal(_context.party.members.size() + _context.party.resting.size(), before + 1, "a thrown charm bonds a weary creature")


func test_companion_follows_and_fights() -> void:
	var state := _add_companion(&"pyremane", 15)
	await _tap(KEY_F)
	_check(_context.party.is_out(state), "F calls the companion")
	if not _context.party.is_out(state):
		return
	await _go_to(_on_ground(_home + Vector3(10, 0, 0)))
	await _until(func() -> bool: return _context.party.active.global_position.distance_to(_body.global_position) < 5.0, 6.0)
	_check(_context.party.active.global_position.distance_to(_body.global_position) < 5.0, "it follows")
	var foe := await _spawn(&"pebblit", 2, 4.0)
	_context.party.command_attack(foe.combatant)
	var before := foe.combatant.vitals.health
	await _until(func() -> bool: return not is_instance_valid(foe) or foe.combatant.vitals.health < before, 6.0)
	_check(not is_instance_valid(foe) or foe.combatant.vitals.health < before, "it attacks on command")
	_check(not _context.party.active.combatant.can_harm(_player.combatant), "it cannot hurt the player")
	await _tap(KEY_F)
	_check(not _context.party.is_out(state), "F sends it back")


func test_winning_gives_experience_and_items() -> void:
	var creature := await _spawn(&"mossling", 4, 2.0)
	var before := _player.progress.level * 100000 + _player.progress.experience
	creature.combatant.take_hit(Hit.create(9999.0, Elements.Id.NONE, _player.combatant))
	await _ticks(3)
	_check(_player.progress.level * 100000 + _player.progress.experience > before, "experience is gained")
	await _ticks(180)
	_check(not is_instance_valid(creature), "the body disappears")
	for i in 12:
		if _player.inventory.count(&"green_sap") == 0:
			# The same place yields less each time, which is not what this is about.
			_context.spawner.load_data({})
			creature = await _spawn(&"mossling", 4, 2.0)
			creature.combatant.take_hit(Hit.create(9999.0, Elements.Id.NONE, _player.combatant))
			await _ticks(2)
	_check(_player.inventory.count(&"green_sap") > 0, "materials are collected")


## Every companion form, in the world: it stands, walks, attacks, is saved, and faints.
func test_every_form_lives_in_the_world() -> void:
	var spot := await _find_open_ground(6.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var health := _player.combatant.vitals.max_health
	_player.combatant.vitals.max_health = 1e6
	_player.combatant.vitals.health = 1e6
	for form: CreatureDefinition in Definitions.creatures.values():
		if not form.is_regular:
			continue
		var creature := _context.spawner.spawn(form.id, 20, _on_ground(spot + Vector3(0, 0, -6.0)) + Vector3.UP * 0.3)
		creature.wish_direction = Vector3.BACK
		await _ticks(3)
		creature.focus_point = _player.combatant.get_aim_point()
		var used := 0
		for i in form.abilities.size():
			creature._cooldowns.fill(0.0)
			creature._casting = null
			_player.combatant._attack_ends.clear()
			used += int(creature.use_ability(i, _player.combatant))
		# Their effects come after, because nobody starts an attack in the middle of a rush.
		for ability: AbilityDefinition in form.abilities:
			AbilityExecutor.execute(ability, creature.combatant, Vector3.BACK, _context.effects, _player.combatant.get_aim_point())
		_check_equal(used, form.abilities.size(), "%s uses all it knows" % form.id)
		var again := CreatureState.from_data(creature.state.to_data())
		_check(again.species == form.id and again.level == 20, "%s is the same after saving" % form.id)
		_check(creature.global_position.is_finite() and creature.model.is_inside_tree(), "%s stands in the world" % form.id)
		creature.combatant.take_hit(Hit.create(1e7, Elements.Id.NONE, _player.combatant))
		_check(not creature.combatant.is_alive(), "%s can be beaten" % form.id)
		await _ticks(1)
		creature.queue_free()
	for effect: Node in _context.effects.get_children():
		effect.queue_free()
	_player.combatant.vitals.max_health = health
	_player.combatant.vitals.restore()
	await _ticks(5)


## Seen on slopes and floors, and not on whoever stands there.
func test_marks_lie_on_the_ground() -> void:
	_context.effects.warn(_body.global_position, 2.0, 0.6)
	var marks := _context.effects.find_children("*", "GroundMark", false, false)
	_check_equal(marks.size(), 1, "a heavy attack is announced")
	var mark: GroundMark = marks[0]
	_check_equal(mark.cull_mask, GroundMark.RECEIVERS, "on the ground only")
	var ground := _context.world.find_children("*", "MeshInstance3D", true, false).filter(func(one: MeshInstance3D) -> bool: return one.layers & GroundMark.RECEIVERS)
	_check(not ground.is_empty(), "the ground takes marks")
	var floor_model := Structure.make_model(Definitions.pieces[&"stone_floor"])
	var parts := floor_model.find_children("*", "MeshInstance3D", true, false)
	_check(not parts.is_empty() and parts.all(func(one: MeshInstance3D) -> bool: return one.layers & GroundMark.RECEIVERS), "and so do floors")
	floor_model.free()
	var bodies := _body.find_children("*", "MeshInstance3D", true, false)
	_check(bodies.all(func(one: MeshInstance3D) -> bool: return not one.layers & GroundMark.RECEIVERS), "but nobody standing there")
	await _until(func() -> bool: return not is_instance_valid(mark), 2.0)
	_check(not is_instance_valid(mark), "and it is gone when the blow has landed")


func test_every_kind_of_attack() -> void:
	var foe := await _spawn(&"cragback", 20, 3.5)
	foe.set_physics_process(false)
	var user := _player.combatant
	var aim := (foe.global_position - _body.global_position).normalized()
	for id: String in ["ash_breath", "thorn_volley", "magma_pool"]:
		foe.combatant.vitals.restore()
		foe.combatant.ward = 0.0
		# Nothing hurts for a moment after a hit, and the one before has only just landed.
		foe.combatant._grace_left = 0.0
		var ability: AbilityDefinition = load("res://data/abilities/%s.tres" % id)
		AbilityExecutor.execute(ability, user, aim, _context.effects, foe.global_position)
		await _until(func() -> bool: return foe.combatant.vitals.get_health_share() < 1.0, 1.5)
		_check(foe.combatant.vitals.get_health_share() < 1.0, "%s hurts" % ability.display_name)
	await _ticks(330)
	_check(_context.effects.find_children("*", "LingeringField", false, false).is_empty(), "the pool cools")
	foe.combatant.vitals.restore()
	AbilityExecutor.execute(load("res://data/abilities/stone_ward.tres"), foe.combatant, aim, _context.effects)
	var ward := foe.combatant.ward
	_check(ward > 40.0, "a ward is raised")
	foe.combatant.take_hit(Hit.create(10.0, Elements.Id.NONE, user))
	_check(foe.combatant.vitals.get_health_share() == 1.0 and foe.combatant.ward < ward, "and takes the blow instead")


func test_elements_in_a_real_fight() -> void:
	var foe := await _spawn(&"rillet", 8, 3.0)
	foe.set_physics_process(false)
	foe.combatant.passive = null
	var user := _player.combatant
	var full := foe.combatant.vitals.max_health
	var fire: AbilityDefinition = load("res://data/abilities/wildfire.tres")
	AbilityExecutor.execute(fire, user, Vector3.FORWARD, _context.effects)
	_check_equal(foe.combatant.vitals.health, full, "fire cannot hurt a creature of water")
	_check(_shows("Immune"), "and the screen says so")
	var thorns: AbilityDefinition = load("res://data/abilities/spore_burst.tres")
	AbilityExecutor.execute(thorns, user, Vector3.FORWARD, _context.effects)
	_check(foe.combatant.vitals.health < full, "spores can")
	_check(_shows("Super effective"), "which is said as well")
	foe.combatant.vitals.restore()
	AbilityExecutor.execute(load("res://data/abilities/dread_howl.tres"), user, Vector3.FORWARD, _context.effects)
	_check(foe.combatant.vitals.health < full and not _shows("Neutral"), "shadow hurts without a rating")
	# The same wave, on land and in water.
	var tide: AbilityDefinition = load("res://data/abilities/undertow.tres")
	_check_equal(Surroundings.get_favour(tide, _context, _player.controller), 1.0, "no gain on dry land")
	_context.weather_kind = Surroundings.STORM
	_check_near(Surroundings.get_favour(load("res://data/abilities/thunderclap.tres"), _context, _player.controller), 1.3, 0.001, "thunder gains from a storm")
	_check_equal(Surroundings.get_favour(tide, _context, _player.controller), 1.0, "and a wave does not")
	_context.weather_kind = &""


func _shows(text: String) -> bool:
	return _context.effects.get_children().any(func(node: Node) -> bool: return node is Label3D and (node as Label3D).text == text)


func test_statuses_change_a_fight() -> void:
	var foe := await _spawn(&"cindlet", 8, 3.0)
	var chill := Definitions.elements[Elements.Id.FROST].status
	seed(3)
	for i in 20:
		if not foe.combatant.statuses.has(chill.id):
			foe.combatant.take_hit(Hit.create(0.1, Elements.Id.FROST, _player.combatant, Vector3.ZERO, 1.0))
	_check(foe.combatant.statuses.get_speed_factor() < 0.7, "cold slows it")
	_check(foe._name_plate.text.contains("chilled"), "and it shows")
	foe.use_ability(0, _player.combatant)
	foe.combatant.afflicted.emit(Definitions.elements[Elements.Id.TEMPEST].status)
	_check(not foe.is_casting(), "a shock breaks off an attack")


func test_a_bond_grows() -> void:
	var state := _add_companion(&"cindlet", 5)
	_context.party.summon(state)
	await _ticks(10)
	var before := state.bond
	_context.party.care_for_active(null)
	_check(state.bond > before, "stroking it helps")
	before = state.bond
	_context.party.care_for_active(null)
	_check_equal(state.bond, before, "once in a while")
	_context.party.care_for_active(Definitions.items[&"sunberry"])
	_check(state.bond > before, "and so does food")


func test_a_stone_is_spent_only_when_needed() -> void:
	var state := _add_companion(&"cindlet", 4)
	var path := state.get_definition().evolutions[0]
	_check(not _context.party.evolve(state, path), "too young")
	_player.inventory.add(&"tidalstone", 1)
	_check(not _context.party.evolve(state, path, true), "a stone of another element does nothing")
	_player.inventory.add(&"emberstone", 2)
	_check(_context.party.evolve(state, path, true), "the right one works")
	_check_equal(_player.inventory.count(&"emberstone"), 1, "and is used up")
	var grown := _add_companion(&"cindlet", 14)
	_check(_context.party.evolve(grown, path, true), "an old enough one evolves")
	_check_equal(_player.inventory.count(&"emberstone"), 1, "without spending a stone")


func test_evolving_a_companion() -> void:
	var state := _add_companion(&"zephkin", 11)
	_context.party.summon(state)
	await _ticks(10)
	var health := state.get_max_health()
	_check(_context.party.evolve(state, state.get_definition().evolutions[0]), "it evolves")
	await _ticks(10)
	_check(state.species == &"galecrest" and state.get_max_health() > health, "into a stronger form")
	_check_near(_context.party.active.combatant.vitals.max_health, state.get_max_health(), 0.01, "its body follows")


func test_eggs_hatch() -> void:
	var a := _add_companion(&"rillet", 6)
	var b := _add_companion(&"torrusk", 14)
	var egg := CreatureState.breed(a, b, _context.random)
	_context.party.add(egg)
	_check(egg.is_egg() and not _context.party.summon(egg), "an egg cannot be called")
	for i in 6:
		_context.party.pass_time(1.0)
	_check(not egg.is_egg(), "it hatches after six hours")


func test_spawner_fills_and_empties() -> void:
	_context.spawner.is_enabled = true
	await _until(func() -> bool: return _context.spawner.get_wild().size() >= 2, 20.0)
	_check(_context.spawner.get_wild().size() >= 2, "creatures appear around the player")
	_context.spawner.is_enabled = false
	for creature: Creature in _context.spawner.get_wild():
		_check(creature.global_position.distance_to(_body.global_position) > 10.0, "never on top of the player")


func test_warden_fight() -> void:
	var encounter := _context.encounter
	await _go_to(encounter.global_position + Vector3(0, 1.0, 6.0), true)
	_player.inventory.load_data([])
	encounter.challenge()
	_check(not encounter.is_active(), "the altar wants shards")
	_player.inventory.add(&"lumen_shard", 5)
	encounter.challenge()
	_check(encounter.is_active(), "five shards wake the Warden")
	_check_equal(_player.inventory.count(&"lumen_shard"), 0, "and are used up")
	if not encounter.is_active():
		return
	var warden := encounter.warden
	_player.combatant.vitals.max_health = 100000.0
	_player.combatant.vitals.health = 100000.0
	await _until(func() -> bool: return _player.combatant.vitals.health < 99990.0, 12.0)
	_check(_player.combatant.vitals.health < 99990.0, "it attacks")
	var brain := warden.brain as WardenBrain
	warden.combatant.vitals.damage(warden.combatant.vitals.max_health * 0.7)
	await _until(func() -> bool: return brain.phase == 3, 2.0)
	_check_equal(brain.phase, 3, "it enters its last phase when hurt")
	await _until(func() -> bool: return _context.spawner.get_wild().size() > 1, 4.0)
	_check(_context.spawner.get_wild().size() > 1, "and calls wisps")
	warden.combatant.take_hit(Hit.create(999999.0, Elements.Id.NONE, _player.combatant))
	await _ticks(5)
	_check(encounter.was_defeated and not encounter.is_active(), "it can be defeated")
	_check(_player.inventory.count(&"warden_core") >= 1, "and leaves its core")
	_player.apply_level(true)


func test_warden_resets_when_left() -> void:
	var encounter := _context.encounter
	await _go_to(encounter.global_position + Vector3(0, 1.0, 6.0), true)
	_player.inventory.add(&"lumen_shard", 5)
	encounter.challenge()
	await _ticks(10)
	await _go_to(_home)
	await _ticks(10)
	_check(not encounter.is_active(), "leaving the arena ends the fight")


func test_dying_and_returning() -> void:
	_player.respawn_position = _home + Vector3.UP * 0.5
	await _go_to(_on_ground(_home + Vector3(9, 0, 9)))
	_player.combatant.vitals.damage(9999)
	_check(not _player.combatant.is_alive(), "player goes down")
	await _until(func() -> bool: return _player.combatant.is_alive(), 6.0)
	_check(_player.combatant.is_alive(), "player returns")
	await _ticks(20)
	_check(_body.global_position.distance_to(_home) < 4.0, "at the last resting place")
	var before := _body.global_position
	_hold(KEY_W)
	await _ticks(40)
	_release(KEY_W)
	_check(_body.global_position.distance_to(before) > 1.0, "and can move again")


# --- Interface ---

func test_screens_open_and_close() -> void:
	var ui := _main.ui
	await _tap(KEY_TAB)
	_check(ui.current == ui.inventory_screen and not _body.input.is_mouse_captured, "Tab opens the bag")
	await _tap(KEY_B)
	_check(ui.current == ui.companion_screen, "B switches to companions")
	await _tap(KEY_ESCAPE)
	_check(ui.current == null and _body.input.is_mouse_captured, "Esc closes it")
	await _tap(KEY_ESCAPE)
	_check(ui.current == ui.pause_menu and get_tree().paused, "Esc pauses")
	await get_tree().process_frame
	await _tap(KEY_ESCAPE)
	_check(ui.current == null and not get_tree().paused, "Esc resumes")
	await _tap(KEY_3)
	_check_equal(_player.selected, 2, "number keys choose from the bar")


func test_changing_a_key_in_the_menu() -> void:
	var ui := _main.ui
	ui.open(ui.pause_menu)
	ui._show_settings(SettingsPanel.Page.CONTROLS)
	await _frames_for(0.1)
	var list: KeyList = ui.pause_menu.find_children("*", "KeyList", true, false)[0]
	list._buttons[&"inventory"].pressed.emit()
	await _tap(KEY_ESCAPE)
	_check(ui.current == ui.pause_menu and list._waiting.is_empty(), "Esc cancels the change, not the menu")
	list._buttons[&"inventory"].pressed.emit()
	await _tap(KEY_I)
	_check_equal(list._buttons[&"inventory"].text, "I", "the new key is shown")
	list._buttons[&"move_forward"].pressed.emit()
	await _tap(KEY_B)
	_check_equal(list._buttons[&"companions"].text, "W", "the action that had the key gets the old one")
	_check("I" in ui.hud._objective_hint.text or not "bag" in ui.hud._objective_hint.text, "hints are refreshed")
	ui.close()
	await _tap(KEY_TAB)
	_check(ui.current == null, "Tab no longer opens the bag")
	await _tap(KEY_I)
	_check(ui.current == ui.inventory_screen, "I does")
	ui.close()
	var before := _body.global_position
	_hold(KEY_B)
	await _ticks(60)
	_release(KEY_B)
	_check(_body.global_position.distance_to(before) > 2.0, "B walks")
	_main.settings.restore_controls()
	_main.settings.apply(get_viewport())
	await _tap(KEY_TAB)
	_check(ui.current == ui.inventory_screen, "restoring defaults brings Tab back")
	ui.close()


func test_every_settings_page_opens() -> void:
	var ui := _main.ui
	ui.open(ui.pause_menu)
	for page: SettingsPanel.Page in SettingsPanel.Page.values():
		ui._show_settings(page)
		await _frames_for(0.05)
		var panel: SettingsPanel = ui.pause_menu.find_children("*", "SettingsPanel", true, false)[-1]
		_check(panel._page.get_child_count() >= 4, "%s has controls" % SettingsPanel.PAGE_NAMES[page])
		_check(ui.pause_menu.size.y < 1000.0, "%s fits the window (%d)" % [SettingsPanel.PAGE_NAMES[page], ui.pause_menu.size.y])
	ui.close()


func test_sprint_can_be_a_single_press() -> void:
	_main.settings.is_sprint_toggled = true
	_main.settings.apply(get_viewport())
	_hold(KEY_W)
	await _ticks(10)
	await _tap(KEY_SHIFT)
	await _ticks(10)
	_check(_body.input.is_sprint_held, "one press keeps sprinting")
	_release(KEY_W)
	await _until(func() -> bool: return not _body.input.is_sprint_held, 1.0)
	_check(not _body.input.is_sprint_held, "stopping ends it")
	_main.settings.restore_controls()
	_main.settings.apply(get_viewport())


func test_every_companion_page_opens() -> void:
	for species: StringName in [&"cindlet", &"rimehorn"]:
		_add_companion(species, 12)
	_context.party.add(CreatureState.breed(_context.party.members[0], _context.party.members[0], _context.random))
	_main.ui.open(_main.ui.companion_screen)
	for i in _context.party.members.size():
		_context.party.select(i)
		_main.ui.companion_screen._shown = _context.party.get_selected()
		_main.ui.companion_screen.refresh()
		await _ticks(2)
	_check(_main.ui.companion_screen._detail.get_child_count() > 2, "details are shown")
	_main.ui.close()


# --- Saving ---

func test_everything_survives_a_restart() -> void:
	var spot := await _find_open_ground()
	await _go_to(_on_ground(spot + Vector3(0, 0, 4.0)) + Vector3.UP * 0.1)
	await _ticks(20)
	_context.world.dig(_on_ground(spot), 1.15)
	var depth := _ground(spot)
	var tree := _find_prop(func(prop: PlacedProp) -> bool: return prop.definition.is_harvestable())
	_context.world.remove_prop(tree)
	_context.settlement.build(Definitions.pieces[&"lantern"], Transform3D(Basis.IDENTITY, _on_ground(spot + Vector3(3, 0, 0))))
	var companion := _add_companion(&"frostuft", 8)
	companion.nickname = "Snow"
	_player.collect(&"resin", 7)
	_context.cycle.time_of_day = 15.25
	_check(_game.save_game(), "saving works")
	var position := _body.global_position
	var expected := [_player.inventory.to_data(), _player.progress.to_data(), _context.party.to_data(),
			_context.settlement.to_data(), _context.objectives.to_data()]
	var folder := _game.save.folder
	_main.show_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	await _start(WorldSave.open(folder))
	_check_near(_body.global_position.distance_to(position), 0.0, 0.6, "same position")
	var actual := [_player.inventory.to_data(), _player.progress.to_data(), _context.party.to_data(),
			_context.settlement.to_data(), _context.objectives.to_data()]
	for i in expected.size():
		_check_equal(actual[i], expected[i], ["inventory", "level", "companions", "buildings", "objectives"][i])
	_check_near(_context.cycle.time_of_day, 15.25, 0.2, "same time")
	_check_near(_ground(spot), depth, 0.01, "the hole is still there")
	_check(_context.world.get_props_near(tree.transform.origin, 0.3).is_empty(), "the harvested plant is still gone")
	_home = _body.global_position
