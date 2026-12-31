class_name WorldMaterials
extends RefCounted
## Builds the materials shared by all terrain, plants and water.

const LEAVES: Array[StringName] = [&"broadleaf", &"birch", &"fir", &"pine", &"acacia", &"palm"]
## Name in the tree models to texture, colour and moss.
const BARKS: Dictionary[StringName, Array] = {
	&"broadleaf": ["broadleaf", Color(1.05, 1.02, 0.96), 0.55],
	&"birch": ["birch", Color(0.92, 0.92, 0.92), 0.12],
	&"pine": ["pine", Color(0.95, 0.92, 0.90), 0.2],
	&"redpine": ["pine", Color(1.30, 0.98, 0.82), 0.0],
	&"acacia": ["brown", Color(0.95, 0.82, 0.66), 0.0],
	&"palm": ["brown", Color(1.15, 1.05, 0.90), 0.0],
	&"dead": ["brown", Color(1.35, 1.32, 1.28), 0.0]}

var ground: ShaderMaterial
var distant_ground: ShaderMaterial
var water: ShaderMaterial
var brook: ShaderMaterial
var distant_water: ShaderMaterial
var grass: ShaderMaterial

var _by_name: Dictionary[StringName, Material] = {}


func _init() -> void:
	ground = _make_ground()
	distant_ground = ground.duplicate()
	distant_ground.set_shader_parameter(&"is_distant", true)

	water = make_shader_material("water")
	water.set_shader_parameter(&"ripples", make_noise_texture(0.018, 4, true))
	water.set_shader_parameter(&"lace", _make_lace())
	brook = make_shader_material("brook")
	for texture: StringName in [&"ripples", &"lace"]:
		brook.set_shader_parameter(texture, water.get_shader_parameter(texture))
	distant_water = water.duplicate()
	distant_water.set_shader_parameter(&"is_distant", true)

	grass = make_shader_material("grass")

	for kind: StringName in BARKS:
		var bark := make_shader_material("bark")
		bark.set_shader_parameter(&"albedo", load("res://assets/textures/bark/%s_albedo.jpg" % BARKS[kind][0]))
		bark.set_shader_parameter(&"surface", load("res://assets/textures/bark/%s_surface.jpg" % BARKS[kind][0]))
		bark.set_shader_parameter(&"tint", BARKS[kind][1])
		bark.set_shader_parameter(&"moss", BARKS[kind][2])
		_by_name[&"bark_" + kind] = bark
	for kind: StringName in LEAVES:
		var leaf := make_shader_material("foliage")
		leaf.set_shader_parameter(&"card", load("res://assets/textures/foliage/%s.png" % kind))
		leaf.set_shader_parameter(&"card_normal", load("res://assets/textures/foliage/%s_normal.png" % kind))
		_by_name[&"leaf_" + kind] = leaf
	var cactus := _plain(Color(0.115, 0.165, 0.075), 0.6)
	cactus.normal_enabled = true
	cactus.normal_texture = make_noise_texture(0.09, 3, true)
	cactus.normal_scale = 0.7
	cactus.uv1_scale = Vector3(1, 2, 1)
	cactus.rim_enabled = true
	cactus.rim = 0.5
	cactus.rim_tint = 0.4
	_by_name[&"cactus"] = cactus
	_by_name[&"berry"] = _plain(Color(0.52, 0.10, 0.035), 0.22)
	# Clear stone, lit from within, brightest where it is thinnest.
	var lumen := make_shader_material("lumen")
	_by_name[&"lumen"] = lumen


## Returns null for materials that came with a model and should be kept.
func find(material_name: StringName) -> Material:
	return _by_name.get(material_name)


## The same leaves with snow lying on them.
func find_snowy(material_name: StringName, cover: float) -> Material:
	var material: ShaderMaterial = find(material_name) as ShaderMaterial
	if cover <= 0.0 or not material or not String(material_name).begins_with("leaf_"):
		return find(material_name)
	var key := StringName("%s_snow_%d" % [material_name, roundi(cover * 100.0)])
	if not _by_name.has(key):
		var snowy: ShaderMaterial = material.duplicate()
		snowy.set_shader_parameter(&"snow_cover", cover)
		_by_name[key] = snowy
	return _by_name[key]


func _make_ground() -> ShaderMaterial:
	var material := make_shader_material("terrain")
	for kind: String in ["albedo", "surface"]:
		var layers: Array[Image] = []
		for name: String in TerrainMaterial.TEXTURE_NAMES:
			var texture: Texture2D = load("res://assets/textures/terrain/%s_%s.jpg" % [name, kind])
			var image := texture.get_image()
			image.convert(Image.FORMAT_RGB8)
			image.generate_mipmaps()
			layers.append(image)
		var array := Texture2DArray.new()
		array.create_from_images(layers)
		material.set_shader_parameter(StringName(kind + "_layers"), array)
	material.set_shader_parameter(&"variation", make_noise_texture(0.012, 4, false))
	material.set_shader_parameter(&"sea_level", float(ChunkData.SEA_LEVEL))
	# The scans are photographed bare, so living ground gets a push towards green.
	material.set_shader_parameter(&"tints", PackedVector3Array([
		Vector3(0.90, 1.05, 0.60), Vector3(0.86, 0.92, 0.66), Vector3(0.84, 0.80, 0.74),
		Vector3(0.86, 0.90, 0.95), Vector3(0.98, 0.95, 0.88), Vector3(0.80, 0.83, 0.88),
		Vector3(1.0, 0.92, 0.70), Vector3(1, 1, 1)]))
	material.set_shader_parameter(&"living", PackedFloat32Array([0.72, 0.10, 0, 0, 0, 0, 0.62, 0]))
	return material


## A web of bright lines around dark cells.
static func _make_lace() -> NoiseTexture2D:
	var texture := make_noise_texture(0.020, 2, false)
	var noise := texture.noise as FastNoiseLite
	noise.noise_type = FastNoiseLite.TYPE_CELLULAR
	noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.domain_warp_enabled = true
	noise.domain_warp_amplitude = 14.0
	noise.domain_warp_frequency = 0.02
	texture.invert = true
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	ramp.colors = PackedColorArray([Color.BLACK, Color(0.10, 0.10, 0.10), Color.WHITE])
	texture.color_ramp = ramp
	return texture


static func make_shader_material(name: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/%s.gdshader" % name)
	return material


static func _plain(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


static func make_noise_texture(frequency: float, octaves: int, as_normal: bool) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var texture := NoiseTexture2D.new()
	texture.width = 512
	texture.height = 512
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.as_normal_map = as_normal
	texture.bump_strength = 5.0
	texture.noise = noise
	return texture
