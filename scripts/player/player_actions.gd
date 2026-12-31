class_name PlayerActions
extends Node
## Turns clicks and keys into actions on what the player points at.

signal target_changed(title: String, hint: String)
signal nest_opened
signal workbench_opened
signal talk_started(npc: Npc)
signal starter_shown(index: int)
signal cooking_opened(station: Structure)
signal notices_opened
signal chest_opened(chest: Structure)
signal furnace_opened(furnace: Structure)

## Seconds from raising the arm to letting go, and from lifting food to eating it.
const THROW_DELAY: float = 0.26
const EAT_DELAY: float = 0.62
const FEED_REACH: float = 4.5
const AIM_DISTANCE: float = 60.0
const CHARM_RANGE: float = 22.0
const COOKING_STATIONS: Array[StringName] = [&"campfire", &"grill", &"pot", &"stove", &"oven", &"range"]

var context: GameContext
var player: PlayerCharacter
var harvesting := Harvesting.new()
var ghost := BuildGhost.new()
var target := TargetFinder.Target.new()

var _cooldown: float = 0.0
var _turns: int = 0
var _plan: Settlement.Plan
var _is_working: bool = false


func setup(new_context: GameContext, new_player: PlayerCharacter) -> void:
	context = new_context
	player = new_player
	harvesting.context = context
	add_child(ghost)
	var input := player.controller.input
	input.primary_pressed.connect(_on_primary_pressed)
	input.secondary_pressed.connect(_on_secondary_pressed)
	input.interact_requested.connect(_on_interact)
	input.action_requested.connect(_on_action)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if not player.combatant.is_alive() or not context.world.is_ready_at(player.controller.global_position):
		ghost.hide()
		return
	target = TargetFinder.find(player.controller)
	var item := player.get_selected_item()
	_update_ghost(item)
	_update_prompt(item)
	_is_working = (player.controller.input.is_primary_held and target.is_in_reach and _cooldown <= 0.0
			and _can_work_with(item) and not player.fighting.is_busy())
	if _is_working:
		if harvesting.work(target, item, delta):
			player.controller.model.act(harvesting.make_action(target, item))
			player.controller.face(target.point - player.controller.global_position)
		var chest := player.combatant.get_aim_point()
		var offset := target.point - chest
		player.controller.model.aim_pitch = clampf(atan2(offset.y, Vector2(offset.x, offset.z).length() + 0.4), -0.6, 0.5)
		player.controller.model.reach_for = target.point
	else:
		harvesting.stop()


func is_working() -> bool:
	return _is_working


func get_aim_point() -> Vector3:
	return TargetFinder.find(player.controller, AIM_DISTANCE).point


## The direction from the player's shoulder to whatever is under the crosshair.
func get_aim_direction() -> Vector3:
	var far := TargetFinder.find(player.controller, AIM_DISTANCE)
	return (far.point - player.combatant.get_aim_point()).normalized()


func _can_work_with(item: ItemDefinition) -> bool:
	if target.get_creature() or target.get_structure():
		return false
	# Weapons still swing at trees and ground, but do not harvest them.
	return not item or item.category not in [ItemDefinition.Category.WEAPON, ItemDefinition.Category.PIECE]


func _on_primary_pressed() -> void:
	if _cooldown > 0.0 or not player.combatant.is_alive():
		return
	var item := player.get_selected_item()
	if item and item.category == ItemDefinition.Category.PIECE:
		_build(item)
		return
	if target.is_in_reach and _can_work_with(item) and (target.get_prop() or target.is_ground()) and not player.fighting.is_busy():
		return
	player.fighting.press(item)


func _on_secondary_pressed() -> void:
	var item := player.get_selected_item()
	if not item or not player.combatant.is_alive() or _cooldown > 0.0 or player.fighting.is_busy():
		return
	match item.category:
		ItemDefinition.Category.FOOD:
			_use_food(item)
		ItemDefinition.Category.CHARM:
			_throw_charm(item)
		ItemDefinition.Category.NOTE:
			_read_note(item)
		ItemDefinition.Category.PIECE:
			_build(item)
		ItemDefinition.Category.TOOL when not item.piece.is_empty():
			_set_down(item)
		_:
			if item.id in [&"earth", &"stone"] and harvesting.raise(target, item):
				_cooldown = 0.25
				_gesture(&"PickUp_Table", 0.10, 0.70, 0.40)


