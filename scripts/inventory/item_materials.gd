class_name ItemMaterials
extends RefCounted
## Shared materials for item and building models, chosen by surface name.

const TINTED: Array[String] = ["dyed", "gem", "cloth", "paint"]

static var _materials: Dictionary[StringName, Material] = {}
static var _tinted: Dictionary[String, Material] = {}


## `tint` colours the parts of a shared model that are made to be coloured.
static func apply(model: Node, tint: Color = Color.WHITE) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		for surface in instance.mesh.get_surface_count():
			var original := instance.mesh.surface_get_material(surface)
			var material := get_material(StringName(original.resource_name)) if original else null
			if original and original.resource_name in TINTED:
				material = _get_tinted(original.resource_name, tint)
			if material:
				instance.set_surface_override_material(surface, material)


## Bounds of all meshes, in the space of `model`.
static func get_bounds(model: Node3D) -> AABB:
	var bounds := AABB()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var place := Transform3D.IDENTITY
		var current := node as Node3D
		while current != model:
			place = current.transform * place
			current = current.get_parent()
		var part := place * (node as MeshInstance3D).get_aabb()
		bounds = part if bounds.size == Vector3.ZERO else bounds.merge(part)
	return bounds


static func get_material(name: StringName) -> Material:
	if _materials.is_empty():
		_build()
	return _materials.get(name)


