extends TestSuite
## Plays a real world through input events and game systems.
##
## Run: godot --headless --path . res://tests/test_game.tscn -- --shard=1/4
## Every process uses its own save folder. One world is shared by its tests.

const WORLD_SEED: int = 7
const LOAD_TIMEOUT: float = 40.0

var _main: Main
var _game: Game
var _context: GameContext
var _player: PlayerCharacter
var _body: PlayerController
var _root: String
var _home: Vector3
## Ground that earlier tests may have dug up or built on.
var _used_spots: Array[Vector3] = []


func _before_all() -> void:
	_root = "user://test_game_%d" % OS.get_process_id()
	_main = (load("res://scenes/main/Main.tscn") as PackedScene).instantiate()
	_main.save_root = _root
	_main.settings = Settings.new(_root + "_settings.cfg")
	_main.settings.view_distance = 6
	add_child(_main)
	await _start(WorldSave.create("Test", WORLD_SEED, _root))
	_home = _body.global_position


func _before_each() -> void:
	_context.spawner.is_enabled = false
	for creature: Creature in _context.spawner.get_wild():
		creature.queue_free()
	_context.party.recall()
	_context.cycle.time_of_day = 10.0
	_body.input.set_mouse_captured(true)
	_body.camera_controller.set_mode(CameraController.Mode.THIRD_PERSON)
	_player.combatant.vitals.restore()
	await _go_to(_home)


func _after_all() -> void:
	_main._close_game()
	await get_tree().process_frame
	_remove_folder(_root)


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
	var spot := await _find_open_ground()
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
	_press(MOUSE_BUTTON_LEFT, false)
	_check(_player.inventory.count(&"earth") + _player.inventory.count(&"stone") > earth, "holding the button digs up earth")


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
	_press(MOUSE_BUTTON_LEFT, false)
	_check(_player.inventory.count(&"wood") > wood, "the tree gives wood")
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
	_check(creature.combatant.vitals.health < before, "a click strikes")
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
			creature = await _spawn(&"mossling", 4, 2.0)
			creature.combatant.take_hit(Hit.create(9999.0, Elements.Id.NONE, _player.combatant))
			await _ticks(2)
	_check(_player.inventory.count(&"green_sap") > 0, "materials are collected")


func test_every_kind_of_attack() -> void:
	var foe := await _spawn(&"cragback", 20, 3.5)
	foe.set_physics_process(false)
	var user := _player.combatant
	var aim := (foe.global_position - _body.global_position).normalized()
	for id: String in ["cinder_dash", "ash_breath", "thorn_volley", "magma_pool"]:
		foe.combatant.vitals.restore()
		foe.combatant.ward = 0.0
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


func test_boar_warns_before_it_charges() -> void:
	var boar := await _spawn(&"feral_boar", 3, 12.0)
	var brain := boar.brain as MobBrain
	await _ticks(60)
	_check(brain.mode != WildBrain.Mode.FIGHT, "from afar it forages")
	await _go_to(boar.global_position + Vector3(0, 0.2, 3.5))
	await _until(func() -> bool: return brain._is_warning, 2.0)
	_check(brain._is_warning, "someone close is warned")
	_check(brain.mode != WildBrain.Mode.FIGHT, "before any charge")
	await _until(func() -> bool: return brain.mode == WildBrain.Mode.FIGHT, 4.0)
	_check(brain.mode == WildBrain.Mode.FIGHT, "staying brings the charge")
	_check_equal(boar.combatant.team, Combatant.Team.HOSTILE, "and makes it an enemy")
	boar.combatant.vitals.health = boar.combatant.vitals.max_health * 0.15
	await _until(func() -> bool: return brain.mode == WildBrain.Mode.FLEE, 2.0)
	_check(brain.mode == WildBrain.Mode.FLEE, "badly hurt, it runs")


