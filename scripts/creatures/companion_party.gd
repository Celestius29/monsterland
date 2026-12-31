class_name CompanionParty
extends Node3D
## The creatures that joined the player: up to six travelling along, the rest
## resting at the settlement. One can be out in the world at a time.

signal changed
signal joined(state: CreatureState)
signal active_changed

const PARTY_SIZE: int = 6
## Seconds a fainted companion needs before it can be called again.
const RECOVERY_SHARE: float = 0.25
## How much closer a companion grows by winning a fight at your side, by a rest at home
## and by being stroked, which counts once in a while.
const WIN_BOND: float = 1.2
const REST_BOND: float = 2.0
const STROKE_BOND: float = 1.5
const STROKE_PAUSE: float = 90.0
## A cooked favourite puts a companion in high spirits.
const TREAT_FACTOR: float = 1.12
const TREAT_SECONDS: float = 180.0
## How far one helping brings back a companion that has fallen.
const NURSING_SHARE: float = 0.35
const NURSING_SHARE_LOVED: float = 0.6

var context: GameContext
var members: Array[CreatureState] = []
var resting: Array[CreatureState] = []
var selected: int = 0
var active: Creature

var _active_state: CreatureState
var _next_stroke: Dictionary[CreatureState, float] = {}


func add(state: CreatureState) -> void:
	if state.id == 0:
		state.id = context.ids.allocate()
	if members.size() < PARTY_SIZE:
		members.append(state)
	else:
		resting.append(state)
	joined.emit(state)
	changed.emit()


func get_selected() -> CreatureState:
	return members[selected] if selected < members.size() else null


func is_out(state: CreatureState) -> bool:
	return is_instance_valid(active) and _active_state == state


func select(index: int) -> void:
	if members.is_empty():
		return
	selected = posmod(index, members.size())
	changed.emit()


## Calls the selected companion, or sends it back if it is already out.
func toggle_active() -> void:
	var state := get_selected()
	if not state:
		context.post("No companions yet. Befriend or bond with a creature first.")
	elif is_out(state):
		recall()
	elif summon(state):
		context.objectives.notify(&"summoned")


## Brings a companion into the world beside the player, or at a place.
func summon(state: CreatureState, at: Vector3 = Vector3.INF) -> bool:
	if state.is_egg():
		context.post("It has not hatched yet.")
		return false
	if state.health_share < RECOVERY_SHARE:
		context.post("%s is too tired. Rest at a hearth or give it time." % state.get_display_name())
		return false
	recall()
	var player := context.player.controller
	var place := player.global_position + Vector3(1.6, 0, -1.6).rotated(Vector3.UP, player.camera_controller.yaw)
	var ground := context.world.ground_height(place.x, place.z)
	if is_nan(ground) or absf(ground - player.global_position.y) > 4.0:
		place = player.global_position
	else:
		place.y = ground
	if at.is_finite():
		place = at
	active = Creature.create(state, context, CompanionBrain.new())
	_active_state = state
	active.position = place + Vector3.UP * 0.4
	add_child(active)
	active.reset_physics_interpolation()
	active.fainted.connect(_on_active_fainted)
	context.effects.burst(place + Vector3.UP * 0.6, Elements.get_color(state.get_definition().element), 26, 3.0)
	active.call_out(&"happy")
	active_changed.emit()
	changed.emit()
	return true


## Heals everyone who travels along, as a healer does.
func tend() -> void:
	for state: CreatureState in members:
		if not state.is_egg():
			state.health_share = 1.0
	if is_instance_valid(active):
		active.combatant.vitals.restore()
		active.combatant.statuses.clear()
	changed.emit()


func recall() -> void:
	if not is_instance_valid(active):
		return
	if _active_state.health_share > 0.0:
		_active_state.health_share = active.combatant.vitals.get_health_share()
	context.effects.burst(active.combatant.get_aim_point(), Color(0.8, 0.95, 1.0), 18, 2.0)
	active.queue_free()
	_forget_active()


func toggle_stay() -> void:
	if not is_instance_valid(active):
		return
	var brain := active.brain as CompanionBrain
	brain.set_staying(not brain.is_staying)
	context.post("%s %s" % [_active_state.get_display_name(), "stays here." if brain.is_staying else "follows you."])


func command_attack(target: Combatant) -> void:
	if is_instance_valid(active) and target and active.combatant.can_harm(target):
		active.brain.target = target
		active.call_out(&"happy", -8.0)


