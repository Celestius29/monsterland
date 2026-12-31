class_name PlayerCharacter
extends Node
## Everything about the player beyond moving around: health, belongings, level,
## and what happens on death.

signal collected(item: ItemDefinition, amount: int)
signal selection_changed(index: int)
signal coins_changed
signal downed
signal respawned

const SPRINT_COST: float = 9.0
const STAMINA_REGENERATION: float = 22.0
## After being hurt, nothing else hurts for this long.
const GRACE_SECONDS: float = 0.45
const STARTING_ITEMS: Dictionary[StringName, int] = {&"wooden_club": 1, &"sunberry": 3, &"bond_charm": 2}

var context: GameContext
var controller: PlayerController
var combatant: Combatant
var inventory := Inventory.new()
var progress := PlayerProgress.new()
var actions: PlayerActions
var fighting: PlayerFighting
var appearance := FacePresets.make_default()
var hand_view := HandView.new()
## Where the player first woke. The land gets wilder away from here.
var start_position: Vector2
var respawn_position: Vector3
var selected: int = 0
var coins: int = 0
## The creature chosen at the keeper's camp, or empty.
var starter: StringName
## What the last meal still does.
var nourishment := Nourishment.new()
## How often each dish has turned out well.
var cooked: Dictionary[StringName, int] = {}
## Recipes learned from people, notes and by trying, by item.
var learned: Array[StringName] = []

var _held: ItemDefinition
var _comfort_check_left: float = 0.0


func setup(new_context: GameContext, new_controller: PlayerController) -> void:
	context = new_context
	controller = new_controller
	name = "PlayerCharacter"
	combatant = Combatant.create(controller)
	combatant.team = Combatant.Team.PLAYER
	combatant.aim_height = 1.25
	combatant.radius = 0.35
	combatant.died.connect(_on_died)
	combatant.hit_taken.connect(_on_hit_taken)
	combatant.afflicted.connect(func(status: StatusDefinition) -> void:
		context.post("%s. %s" % [status.display_name, status.description]))
	combatant.vitals.is_endless = context.is_creative
	inventory.is_endless = context.is_creative
	controller.can_fly = context.is_creative
	apply_level(true)
	progress.leveled_up.connect(_on_leveled_up)
	controller.landed.connect(_on_landed)
	controller.input.hotbar_requested.connect(select)
	inventory.changed.connect(_update_held_item)
	_setup_hand_view()
	actions = PlayerActions.new()
	fighting = PlayerFighting.new()
	actions.setup(context, self)
	fighting.setup(context, self)
	add_child(actions)
	add_child(fighting)
	var sounds := PlayerSounds.new()
	sounds.setup(context, self)
	add_child(sounds)
	combatant.grace = GRACE_SECONDS
	nourishment.changed.connect(_on_nourishment_changed)
	_update_held_item()


func _physics_process(delta: float) -> void:
	var vitals := combatant.vitals
	_comfort_check_left -= delta
	if _comfort_check_left <= 0.0:
		_comfort_check_left = 1.0
		vitals.health_regeneration = 0.35 + context.settlement.get_comfort(controller.global_position) * 0.04 \
				+ nourishment.get_strength(Nourishment.Boost.MENDING)
	nourishment.update(delta)
	vitals.update(delta)
	controller.speed_factor = combatant.statuses.get_speed_factor() * (1.0 + nourishment.get_strength(Nourishment.Boost.SWIFTNESS))
	if controller.is_sprinting and controller.is_moving():
		vitals.use_stamina(minf(SPRINT_COST * delta, vitals.stamina))
	if vitals.stamina < 1.0:
		controller.is_sprint_allowed = false
	elif vitals.stamina > 25.0:
		controller.is_sprint_allowed = true
	_guide_hands()
	for hand: HeldItem in [controller.model.held_item, hand_view.held_item]:
		if hand.fire and hand.fire.visible == controller.is_swimming:
			hand.fire.set_burning(not controller.is_swimming)


