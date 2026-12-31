extends WorldSuite
## Fights a real world's animals with the player's own keys and weapons, and checks what
## the animals make of it.


# --- Weapons ---

func test_a_combination() -> void:
	var foe := await _spawn(&"rock_golemlet", 3, 1.9)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	_look_at(foe.combatant.get_aim_point())
	_body.camera_controller.set_mode(CameraController.Mode.THIRD_PERSON)
	await _ticks(5)
	var moves: Array[AttackMove] = []
	var note := func(move: AttackMove, _who: Combatant, _damage: float) -> void: moves.append(move)
	_player.fighting.landed.connect(note)
	for i in 3:
		await _click_attack()
		await _until(func() -> bool: return moves.size() > i, 1.5)
		await _until(func() -> bool: return _player.fighting._get_time() > _player.fighting.move.wind_up + _player.fighting.move.strike, 1.0)
	_player.fighting.landed.disconnect(note)
	_check_equal(moves.size(), 3, "three blows land")
	_check(moves.size() == 3 and moves[0] != moves[1] and moves[1] != moves[2], "each a different one")


## On a struggling computer a whole swing can pass between two looks at it.
func test_a_slow_frame_skips_no_blow() -> void:
	var foe := await _spawn(&"rock_golemlet", 3, 1.9)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	_look_at(foe.combatant.get_aim_point())
	await _ticks(5)
	var before := foe.combatant.vitals.health
	_player.fighting.press(_player.get_selected_item())
	var move := _player.fighting.move
	_body.model.animator.update(move.wind_up + move.strike + 0.02)
	await _ticks(3)
	_check(foe.combatant.vitals.health < before, "the blow still lands")


func test_holding_makes_a_heavy_blow() -> void:
	var foe := await _spawn(&"rock_golemlet", 3, 1.9)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	_look_at(foe.combatant.get_aim_point())
	await _ticks(5)
	var before := foe.combatant.vitals.health
	await _click_attack()
	await _until(func() -> bool: return foe.combatant.vitals.health < before, 1.5)
	var light := before - foe.combatant.vitals.health
	await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
	await _ticks(50)
	before = foe.combatant.vitals.health
	_press(MOUSE_BUTTON_LEFT, true)
	await _until(func() -> bool: return foe.combatant.vitals.health < before, 2.5)
	_press(MOUSE_BUTTON_LEFT, false)
	var heavy := before - foe.combatant.vitals.health
	_check(light > 0.0 and heavy > light * 1.5, "it hurts much more (%.1f, %.1f)" % [light, heavy])


func test_a_blow_only_lands_where_the_weapon_is() -> void:
	var foe := await _spawn(&"rock_golemlet", 3, 5.0)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	_look_at(foe.combatant.get_aim_point())
	await _ticks(5)
	await _click_attack()
	await _ticks(70)
	_check_equal(foe.combatant.vitals.get_health_share(), 1.0, "five metres off, it cuts the air")


func test_every_weapon_works() -> void:
	for id: StringName in [&"wooden_club", &"flint_dagger", &"iron_dagger", &"stone_hammer", &"iron_hammer", &"iron_sword"]:
		var foe := await _spawn(&"rock_golemlet", 3, 1.8)
		foe.set_physics_process(false)
		_give(id, 0)
		_look_at(foe.combatant.get_aim_point())
		await _ticks(5)
		await _click_attack()
		await _until(func() -> bool: return foe.combatant.vitals.get_health_share() < 1.0, 2.0)
		_check(foe.combatant.vitals.get_health_share() < 1.0, "%s hurts: %s" % [id, _describe_player()])
		await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
		foe.queue_free()


