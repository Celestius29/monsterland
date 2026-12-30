class_name WardenEncounter
extends Node3D
## The arena, its altar and the boss fight.

signal started(warden: Creature)
signal ended(was_won: bool)

const OFFERING: StringName = &"lumen_shard"
const OFFERING_AMOUNT: int = 5
const WARDEN_LEVEL: int = 14

var context: GameContext
var warden: Creature
var was_defeated: bool = false

var _altar := StaticBody3D.new()


func setup(new_context: GameContext) -> void:
	context = new_context
	position = context.world.generator.shrine_position
	_build_model("altar", Vector3.ZERO, 0.0, _altar, 0.75, 1.0)
	_altar.set_meta(&"station", &"altar")
	for i in 8:
		var angle := i * TAU / 8.0 + 0.2
		var at := Vector3(cos(angle), 0, sin(angle)) * (TerrainGenerator.SHRINE_RADIUS - 1.0)
		_build_model("shrine_pillar", at, -angle, StaticBody3D.new(), 0.62, 4.6)
	var light := OmniLight3D.new()
	light.position.y = 1.8
	light.light_color = Color(0.45, 0.85, 1.0)
	light.light_energy = 2.0
	light.omni_range = 11.0
	add_child(light)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(warden):
		return
	var player := context.player
	var distance := player.controller.global_position.distance_to(global_position)
	if not player.combatant.is_alive() or distance > WardenBrain.ARENA_LIMIT:
		context.post("The Warden sinks back into the stone.")
		warden.queue_free()
		_end(false)


func is_active() -> bool:
	return is_instance_valid(warden)


func get_prompt() -> String:
	if is_active():
		return ""
	return "Offer %d lumen shards to wake the Warden" % OFFERING_AMOUNT


func challenge() -> void:
	if is_active():
		return
	if not context.player.inventory.remove(OFFERING, OFFERING_AMOUNT):
		context.post("The altar wants %d lumen shards." % OFFERING_AMOUNT)
		return
	var brain := WardenBrain.new()
	brain.arena_center = global_position
	warden = context.spawner.spawn(&"hollow_warden", WARDEN_LEVEL, global_position + Vector3(0, 0.5, -7.0), brain)
	warden.state.size = 1.0
	warden.fainted.connect(_on_warden_fainted)
	context.play(&"warden_roar", warden.global_position, 1.0, 8.0)
	context.effects.shock_wave(warden.global_position, 14.0, Color(0.45, 0.85, 1.0), 1.4)
	started.emit(warden)


func _on_warden_fainted(_creature: Creature, _killer: Combatant) -> void:
	was_defeated = true
	context.objectives.notify(&"warden")
	context.post("The Hollow Warden has fallen. The valley breathes again.")
	_end(true)


func _end(was_won: bool) -> void:
	warden = null
	ended.emit(was_won)


func _build_model(model: String, at: Vector3, turn: float, body: StaticBody3D, radius: float, height: float) -> void:
	var scene: Node3D = (load("res://assets/models/items/%s.glb" % model) as PackedScene).instantiate()
	ItemMaterials.apply(scene)
	body.collision_layer = PhysicsLayers.STRUCTURES
	body.collision_mask = 0
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = height * 0.5
	body.add_child(scene)
	body.add_child(collider)
	body.position = at
	body.rotation.y = turn
	add_child(body)