## The hands seen in first person do what the body does.
func _guide_hands() -> void:
	var model := controller.model
	hand_view.is_guarding = fighting.is_guarding
	hand_view.is_ready = fighting.is_threatened()
	hand_view.speed = controller.get_horizontal_velocity().length() if controller.is_on_floor() else 0.0
	hand_view.bow_draw = model.animator.pose.bow_draw
	hand_view.aim_pitch = model.aim_pitch
	hand_view.reach_for = model.reach_for


func get_selected_item() -> ItemDefinition:
	var slot := inventory.slots[selected]
	return null if slot.is_empty() else Definitions.items[slot.item]


func select(index: int) -> void:
	selected = clampi(index, 0, Inventory.HOTBAR_SIZE - 1)
	_update_held_item()
	selection_changed.emit(selected)


## Adds items to the inventory. What does not fit is lost, and the player is told.
func collect(item: StringName, amount: int) -> void:
	var left := inventory.add(item, amount)
	if left > 0:
		context.post("Your bag is full.")
	if left < amount:
		collected.emit(Definitions.items[item], amount - left)
		context.play(&"pickup", controller.global_position, 1.0, -8.0)
		context.objectives.notify(StringName("collect:" + item), amount - left)


func earn(amount: int) -> void:
	if amount > 0:
		coins += amount
		context.play(&"coins", controller.global_position, 1.0, -8.0)
		context.post("+%d coins" % amount)
		coins_changed.emit()


