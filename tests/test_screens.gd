extends WorldSuite
## Every screen, as full as it can get, has to stay inside the window.
##
## Run: godot --headless --path . res://tests/test_screens.tscn

## How far from the edge of the view a window has to stay.
const MARGIN: float = 8.0


## The usual shape of a screen, which is also the flattest: other shapes only show more.
func _before_all() -> void:
	await super()
	get_window().size = Vector2i(1280, 720)


func test_choosing_a_starter() -> void:
	var screen := _main.ui.starter_screen
	_context.objectives.notify(&"met_maren")
	screen.show_starter(0)
	_main.ui.open(screen)
	await _settle()
	_check_fits(screen, "the first starter")
	var first := screen.get_global_rect()
	# There and back again, because what was shown before must leave no room behind.
	for index: int in [1, 2, 1, 0, 2, 0]:
		screen.show_starter(index)
		await get_tree().process_frame
		_check_fits(screen, "starter %d at once" % index)
		await _settle()
		_check_fits(screen, "starter %d" % index)
		_check(screen.get_global_rect().is_equal_approx(first), "the window stays put for starter %d: %s, was %s" % [index, screen.get_global_rect(), first])
	_main.ui.close()


func test_companions_of_every_kind() -> void:
	var screen := _main.ui.companion_screen
	_context.party.members.clear()
	_context.party.resting.clear()
	_main.ui.open(screen)
	await _settle()
	_check_fits(screen, "no companions")
	_main.ui.close()
	for species: StringName in Definitions.creatures:
		# Mobs and wildlife are in the same list. They can only make the page fuller.
		_context.party.resting.append(CreatureState.create_wild(species, 20, _context.random))
	for state: CreatureState in _context.party.resting:
		screen._shown = state
		_main.ui.open(screen)
		await _settle()
		_check_fits(screen, "companion %s" % state.species)
		_main.ui.close()
	_context.party.resting.clear()


func test_the_other_screens() -> void:
	var slot := 0
	for item: StringName in Definitions.items:
		if slot >= _player.inventory.slots.size():
			break
		_give(item, slot, 5)
		slot += 1
	var ui := _main.ui
	for screen: Control in [ui.inventory_screen, ui.journal_screen, ui.map_screen, ui.pause_menu]:
		ui.open(screen)
		await _settle()
		_check_fits(screen, screen.get_script().get_global_name() if screen.get_script() else &"the pause menu")
		ui.close()
	for npc: NpcDefinition in Definitions.people.values():
		if npc.goods.is_empty():
			continue
		ui.trade_screen.show_merchant(npc)
		ui.open(ui.trade_screen)
		await _settle()
		_check_fits(ui.trade_screen, "trading with %s" % npc.id)
		ui.close()


func test_the_main_menu() -> void:
	var menu := MainMenu.new()
	menu.settings = _main.settings
	menu.save_root = _root
	add_child(menu)
	for show: Callable in [menu.show_home, menu.show_worlds, menu.show_new_world, menu.show_settings.bind(SettingsPanel.Page.SOUND),
			menu.show_settings.bind(SettingsPanel.Page.CONTROLS), menu.show_settings.bind(SettingsPanel.Page.GRAPHICS), menu.show_home]:
		show.call()
		await _settle()
		_check_fits(menu._panel, "%s %s" % [show.get_method(), show.get_bound_arguments()])
	menu.queue_free()


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame


func _check_fits(screen: Control, what: String) -> void:
	var view := get_viewport().get_visible_rect().grow(-MARGIN)
	var window := screen.get_global_rect()
	_check(view.encloses(window) and window.size.y > 60.0, "%s fits: %s in %s" % [what, window, view])
