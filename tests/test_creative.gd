extends WorldSuite
## Creative worlds: flying, a bag that never runs down, and nobody who bites.


func _make_save() -> WorldSave:
	var save := super()
	save.write({"is_creative": true})
	return save


func test_flying() -> void:
	_check(not _body.is_flying, "starts on the ground")
	await _tap(KEY_SPACE)
	await _tap(KEY_SPACE)
	_check(_body.is_flying, "two quick jumps take off")
	var from := _body.global_position
	_hold(KEY_SPACE)
	await _ticks(90)
	_release(KEY_SPACE)
	_check(_body.global_position.y > from.y + 7.0, "jump climbs")
	await _ticks(30)
	var level := _body.global_position.y
	await _ticks(60)
	_check_near(_body.global_position.y, level, 0.05, "hangs in the air")
	_hold(KEY_W)
	_hold(KEY_SHIFT)
	await _ticks(60)
	_check(_body.get_horizontal_velocity().length() > 20.0, "sprint flies fast")
	_release(KEY_SHIFT)
	_release(KEY_W)
	await _ticks(40)
	_check(_body.get_horizontal_velocity().length() < 0.1, "stops when the keys are let go")
	_hold(KEY_Z)
	await _until(func() -> bool: return not _body.is_flying, 6.0)
	_release(KEY_Z)
	_check(not _body.is_flying and _body.is_on_floor() and not _body.is_crouching, "sinks, lands and stands")


func test_a_fall_does_no_harm() -> void:
	await _go_to(_home + Vector3.UP * 40.0, false)
	await _until(_body.is_on_floor, 6.0)
	_check(_body.is_on_floor(), "comes down")
	_check_equal(_player.combatant.vitals.health, _player.combatant.vitals.max_health, "a long fall costs nothing")
	_check(_player.combatant.vitals.use_stamina(5000.0), "never out of breath")


func test_the_bag_never_runs_down() -> void:
	_give(&"stone", 0, 4)
	_check(_player.inventory.take_from_slot(0) and _player.inventory.remove(&"stone", 40), "using stone works")
	_check_equal(_player.inventory.count(&"stone"), 4, "and leaves as much as before")
	_check(not _player.inventory.remove(&"iron_ingot", 1), "what is not there cannot be used")
	_player.inventory.discard(0)
	_check_equal(_player.inventory.count(&"stone"), 0, "a stack can be thrown away")


func test_everything_is_on_offer() -> void:
	var catalogue := ItemCatalogue.new()
	add_child(catalogue)
	catalogue.setup(_context)
	_check_equal(catalogue.get_shown().size(), Definitions.items.size(), "every item is there")
	catalogue.show_matches("  charc")
	_check_equal(catalogue.get_shown(), [&"charcoal"] as Array[StringName], "search finds charcoal")
	_player.inventory.load_data([])
	catalogue.take(&"charcoal")
	_check_equal(_player.inventory.count(&"charcoal"), Definitions.items[&"charcoal"].max_stack, "a click gives a full stack")
	catalogue.queue_free()
	_check(_main.ui.inventory_screen.find_children("*", "ItemCatalogue", true, false).size() == 1, "the bag has the page")


func test_animals_leave_the_player_alone() -> void:
	var wolf := await _spawn(&"razor_wolf", 8, 3.0)
	_face(wolf)
	await _ticks(180)
	_check(not wolf.brain.senses.is_aware and wolf.brain.target != _player.combatant, "a wolf looks past the player")
	_player.combatant.vitals.damage(500.0)
	_check_equal(_player.combatant.vitals.health, _player.combatant.vitals.max_health, "nothing hurts")


func test_lessons_are_skipped() -> void:
	_check(_context.objectives.has_skipped, "no lessons in creative worlds")


func test_the_menu_makes_creative_worlds() -> void:
	var menu := MainMenu.new()
	menu.settings = _main.settings
	menu.save_root = _root
	add_child(menu)
	for wants_creative: bool in [true, false]:
		menu.show_new_world()
		await get_tree().process_frame
		var switches := menu.find_children("*", "CheckButton", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
		_check_equal(switches.size(), 1, "one switch")
		(switches[0] as CheckButton).button_pressed = wants_creative
		var made: Array[WorldSave] = []
		var keep := func(save: WorldSave) -> void: made.append(save)
		menu.world_chosen.connect(keep)
		menu.show_creator("Switch", 3)
		await get_tree().process_frame
		var creator: CharacterCreator = menu.find_children("*", "CharacterCreator", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())[0]
		creator.confirmed.emit(FacePresets.make_default())
		menu.world_chosen.disconnect(keep)
		_check(made.size() == 1 and WorldSave.open(made[0].folder).is_creative() == wants_creative, "saved as %s" % ("creative" if wants_creative else "ordinary"))
		creator.queue_free()
	menu.queue_free()


func test_zz_it_is_remembered() -> void:
	_give(&"torch", 0, 3)
	_check(_game.save_game(), "saving works")
	var folder := _game.save.folder
	_main.show_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	await _start(WorldSave.open(folder))
	_check(_context.is_creative and _body.can_fly and _player.inventory.is_endless, "still creative after loading")
	_check_equal(_player.inventory.count(&"torch"), 3, "with the same bag")
	_home = _body.global_position
