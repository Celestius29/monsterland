class_name CreatureMaterials
extends RefCounted
## Shared materials for every body, found by the name each surface was given by the
## sculpting tools. Individual differences are per-instance shader parameters, so
## hundreds of creatures still use the same few materials.

## Layers of fur by how closely a creature is seen.
enum Coat { BARE, SPARSE, FULL }

const LAYERS: Dictionary[Coat, int] = {Coat.BARE: 0, Coat.SPARSE: 4, Coat.FULL: 12}

static var _skins: Dictionary[Coat, ShaderMaterial] = {}
static var _others: Dictionary[StringName, Material] = {}


static func get_skin(coat: Coat) -> ShaderMaterial:
	if not _skins.has(coat):
		var skin := WorldMaterials.make_shader_material("creature_skin")
		var previous: ShaderMaterial = skin
		for i in LAYERS[coat]:
			var fur := WorldMaterials.make_shader_material("creature_fur")
			fur.set_shader_parameter(&"strands", _load("strands"))
			fur.set_shader_parameter(&"layer", (i + 1.0) / LAYERS[coat])
			previous.next_pass = fur
			previous = fur
		_skins[coat] = skin
	return _skins[coat]


static func get_other(kind: StringName) -> Material:
	if _others.is_empty():
		_make_others()
	return _others.get(kind)


## Assigns materials by surface name. `mesh` is the shared, imported mesh.
static func apply(instance: MeshInstance3D, coat: Coat) -> void:
	for surface in instance.mesh.get_surface_count():
		var kind := StringName(instance.mesh.surface_get_material(surface).resource_name)
		instance.set_surface_override_material(surface, get_skin(coat) if kind == &"skin" else get_other(kind))


static func _load(texture: String) -> Texture2D:
	return load("res://assets/textures/creatures/%s.png" % texture)


static func _make(kind: StringName, shader: String, parameters: Dictionary[StringName, Variant] = {}) -> void:
	var material := WorldMaterials.make_shader_material(shader)
	for key: StringName in parameters:
		material.set_shader_parameter(key, parameters[key])
	_others[kind] = material


static func _make_others() -> void:
	_make(&"eye", "creature_eye")
	_make(&"lid", "creature_skin", {&"detail_scale": 240.0, &"base_roughness": 0.35})
	_make(&"horn", "creature_skin", {&"detail_scale": 34.0, &"base_roughness": 0.34, &"scatter": 0.0})
	_make(&"hide", "creature_skin", {&"detail_scale": 42.0, &"base_roughness": 0.66, &"bumpiness": 1.2})
	_make(&"wet", "creature_wet", {&"scales": _load("scales")})
	_make(&"fin", "creature_fin")
	_make(&"crystal", "creature_crystal")
	_make(&"glow", "creature_glow")
	_make(&"veil", "creature_veil")
	_make(&"slime", "creature_slime")
	_make(&"hair", "creature_card", {&"shape": _load("hair")})
	_make(&"feather", "creature_card", {&"shape": _load("feather"), &"relief": _load("feather_normal"),
			&"relief_depth": 0.8, &"base_roughness": 0.52, &"shine": 0.35, &"stretch": 0.3, &"light_through": 0.2, &"looseness": 0.25})
	for kind: StringName in [&"frond", &"leaf"]:
		_make(kind, "creature_card", {&"shape": _load("frond"), &"is_colored": true, &"base_roughness": 0.7, &"shine": 0.2,
				&"stretch": 0.0, &"light_through": 0.6, &"looseness": 0.5})
	_make(&"stone", "creature_solid", {&"albedo": load("res://assets/textures/terrain/rock_albedo.jpg"),
			&"surface": load("res://assets/textures/terrain/rock_surface.jpg"), &"texture_scale": 2.2, &"moss": 0.8})
	_make(&"basalt", "creature_solid", {&"albedo": load("res://assets/textures/terrain/rock_albedo.jpg"),
			&"surface": load("res://assets/textures/terrain/rock_surface.jpg"), &"texture_scale": 2.2})
	_make(&"bark", "creature_solid", {&"albedo": load("res://assets/textures/bark/broadleaf_albedo.jpg"),
			&"surface": load("res://assets/textures/bark/broadleaf_surface.jpg"), &"texture_scale": 3.4})
	_make(&"cloth", "cloth", {&"weave": load("res://assets/textures/building/linen_surface.jpg"),
			&"weave_color": load("res://assets/textures/building/linen_albedo.jpg")})