func test_wolves_hunt_together() -> void:
	var spot := await _find_open_ground(12.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var place := _find_firm_ground(spot, 12.0)
	var pack := _context.spawner.spawn_group(&"razor_wolf", 2, place, 4)
	await _ticks(30)
	_check(pack.all(func(wolf: Creature) -> bool: return wolf.global_position.y > place.y - 4.0), "none of them falls into a pit")
	_check(pack.size() >= 3, "a pack arrives (%d)" % pack.size())
	await _until(func() -> bool: return pack.all(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode == WildBrain.Mode.FIGHT), 8.0)
	_check(pack.all(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode == WildBrain.Mode.FIGHT), "one finds you, all of them come")
	await _until(func() -> bool: return _player.combatant.vitals.get_health_share() < 1.0, 10.0)
	_check(_player.combatant.vitals.get_health_share() < 1.0, "and they bite")


func test_wildlife_runs_and_flies() -> void:
	var spot := await _find_open_ground(8.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var herd := _context.spawner.spawn_group(&"fallow_doe", 2, _on_ground(spot + Vector3(0, 0, -8)), 3)
	await _until(func() -> bool: return herd.any(func(doe: Creature) -> bool: return (doe.brain as MobBrain).mode == WildBrain.Mode.FLEE), 3.0)
	_check(herd.all(func(doe: Creature) -> bool: return (doe.brain as MobBrain).mode == WildBrain.Mode.FLEE), "the whole herd runs")
	await _ticks(120)
	_check_equal(_player.combatant.vitals.get_health_share(), 1.0, "and harms nobody")
	for doe: Creature in herd:
		doe.queue_free()
	var crow := _context.spawner.spawn(&"crow", 1, _on_ground(spot + Vector3(0, 0, -5)) + Vector3.UP * 0.2)
	await _until(func() -> bool: return crow.flight_height > 0.0, 3.0)
	await _ticks(100)
	_check(crow.global_position.y - _ground(crow.global_position) > 2.5, "a crow takes to the air")


func test_golemlet_minds_only_those_who_linger() -> void:
	var golem := await _spawn(&"rock_golemlet", 2, 9.0)
	var brain := golem.brain as MobBrain
	await _ticks(90)
	_check(brain.mode != WildBrain.Mode.FIGHT, "passing by is fine")
	await _go_to(golem.global_position + Vector3(0, 0.2, 2.6))
	await _until(func() -> bool: return brain.mode == WildBrain.Mode.FIGHT, 5.0)
	_check(brain.mode == WildBrain.Mode.FIGHT, "staying is not")


func test_wraith_strikes_from_the_dark() -> void:
	_context.cycle.time_of_day = 23.0
	var wraith := await _spawn(&"void_wraith", 2, 12.0)
	var brain := wraith.brain as MobBrain
	await _until(func() -> bool: return not brain.is_hidden, 5.0)
	_check(not brain.is_hidden and wraith.visible, "it shows itself")
	_check(wraith.global_position.distance_to(_body.global_position) < 8.0, "right behind you")
	await _until(func() -> bool: return brain.is_hidden, 12.0)
	_check(brain.is_hidden and not wraith.is_in_group(Combatant.GROUP), "and is gone again")
	_check(wraith.combatant not in _player.combatant.get_enemies_within(100.0), "where nothing can reach it")


func test_ooze_divides_once() -> void:
	var ooze := await _spawn(&"mire_ooze", 2, 5.0)
	ooze.combatant.take_hit(Hit.create(9000.0, Elements.Id.NONE, _player.combatant, Vector3.ZERO))
	await _ticks(10)
	var halves := _context.spawner.get_wild().filter(func(one: Creature) -> bool: return one != ooze and one.state.species == &"mire_ooze")
	_check_equal(halves.size(), 2, "two smaller ones are left")
	for half: Creature in halves:
		half.combatant.take_hit(Hit.create(9000.0, Elements.Id.NONE, _player.combatant, Vector3.ZERO))
	await _ticks(10)
	_check_equal(_context.spawner.get_wild().filter(func(one: Creature) -> bool: return one.combatant.is_alive()).size(), 0, "and those do not divide again")


func test_sporeling_only_reacts_to_harm() -> void:
	var sporeling := await _spawn(&"sporeling", 2, 3.0)
	await _ticks(120)
	_check(sporeling.combatant.team == Combatant.Team.WILD and not sporeling.brain.target, "it lets you stand there")
	sporeling.combatant.take_hit(Hit.create(3.0, Elements.Id.NONE, _player.combatant, Vector3.ZERO))
	await _ticks(20)
	_check_equal((sporeling.brain as MobBrain).mode, WildBrain.Mode.FLEE, "hurt, it runs")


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
	await _ticks(10)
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


# --- Helpers ---

func _start(save: WorldSave) -> void:
	_main.start(save)
	var deadline := Time.get_ticks_msec() + int(LOAD_TIMEOUT * 1000.0)
	while not (_main.game and _main.game.has_started) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	_check(_main.game != null and _main.game.has_started, "the world starts")
	_game = _main.game
	_context = _game.context
	_player = _context.player
	_body = _game.controller
	await _ticks(30)


## Moves the player and waits until the ground there can be stood on.
func _go_to(place: Vector3, should_settle: bool = true) -> void:
	_body.teleport(place)
	await get_tree().process_frame
	await _until(func() -> bool: return _context.world.is_ready_at(place) and _context.world.get_load_progress(2) >= 1.0, 20.0)
	_body.teleport(place)
	await _ticks(12 if should_settle else 1)


func _until(condition: Callable, seconds: float) -> void:
	for i in int(seconds * Engine.physics_ticks_per_second):
		if condition.call():
			return
		await get_tree().physics_frame


func _ground(point: Vector3) -> float:
	return _context.world.ground_height(point.x, point.z)


func _on_ground(point: Vector3) -> Vector3:
	return Vector3(point.x, _ground(point), point.z)


## A flat spot near the start without plants or buildings.
## A gentle, empty spot. Nothing stands on or rises between it and `reach` metres to
## the north, where creatures are placed.
## A place some way from a point where the spawner could put something.
func _find_firm_ground(from: Vector3, distance: float) -> Vector3:
	for i in 24:
		var at := _on_ground(from + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0) * distance)
		if _context.spawner.is_firm(at) and absf(at.y - from.y) < 3.0 and not _context.world.is_in_water(at):
			return at
	_check(false, "found firm ground")
	return from


func _find_open_ground(reach: float = 5.0) -> Vector3:
	await _go_to(_home)
	for radius in range(3, 46):
		for i in 12:
			var angle := i * TAU / 12.0 + radius
			var spot := _on_ground(_home + Vector3(cos(angle), 0, sin(angle)) * radius)
			var slope := 0.0
			for offset: Vector3 in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
				slope = maxf(slope, absf(_ground(spot + offset) - spot.y))
			if (slope < 0.6 and spot.y > ChunkBuild.WATER_HEIGHT + 0.5
					and _context.settlement.get_distance_to_nearest(spot) > 6.0
					and _is_line_open(spot, reach)
					and _used_spots.all(func(used: Vector3) -> bool: return used.distance_to(spot) > 6.0)):
				_used_spots.append(spot)
				return spot
	_check(false, "found open ground")
	return _home


func _is_line_open(spot: Vector3, reach: float) -> bool:
	var end := _on_ground(spot + Vector3(0, 0, -reach))
	for step in range(0, int(reach) + 3):
		var at := spot.lerp(end, step / reach)
		if _ground(at) > at.y + 0.5 or not _context.world.get_props_near(_on_ground(at), 2.8).is_empty():
			return false
	return absf(end.y - spot.y) < reach * 0.35


func _find_prop(filter: Callable) -> PlacedProp:
	var props := _context.world.get_props_near(_body.global_position, 45.0).filter(filter)
	props.sort_custom(func(a: PlacedProp, b: PlacedProp) -> bool:
		return (a.transform.origin.distance_squared_to(_body.global_position)
				< b.transform.origin.distance_squared_to(_body.global_position)))
	return props[0] if not props.is_empty() else null


func _find_water() -> Vector3:
	var generator := _context.world.generator
	for radius in range(20, 600, 8):
		for i in 16:
			var angle := i * TAU / 16.0
			var at := _home + Vector3(cos(angle), 0, sin(angle)) * radius
			if generator.height_at(at.x, at.z) < ChunkData.SEA_LEVEL - 3.0:
				return Vector3(at.x, ChunkBuild.WATER_HEIGHT + 0.5, at.z)
	return Vector3.INF


func _stand_before(point: Vector3, distance: float) -> void:
	for i in 12:
		var offset := Vector3(cos(i * TAU / 12.0), 0, sin(i * TAU / 12.0)) * distance
		var place := _on_ground(point + offset)
		if absf(place.y - point.y) < 0.8 and _context.world.get_props_near(place, 1.2).is_empty():
			await _go_to(place + Vector3.UP * 0.2)
			break
	_body.camera_controller.set_mode(CameraController.Mode.FIRST_PERSON)
	_look_at(point + Vector3.UP * 1.2)
	await _ticks(5)


func _look_at(point: Vector3) -> void:
	var camera := _body.camera_controller
	camera.set_mode(CameraController.Mode.FIRST_PERSON)
	var direction := point - (_body.global_position + Vector3.UP * camera.eye_height)
	camera.yaw = atan2(-direction.x, -direction.z)
	camera.pitch = atan2(direction.y, Vector2(direction.x, direction.z).length())


func _give(item: StringName, slot: int, amount: int = 1) -> void:
	_player.inventory.slots[slot].item = item
	_player.inventory.slots[slot].amount = amount
	_player.inventory.changed.emit()
	_player.select(slot)


func _spawn(species: StringName, level: int, distance: float,
		personality: CreatureState.Personality = CreatureState.Personality.STEADY) -> Creature:
	var spot := await _find_open_ground(distance)
	await _go_to(spot + Vector3.UP * 0.2)
	var creature := _context.spawner.spawn(species, level, _on_ground(spot + Vector3(0, 0, -distance)) + Vector3.UP * 0.3)
	creature.state.personality = personality
	await _ticks(10)
	return creature


func _add_companion(species: StringName, level: int) -> CreatureState:
	var party := _context.party
	party.recall()
	party.members.clear()
	var state := CreatureState.create_wild(species, level, _context.random)
	party.add(state)
	party.select(party.members.find(state))
	return state


func _build(id: StringName, aim: Vector3, normal: Vector3, pointed: Structure) -> Settlement.Plan:
	var piece := Definitions.pieces[id]
	var plan := _context.settlement.plan(piece, aim, normal, pointed, 0, 0.0)
	_context.settlement.build(piece, plan.place)
	return plan


func _press(button: MouseButton, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = is_pressed
	Input.parse_input_event(event)


## Only ever used on the folder this process created.
func _remove_folder(path: String) -> void:
	if not path.begins_with("user://test_game_"):
		push_error("Refusing to clean up %s" % path)
		return
	for folder: String in DirAccess.get_directories_at(path):
		_remove_folder(path.path_join(folder))
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
	if path == _root and FileAccess.file_exists(_root + "_settings.cfg"):
		DirAccess.remove_absolute(_root + "_settings.cfg")