func test_the_bow() -> void:
	var foe := await _spawn(&"rock_golemlet", 3, 9.0)
	foe.set_physics_process(false)
	_give(&"hunting_bow", 0)
	_look_at(foe.combatant.get_aim_point())
	_player.inventory.remove(&"arrow", _player.inventory.count(&"arrow"))
	await _ticks(5)
	await _click_attack()
	_check(_player.fighting.phase == PlayerFighting.Phase.NONE, "without arrows nothing happens")
	_player.inventory.add(&"arrow", 3)
	_press(MOUSE_BUTTON_LEFT, true)
	await _ticks(65)
	_look_at(foe.combatant.get_aim_point())
	_press(MOUSE_BUTTON_LEFT, false)
	await _until(func() -> bool: return foe.combatant.vitals.get_health_share() < 1.0, 2.0)
	_check(foe.combatant.vitals.get_health_share() < 1.0, "an arrow finds its mark")
	_check_equal(_player.inventory.count(&"arrow"), 2, "and is spent")


# --- Defence ---

func test_dodging() -> void:
	await _go_to(await _find_open_ground(6.0) + Vector3.UP * 0.2)
	var from := _body.global_position
	_hold(KEY_W)
	await _ticks(3)
	await _tap(KEY_CTRL)
	await _until(func() -> bool: return _player.combatant.is_evading, 0.5)
	_check(_player.combatant.is_evading, "the roll begins")
	_player.combatant.take_hit(Hit.create(50.0, Elements.Id.NONE, null))
	_check_equal(_player.combatant.vitals.get_health_share(), 1.0, "nothing hits someone rolling")
	await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
	_release(KEY_W)
	_check(_body.global_position.distance_to(from) > 2.5, "and they are somewhere else")
	_player.combatant.take_hit(Hit.create(20.0, Elements.Id.NONE, null))
	_check(_player.combatant.vitals.get_health_share() < 1.0, "standing still again, it does")


## Rolling out from under a blow at the last moment gives the breath back, and an opening.
func test_a_dodge_at_the_last_moment() -> void:
	var foe := await _spawn(&"rock_golemlet", 5, 1.9)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	await _ticks(5)
	var stand := _body.global_position
	var slips := [0]
	var note := func(_source: Combatant) -> void: slips[0] += 1
	_player.fighting.slipped.connect(note)
	for is_late: bool in [false, true]:
		_player.combatant.vitals.restore()
		await _tap(KEY_CTRL)
		await _until(func() -> bool: return _player.combatant.is_evading, 0.5)
		var breath := _player.combatant.vitals.stamina
		if is_late:
			_player.combatant.take_hit(Hit.create(20.0, Elements.Id.NONE, foe.combatant))
			_check(_player.combatant.vitals.stamina > breath + 5.0, "the breath comes back")
		_check_equal(slips[0], 1 if is_late else 0, "only a blow makes it a close call")
		await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
	_player.fighting.slipped.disconnect(note)
	_check(_player.fighting._opening_left > 0.0, "an opening is left when the roll ends")
	_body.teleport(stand)
	_look_at(foe.combatant.get_aim_point())
	var blows: Array[Hit] = []
	var see := func(_amount: float, hit: Hit) -> void: blows.append(hit)
	foe.combatant.hit_taken.connect(see)
	for i in 2:
		await _click_attack()
		await _until(func() -> bool: return blows.size() > i, 1.5)
		await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
	foe.combatant.hit_taken.disconnect(see)
	_check(blows.size() == 2 and blows[0].is_critical, "the next blow finds a weak spot")
	_check(blows.size() == 2 and not blows[1].is_critical, "the one after does not")


func test_finishing_blow() -> void:
	var foe := await _spawn(&"rock_golemlet", 3, 1.9)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	_look_at(foe.combatant.get_aim_point())
	await _ticks(5)
	var ends := [0]
	var note := func(_struck: Combatant) -> void: ends[0] += 1
	_player.fighting.finished.connect(note)
	_player.fighting._style = PlayerFighting.get_style(_player.get_selected_item())
	_check(not _player.fighting._can_finish(foe.combatant), "someone who stands firm cannot be finished")
	foe.combatant.is_open = true
	_check(not _player.fighting._can_finish(foe.combatant), "nor someone in good health")
	# Some are born much sturdier than others, and those could survive on the same share.
	foe.combatant.vitals.health = minf(foe.combatant.vitals.max_health * 0.3, 26.0)
	_check(_player.fighting._can_finish(foe.combatant), "but someone weak and off balance can")
	await _click_attack()
	await _until(func() -> bool: return ends[0] > 0, 2.0)
	_check_equal(ends[0], 1, "one blow ends it")
	_player.fighting.finished.disconnect(note)


