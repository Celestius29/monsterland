class_name PropLibrary
extends RefCounted
## Loads the meshes for every prop and applies the shared materials.

class PropVariant:
	var mesh: Mesh
	## Turns and scales the mesh as its source file does, with its foot at zero.
	var local: Transform3D

var _variants: Dictionary[StringName, Array] = {}


func _init(materials: WorldMaterials) -> void:
	for id: StringName in Definitions.props:
		var definition := Definitions.props[id]
		var variants: Array[PropVariant] = []
		for path: String in definition.models:
			var root: Node3D = (load(path) as PackedScene).instantiate()
			for node: Node in root.find_children("*", "MeshInstance3D"):
				variants.append(_make_variant(node as MeshInstance3D, root, definition, materials))
			root.free()
		_variants[id] = variants
	var tuft := PropVariant.new()
	tuft.mesh = _make_grass_mesh(materials.grass)
	_variants[&"grass"] = [tuft] as Array[PropVariant]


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
		var shared := materials.find(StringName(original.resource_name)) if original else null
		if shared:
			variant.mesh.surface_set_material(surface, shared)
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
	return variant


func _adjust(original: BaseMaterial3D, definition: PropDefinition) -> BaseMaterial3D:
	var material: BaseMaterial3D = original.duplicate()
	material.albedo_color = definition.tint
	if definition.is_decoration() and definition.id != &"pebbles":
		# Thin leaves let some light through.
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.backlight_enabled = true
		material.backlight = Color(0.25, 0.32, 0.12)
	return material


## Three crossed cards, slightly fanned out.
static func _make_grass_mesh(material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var turn := Basis(Vector3.UP, i * PI / 3.0)
		var corners := [Vector3(-0.5, 0, 0.04), Vector3(0.5, 0, 0.04), Vector3(0.5, 0.62, -0.10), Vector3(-0.5, 0.62, -0.10)]
		var uvs := [Vector2(0.01, 1), Vector2(0.99, 1), Vector2(0.99, 0), Vector2(0.01, 0)]
		for corner: int in [0, 2, 1, 0, 3, 2]:
			tool.set_uv(uvs[corner])
			tool.set_normal(Vector3.UP)
			tool.add_vertex(turn * corners[corner])
	var mesh := tool.commit()
	mesh.surface_set_material(0, material)
	return mesh
