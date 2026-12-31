class_name WaterEffects
extends Node3D
## What happens when something touches the water: rings, droplets and their sounds.
## Also what drifts about below the surface.

## How many rings the water shader follows. The oldest makes way for a new one.
const TOUCH_COUNT: int = 8
const TOUCH_LIFE: float = 3.2
const LOOK_PAUSE: float = 0.1
const REACH: float = 34.0
## A body this far under no longer stirs the surface.
const FULL_DEPTH: float = 0.7
const EMITTERS: int = 6
const FISH_PAUSE := Vector2(2.5, 7.0)
const DROPLET := Color(0.86, 0.93, 0.95, 0.62)
const BUBBLE := Color(0.80, 0.95, 0.96, 0.45)

## One body that is, or was, in the water.
class Wader:
	var is_wet: bool = false
	var last_touch: Vector3 = Vector3.INF

var context: GameContext
## Place (x, z), age and strength of each ring.
var touches: Array[Vector4] = []

var _waders: Dictionary[int, Wader] = {}
var _emitters: Array[GPUParticles3D] = []
var _next_emitter: int = 0
var _until_look: float = 0.0
var _until_fish: float = 3.0
var _motes := GPUParticles3D.new()
var _bubbles := GPUParticles3D.new()


func _ready() -> void:
	for i in TOUCH_COUNT:
		touches.append(Vector4(0, 0, 100, 0))
		_send_touch(i)
	for i in EMITTERS:
		_emitters.append(_make_droplets())
	_setup_motes()
	_setup_bubbles()


func _process(delta: float) -> void:
	for i in TOUCH_COUNT:
		if touches[i].z < TOUCH_LIFE:
			touches[i].z += delta
			_send_touch(i)
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_PAUSE
		_look_for_waders()
	_until_fish -= delta
	if _until_fish <= 0.0:
		_until_fish = randf_range(FISH_PAUSE.x, FISH_PAUSE.y)
		_let_fish_rise()


## Starts a ring. Strength 1 is what a walking person makes.
func touch(at: Vector3, strength: float) -> void:
	var oldest := 0
	for i in TOUCH_COUNT:
		if touches[i].z > touches[oldest].z:
			oldest = i
	touches[oldest] = Vector4(at.x, at.z, 0.0, strength)
	_send_touch(oldest)


## Something breaks the surface at a point on it. Strength 1 is a person jumping in.
func splash(at: Vector3, strength: float, is_heard: bool = true) -> void:
	touch(at, clampf(0.5 + strength, 0.5, 1.8))
	throw_droplets(at, strength)
	if is_heard:
		context.play(&"splash", at, clampf(1.35 - strength * 0.4, 0.75, 1.5), clampf(-16.0 + strength * 14.0, -18.0, 2.0))


func throw_droplets(at: Vector3, strength: float) -> void:
	var emitter := _emitters[_next_emitter]
	_next_emitter = (_next_emitter + 1) % EMITTERS
	var process := emitter.process_material as ParticleProcessMaterial
	process.initial_velocity_min = 0.8 + strength * 1.0
	process.initial_velocity_max = 1.6 + strength * 3.0
	process.emission_ring_radius = 0.12 + strength * 0.22
	emitter.amount_ratio = clampf(0.15 + strength * 0.7, 0.1, 1.0)
	emitter.global_position = at
	emitter.restart()


## Follows the camera, so there is always something drifting past below the surface.
func set_underwater(is_under: bool) -> void:
	_motes.emitting = is_under
	_motes.visible = is_under


func _send_touch(i: int) -> void:
	RenderingServer.global_shader_parameter_set(StringName("water_touch_%d" % i), touches[i])


func _look_for_waders() -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var from := camera.global_position
	_motes.global_position = from
	for combatant: Combatant in get_tree().get_nodes_in_group(Combatant.GROUP):
		var body := combatant.body
		if not is_instance_valid(body) or body.global_position.distance_to(from) > REACH:
			_waders.erase(combatant.get_instance_id())
			continue
		_follow(combatant, body)
	if is_instance_valid(context.player):
		var mouth := context.player.controller.global_position + Vector3.UP * 1.55
		_bubbles.global_position = mouth
		_bubbles.emitting = context.world.is_in_water(mouth + Vector3.UP * 0.1)


