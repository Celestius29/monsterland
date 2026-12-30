class_name PlayerActions
extends Node
## Turns clicks and keys into actions on what the player points at.

signal target_changed(title: String, hint: String)
signal nest_opened
signal workbench_opened

const STRIKE_DELAY: float = 0.16
const HAND_POWER: float = 6.0
const FEED_REACH: float = 4.5
const AIM_DISTANCE: float = 60.0
const CHARM_RANGE: float = 22.0

var context: GameContext
var player: PlayerCharacter
var harvesting := Harvesting.new()
var ghost := BuildGhost.new()
var target := TargetFinder.Target.new()

var _cooldown: float = 0.0
var _turns: int = 0
var _plan: Settlement.Plan
var _strike := AbilityDefinition.new()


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
	if player.controller.input.is_primary_held and target.is_in_reach and _can_work_with(item):
		if harvesting.work(target, item, delta):
			player.controller.model.strike(Harvesting.BEAT)
			player.controller.face_camera()
	else:
		harvesting.stop()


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
	if target.is_in_reach and _can_work_with(item) and (target.get_prop() or target.is_ground()):
		return
	if item and item.ability:
		_use_staff(item)
	else:
		_swing(item)


func _on_secondary_pressed() -> void:
	var item := player.get_selected_item()
	if not item or not player.combatant.is_alive() or _cooldown > 0.0:
		return
	match item.category:
		ItemDefinition.Category.FOOD:
			_use_food(item)
		ItemDefinition.Category.CHARM:
			_throw_charm()
		ItemDefinition.Category.PIECE:
			_build(item)
		_:
			if item.id in [&"earth", &"stone"] and harvesting.raise(target, item):
				_cooldown = 0.25
				player.controller.model.strike(0.3)


func _on_interact() -> void:
	if not target.collider or not target.is_in_reach:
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
func rest_at(hearth: Structure) -> void:
	for enemy: Combatant in player.combatant.get_enemies_within(18.0):
		var creature := enemy.body as Creature
		if creature and creature.brain.target == player.combatant:
			context.post("Not while something is hunting you.")
			return
	var hours := 1.0
	if context.cycle.is_night():
		hours = fposmod(6.5 - context.cycle.time_of_day, 24.0)
	context.cycle.skip(hours)
	player.combatant.vitals.restore()
	player.respawn_position = hearth.global_position + Vector3(0, 0.4, 1.6)
	context.party.pass_time(hours, true)
	context.objectives.notify(&"rest")
	context.post("You wake at first light. This is home now." if hours > 1.5 else "You rest a while. This is home now.")


func _swing(item: ItemDefinition) -> void:
	var cost := item.stamina_cost if item else 5.0
	if not player.combatant.vitals.use_stamina(cost):
		context.post("Out of breath.")
		return
	_cooldown = item.cooldown if item else 0.5
	_strike.power = item.damage if item and item.damage > 0.0 else HAND_POWER
	_strike.reach = item.reach if item else 2.2
	player.controller.model.strike(_cooldown)
	player.controller.face_camera()
	context.play(&"swing", player.controller.global_position, 1.0, -6.0)
	await get_tree().create_timer(STRIKE_DELAY, false, true).timeout
	if player.combatant.is_alive():
		AbilityExecutor.execute(_strike, player.combatant, get_aim_direction(), context.effects)


func _use_staff(item: ItemDefinition) -> void:
	if not player.combatant.vitals.use_stamina(item.stamina_cost):
		context.post("Out of breath.")
		return
	_cooldown = item.cooldown
	player.controller.model.strike(item.cooldown)
	player.controller.face_camera()
	AbilityExecutor.execute(item.ability, player.combatant, get_aim_direction(), context.effects)


func _use_food(item: ItemDefinition) -> void:
	var creature := target.get_creature()
	if creature and creature.brain is WildBrain and item.trust > 0.0:
		if creature.global_position.distance_to(player.controller.global_position) > FEED_REACH:
			return
		_cooldown = 0.8
		player.inventory.take_from_slot(player.selected)
		context.spawner.feed(creature, item)
		return
	var vitals := player.combatant.vitals
	if vitals.health >= vitals.max_health and vitals.stamina >= vitals.max_stamina:
		context.post("You are not hurt or tired.")
		return
	_cooldown = 0.8
	player.inventory.take_from_slot(player.selected)
	vitals.heal(item.health_restored)
	vitals.stamina = minf(vitals.stamina + item.stamina_restored, vitals.max_stamina)
	context.play(&"pickup", player.controller.global_position, 0.8)
	context.effects.burst(player.combatant.get_aim_point(), Color(0.95, 0.6, 0.3), 10, 1.5)


func _throw_charm() -> void:
	_cooldown = 0.9
	player.inventory.take_from_slot(player.selected)
	player.controller.model.strike(0.5)
	player.controller.face_camera()
	context.effects.throw_charm(player.combatant, player.combatant.get_aim_point() + Vector3.UP * 0.3,
			TargetFinder.find(player.controller, CHARM_RANGE).point, _on_charm_landed)


func _on_charm_landed(struck: Combatant, at: Vector3) -> void:
	var creature := struck.body as Creature if struck else null
	if creature and creature.combatant.is_alive() and creature.combatant.team != Combatant.Team.PLAYER:
		context.spawner.try_bond(creature)
		return
	# A charm that misses can be picked up again.
	context.player.collect(&"bond_charm", 1)
	context.effects.burst(at, Color(0.6, 0.9, 1.0), 6, 1.5)


func _update_ghost(item: ItemDefinition) -> void:
	_plan = null
	if not item or item.piece.is_empty() or not target.is_in_reach or target.get_creature() or target.get_prop():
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
		player.controller.model.strike(0.3)


func _dismantle() -> void:
	var structure := target.get_structure()
	if structure and target.is_in_reach:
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
	elif target.get_creature():
		var creature := target.get_creature()
		title = "%s, level %d" % [creature.state.get_display_name(), creature.state.level]
		if creature.brain is WildBrain and item:
			if item.trust > 0.0:
				hint = "{secondary_action} to feed   Trust %d%%" % roundi(creature.state.trust)
			elif item.category == ItemDefinition.Category.CHARM:
				hint = "{secondary_action} to throw   Chance %d%%" % roundi(100.0 * BondRules.get_charm_chance(
						creature.state, creature.combatant.vitals.get_health_share()))
	elif target.is_in_reach and target.get_structure():
		var piece := target.get_structure().definition
		title = piece.display_name
		var uses: Dictionary[StringName, String] = {
			&"hearth": "{interact} rest   ", &"workbench": "{interact} craft   ", &"nest": "{interact} raise young   "}
		hint = uses.get(piece.station, "") + "{dismantle} take down"
	elif target.is_in_reach and target.collider and target.collider.has_meta(&"station"):
		title = "Altar of the Hollow"
		hint = context.encounter.get_prompt()
		hint = "{interact} " + hint.to_lower() if not hint.is_empty() else ""
	elif item and item.id in [&"earth", &"stone"] and target.is_in_reach:
		title = item.display_name
		hint = "{secondary_action} to raise ground"
	target_changed.emit(title, KeyBindings.fill_in(hint))