func test_own_arms_in_first_person() -> void:
	_give(&"iron_sword", 0)
	_check(not _player.hand_view.visible, "from behind, only the body is seen")
	_check(not _player.hand_view.arms.limbs.active, "and unseen arms cost nothing")
	_body.camera_controller.set_mode(CameraController.Mode.FIRST_PERSON)
	await _ticks(5)
	_check(_player.hand_view.is_visible_in_tree(), "through their eyes, the arms are seen")
	_check(_player.hand_view.arms.limbs.active, "and move")
	_check(_player.hand_view.held_item.get_length() > 0.5, "with the sword in hand")
	var look := FacePresets.make_default()
	_player.wear(look)
	await _ticks(3)
	_check(_player.hand_view.held_item.is_inside_tree(), "changing clothes leaves it there")
	_body.camera_controller.set_mode(CameraController.Mode.THIRD_PERSON)


func test_guarding() -> void:
	var foe := await _spawn(&"rock_golemlet", 5, 2.0)
	foe.set_physics_process(false)
	_give(&"iron_sword", 0)
	_look_at(foe.combatant.get_aim_point())
	await _ticks(5)
	var take := func() -> float:
		_player.combatant.vitals.restore()
		_player.combatant._grace_left = 0.0
		var blow := Hit.create(16.0, Elements.Id.NONE, foe.combatant)
		blow.is_close = true
		_player.combatant.take_hit(blow)
		return _player.combatant.vitals.max_health - _player.combatant.vitals.health
	var open: float = take.call()
	await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
	var turned := [0]
	var note := func(_source: Combatant) -> void: turned[0] += 1
	_player.fighting.parried.connect(note)
	_press(MOUSE_BUTTON_RIGHT, true)
	await _until(func() -> bool: return _player.combatant.is_parrying, 0.5)
	_check_near(take.call(), 0.0, 0.01, "caught early, a blow is turned aside")
	_check_equal(turned[0], 1, "and it counts as a parry")
	await _until(func() -> bool: return not _player.combatant.is_parrying, 1.0)
	var guarded: float = take.call()
	_check(guarded > 0.0 and guarded < open * 0.6, "caught late, it hurts less (%.1f of %.1f)" % [guarded, open])
	_check(_player.combatant.vitals.stamina < _player.combatant.vitals.max_stamina, "and costs breath")
	_player.fighting.parried.disconnect(note)
	_press(MOUSE_BUTTON_RIGHT, false)
	await _ticks(3)
	_check(not _player.fighting.is_guarding, "letting go lowers the guard")


func test_stepping_aside() -> void:
	var foe := await _spawn(&"razor_wolf", 2, 2.0)
	_face(foe)
	foe._cooldowns.fill(0.0)

	_check(foe.use_ability(0, _player.combatant), "it goes for a bite")
	await _ticks(20)
	_body.teleport(_body.global_position + Vector3(3.2, 0.1, 0))
	await _until(func() -> bool: return not foe.is_casting(), 1.5)
	await _ticks(5)
	_check_equal(_player.combatant.vitals.get_health_share(), 1.0, "a bite at where you were does nothing")


func test_a_rush_hurts_on_contact() -> void:
	var foe := await _spawn(&"feral_boar", 3, 5.0)
	_face(foe)
	foe._cooldowns.fill(0.0)
	var index := foe.state.get_definition().abilities.find_custom(func(one: AbilityDefinition) -> bool: return one.kind == AbilityDefinition.Kind.DASH)
	_check(foe.use_ability(index, _player.combatant), "it charges")
	await _ticks(25)
	_check_equal(_player.combatant.vitals.get_health_share(), 1.0, "first it digs in its heels")
	await _until(func() -> bool: return _player.combatant.vitals.get_health_share() < 1.0, 2.5)
	_check(_player.combatant.vitals.get_health_share() < 1.0, "then it arrives")