func _follow(combatant: Combatant, body: CharacterBody3D) -> void:
	var at := body.global_position
	var tall := combatant.aim_height * 1.6
	var surface := ChunkBuild.WATER_HEIGHT
	var is_wet := context.world.has_water(at.x, at.z) and context.world.is_in_water(at + Vector3.UP * 0.02)
	if not is_wet:
		surface = context.world.get_brook_level(at.x, at.z)
		is_wet = not is_nan(surface) and at.y < surface
	is_wet = is_wet and surface - at.y > 0.04 and surface - at.y < tall + FULL_DEPTH
	var id := combatant.get_instance_id()
	if not _waders.has(id):
		_waders[id] = Wader.new()
		# Whoever is first seen standing in water has not just fallen in.
		_waders[id].is_wet = is_wet
	var wader := _waders[id]
	var size := clampf(tall / 1.7, 0.25, 1.6)
	if is_wet and not wader.is_wet and body.velocity.y < -2.0:
		var strength := clampf(-body.velocity.y * 0.11, 0.2, 1.3) * size
		# The player's own sounds are made where the player moves.
		splash(Vector3(at.x, surface, at.z), strength, not body is PlayerController)
		wader.last_touch = at
	wader.is_wet = is_wet
	if not is_wet:
		return
	var speed := Vector2(body.velocity.x, body.velocity.z).length()
	if speed > 0.5 and wader.last_touch.distance_to(at) > lerpf(0.55, 1.3, clampf(speed / 7.0, 0.0, 1.0)):
		wader.last_touch = at
		var strength := size * clampf(0.35 + speed * 0.12, 0.4, 1.1)
		touch(at, strength)
		if speed > 2.4:
			throw_droplets(Vector3(at.x, surface, at.z), strength * 0.35)


## Now and then a fish takes something from the surface.
func _let_fish_rise() -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	var angle := randf() * TAU
	var distance := randf_range(6.0, 26.0)
	var at := camera.global_position + Vector3(cos(angle), 0, sin(angle)) * distance
	var top := context.world.ground_height(at.x, at.z) if context.world.has_water(at.x, at.z) else NAN
	if is_nan(top) or ChunkBuild.WATER_HEIGHT - top < 0.8:
		return
	at.y = ChunkBuild.WATER_HEIGHT
	touch(at, 0.55)
	throw_droplets(at, 0.02)
	context.play(&"far_drip", at, randf_range(0.6, 0.8), -10.0)


func _make_droplets() -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 34.0
	process.gravity = Vector3(0, -9.8, 0)
	process.scale_min = 0.25
	process.scale_max = 0.95
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_height = 0.05
	process.emission_ring_inner_radius = 0.0
	particles.process_material = process
	particles.draw_pass_1 = CombatEffects.make_spark(DROPLET, false)
	particles.amount = 46
	particles.lifetime = 0.75
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles


func _setup_motes() -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(7, 4, 7)
	process.gravity = Vector3(0.02, -0.01, 0.03)
	process.initial_velocity_max = 0.08
	process.spread = 180.0
	process.scale_min = 0.12
	process.scale_max = 0.4
	_motes.process_material = process
	_motes.draw_pass_1 = CombatEffects.make_spark(Color(0.75, 0.88, 0.80, 0.35), false)
	_motes.amount = 160
	_motes.lifetime = 9.0
	_motes.preprocess = 6.0
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_motes)
	set_underwater(false)


func _setup_bubbles() -> void:
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 25.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 0.7
	process.gravity = Vector3(0, 0.9, 0)
	process.scale_min = 0.3
	process.scale_max = 1.0
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.4
	_bubbles.process_material = process
	_bubbles.draw_pass_1 = CombatEffects.make_spark(BUBBLE, false)
	_bubbles.amount = 18
	_bubbles.lifetime = 1.6
	_bubbles.emitting = false
	_bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubbles)
