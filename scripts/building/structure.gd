class_name Structure
extends StaticBody3D
## One placed building piece.

var id: int
var definition: BuildPieceDefinition
## Part of a settlement: the player can use it, but not take it down.
var is_kept: bool = false
## What a chest holds, or null for everything else.
var contents: Inventory

const CHEST_SLOTS: int = 24


static func create(new_id: int, piece: BuildPieceDefinition, place: Transform3D) -> Structure:
	var structure := Structure.new()
	structure.id = new_id
	structure.definition = piece
	structure.name = "Structure_%d" % new_id
	structure.transform = place
	structure.collision_layer = PhysicsLayers.STRUCTURES
	structure.collision_mask = 0
	if piece.station == &"chest":
		structure.contents = Inventory.new(CHEST_SLOTS)
	structure.add_child(make_model(piece))
	for i in piece.box_centers.size():
		var shape := BoxShape3D.new()
		shape.size = piece.box_sizes[i]
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = get_box_transform(piece, i)
		structure.add_child(collider)
	if piece.light_energy > 0.0:
		var light := OmniLight3D.new()
		light.light_color = piece.light_color
		light.light_energy = piece.light_energy
		light.omni_range = 13.0
		light.omni_attenuation = 1.3
		light.position = piece.light_offset
		light.shadow_enabled = true
		light.distance_fade_enabled = true
		light.distance_fade_begin = 40.0
		structure.add_child(light)
	if piece.flames > 0.0:
		var flames := _make_flames()
		flames.scale = Vector3.ONE * piece.flames
		structure.add_child(flames)
	return structure


static func make_model(piece: BuildPieceDefinition) -> Node3D:
	var model: Node3D = (load(piece.model) as PackedScene).instantiate()
	ItemMaterials.apply(model, piece.tint)
	return model


static func get_box_transform(piece: BuildPieceDefinition, index: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(piece.box_tilts[index])), piece.box_centers[index])


static func _make_flames() -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.2
	process.direction = Vector3.UP
	process.spread = 12.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 1.2
	process.gravity = Vector3(0, 0.8, 0)
	process.scale_min = 0.5
	process.scale_max = 1.2
	var shrink := CurveTexture.new()
	shrink.curve = Curve.new()
	shrink.curve.add_point(Vector2(0, 0.5))
	shrink.curve.add_point(Vector2(0.25, 1.0))
	shrink.curve.add_point(Vector2(1, 0))
	process.scale_curve = shrink
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1, 0.75, 0.3, 0.8), Color(1, 0.3, 0.05, 0.5), Color(0.3, 0.05, 0.02, 0.0)])
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	process.color_ramp = fade
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	puff.gradient = Gradient.new()
	puff.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = puff
	material.albedo_color = Color(2.0, 1.6, 1.4)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.32, 0.42)
	quad.material = material
	var flames := GPUParticles3D.new()
	flames.process_material = process
	flames.draw_pass_1 = quad
	flames.amount = 40
	flames.lifetime = 0.8
	flames.position.y = 0.22
	flames.visibility_range_end = 60.0
	return flames
