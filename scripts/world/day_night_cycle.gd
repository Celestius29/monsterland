class_name DayNightCycle
extends Node3D
## Sun, moon, sky, fog and exposure through the day.

signal hour_passed(hour: int)
## Time jumped ahead, by this many hours.
signal skipped(hours: float)

const FOG_DENSITY: float = 0.00105

@export_range(1.0, 120.0, 1.0, "suffix:min") var day_length: float = 36.0
@export_range(0.0, 24.0, 0.01, "suffix:h") var time_of_day: float = 8.5
@export var day_number: int = 1
## How fast time runs. The first lessons slow it down, so a new traveller sees the hamlet awake.
var pace: float = 1.0

var environment := Environment.new()

var _sun := DirectionalLight3D.new()
var _moon := DirectionalLight3D.new()
var _sky_material: ShaderMaterial
var _has_volumetric_fog: bool = true
var _is_underwater: bool = false
var _water_color: Color


func _ready() -> void:
	for light: DirectionalLight3D in [_sun, _moon]:
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 150.0
		light.directional_shadow_split_1 = 0.06
		light.directional_shadow_split_2 = 0.18
		light.directional_shadow_split_3 = 0.45
		light.directional_shadow_blend_splits = true
		light.shadow_normal_bias = 1.6
		light.light_angular_distance = 0.6
		light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
		add_child(light)
	_moon.light_color = Color(0.55, 0.68, 1.0)
	_moon.light_volumetric_fog_energy = 0.4
	_setup_environment()
	_apply()


func _process(delta: float) -> void:
	var before := int(time_of_day)
	time_of_day += delta * pace * 24.0 / (day_length * 60.0)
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
	skipped.emit(hours)


func is_night() -> bool:
	return time_of_day < 5.6 or time_of_day > 19.6


func set_quality(quality: Settings.Quality) -> void:
	environment.ssil_enabled = quality == Settings.Quality.HIGH
	environment.ssao_enabled = quality != Settings.Quality.LOW
	environment.volumetric_fog_enabled = quality != Settings.Quality.LOW
	_has_volumetric_fog = environment.volumetric_fog_enabled
	# Measured: a 6144 map looked the same and cost a third of the frame rate.
	RenderingServer.directional_shadow_atlas_set_size(2048 if quality == Settings.Quality.LOW else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality([
			RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
			RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][quality])
	RenderingServer.global_shader_parameter_set(&"reflection_steps", [0, 14, 24][quality])


## Fills the view with the water's own colour. See TerrainWorld.get_water_color().
func set_underwater(is_underwater: bool, color: Color = Color.WHITE) -> void:
	_is_underwater = is_underwater
	_water_color = color
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = lerpf(0.26, 0.09, sqrt(color.a)) if is_underwater else FOG_DENSITY
	environment.fog_sky_affect = 1.0 if is_underwater else 0.0
	environment.fog_aerial_perspective = 0.0 if is_underwater else 0.55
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
	environment.ambient_light_sky_contribution = 0.62
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.3
	environment.ssao_enabled = true
	environment.ssao_radius = 1.6
	environment.ssao_intensity = 2.4
	environment.ssil_enabled = true
	environment.ssil_intensity = 1.2
	environment.glow_enabled = true
	environment.glow_intensity = 0.42
	environment.glow_bloom = 0.02
	environment.glow_hdr_threshold = 1.3
	environment.fog_enabled = true
	environment.fog_density = FOG_DENSITY
	environment.fog_aerial_perspective = 0.55
	environment.fog_sky_affect = 0.0
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_length = 110.0
	environment.volumetric_fog_detail_spread = 1.6
	# Fog that mostly scatters forwards shows shafts of light when looking at the sun.
	environment.volumetric_fog_anisotropy = 0.62
	environment.volumetric_fog_ambient_inject = 0.10
	environment.volumetric_fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.04
	var node := WorldEnvironment.new()
	node.environment = environment
	add_child(node)


func _apply() -> void:
	var to_sun := get_sun_direction()
	_sky_material.set_shader_parameter(&"sun_direction", to_sun)
	_point_light(_sun, to_sun)
	_point_light(_moon, -to_sun)
	var height := to_sun.y
	var day := smoothstep(-0.10, 0.22, height)
	RenderingServer.global_shader_parameter_set(&"daylight", day)
	# How close the sun is to the horizon, seen from either side.
	var low := smoothstep(-0.16, 0.03, height) * (1.0 - smoothstep(0.10, 0.48, height))
	var is_morning := time_of_day < 12.0

	var strength := smoothstep(-0.02, 0.20, height)
	_sun.light_energy = lerpf(2.1, 2.9, smoothstep(0.1, 0.7, height)) * strength
	var low_color := Color(1.0, 0.62, 0.38) if is_morning else Color(1.0, 0.48, 0.22)
	_sun.light_color = low_color.lerp(Color(1.0, 0.94, 0.85), smoothstep(0.02, 0.46, height))
	_sun.visible = strength > 0.0
	_sun.light_volumetric_fog_energy = lerpf(1.0, 1.25, low)
	_moon.light_energy = 0.55 * smoothstep(0.02, 0.2, -height)
	_moon.visible = _moon.light_energy > 0.0

	# Haze takes the colour of the light around it, and mist gathers before noon.
	var haze := Color(0.026, 0.038, 0.066).lerp(Color(0.56, 0.66, 0.78), day)
	environment.fog_light_color = haze.lerp(Color(0.80, 0.62, 0.52) if is_morning else Color(0.78, 0.48, 0.34), low * 0.55)
	environment.fog_sun_scatter = lerpf(0.10, 0.32, low) * day
	if _is_underwater:
		environment.fog_light_color = _water_color * lerpf(0.10, 1.15, day)
		environment.fog_sun_scatter = 0.12 * day
	var mist := smoothstep(4.0, 6.5, time_of_day) * (1.0 - smoothstep(7.5, 10.5, time_of_day))
	environment.volumetric_fog_density = lerpf(0.0045, 0.0032, day) + low * 0.0008 + mist * 0.0058
	environment.ambient_light_color = Color(0.20, 0.27, 0.42).lerp(Color(0.62, 0.62, 0.56), day).lerp(Color(0.72, 0.54, 0.46), low * 0.5)
	environment.ambient_light_energy = lerpf(9.0, 0.95, day)


func _point_light(light: DirectionalLight3D, toward: Vector3) -> void:
	light.basis = Basis.looking_at(-toward, Vector3.UP if absf(toward.y) < 0.99 else Vector3.RIGHT)
