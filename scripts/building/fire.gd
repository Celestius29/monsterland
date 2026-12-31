class_name Fire
extends Node3D
## Flames and the light they throw. Burns in hearths and furnaces, and at the end of a torch.

const LIGHT_RANGE: float = 13.0

var light: OmniLight3D
var flames: MeshInstance3D
var sparks: GPUParticles3D

var _energy: float = 0.0
var _time: float = randf() * 100.0


## Zero `size` gives light without flames, and zero `energy` flames without light.
static func create(size: float, energy: float, color: Color, flames_at: Vector3, light_at: Vector3) -> Fire:
	var fire := Fire.new()
	if size > 0.0:
		fire.flames = _make_flames()
		fire.flames.scale = Vector3.ONE * size
		fire.flames.position = flames_at
		fire.add_child(fire.flames)
		fire.sparks = _make_sparks(size)
		fire.sparks.position = flames_at
		fire.add_child(fire.sparks)
	if energy > 0.0:
		fire.light = OmniLight3D.new()
		fire.light.light_color = color
		fire.light.light_energy = energy
		fire.light.omni_range = LIGHT_RANGE
		fire.light.omni_attenuation = 1.3
		fire.light.position = light_at
		fire.light.shadow_enabled = true
		fire.light.distance_fade_enabled = true
		fire.light.distance_fade_begin = 40.0
		fire.add_child(fire.light)
	fire._energy = energy
	return fire


func _ready() -> void:
	# A lamp behind glass burns steadily.
	set_process(light != null and flames != null)


func set_burning(is_burning: bool) -> void:
	visible = is_burning
	if sparks:
		sparks.emitting = is_burning


func _process(delta: float) -> void:
	_time += delta
	light.light_energy = _energy * (1.0 + 0.07 * sin(_time * 9.1) + 0.05 * sin(_time * 14.7 + 1.3) + 0.04 * sin(_time * 23.3))


static func _make_flames() -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.86, 1.05)
	quad.center_offset = Vector3(0.0, 0.42, 0.0)
	quad.material = WorldMaterials.make_shader_material("flame")
	var card := MeshInstance3D.new()
	card.mesh = quad
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.visibility_range_end = 90.0
	return card


static func _make_sparks(size: float) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.16 * size
	process.direction = Vector3.UP
	process.spread = 22.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 1.3
	process.gravity = Vector3(0, 0.5, 0)
	process.turbulence_enabled = true
	process.turbulence_noise_strength = 0.8
	process.turbulence_noise_scale = 2.0
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1, 0.62, 0.22, 1), Color(1, 0.28, 0.05, 0.9), Color(0.5, 0.06, 0.01, 0)])
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	process.color_ramp = fade
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(2.0, 2.0, 2.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.011, 0.011)
	quad.material = material
	var particles := GPUParticles3D.new()
	particles.process_material = process
	particles.draw_pass_1 = quad
	particles.amount = maxi(3, roundi(12.0 * size))
	particles.lifetime = 1.3
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_range_end = 25.0
	return particles
