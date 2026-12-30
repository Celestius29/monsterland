class_name CreatureMaterials
extends RefCounted
## Shared materials for every body. Individual differences are per-instance shader
## parameters, so hundreds of creatures still use the same few materials.

const FUR_LAYERS: int = 10

static var _skin: ShaderMaterial
static var _skin_without_fur: ShaderMaterial
static var _others: Dictionary[StringName, Material] = {}


static func get_skin(with_fur: bool) -> ShaderMaterial:
	if not _skin:
		_skin_without_fur = WorldMaterials.make_shader_material("creature_skin")
		_skin = _skin_without_fur.duplicate()
		var previous: ShaderMaterial = _skin
		for i in FUR_LAYERS:
			var fur := WorldMaterials.make_shader_material("creature_fur")
			fur.set_shader_parameter(&"layer", (i + 1.0) / FUR_LAYERS)
			previous.next_pass = fur
			previous = fur
	return _skin if with_fur else _skin_without_fur


static func get_other(kind: StringName) -> Material:
	if _others.is_empty():
		var eye := StandardMaterial3D.new()
		eye.vertex_color_use_as_albedo = true
		eye.roughness = 0.06
		eye.clearcoat_enabled = true
		_others[&"eye"] = eye
		var horn := WorldMaterials.make_shader_material("creature_skin")
		horn.set_shader_parameter(&"detail_scale", 34.0)
		horn.set_shader_parameter(&"base_roughness", 0.38)
		_others[&"horn"] = horn
		var cloth := WorldMaterials.make_shader_material("cloth")
		cloth.set_shader_parameter(&"weave", load("res://assets/textures/building/linen_surface.jpg"))
		cloth.set_shader_parameter(&"weave_color", load("res://assets/textures/building/linen_albedo.jpg"))
		_others[&"cloth"] = cloth
		_others[&"glow"] = WorldMaterials.make_shader_material("creature_glow")
	return _others.get(kind)


## Assigns materials by surface name. `mesh` is the shared, imported mesh.
static func apply(instance: MeshInstance3D, with_fur: bool) -> void:
	for surface in instance.mesh.get_surface_count():
		var kind := StringName(instance.mesh.surface_get_material(surface).resource_name)
		instance.set_surface_override_material(surface,
				get_skin(with_fur) if kind == &"skin" else get_other(kind))