func _on_interact() -> void:
	if not target.collider or not target.is_in_reach:
		return
	var person := target.get_person()
	if person:
		if person.is_asleep():
			context.post("%s is asleep." % person.definition.display_name)
		else:
			talk_started.emit(person)
		return
	if target.get_creature() and context.starters:
		var index := context.starters.find(target.get_creature())
		if index >= 0:
			if context.starters.is_open():
				starter_shown.emit(index)
			elif context.player.starter.is_empty():
				context.post("Talk to Maren first. They are in her care.")
			else:
				target.get_creature().rejoice(4.0)
				target.get_creature().spend_time(BodyAnimator.Pose.CELEBRATE, 1.6)
			return
	var station: StringName = target.collider.get_meta(&"station", &"")
	if target.get_structure():
		station = target.get_structure().definition.station
	match station:
		&"altar":
			context.encounter.challenge()
		&"hearth":
			rest_at(target.get_structure())
		&"nest":
			nest_opened.emit()
		&"workbench":
			workbench_opened.emit()
		&"campfire", &"grill", &"pot", &"stove", &"oven", &"range":
			cooking_opened.emit(target.get_structure())
		&"bed":
			if target.get_structure().is_kept:
				context.post("Somebody else sleeps here.")
			else:
				rest_at(target.get_structure())
		&"waystone":
			context.landmarks.touch(target.get_structure())
		&"notices":
			notices_opened.emit()
		&"furnace":
			furnace_opened.emit(target.get_structure())
		&"chest":
			if target.get_structure().is_kept:
				context.post("That is somebody else's.")
			else:
				chest_opened.emit(target.get_structure())
		_:
			var item := player.get_selected_item()
			var companion := context.party.active
			if is_instance_valid(companion) and target.get_creature() == companion:
				var food := item if item and item.trust > 0.0 else null
				if context.party.care_for_active(food) and food:
					player.inventory.take_from_slot(player.selected)
			elif target.get_creature() and item and item.trust > 0.0:
				_use_food(item)


func _on_action(action: StringName) -> void:
	if not player.combatant.is_alive():
		return
	match action:
		&"rotate_piece":
			_turns += 1
		&"dismantle":
			_dismantle()
		&"summon":
			context.party.toggle_active()
		&"command_attack":
			var far := TargetFinder.find(player.controller, 30.0)
			context.party.command_attack(Combatant.of(far.collider))
		&"companion_ability":
			context.party.command_special()
		&"companion_stay":
			context.party.toggle_stay()


## Sleeps until morning at night. By day it is a short break.
func rest_at(bed: Structure) -> void:
	sleep_at(bed.global_position + Vector3(0, 0.4, 1.6), true)


## Rests at a place, which becomes where the player wakes after a fall.
func sleep_at(place: Vector3, is_home: bool) -> void:
	if player.is_hunted():
		context.post("Not while something is hunting you.")
		return
	var hours := 1.0
	if context.cycle.is_night():
		hours = fposmod(6.5 - context.cycle.time_of_day, 24.0)
	context.cycle.skip(hours)
	player.combatant.vitals.restore()
	player.respawn_position = place
	context.party.pass_time(hours, true)
	context.objectives.notify(&"rest")
	context.post(("You wake at first light." if hours > 1.5 else "You rest a while.") + (" This is home now." if is_home else ""))


## A small movement of the hands, for something done in passing.
func _gesture(clip: StringName, from: float, to: float, seconds: float) -> void:
	player.controller.model.act(PersonAction.create(clip, from, to, seconds))
	player.controller.face_camera()