func spend(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	context.play(&"coins", controller.global_position, 0.9, -8.0)
	coins_changed.emit()
	return true


func knows(recipe: StringName) -> bool:
	if recipe in learned:
		return true
	if Definitions.recipes.has(recipe):
		return Definitions.recipes[recipe].discovery == RecipeDefinition.Discovery.KNOWN
	return not Definitions.items[recipe].is_secret


## How practised a cook the player is, from 0 to 5.
func get_cooking_skill() -> int:
	return mini(cooked.size() / 3, 5)


func learn(recipe: StringName) -> void:
	if knows(recipe):
		return
	learned.append(recipe)
	context.post("Recipe learned: %s" % Definitions.items[recipe].display_name)
	context.objectives.notify(&"learned")


func apply_level(should_restore: bool = false) -> void:
	combatant.attack = progress.get_attack()
	combatant.defence = progress.get_defence()
	combatant.vitals.max_stamina = progress.get_max_stamina()
	combatant.vitals.set_max_health(progress.get_max_health())
	if should_restore:
		combatant.vitals.restore()


## Changes how the player looks.
func wear(look: Appearance) -> void:
	appearance = look
	controller.model.show_person(look)
	hand_view.show_person(look)
	controller.camera_controller.eye_height = clampf(controller.model.body.get_eye_height(), 1.45, 1.75)


func respawn() -> void:
	fighting.cancel()
	controller.model.animator.pose.is_asleep = false
	controller.teleport(respawn_position)
	combatant.vitals.restore()
	combatant.statuses.clear()
	controller.set_physics_process(true)
	respawned.emit()


## For someone who cannot get out of where they are. Keeps everything but the place.
## Returns false, and says why, in the middle of a fight.
func return_to_safety() -> bool:
	if is_hunted():
		context.post("Not while something is hunting you.")
		return false
	fighting.cancel()
	context.party.recall()
	controller.velocity = Vector3.ZERO
	controller.teleport(respawn_position)
	return true


func is_hunted() -> bool:
	return combatant.get_enemies_within(18.0).any(func(enemy: Combatant) -> bool:
		var creature := enemy.body as Creature
		return creature != null and creature.brain.target == combatant)


func to_data() -> Dictionary:
	return {
		"position": controller.global_position, "yaw": controller.camera_controller.yaw,
		"health_share": combatant.vitals.get_health_share(), "respawn": respawn_position,
		"nourishment": nourishment.to_data(), "cooked": cooked,
		"start": start_position, "selected": selected, "coins": coins, "starter": starter, "learned": learned,
		"inventory": inventory.to_data(), "progress": progress.to_data(), "appearance": appearance.to_data()}


func load_data(data: Dictionary) -> void:
	progress.load_data(data["progress"])
	wear(Appearance.from_data(data.get("appearance", {})))
	apply_level()
	combatant.vitals.health = maxf(data["health_share"], 0.2) * combatant.vitals.max_health
	start_position = data["start"]
	respawn_position = data["respawn"]
	coins = maxi(data.get("coins", 0), 0)
	starter = StringName(data.get("starter", ""))
	for recipe: Variant in data.get("learned", []):
		if Definitions.items.has(StringName(recipe)):
			learned.append(StringName(recipe))
	nourishment.load_data(data.get("nourishment", []))
	var dishes: Dictionary = data.get("cooked", {})
	for dish: Variant in dishes:
		if Definitions.recipes.has(StringName(dish)):
			cooked[StringName(dish)] = int(dishes[dish])
	controller.teleport(data["position"] if data["health_share"] > 0.0 else respawn_position)
	controller.camera_controller.yaw = data["yaw"]
	inventory.load_data(data["inventory"])
	select(data["selected"])


func _on_nourishment_changed() -> void:
	combatant.vitals.stamina_regeneration = STAMINA_REGENERATION * (1.0 + nourishment.get_strength(Nourishment.Boost.VIGOUR))
	combatant.defence_factor = 1.0 + nourishment.get_strength(Nourishment.Boost.WARDING)
	combatant.resistances.clear()
	for portion: Nourishment.Portion in nourishment.get_portions():
		if portion.item.boost == Nourishment.Boost.RESISTANCE:
			combatant.resistances[portion.item.resists] = nourishment.get_strength(Nourishment.Boost.RESISTANCE, portion.item.resists)


## Whether the player holds something that burns. Water puts it out while they swim.
func is_carrying_light() -> bool:
	return controller.model.held_item.fire != null and not controller.is_swimming


func _update_held_item() -> void:
	# The inventory changes often, but the item in hand rarely does.
	var item := get_selected_item()
	if item != _held:
		_held = item
		if fighting and fighting.is_busy():
			fighting.cancel()
		controller.model.show_item(item)
		hand_view.show_item(item)
	selection_changed.emit(selected)


func _setup_hand_view() -> void:
	var camera := controller.camera_controller
	camera.camera.add_child(hand_view)
	hand_view.visible = camera.mode == CameraController.Mode.FIRST_PERSON
	camera.mode_changed.connect(func(mode: CameraController.Mode) -> void:
		hand_view.visible = mode == CameraController.Mode.FIRST_PERSON)
	controller.model.acted.connect(hand_view.follow)


## Long falls hurt, but never kill from high health.
func _on_landed(impact_speed: float) -> void:
	controller.model.press_down(clampf(impact_speed * 0.16, 0.4, 3.0))
	if impact_speed > 9.0 and not fighting.is_busy():
		var crouch := PersonAction.create(&"Jump_Land", 0.05, 0.75, 0.45)
		crouch.fade_in = 0.05
		controller.model.act(crouch)
	if impact_speed > 17.0:
		combatant.vitals.damage((impact_speed - 17.0) * 5.0)
		context.play(&"hurt", controller.global_position)


func _on_hit_taken(_amount: float, hit: Hit) -> void:
	controller.velocity += hit.push * 0.5
	context.play(&"hurt", controller.global_position, 1.0, -4.0)


func _on_died(_killer: Combatant) -> void:
	controller.set_physics_process(false)
	controller.velocity = Vector3.ZERO
	fighting.cancel()
	var fall := PersonAction.create(&"Death01", 0.0, 2.35, 1.9)
	fall.is_whole = true
	fall.is_held = true
	controller.model.act(fall)
	controller.model.animator.pose.is_asleep = true
	controller.model.set_motion(Vector3.ZERO, false, false, false, 0.0, 0.0)
	context.party.recall()
	downed.emit()


func _on_leveled_up(level: int) -> void:
	apply_level(true)
	context.post("Level %d. You feel stronger." % level)
	context.effects.burst(combatant.get_aim_point(), Color(1.0, 0.85, 0.45), 40, 4.0)
	if context.sounds:
		context.sounds.play(&"level_up")
