class_name DayNightCycle
extends Node3D
## Sun, moon, sky, fog and exposure through the day.

signal hour_passed(hour: int)

@export_range(1.0, 120.0, 1.0, "suffix:min") var day_length: float = 24.0
@export_range(0.0, 24.0, 0.01, "suffix:h") var time_of_day: float = 8.5
@export var day_number: int = 1

var environment := Environment.new()

var _sun := DirectionalLight3D.new()
var _moon := DirectionalLight3D.new()
var _sky_material: ShaderMaterial
var _has_volumetric_fog: bool = true


func _ready() -> void:
	for light: DirectionalLight3D in [_sun, _moon]:
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 150.0
		light.directional_shadow_split_1 = 0.06
		light.directional_shadow_split_2 = 0.18
		light.directional_shadow_split_3 = 0.45
		light.directional_shadow_blend_splits = true
		light.shadow_normal_bias = 1.6
		light.light_angular_distance = 0.5
		light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		add_child(light)
	_moon.light_color = Color(0.55, 0.68, 1.0)
	_moon.light_volumetric_fog_energy = 0.4
	_setup_environment()
	_apply()


func _process(delta: float) -> void:
	var before := int(time_of_day)
	time_of_day += delta * 24.0 / (day_length * 60.0)
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day_number += 1
	if int(time_of_day) != before:
		hour_passed.emit(int(time_of_day))
	_apply()


## Jumps ahead, for example while sleeping.
func skip(hours: float) -> void:
	time_of_day += hours
	if time_of_day >= 24.0:
		time_of_day -= 24.0
		day_number += 1
	_apply()


func is_night() -> bool:
	return time_of_day < 5.6 or time_of_day > 19.6


func set_quality(quality: Settings.Quality) -> void:
	environment.ssil_enabled = quality == Settings.Quality.HIGH
	environment.ssao_enabled = quality != Settings.Quality.LOW
	environment.volumetric_fog_enabled = quality != Settings.Quality.LOW
	_has_volumetric_fog = environment.volumetric_fog_enabled


func set_underwater(is_underwater: bool) -> void:
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = 0.11 if is_underwater else 0.0011
	environment.fog_sky_affect = 1.0 if is_underwater else 0.0
	environment.volumetric_fog_enabled = _has_volumetric_fog and not is_underwater


## Points from the ground towards the sun.
func get_sun_direction() -> Vector3:
	var angle := (time_of_day - 6.0) / 12.0 * PI
	return Vector3(cos(angle), sin(angle), 0.42).normalized()


func _setup_environment() -> void:
	_sky_material = WorldMaterials.make_shader_material("sky")
	_sky_material.set_shader_parameter(&"cloud_noise", WorldMaterials.make_noise_texture(0.008, 6, false))
	var sky := Sky.new()
	sky.sky_material = _sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.25
	environment.ssao_enabled = true
	environment.ssao_radius = 1.4
	environment.ssao_intensity = 2.2
	environment.ssil_enabled = true
	environment.glow_enabled = true
	environment.glow_intensity = 0.55
	environment.glow_bloom = 0.04
	environment.fog_enabled = true
	environment.fog_density = 0.0011
	environment.fog_aerial_perspective = 0.75
	environment.fog_sun_scatter = 0.12
	environment.fog_sky_affect = 0.0
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0045
	environment.volumetric_fog_length = 90.0
	environment.volumetric_fog_ambient_inject = 0.15
	environment.volumetric_fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.12
	var node := WorldEnvironment.new()
	node.environment = environment
	add_child(node)


func _apply() -> void:
	var to_sun := get_sun_direction()
	_sky_material.set_shader_parameter(&"sun_direction", to_sun)
	_point_light(_sun, to_sun)
	_point_light(_moon, -to_sun)
	var height := to_sun.y
	var strength := smoothstep(-0.02, 0.24, height)
	_sun.light_energy = 2.5 * strength
	_sun.light_color = Color(1.0, 0.50, 0.24).lerp(Color(1.0, 0.95, 0.87), smoothstep(0.02, 0.42, height))
	_sun.visible = strength > 0.0
	_moon.light_energy = 0.42 * smoothstep(0.02, 0.2, -height)
	_moon.visible = _moon.light_energy > 0.0
	var day := smoothstep(-0.10, 0.22, height)
	environment.fog_light_color = Color(0.030, 0.042, 0.075).lerp(Color(0.60, 0.70, 0.82), day)
	environment.ambient_light_energy = lerpf(3.6, 1.0, day)
	environment.volumetric_fog_density = lerpf(0.006, 0.0035, day)


func _point_light(light: DirectionalLight3D, toward: Vector3) -> void:
	light.basis = Basis.looking_at(-toward, Vector3.UP if absf(toward.y) < 0.99 else Vector3.RIGHT)