func _use_food(item: ItemDefinition) -> void:
	var creature := target.get_creature()
	if creature and creature.brain is WildBrain and item.trust > 0.0:
		if creature.global_position.distance_to(player.controller.global_position) > FEED_REACH:
			return
		_cooldown = 0.8
		player.inventory.take_from_slot(player.selected)
		_gesture(&"Interact", 0.30, 1.30, 0.80)
		context.spawner.feed(creature, item)
		return
	var vitals := player.combatant.vitals
	if not item.is_edible():
		context.post("That needs cooking first.")
		return
	if item.boost == Nourishment.Boost.NONE and vitals.health >= vitals.max_health and vitals.stamina >= vitals.max_stamina:
		context.post("You are not hurt or tired.")
		return
	_cooldown = 1.0
	player.controller.model.bite(EAT_DELAY + 0.25)
	await get_tree().create_timer(EAT_DELAY, false, true).timeout
	# Struck down, or knocked about, before the first bite.
	if not player.combatant.is_alive() or player.fighting.is_busy() or not player.inventory.remove(item.id, 1):
		return
	vitals.heal(item.health_restored)
	vitals.stamina = minf(vitals.stamina + item.stamina_restored, vitals.max_stamina)
	player.nourishment.take(item)
	context.play(&"drink" if item.is_drink else &"eat", player.controller.global_position)
	context.objectives.notify(&"ate")
	if &"dish" in item.tags:
		context.objectives.notify(&"ate_meal")


func _read_note(note: ItemDefinition) -> void:
	if player.knows(note.teaches):
		context.post("You know this one by heart.")
	elif player.inventory.take_from_slot(player.selected):
		player.learn(note.teaches)
		_gesture(&"PickUp_Table", 0.05, 0.6, 0.6)


func _throw_charm(charm: ItemDefinition) -> void:
	_cooldown = 0.9
	player.inventory.take_from_slot(player.selected)
	player.controller.face_camera()
	var throw := PersonAction.new()
	throw.clip = &"OverhandThrow"
	throw.beats = [Vector2(0.0, 0.10), Vector2(THROW_DELAY, 0.40), Vector2(0.42, 0.55), Vector2(0.75, 0.95)]
	player.controller.model.act(throw)
	await get_tree().create_timer(THROW_DELAY, false, true).timeout
	context.effects.throw_charm(player.combatant, player.combatant.get_aim_point() + Vector3.UP * 0.3,
			TargetFinder.find(player.controller, CHARM_RANGE).point, _on_charm_landed.bind(charm))


func _on_charm_landed(struck: Combatant, at: Vector3, charm: ItemDefinition) -> void:
	var creature := struck.body as Creature if struck else null
	if creature and creature.combatant.is_alive() and creature.combatant.team != Combatant.Team.PLAYER:
		context.spawner.try_bond(creature, charm)
		return
	# A charm that misses can be picked up again.
	context.player.inventory.add(charm.id, 1)
	context.effects.burst(at, Color(0.6, 0.9, 1.0), 6, 1.5)


func _update_ghost(item: ItemDefinition) -> void:
	_plan = null
	if not item or item.category != ItemDefinition.Category.PIECE or not target.is_in_reach or target.get_creature() or target.get_prop():
		ghost.hide()
		return
	var piece := Definitions.pieces[item.piece]
	_plan = context.settlement.plan(piece, target.point, target.normal, target.get_structure(),
			_turns, player.controller.camera_controller.yaw)
	ghost.show_plan(piece, _plan)


func _build(item: ItemDefinition) -> void:
	if not _plan:
		return
	if not _plan.obstacle.is_empty():
		context.post(_plan.obstacle + ".")
		return
	_cooldown = 0.2
	var piece := Definitions.pieces[item.piece]
	if player.inventory.take_from_slot(player.selected):
		context.settlement.build(piece, _plan.place)
		_gesture(&"Interact", 0.35, 1.0, 0.40)


## Something held in the hand that can also stand by itself, such as a torch.
func _set_down(item: ItemDefinition) -> void:
	if not target.is_in_reach or target.get_creature() or target.get_prop():
		return
	var piece := Definitions.pieces[item.piece]
	_plan = context.settlement.plan(piece, target.point, target.normal, target.get_structure(), 0, player.controller.camera_controller.yaw)
	_build(item)
	_plan = null


## How well the companion's element would work on this one, with the exact multiplier.
func _describe_matchup(creature: Creature) -> String:
	var companion := context.party.active
	if not is_instance_valid(companion):
		return ""
	var own := companion.combatant.element
	var other := creature.combatant.element
	if not Elements.has_matchup(own, other):
		return ""
	return "%s against %s: %s, %s" % [Elements.get_name_of(own), Elements.get_name_of(other),
			Elements.RATING_NAMES[Elements.get_rating(own, other)].to_lower(), Elements.format_factor(Elements.get_damage_factor(own, other))]