## Uses the strongest ability right away if it is ready.
func command_special() -> void:
	if not is_instance_valid(active):
		return
	var last := active.state.get_definition().abilities.size() - 1
	var target := active.brain.target
	if not target:
		var enemies := active.combatant.get_enemies_within(16.0)
		target = enemies[0] if not enemies.is_empty() else null
	if not active.use_ability(last, target):
		context.post("%s is not ready yet." % active.state.get_definition().abilities[last].display_name)


## The stone in the player's bag that works on this companion, or empty.
func get_stone_for(state: CreatureState) -> StringName:
	for slot: Inventory.Slot in context.player.inventory.slots:
		if not slot.is_empty():
			var item := Definitions.items[slot.item]
			if item.category == ItemDefinition.Category.EVOLUTION and item.element == state.get_definition().element:
				return item.id
	return &""


func can_evolve(state: CreatureState) -> bool:
	return not state.get_open_paths(EvolutionPlace.from_context(context)).is_empty()


## Takes a path and uses up what it asks for. A stone is only spent when it is needed.
func evolve(state: CreatureState, path: EvolutionPath, use_stone: bool = false) -> bool:
	var old_name := state.get_definition().display_name
	var stone := get_stone_for(state) if use_stone else &""
	if not state.evolve(path, EvolutionPlace.from_context(context), not stone.is_empty()):
		return false
	for item: StringName in path.items:
		context.player.inventory.remove(item, path.items[item])
	if not stone.is_empty() and state.level < path.level:
		context.player.inventory.remove(stone, 1)
	if is_out(state):
		active.refresh()
		active.combatant.vitals.restore()
		active.rejoice(4.0)
		active.spend_time(BodyAnimator.Pose.CELEBRATE, 2.5)
		context.effects.shock_wave(active.global_position, 4.0, Elements.get_color(state.get_definition().element), 1.2)
		context.effects.burst(active.combatant.get_aim_point(), Color(1.0, 0.95, 0.75), 60, 5.0)
	if context.sounds:
		context.sounds.play(&"evolve")
	context.post("%s became %s!" % [old_name, state.get_definition().display_name])
	context.objectives.notify(&"evolve")
	changed.emit()
	return true


## Feeds the companion that is out, or strokes it with empty hands. Returns false if the
## food was not wanted.
func care_for_active(food: ItemDefinition) -> bool:
	var state := _active_state
	var element := state.get_definition().element
	var liking := Tastes.get_liking(element, food) if food else Tastes.Liking.EATS
	if liking == Tastes.Liking.DISLIKES:
		context.post("%s turns its nose up. It would rather have %s." % [state.get_display_name(), Tastes.describe(element)])
		return false
	active.rejoice(4.0)
	active.call_out(&"happy", -8.0)
	if food:
		var is_treat := liking == Tastes.Liking.LOVES and &"dish" in food.tags
		if active.combatant.vitals.get_health_share() >= 1.0 and state.bond >= 100.0 and (not is_treat or active.combatant.is_in_high_spirits()):
			context.post("%s is content." % state.get_display_name())
			return false
		active.combatant.vitals.heal(maxf(food.health_restored, 12.0))
		active.combatant.statuses.clear()
		active.spend_time(BodyAnimator.Pose.EAT, 2.5)
		state.grow_closer(food.trust * 0.12 * Tastes.FACTORS[liking] * (1.0 + context.player.nourishment.get_strength(Nourishment.Boost.KINDNESS)))
		if is_treat:
			active.combatant.lift_spirits(TREAT_FACTOR, TREAT_SECONDS)
			context.post("%s is in high spirits. It will fight harder for a while." % state.get_display_name())
	else:
		active.spend_time(BodyAnimator.Pose.CELEBRATE, 1.6)
		var now := Time.get_ticks_msec() * 0.001
		if now >= _next_stroke.get(state, 0.0):
			_next_stroke[state] = now + STROKE_PAUSE
			state.grow_closer(STROKE_BOND)
	context.effects.burst(active.combatant.get_aim_point(), Color(1.0, 0.62, 0.52), 8, 1.2)
	context.post("%s leans into you. Bond %d%%." % [state.get_display_name(), floori(state.bond)])
	changed.emit()
	return true