func test_crouching_is_slow_and_low() -> void:
	await _go_to(await _find_open_ground(6.0) + Vector3.UP * 0.2)
	await _until(func() -> bool: return not _player.fighting.is_busy(), 2.0)
	await _tap(KEY_Z)
	_check(_body.is_crouching, "Z crouches")
	_hold(KEY_W)
	await _ticks(50)
	_check(Vector2(_body.velocity.x, _body.velocity.z).length() < 3.0, "and that is slow")
	_release(KEY_W)
	await _tap(KEY_Z)
	_check(not _body.is_crouching, "again to stand up")


# --- Animals and enemies ---

func test_boar_warns_before_it_charges() -> void:
	var boar := await _spawn(&"feral_boar", 3, 12.0)
	var brain := boar.brain as MobBrain
	await _ticks(60)
	_check(brain.mode != WildBrain.Mode.FIGHT, "from afar it forages")
	await _go_to(_on_ground(boar.global_position + Vector3(0, 0, 3.5)) + Vector3.UP * 0.2)
	_face(boar)
	await _until(func() -> bool: return brain._is_warning, 3.0)
	_check(brain._is_warning, "someone close is warned")
	_check(brain.mode != WildBrain.Mode.FIGHT, "before any charge")
	await _until(func() -> bool: return brain.mode == WildBrain.Mode.FIGHT, 4.0)
	_check(brain.mode == WildBrain.Mode.FIGHT, "staying brings the charge")
	_check_equal(boar.combatant.team, Combatant.Team.HOSTILE, "and makes it an enemy")
	boar.combatant.vitals.health = boar.combatant.vitals.max_health * 0.15
	await _until(func() -> bool: return brain.mode == WildBrain.Mode.FLEE, 2.0)
	_check(brain.mode == WildBrain.Mode.FLEE, "badly hurt, it runs")


