class_name ItemMaterials
extends RefCounted
## Shared materials for item and building models, chosen by surface name.

const TINTED: Array[String] = ["dyed", "gem"]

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
	_materials[&"earth"] = _plain(Color(0.20, 0.13, 0.08), 0.98, 0.0)
	_materials[&"flint"] = _plain(Color(0.20, 0.21, 0.23), 0.42, 0.0)
	_materials[&"iron"] = _plain(Color(0.60, 0.61, 0.63), 0.38, 0.55)
	_materials[&"bronze"] = _plain(Color(0.70, 0.48, 0.24), 0.36, 0.55)
	_materials[&"rust"] = _plain(Color(0.42, 0.18, 0.08), 0.85, 0.15)
	_materials[&"berry"] = _plain(Color(0.78, 0.15, 0.05), 0.22, 0.0)
	_materials[&"leaf"] = _plain(Color(0.20, 0.34, 0.10), 0.6, 0.0)
	_materials[&"char"] = _plain(Color(0.03, 0.028, 0.026), 0.95, 0.0)
	_materials[&"amber"] = _glowing(Color(0.85, 0.42, 0.06), Color(0.5, 0.18, 0.01), 0.35)
	_materials[&"lumen"] = _glowing(Color(0.30, 0.75, 0.82), Color(0.12, 0.62, 0.72), 1.8)
	_materials[&"ember"] = _glowing(Color(0.9, 0.3, 0.06), Color(1.0, 0.28, 0.04), 3.0)
	_materials[&"lamp"] = _glowing(Color(1.0, 0.8, 0.5), Color(1.0, 0.62, 0.26), 3.5)
	var glass := _plain(Color(0.86, 0.93, 0.94, 0.22), 0.05, 0.0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[&"glass"] = glass


static func _get_tinted(name: String, tint: Color) -> Material:
	var key := name + tint.to_html()
	if not _tinted.has(key):
		_tinted[key] = _glowing(tint, tint, 0.9) if name == "gem" else _plain(tint, 0.55, 0.0)
	return _tinted[key]


static func _textured(texture: String, tint: Color, tiling: float) -> ShaderMaterial:
	var material := WorldMaterials.make_shader_material("built")
	material.set_shader_parameter(&"albedo", load("res://assets/textures/building/%s_albedo.jpg" % texture))
	material.set_shader_parameter(&"surface", load("res://assets/textures/building/%s_surface.jpg" % texture))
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