## What in the player's bag would do this resting companion the most good, or null.
func find_food_for(state: CreatureState) -> ItemDefinition:
	var best: ItemDefinition = null
	var element := state.get_definition().element
	for slot: Inventory.Slot in context.player.inventory.slots:
		if slot.is_empty():
			continue
		var item := Definitions.items[slot.item]
		if item.category != ItemDefinition.Category.FOOD or item.trust <= 0.0 or Tastes.get_liking(element, item) == Tastes.Liking.DISLIKES:
			continue
		# Favourites first, and among those whatever is cheapest.
		if not best or Tastes.get_factor(element, item) > Tastes.get_factor(element, best) \
				or (Tastes.get_liking(element, item) == Tastes.get_liking(element, best) and item.value < best.value):
			best = item
	return best


## Feeds one that is hurt or has fallen, and is not out in the world.
func nurse(state: CreatureState, food: ItemDefinition) -> bool:
	if state.is_egg() or is_out(state) or state.health_share >= 1.0 or not context.player.inventory.remove(food.id, 1):
		return false
	var is_loved := Tastes.get_liking(state.get_definition().element, food) == Tastes.Liking.LOVES
	state.health_share = minf(state.health_share + (NURSING_SHARE_LOVED if is_loved else NURSING_SHARE), 1.0)
	state.grow_closer(food.trust * 0.06)
	context.play(&"eat", context.player.controller.global_position)
	changed.emit()
	return true


func release(state: CreatureState) -> void:
	if is_out(state):
		recall()
	members.erase(state)
	resting.erase(state)
	selected = clampi(selected, 0, maxi(members.size() - 1, 0))
	changed.emit()


## Moves a companion between the travelling party and the settlement.
func swap(state: CreatureState) -> void:
	if state in members:
		if is_out(state):
			recall()
		members.erase(state)
		resting.append(state)
	elif members.size() < PARTY_SIZE:
		resting.erase(state)
		members.append(state)
	else:
		context.post("The party is full.")
	selected = clampi(selected, 0, maxi(members.size() - 1, 0))
	changed.emit()


func share_experience(amount: int) -> void:
	for state: CreatureState in members:
		if state.is_egg():
			continue
		var before := state.level
		if is_out(state):
			state.grow_closer(WIN_BOND)
		# The one that fought learns most, but the others watch and learn too.
		state.gain_experience(amount if is_out(state) else roundi(amount * 0.4))
		if state.level > before:
			context.post("%s reached level %d" % [state.get_display_name(), state.level])
			if is_out(state):
				active.refresh()
				context.effects.burst(active.combatant.get_aim_point(), Color(1.0, 0.9, 0.5), 24, 3.0)
			if can_evolve(state):
				context.post("%s is ready to evolve. Open the companion screen." % state.get_display_name())
	changed.emit()


## Heals and incubates while time passes.
func pass_time(hours: float, is_resting_at_hearth: bool = false) -> void:
	for state: CreatureState in members + resting:
		if state.is_egg():
			state.hatch_hours = maxf(state.hatch_hours - hours, 0.0)
			if not state.is_egg():
				context.post("An egg hatched: %s!" % state.get_definition().display_name)
				context.objectives.notify(&"hatch")
				if context.sounds:
					context.sounds.play(&"bond_success")
				changed.emit()
		elif not is_out(state):
			state.health_share = minf(state.health_share + hours * (1.0 if is_resting_at_hearth else 0.3), 1.0)
		if is_resting_at_hearth and not state.is_egg() and state in members:
			state.grow_closer(REST_BOND)
	if is_resting_at_hearth and is_instance_valid(active):
		active.combatant.vitals.restore()


func to_data() -> Dictionary:
	if is_instance_valid(active) and _active_state.health_share > 0.0:
		_active_state.health_share = active.combatant.vitals.get_health_share()
	return {
		"members": members.map(func(state: CreatureState) -> Dictionary: return state.to_data()),
		"resting": resting.map(func(state: CreatureState) -> Dictionary: return state.to_data()),
		"selected": selected}


func load_data(data: Dictionary) -> void:
	for entry: Dictionary in data["members"]:
		var state := CreatureState.from_data(entry)
		if state:
			members.append(state)
	for entry: Dictionary in data["resting"]:
		var state := CreatureState.from_data(entry)
		if state:
			resting.append(state)
	selected = clampi(data["selected"], 0, maxi(members.size() - 1, 0))
	changed.emit()


func _on_active_fainted(creature: Creature, _killer: Combatant) -> void:
	context.post("%s fainted." % creature.state.get_display_name())
	creature.state.health_share = 0.0
	_forget_active()


func _forget_active() -> void:
	active = null
	_active_state = null
	active_changed.emit()
	changed.emit()