static func _build() -> void:
	_materials[&"timber"] = _textured("timber", Color(1.05, 0.98, 0.9), 0.5)
	_materials[&"bark"] = _textured("timber", Color(0.55, 0.46, 0.38), 0.7)
	_materials[&"endgrain"] = _textured("timber", Color(1.45, 1.25, 1.0), 1.2)
	_materials[&"masonry"] = _textured("stone", Color(1.0, 0.98, 0.95), 0.5)
	_materials[&"stone"] = _textured("stone", Color(0.95, 0.95, 0.96), 0.8)
	_materials[&"thatch"] = _textured("thatch", Color(1.1, 1.0, 0.82), 0.6)
	_materials[&"straw"] = _textured("thatch", Color(1.25, 1.12, 0.8), 1.4)
	_materials[&"leather"] = _textured("leather", Color(1.0, 0.9, 0.8), 2.0)
	_materials[&"plaster"] = _textured("plaster", Color(1.0, 0.98, 0.94), 0.45)
	_materials[&"rock"] = _textured("rock", Color(1.0, 1.0, 1.0), 0.55, "terrain")
	_materials[&"linen"] = _textured("linen", Color(1.0, 0.96, 0.88), 1.6)
	_materials[&"canvas"] = _textured("linen", Color(0.86, 0.80, 0.66), 1.1)
	_materials[&"sacking"] = _textured("sacking", Color(1.0, 0.92, 0.78), 1.6)
	_materials[&"clay"] = _plain(Color(0.46, 0.25, 0.15), 0.78, 0.0)
	_materials[&"stew"] = _plain(Color(0.36, 0.17, 0.05), 0.25, 0.0)
	_materials[&"water_dark"] = _plain(Color(0.02, 0.035, 0.04), 0.05, 0.0)
	var pane := _glowing(Color(0.10, 0.12, 0.13), Color(1.0, 0.62, 0.26), 0.0)
	pane.roughness = 0.12
	_materials[&"window"] = pane
	_materials[&"earth"] = _plain(Color(0.20, 0.13, 0.08), 0.98, 0.0)
	_materials[&"flint"] = _plain(Color(0.20, 0.21, 0.23), 0.42, 0.0)
	_materials[&"iron"] = _plain(Color(0.60, 0.61, 0.63), 0.38, 0.55)
	_materials[&"bronze"] = _plain(Color(0.70, 0.48, 0.24), 0.36, 0.55)
	_materials[&"rust"] = _plain(Color(0.42, 0.18, 0.08), 0.85, 0.15)
	_materials[&"berry"] = _plain(Color(0.78, 0.15, 0.05), 0.22, 0.0)
	_materials[&"leaf"] = _plain(Color(0.20, 0.34, 0.10), 0.6, 0.0)
	_materials[&"coal"] = _plain(Color(0.030, 0.030, 0.034), 0.34, 0.0)
	_materials[&"ash"] = _plain(Color(0.24, 0.23, 0.22), 1.0, 0.0)
	_materials[&"char"] = _plain(Color(0.03, 0.028, 0.026), 0.95, 0.0)
	_materials[&"amber"] = _glowing(Color(0.85, 0.42, 0.06), Color(0.5, 0.18, 0.01), 0.35)
	_materials[&"lumen"] = _glowing(Color(0.30, 0.75, 0.82), Color(0.12, 0.62, 0.72), 1.8)
	_materials[&"ember"] = _glowing(Color(0.9, 0.3, 0.06), Color(1.0, 0.28, 0.04), 3.0)
	_materials[&"lamp"] = _glowing(Color(1.0, 0.8, 0.5), Color(1.0, 0.62, 0.26), 3.5)
	var glass := _plain(Color(0.50, 0.58, 0.60, 0.10), 0.05, 0.0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[&"glass"] = glass
	_build_food()


## Food and food plants carry their colour in the vertices. These say how it takes the light.
static func _build_food() -> void:
	# Name to roughness, depth of the fine bumps, and how much light shows through.
	var skins := {
		"produce": Vector3(0.55, 0.35, 0.15), "glossy": Vector3(0.16, 0.08, 0.15), "sheen": Vector3(0.36, 0.25, 0.10),
		"rough": Vector3(0.88, 0.6, 0.0), "wet": Vector3(0.14, 0.3, 0.10), "bloom": Vector3(0.48, 0.1, 0.1),
		"baked": Vector3(0.74, 0.8, 0.0), "glazed": Vector3(0.24, 0.4, 0.0), "broth": Vector3(0.10, 0.12, 0.0),
		"syrup": Vector3(0.06, 0.0, 0.12), "syrup_wax": Vector3(0.34, 0.5, 0.15), "liquid": Vector3(0.12, 0.0, 0.2),
		"frosty": Vector3(0.52, 0.7, 0.35), "cloth_plain": Vector3(0.95, 0.7, 0.0)}
	var bumps := NoiseTexture2D.new()
	bumps.noise = FastNoiseLite.new()
	(bumps.noise as FastNoiseLite).frequency = 0.05
	bumps.seamless = true
	bumps.as_normal_map = true
	bumps.width = 256
	bumps.height = 256
	for name: String in skins:
		var skin: Vector3 = skins[name]
		var material := _plain(Color.WHITE, skin.x, 0.0)
		if skin.y > 0.0:
			material.normal_enabled = true
			material.normal_texture = bumps
			material.normal_scale = skin.y
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * 9.0
		if skin.z > 0.0:
			material.backlight_enabled = true
			material.backlight = Color.WHITE * skin.z
		_materials[StringName(name)] = material
	var glows := {"hot_broth": 0.10, "storm_broth": 0.22, "glowcap": 0.55, "ember_soft": 1.6, "storm_glow": 1.4}
	for name: String in glows:
		var material := _plain(Color.WHITE, 0.25, 0.0)
		material.emission_enabled = true
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission = Color.WHITE
		material.emission_energy_multiplier = glows[name]
		_materials[StringName(name)] = material
	for name: String in ["leafy", "glossy_leaf", "wet_leaf", "frost_glow", "fin"]:
		var leaf := WorldMaterials.make_shader_material("crop")
		match name:
			"glossy_leaf", "wet_leaf", "fin":
				leaf.set_shader_parameter(&"roughness", 0.30)
				leaf.set_shader_parameter(&"specular", 0.5)
			"frost_glow":
				leaf.set_shader_parameter(&"glow", 0.22)
				leaf.set_shader_parameter(&"light_through", Vector3(0.8, 0.9, 1.0))
		_materials[StringName(name)] = leaf


static func _get_tinted(name: String, tint: Color) -> Material:
	var key := name + tint.to_html()
	if not _tinted.has(key):
		match name:
			"gem":
				_tinted[key] = _glowing(tint, tint, 0.9)
			"cloth":
				_tinted[key] = _textured("linen", tint * 2.0, 1.6)
			"paint":
				_tinted[key] = _textured("timber", tint * 2.1, 0.5)
			_:
				_tinted[key] = _plain(tint, 0.55, 0.0)
	return _tinted[key]


## Lights every window, or puts the lamps behind them out. From 0 to 1.
static func set_window_light(strength: float) -> void:
	(get_material(&"window") as StandardMaterial3D).emission_energy_multiplier = strength * 1.6


static func _textured(texture: String, tint: Color, tiling: float, folder: String = "building") -> ShaderMaterial:
	var material := WorldMaterials.make_shader_material("built")
	material.set_shader_parameter(&"albedo", load("res://assets/textures/%s/%s_albedo.jpg" % [folder, texture]))
	material.set_shader_parameter(&"surface", load("res://assets/textures/%s/%s_surface.jpg" % [folder, texture]))
	material.set_shader_parameter(&"tint", tint)
	material.set_shader_parameter(&"tiling", tiling)
	return material


static func _plain(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.vertex_color_use_as_albedo = true
	material.roughness = roughness
	material.metallic = metallic
	return material


static func _glowing(color: Color, light: Color, energy: float) -> StandardMaterial3D:
	var material := _plain(color, 0.2, 0.0)
	material.emission_enabled = true
	material.emission = light
	material.emission_energy_multiplier = energy
	return material