func test_wolves_hunt_together_after_dark() -> void:
	_context.cycle.time_of_day = 22.5
	await _ticks(5)
	var spot := await _find_open_ground(9.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var place := _find_firm_ground(spot, 9.0)
	var pack := _context.spawner.spawn_group(&"razor_wolf", 2, place, 4)
	for wolf: Creature in pack:
		_face(wolf)
	await _ticks(30)
	_check(pack.all(func(wolf: Creature) -> bool: return wolf.global_position.y > place.y - 4.0), "none of them falls into a pit")
	_check(pack.size() >= 3, "a pack arrives (%d)" % pack.size())
	await _until(func() -> bool: return pack.all(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode == WildBrain.Mode.FIGHT), 12.0)
	_check(pack.all(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode == WildBrain.Mode.FIGHT), "one finds you, all of them come")
	await _until(func() -> bool: return _player.combatant.vitals.get_health_share() < 1.0, 10.0)
	var places := pack.map(func(wolf: Creature) -> String: return "%.1f m" % wolf.global_position.distance_to(_body.global_position))
	_check(_player.combatant.vitals.get_health_share() < 1.0, "and they bite, from %s" % ", ".join(places))


func test_wolves_by_day_wait_for_a_mistake() -> void:
	var spot := await _find_open_ground(12.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var pack := _context.spawner.spawn_group(&"razor_wolf", 2, _find_firm_ground(spot, 13.0), 3)
	for wolf: Creature in pack:
		_face(wolf)
	await _ticks(420)
	_check(pack.all(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode != WildBrain.Mode.FIGHT), "someone sound who stands their ground is only watched")
	_player.combatant.vitals.health = _player.combatant.vitals.max_health * 0.4
	for wolf: Creature in pack:
		(wolf.brain as MobBrain)._truce_left = 0.0
		(wolf.brain as MobBrain).senses.alert(_body.global_position)
		wolf.global_position = _on_ground(spot.move_toward(wolf.global_position, 8.0)) + Vector3.UP * 0.3
	await _until(func() -> bool: return pack.any(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode == WildBrain.Mode.FIGHT), 8.0)
	_check(pack.any(func(wolf: Creature) -> bool: return (wolf.brain as MobBrain).mode == WildBrain.Mode.FIGHT), "someone hurt is not")


## Three wolves of the starting land against someone who does nothing at all.
func test_wolves_leave_time_to_act() -> void:
	_context.cycle.time_of_day = 22.5
	var spot := await _find_open_ground(6.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var pack := _context.spawner.spawn_group(&"razor_wolf", 2, _on_ground(spot + Vector3(0, 0, -6)), 3)
	(pack[0].brain as MobBrain)._rouse(_player.combatant)
	var most := [0]
	var worst := [0.0]
	var count := func(amount: float, _hit: Hit) -> void: worst[0] = maxf(worst[0], amount)
	_player.combatant.hit_taken.connect(count)
	for i in 600:
		most[0] = maxi(most[0], pack.filter(func(wolf: Creature) -> bool: return is_instance_valid(wolf) and wolf.is_casting()).size())
		await get_tree().physics_frame
	_player.combatant.hit_taken.disconnect(count)
	var share := _player.combatant.vitals.get_health_share()
	print("  after ten seconds: %.0f%% health, worst bite %.1f" % [share * 100.0, worst[0]])
	_check(worst[0] > 0.0, "they do bite")
	_check_equal(most[0], 1, "one at a time")
	_check(worst[0] < _player.combatant.vitals.max_health * 0.15, "no bite takes a seventh of your health")
	_check(share > 0.25, "ten seconds of standing still are survived (%.2f left)" % share)


func test_a_hunt_ends() -> void:
	var boar := await _spawn(&"feral_boar", 3, 4.0)
	var brain := boar.brain as MobBrain
	brain._rouse(_player.combatant)
	await _ticks(10)
	var away := _find_firm_ground(brain.home, brain.profile.pursuit + 14.0)
	await _go_to(away + Vector3.UP * 0.2)
	await _until(func() -> bool: return brain.mode in [WildBrain.Mode.SEARCH, WildBrain.Mode.RETURN], 12.0)
	_check(brain.mode in [WildBrain.Mode.SEARCH, WildBrain.Mode.RETURN], "far enough away, it gives up")
	_check_equal(boar.combatant.team, Combatant.Team.WILD, "and is no longer an enemy")
	await _until(func() -> bool: return brain.mode != WildBrain.Mode.SEARCH, 12.0)
	_check(brain.mode != WildBrain.Mode.FIGHT, "without starting again")


func test_senses() -> void:
	var boar := await _spawn(&"feral_boar", 3, 9.0)
	boar.set_physics_process(false)
	var senses := (boar.brain as MobBrain).senses
	var sees := func() -> bool:
		senses.forget()
		for i in 20:
			senses.observe(_player.combatant, 0.2)
		return senses.is_aware
	_face(boar)
	_check(sees.call(), "it sees who stands in front of it")
	boar.model.rotation.y += PI
	_check(not sees.call(), "not who stands still behind it")
	_body.velocity = Vector3.FORWARD * 7.5
	senses.forget()
	senses.observe(_player.combatant, 1.0)
	_check(senses.is_aware, "but it hears them run")
	_body.velocity = Vector3.ZERO
	_face(boar)
	_body.is_crouching = true
	_check(not sees.call(), "kept low at nine metres, it misses them")
	_body.is_crouching = false
	_context.world.raise(_on_ground(boar.global_position.lerp(_body.global_position, 0.5)), 2.0, TerrainMaterial.Id.DIRT)
	_context.world.raise(_on_ground(boar.global_position.lerp(_body.global_position, 0.5)), 2.0, TerrainMaterial.Id.DIRT)
	await _ticks(60)
	_check(not sees.call(), "and it cannot see through a hill")


func test_the_land_gets_wilder_further_out() -> void:
	var spawner := _context.spawner
	var start := _player.start_position
	var near := spawner.get_danger(Vector3(start.x + 20.0, 0, start.y))
	var far := spawner.get_danger(Vector3(start.x + 700.0, 0, start.y))
	_check(near < 2.0 and far > near + 6.0, "levels rise with distance (%.1f, %.1f)" % [near, far])
	for i in 40:
		_check(spawner._pick_level(_home) <= 4, "nothing strong lives by the start")
	for id: StringName in [&"alpha_wolf", &"frost_wolf", &"umbral_wolf", &"void_wraith", &"rock_golemlet"]:
		_check(Definitions.creatures[id].mob.least_level >= 4, "%s keeps away from it" % id)


func test_wildlife_runs_and_flies() -> void:
	var spot := await _find_open_ground(8.0)
	await _go_to(spot + Vector3.UP * 0.2)
	var herd := _context.spawner.spawn_group(&"fallow_doe", 2, _on_ground(spot + Vector3(0, 0, -8)), 3)
	for doe: Creature in herd:
		_face(doe)
	await _until(func() -> bool: return herd.any(func(doe: Creature) -> bool: return (doe.brain as MobBrain).mode == WildBrain.Mode.FLEE), 3.0)
	_check(herd.all(func(doe: Creature) -> bool: return (doe.brain as MobBrain).mode == WildBrain.Mode.FLEE), "the whole herd runs")
	await _ticks(120)
	_check_equal(_player.combatant.vitals.get_health_share(), 1.0, "and harms nobody")
	for doe: Creature in herd:
		doe.queue_free()
	var crow := _context.spawner.spawn(&"crow", 1, _on_ground(spot + Vector3(0, 0, -5)) + Vector3.UP * 0.2)
	await _ticks(1)
	_face(crow)
	await _until(func() -> bool: return crow.flight_height > 0.0, 5.0)
	await _ticks(100)
	_check(crow.global_position.y - _ground(crow.global_position) > 2.5, "a crow takes to the air")


func test_golemlet_minds_only_those_who_linger() -> void:
	var golem := await _spawn(&"rock_golemlet", 2, 9.0)
	var brain := golem.brain as MobBrain
	await _ticks(90)
	_check(brain.mode != WildBrain.Mode.FIGHT, "passing by is fine")
	await _go_to(_on_ground(golem.global_position + Vector3(0, 0, 2.6)) + Vector3.UP * 0.2)
	_face(golem)
	await _until(func() -> bool: return brain.mode == WildBrain.Mode.FIGHT, 5.0)
	_check(brain.mode == WildBrain.Mode.FIGHT, "staying is not")


func test_wraith_strikes_from_the_dark() -> void:
	_context.cycle.time_of_day = 23.0
	var wraith := await _spawn(&"void_wraith", 2, 12.0)
	var brain := wraith.brain as MobBrain
	await _until(func() -> bool: return not brain.is_hidden, 9.0)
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


# --- Who you are ---

func test_making_a_traveller() -> void:
	var creator := CharacterCreator.new()
	add_child(creator)
	creator.setup(FacePresets.make_default(), "Set out")
	for page: int in CharacterCreator.Page.size():
		creator.show_page(page as CharacterCreator.Page)
		await _ticks(2)
		_check(creator._content.get_child_count() > 1, "%s offers something" % CharacterCreator.PAGE_NAMES[page])
	var before := creator.look.to_data()
	creator.randomise()
	_check(creator.look.to_data() != before, "chance makes someone else")
	for slot: LookPart.Slot in CharacterCreator.NEEDED:
		_check(creator.look.get_part(slot) != null, "who is dressed")
	creator.reset()
	_check_equal(creator.look.to_data(), before, "and it can be undone")
	creator.randomise()
	creator._name_edit.text = "  Wren  "
	var made: Array[Appearance] = []
	creator.confirmed.connect(func(look: Appearance) -> void: made.append(look))
	creator.confirm()
	_check(made.size() == 1 and made[0].person_name == "Wren", "confirming hands over a named traveller")
	creator.queue_free()
	_player.wear(made[0])
	await _ticks(5)
	var wanted := made[0].to_data()
	_main._close_game()
	await get_tree().process_frame
	await _start(WorldSave.list(_root)[0])
	_check_equal(_player.appearance.to_data(), wanted, "who looks the same after a restart")


func _click_attack() -> void:
	_press(MOUSE_BUTTON_LEFT, true)
	Input.flush_buffered_events()
	await _ticks(2)
	_press(MOUSE_BUTTON_LEFT, false)
	Input.flush_buffered_events()
	await _ticks(1)
