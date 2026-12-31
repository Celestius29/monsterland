class_name Game
extends Node3D
## One running world. Creates its parts, connects them, and saves them.

signal loading_progressed(share: float)
signal started

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const AUTOSAVE_SECONDS: float = 120.0
## Chunks around the player that must be visible before play begins.
const START_RADIUS: int = 5

var context := GameContext.new()
var save: WorldSave
var settings: Settings
var world := TerrainWorld.new()
var distant := DistantTerrain.new()
var cycle := DayNightCycle.new()
var controller: PlayerController
var ambience := Ambience.new()
var music := MusicDirector.new()
var has_started: bool = false

var _autosave_left: float = AUTOSAVE_SECONDS
var _is_underwater: bool = false


func setup(new_save: WorldSave, new_settings: Settings) -> void:
	save = new_save
	settings = new_settings


func _ready() -> void:
	add_child(world)
	world.setup(save.data["seed"], save.folder, save.get_terrain_version())
	distant.world = world
	add_child(distant)
	add_child(cycle)
	context.is_creative = save.is_creative()
	context.world = world
	context.cycle = cycle
	context.random.randomize()
	context.objectives = Objectives.new(not world.generator.sites.is_empty())
	context.quests = QuestLog.new()
	context.quests.context = context
	context.trading = Trading.new()
	context.trading.context = context
	context.landmarks = Landmarks.new()
	context.landmarks.context = context
	context.sounds = SoundPlayer.new()
	context.effects = CombatEffects.new()
	context.effects.context = context
	context.water = WaterEffects.new()
	context.water.context = context
	context.settlement = Settlement.new()
	context.settlement.context = context
	context.party = CompanionParty.new()
	context.party.context = context
	context.spawner = CreatureSpawner.new()
	context.spawner.context = context
	context.spawner.is_enabled = false
	context.encounter = WardenEncounter.new()
	for part: Node in [context.sounds, context.effects, context.water, context.settlement, context.party, context.spawner, context.landmarks]:
		add_child(part)

	controller = PLAYER_SCENE.instantiate()
	controller.input.capture_mouse_on_start = false
	controller.input.recapture_on_click = false
	controller.collision_mask = PhysicsLayers.SOLID | PhysicsLayers.CREATURES
	controller.water_test = world.is_in_water
	controller.camera_controller.shoulder_offset = 0.55
	controller.camera_controller.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.STRUCTURES
	controller.camera_controller.camera.far = 1600.0
	add_child(controller)
	controller.set_physics_process(false)
	world.focus = controller

	context.player = PlayerCharacter.new()
	add_child(context.player)
	context.player.setup(context, controller)
	add_child(context.encounter)
	context.encounter.setup(context)
	_settle_people()
	ambience.context = context
	add_child(ambience)
	music.context = context
	add_child(music)
	context.objectives.completed.connect(_on_objective_completed)
	cycle.hour_passed.connect(func(_hour: int) -> void:
		world.today = cycle.day_number
		context.party.pass_time(1.0)
		context.spawner.pass_hour())
	cycle.skipped.connect(func(hours: float) -> void:
		world.today = cycle.day_number
		context.settlement.pass_time(hours * cycle.day_length * 60.0 / 24.0)
		for place: SettledPlace in context.places.values():
			for person: Npc in place.people:
				person.settle_now())
	settings.changed.connect(_apply_settings)
	_apply_settings()
	_restore()


func _process(_delta: float) -> void:
	if not has_started:
		var share := minf(world.get_load_progress(START_RADIUS), 1.0)
		loading_progressed.emit(share)
		if share >= 1.0 and world.is_ready_at(controller.global_position):
			_begin()
		return
	var camera := controller.camera_controller.camera
	var is_under := world.is_in_water(camera.global_position)
	if is_under != _is_underwater:
		_is_underwater = is_under
		cycle.set_underwater(is_under, world.get_water_color(camera.global_position))
		context.water.set_underwater(is_under)


