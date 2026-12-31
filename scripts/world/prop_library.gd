class_name PropLibrary
extends RefCounted
## Loads the meshes for every prop and applies the shared materials.

class PropVariant:
	var mesh: Mesh
	## Turns and scales the mesh as its source file does, with its foot at zero.
	var local: Transform3D
	## Half the width of what is seen, in metres at scale 1.
	var half_width: float = 0.0

## A lighter tuft with fewer blades, for grass some way off.
var distant_grass: Mesh

var _variants: Dictionary[StringName, Array] = {}


func _init(materials: WorldMaterials) -> void:
	for id: StringName in Definitions.props:
		var definition := Definitions.props[id]
		var variants: Array[PropVariant] = []
		for path: String in definition.models:
			var root: Node3D = (load(path) as PackedScene).instantiate()
			for node: Node in root.find_children("*", "MeshInstance3D"):
				var variant := _make_variant(node as MeshInstance3D, root, definition, materials)
				if path.contains("/models/food/"):
					_use_item_materials(variant.mesh, (node as MeshInstance3D).mesh)
				variants.append(variant)
			root.free()
		_variants[id] = variants
	var tuft := PropVariant.new()
	tuft.mesh = _make_grass_mesh(materials.grass, 44, 3)
	_variants[&"grass"] = [tuft] as Array[PropVariant]
	distant_grass = _make_grass_mesh(materials.grass, 15, 1)


func variant_count(id: StringName) -> int:
	return _variants[id].size()


func get_variant(id: StringName, number: int) -> PropVariant:
	var variants := _variants[id]
	return variants[number % variants.size()]


func _make_variant(instance: MeshInstance3D, root: Node3D, definition: PropDefinition,
		materials: WorldMaterials) -> PropVariant:
	var variant := PropVariant.new()
	variant.mesh = instance.mesh.duplicate()
	for surface in variant.mesh.get_surface_count():
		var original := instance.mesh.surface_get_material(surface)
		var shared := materials.find_snowy(StringName(original.resource_name), definition.snow_cover) if original else null
		if shared:
			variant.mesh.surface_set_material(surface, shared)
		elif original is BaseMaterial3D and definition.vein.a > 0.0:
			variant.mesh.surface_set_material(surface, _add_veins(original, definition))
		elif original is BaseMaterial3D:
			variant.mesh.surface_set_material(surface, _adjust(original, definition))

	var place := Transform3D.IDENTITY
	var node: Node3D = instance
	while node != root:
		place = node.transform * place
		node = node.get_parent()
	# Sets of plants are laid out side by side in their file. Keep only the turn
	# and scale, and centre each piece on its own foot.
	place.origin = Vector3.ZERO
	var bounds := place * instance.mesh.get_aabb()
	var center := bounds.get_center()
	place.origin = -Vector3(center.x, bounds.position.y, center.z)
	if instance.name in [&"Tree", &"Bush", &"Crystals"]:
		place.origin = Vector3.ZERO
	variant.local = place
	variant.half_width = (bounds.size.x + bounds.size.z) * 0.25
	return variant


## Food plants are painted like the food itself.
func _use_item_materials(mesh: Mesh, source: Mesh) -> void:
	for surface in mesh.get_surface_count():
		mesh.surface_set_material(surface, ItemMaterials.get_material(source.surface_get_material(surface).resource_name))


func _add_veins(original: BaseMaterial3D, definition: PropDefinition) -> ShaderMaterial:
	var material := WorldMaterials.make_shader_material("seam")
	material.set_shader_parameter(&"albedo", original.albedo_texture)
	material.set_shader_parameter(&"bumps", original.normal_texture)
	material.set_shader_parameter(&"rough", original.roughness_texture)
	material.set_shader_parameter(&"tint", definition.tint)
	material.set_shader_parameter(&"vein", definition.vein)
	return material


func _adjust(original: BaseMaterial3D, definition: PropDefinition) -> BaseMaterial3D:
	var material: BaseMaterial3D = original.duplicate()
	material.albedo_color = definition.tint
	if definition.is_decoration() and definition.id != &"pebbles":
		# Thin leaves let some light through.
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.backlight_enabled = true
		material.backlight = Color(0.25, 0.32, 0.12)
	return material


## A tuft of curved blades of different length. `segments` is how often each bends.
static func _make_grass_mesh(material: Material, blades: int, segments: int) -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var first := 0
	for i in blades:
		var around := random.randf() * TAU
		var root := Vector3(cos(around), 0.0, sin(around)) * sqrt(random.randf()) * 0.58
		var lean := Vector3(cos(around + random.randfn(0.0, 0.9)), 0.0, sin(around + random.randfn(0.0, 0.9)))
		var across := lean.cross(Vector3.UP).normalized()
		var is_seed_head := segments > 1 and random.randf() < 0.07
		var length := random.randf_range(0.20, 0.58) * (1.45 if is_seed_head else 1.0)
		var width := random.randf_range(0.0045, 0.0085) * (0.5 if is_seed_head else 1.0) * (1.0 if segments > 1 else 2.4)
		var bend := random.randf_range(0.10, 0.55) * length
		var shade := random.randf()
		for k in segments + 1:
			var t := float(k) / segments
			var center := root + Vector3.UP * length * (t - 0.16 * t * t * bend / length) + lean * bend * t * t
			var along := (Vector3.UP * length + lean * bend * 2.0 * t).normalized()
			var half := width * (1.0 - t * 0.88) if not is_seed_head or k < segments - 1 else width * 1.9 * (1.4 - t)
			for side: float in [-1.0, 1.0]:
				tool.set_uv(Vector2(side * 0.5 + 0.5, t))
				tool.set_color(Color(shade, 1.0 if is_seed_head and k >= segments - 1 else 0.0, 0.0))
				tool.set_normal((along.cross(across) + across * side * 0.45).normalized())
				tool.set_tangent(Plane(across, 1.0))
				tool.add_vertex(center + across * half * side)
		for k in segments:
			var a := first + k * 2
			for corner: int in [a, a + 1, a + 3, a, a + 3, a + 2]:
				tool.add_index(corner)
		first += (segments + 1) * 2
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	return mesh