func _dismantle() -> void:
	var structure := target.get_structure()
	if structure and structure.is_kept:
		context.post("That is not yours to take down.")
	elif structure and structure.contents and not structure.contents.is_all_empty():
		context.post("Empty it first.")
	elif structure and target.is_in_reach:
		var item := context.settlement.dismantle(structure)
		if not item.is_empty():
			player.collect(item, 1)


func _update_prompt(item: ItemDefinition) -> void:
	var title := ""
	var hint := ""
	if _plan:
		title = Definitions.pieces[item.piece].display_name
		hint = _plan.obstacle if not _plan.obstacle.is_empty() else "{primary_action} to build   {rotate_piece} turn"
		if target.get_structure():
			hint += "   {dismantle} take down"
	elif target.is_in_reach and target.get_prop():
		var prop := target.get_prop().definition
		title = prop.display_name
		hint = Harvesting.get_obstacle(prop, item)
		if hint.is_empty():
			hint = "Hold {primary_action} to gather" if _can_work_with(item) else "Switch to a tool or bare hands"
	elif target.is_in_reach and target.get_person():
		var person := target.get_person().definition
		title = "%s, %s" % [person.display_name, person.trade.to_lower()]
		hint = "Asleep" if target.get_person().is_asleep() else "{interact} talk"
	elif target.get_creature():
		var creature := target.get_creature()
		title = "%s, level %d" % [creature.state.get_display_name(), creature.state.level]
		if creature.brain is WildBrain and item:
			if item.trust > 0.0:
				hint = "{secondary_action} to feed   Trust %d%%" % roundi(creature.state.trust)
				match Tastes.get_liking(creature.state.get_definition().element, item):
					Tastes.Liking.LOVES:
						hint += "   It smells something good"
					Tastes.Liking.DISLIKES:
						hint += "   Not its favourite"
			elif item.category == ItemDefinition.Category.CHARM:
				hint = "{secondary_action} to throw   Chance %d%%" % roundi(100.0 * context.spawner.get_bond_chance(creature, item))
		if hint.is_empty() and creature.combatant.team != Combatant.Team.PLAYER:
			hint = _describe_matchup(creature)
		if creature.brain is StarterBrain:
			hint = "{interact} get to know it" if context.starters.is_open() else ""
	elif target.is_in_reach and target.get_structure():
		var piece := target.get_structure().definition
		title = piece.display_name
		var uses: Dictionary[StringName, String] = {
			&"hearth": "{interact} rest   ", &"workbench": "{interact} craft   ", &"nest": "{interact} raise young   ",
			&"bed": "{interact} rest   ", &"waystone": "{interact} lay a hand on it   ", &"notices": "{interact} read   ",
			&"target": "{primary_action} to practise   ", &"chest": "{interact} open   ", &"furnace": "{interact} use   "}
		for station: StringName in COOKING_STATIONS:
			uses[station] = "{interact} cook   "
		hint = uses.get(piece.station, "")
		if target.get_structure().is_kept:
			if piece.station == &"waystone":
				title = context.landmarks.get_stone_name(target.get_structure().get_meta(&"waystone"))
			elif hint.is_empty():
				title = ""
		else:
			hint += "{dismantle} take down"
	elif target.is_in_reach and target.collider and target.collider.has_meta(&"station"):
		title = "Altar of the Hollow"
		hint = context.encounter.get_prompt()
		hint = "{interact} " + hint.to_lower() if not hint.is_empty() else ""
	elif item and item.category == ItemDefinition.Category.NOTE:
		title = item.display_name
		hint = "{secondary_action} to read"
	elif item and item.category == ItemDefinition.Category.TOOL and not item.piece.is_empty() and target.is_in_reach:
		title = item.display_name
		hint = "{secondary_action} to set it down"
	elif item and item.id in [&"earth", &"stone"] and target.is_in_reach:
		title = item.display_name
		hint = "{secondary_action} to raise ground"
	target_changed.emit(title, KeyBindings.fill_in(hint))