func _physics_process(delta: float) -> void:
	if not has_started:
		return
	_autosave_left -= delta
	if _autosave_left <= 0.0:
		save_game()
	if context.player.combatant.is_alive():
		# Wait at the edge of the world rather than fall through it.
		controller.set_physics_process(world.is_ready_at(controller.global_position))
	if controller.global_position.y < -5.0:
		context.player.respawn()


## Writes everything. Returns false, and tells the player, if anything failed.
func save_game() -> bool:
	if not has_started:
		return true
	_autosave_left = AUTOSAVE_SECONDS
	var is_saved := world.storage.save_all()
	is_saved = save.write({
		"time": cycle.time_of_day, "day": cycle.day_number, "next_id": context.ids.next_id,
		"player": context.player.to_data(), "party": context.party.to_data(),
		"settlement": context.settlement.to_data(), "spawner": context.spawner.to_data(), "objectives": context.objectives.to_data(),
		"quests": context.quests.to_data(), "trading": context.trading.to_data(), "landmarks": context.landmarks.to_data(),
		"is_warden_defeated": context.encounter.was_defeated}) == OK and is_saved
	if not is_saved:
		context.post("The world could not be saved. Check your disk space.")
	return is_saved


func _restore() -> void:
	if not save.has_progress():
		var spawn := world.generator.spawn_position
		controller.teleport(spawn + Vector3.UP * 0.6)
		context.player.wear(Appearance.from_data(save.data.get("appearance", {})))
		context.player.start_position = Vector2(spawn.x, spawn.z)
		context.player.respawn_position = spawn + Vector3.UP * 0.6
		for item: StringName in PlayerCharacter.STARTING_ITEMS:
			context.player.inventory.add(item, PlayerCharacter.STARTING_ITEMS[item])
		if context.is_creative:
			context.objectives.skip_lessons()
		return
	context.ids.next_id = save.data["next_id"]
	cycle.time_of_day = save.data["time"]
	cycle.day_number = save.data["day"]
	world.today = cycle.day_number
	context.settlement.load_data(save.data["settlement"])
	context.party.load_data(save.data["party"])
	context.spawner.load_data(save.data.get("spawner", {}))
	context.objectives.load_data(save.data["objectives"])
	context.encounter.was_defeated = save.data["is_warden_defeated"]
	context.quests.load_data(save.data.get("quests", {}))
	context.trading.load_data(save.data.get("trading", {}))
	context.landmarks.load_data(save.data.get("landmarks", {}))
	context.player.load_data(save.data["player"])


## Builds the camp and the hamlet, and brings their people in.
func _settle_people() -> void:
	context.guide = Guide.new()
	add_child(context.guide)
	context.guide.setup(context)
	for id: StringName in world.generator.sites:
		var place := SettledPlace.new()
		add_child(place)
		place.setup(context, world.generator.sites[id])
		context.places[id] = place
	if context.places.has(TerrainGenerator.CAMP):
		context.starters = Starters.new()
		add_child(context.starters)
		context.starters.setup(context, context.places[TerrainGenerator.CAMP])


func _begin() -> void:
	has_started = true
	for place: SettledPlace in context.places.values():
		for person: Npc in place.people:
			person.settle_now()
	if context.starters:
		context.starters.gather()
	controller.set_physics_process(true)
	context.spawner.is_enabled = true
	started.emit()
	if context.is_creative:
		context.post(KeyBindings.fill_in("Creative world. Press {jump} twice to fly. Everything there is lies in your bag, on {inventory}."))


func _apply_settings() -> void:
	world.view_distance = settings.view_distance
	var camera := controller.camera_controller
	camera.mouse_sensitivity = settings.mouse_sensitivity
	camera.invert_y = settings.invert_y
	controller.input.is_sprint_toggled = settings.is_sprint_toggled
	camera.camera.fov = settings.field_of_view
	cycle.set_quality(settings.quality)


func _on_objective_completed(objective: ObjectiveDefinition) -> void:
	context.post("Done: %s" % objective.title)
	context.sounds.play(&"objective", -4.0)
	context.player.progress.gain_experience(objective.experience)
	for item: StringName in objective.rewards:
		context.player.collect(item, objective.rewards[item])
