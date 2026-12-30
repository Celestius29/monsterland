class_name WorldMaterials
extends RefCounted
## Builds the materials shared by all terrain, plants and water.

const FOLIAGE_TINTS: Dictionary[StringName, Color] = {
	&"broadleaf": Color(0.98, 1.0, 0.86), &"pine": Color(1.25, 1.2, 1.05)}

var ground: ShaderMaterial
var distant_ground: ShaderMaterial
var water: ShaderMaterial
var distant_water: ShaderMaterial
var grass: ShaderMaterial

var _by_name: Dictionary[StringName, Material] = {}


func _init() -> void:
	ground = _make_ground()
	distant_ground = ground.duplicate()
	distant_ground.set_shader_parameter(&"is_distant", true)

	water = make_shader_material("water")
	water.set_shader_parameter(&"ripples", make_noise_texture(0.018, 4, true))
	distant_water = water.duplicate()
	distant_water.set_shader_parameter(&"is_distant", true)

	grass = make_shader_material("grass")
	grass.set_shader_parameter(&"card", load("res://assets/textures/foliage/grass.png"))

	for kind: StringName in [&"broadleaf", &"pine"]:
		var bark := make_shader_material("bark")
		bark.set_shader_parameter(&"albedo", load("res://assets/textures/bark/%s_albedo.jpg" % kind))
		bark.set_shader_parameter(&"surface", load("res://assets/textures/bark/%s_surface.jpg" % kind))
		_by_name[&"bark_" + kind] = bark
		var leaf := make_shader_material("foliage")
		leaf.set_shader_parameter(&"card", load("res://assets/textures/foliage/%s.png" % kind))
		leaf.set_shader_parameter(&"tint", FOLIAGE_TINTS[kind])
		_by_name[&"leaf_" + kind] = leaf
	_by_name[&"cactus"] = _plain(Color(0.22, 0.34, 0.15), 0.7)
	_by_name[&"berry"] = _plain(Color(0.75, 0.16, 0.05), 0.25)
	var lumen := _plain(Color(0.30, 0.75, 0.82), 0.12)
	lumen.emission_enabled = true
	lumen.emission = Color(0.12, 0.62, 0.72)
	lumen.emission_energy_multiplier = 1.6
	lumen.rim_enabled = true
	_by_name[&"lumen"] = lumen


## Returns null for materials that came with a model and should be kept.
func find(material_name: StringName) -> Material:
	return _by_name.get(material_name)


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
		Vector3(0.90, 1.05, 0.60), Vector3(0.86, 0.92, 0.66), Vector3(1, 0.95, 0.88),
		Vector3(0.70, 0.84, 1.02), Vector3(1.05, 1, 0.92), Vector3(1, 1, 1.02),
		Vector3(1.25, 1.02, 0.62), Vector3(1, 1, 1)]))
	return material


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
