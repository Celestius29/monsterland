class_name CombatEffects
extends Node3D
## Visual side of combat and work: shots, sparks, shock waves and numbers.

static var _soft_dot: GradientTexture2D

var context: GameContext


func launch(ability: AbilityDefinition, source: Combatant, from: Vector3, direction: Vector3, is_silent: bool = false) -> Projectile:
	var shot := Projectile.new()
	shot.velocity = direction.normalized() * ability.projectile_speed
	shot.ability = ability
	shot.element = ability.element
	shot.favour = Surroundings.get_favour(ability, context, source.body)
	shot.source = source
	shot.lifetime = ability.reach * 1.6 / ability.projectile_speed
	shot.effects = self
	_add_glow(shot, Elements.get_color(ability.element), 0.11)
	add_child(shot)
	shot.global_position = from
	if not is_silent:
		context.play(StringName("cast_" + Elements.get_key(ability.element)), from, 1.0, -4.0)
	return shot


## Throws a bond charm in an arc that passes through `aim`.
func throw_charm(source: Combatant, from: Vector3, aim: Vector3, on_hit: Callable) -> void:
	var charm := Projectile.new()
	charm.gravity = 14.0
	var flight := maxf(from.distance_to(aim) / 19.0, 0.05)
	charm.velocity = (aim - from) / flight + Vector3.UP * charm.gravity * flight * 0.5
	charm.source = source
	charm.effects = self
	charm.on_hit = on_hit
	var model: Node3D = (load("res://assets/models/items/bond_charm.glb") as PackedScene).instantiate()
	ItemMaterials.apply(model)
	charm.add_child(model)
	charm.create_tween().set_loops().tween_property(model, "rotation:y", TAU, 0.35).as_relative()
	add_child(charm)
	charm.global_position = from
	context.play(&"charm_throw", from)


func burst(at: Vector3, color: Color, count: int = 16, speed: float = 3.5, is_glowing: bool = true) -> void:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 180.0
	process.initial_velocity_min = speed * 0.4
	process.initial_velocity_max = speed
	process.gravity = Vector3(0, -6, 0)
	process.scale_min = 0.4
	process.scale_max = 1.1
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.15
	var curve := CurveTexture.new()
	curve.curve = Curve.new()
	curve.curve.add_point(Vector2(0, 1))
	curve.curve.add_point(Vector2(1, 0))
	process.scale_curve = curve
	particles.process_material = process
	particles.draw_pass_1 = make_spark(color, is_glowing)
	particles.amount = count
	particles.lifetime = 0.7
	particles.one_shot = true
	particles.explosiveness = 0.95
	add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## What a blow throws off: sparks or chips along its way, and a short flash.
func show_impact(at: Vector3, way: Vector3, strength: float, is_edged: bool) -> void:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.direction = (way + Vector3.UP * 0.5).normalized()
	process.spread = 38.0
	process.initial_velocity_min = 1.5 + strength
	process.initial_velocity_max = 4.0 + strength * 2.0
	process.gravity = Vector3(0, -9, 0)
	process.scale_min = 0.25
	process.scale_max = 0.7
	particles.process_material = process
	particles.draw_pass_1 = make_spark(Color(1.0, 0.88, 0.62) if is_edged else Color(0.72, 0.64, 0.50), is_edged)
	particles.amount = clampi(roundi(8.0 + strength * 6.0), 6, 26)
	particles.lifetime = 0.35
	particles.one_shot = true
	particles.explosiveness = 1.0
	add_child(particles)
	particles.global_position = at
	particles.emitting = true
	particles.finished.connect(particles.queue_free)
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.86, 0.62)
	flash.light_energy = 0.8 * strength
	flash.omni_range = 2.4
	add_child(flash)
	flash.global_position = at - way * 0.2
	var tween := flash.create_tween()
	tween.tween_property(flash, "light_energy", 0.0, 0.10)
	tween.tween_callback(flash.queue_free)


func shoot_arrow(source: Combatant, from: Vector3, aim: Vector3, power: float, speed: float, draw: float) -> Projectile:
	var arrow := Projectile.new()
	arrow.gravity = 9.0
	var flight := from.distance_to(aim) / speed
	arrow.velocity = (aim - from).normalized() * speed + Vector3.UP * arrow.gravity * minf(flight, 0.9) * 0.5
	arrow.power = power
	arrow.stagger = 0.25 + 0.45 * draw
	arrow.element = Elements.Id.NONE
	arrow.source = source
	arrow.effects = self
	arrow.is_arrow = true
	var model: Node3D = (load("res://assets/models/items/arrow.glb") as PackedScene).instantiate()
	ItemMaterials.apply(model)
	# The model's tip is up. In flight it leads.
	model.rotation.x = -PI * 0.5
	arrow.add_child(model)
	add_child(arrow)
	arrow.global_position = from
	return arrow


## An expanding ring on the ground.
func shock_wave(at: Vector3, radius: float, color: Color, seconds: float = 0.45) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	ring.mesh = torus
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(color, 0.75)
	material.emission_enabled = true
	material.emission = color
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	ring.global_position = at + Vector3.UP * 0.25
	ring.scale = Vector3(0.2, 0.6, 0.2)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3(radius, 0.6, radius), seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART)
	tween.tween_property(material, "albedo_color:a", 0.0, seconds)
	tween.chain().tween_callback(ring.queue_free)


## A spray of glowing motes in one direction.
func breathe(from: Vector3, direction: Vector3, reach: float, color: Color) -> void:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.direction = direction.normalized()
	process.spread = 24.0
	process.initial_velocity_min = reach * 1.6
	process.initial_velocity_max = reach * 2.4
	process.damping_min = reach * 1.2
	process.damping_max = reach * 1.8
	process.gravity = Vector3(0, 0.6, 0)
	process.scale_min = 0.8
	process.scale_max = 2.6
	process.color = Color(color, 0.8)
	particles.process_material = process
	particles.draw_pass_1 = make_spark(color, true)
	particles.amount = 110
	particles.lifetime = 0.65
	particles.one_shot = true
	particles.explosiveness = 0.35
	add_child(particles)
	particles.global_position = from
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


## Motes that circle whoever is warded, for as long as the ward holds.
func shroud(user: Combatant, color: Color, seconds: float) -> void:
	var particles := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_radius = user.radius * 1.7 + 0.25
	process.emission_ring_inner_radius = process.emission_ring_radius * 0.9
	process.emission_ring_height = user.aim_height * 1.4
	process.gravity = Vector3(0, 0.5, 0)
	process.orbit_velocity_min = 0.25
	process.orbit_velocity_max = 0.4
	process.scale_min = 0.6
	process.scale_max = 1.3
	particles.process_material = process
	particles.draw_pass_1 = make_spark(color, true)
	particles.amount = 60
	particles.lifetime = 1.2
	particles.position.y = user.aim_height
	user.body.add_child(particles)
	var tween := particles.create_tween()
	while seconds > 0.0:
		# Checks now and then, because the ward can be broken early.
		var step := minf(seconds, 0.25)
		seconds -= step
		tween.tween_interval(step)
		tween.tween_callback(func() -> void:
			if user.ward <= 0.0:
				particles.emitting = false)
	tween.tween_callback(func() -> void: particles.emitting = false)
	tween.tween_interval(particles.lifetime)
	tween.tween_callback(particles.queue_free)


func taint_ground(ability: AbilityDefinition, source: Combatant, at: Vector3) -> LingeringField:
	var field := LingeringField.new()
	field.ability = ability
	field.source = source
	field.favour = Surroundings.get_favour(ability, context, source.body)
	var ground := context.world.ground_height(at.x, at.z) if context.world else at.y
	add_child(field)
	field.global_position = Vector3(at.x, at.y if is_nan(ground) or absf(ground - at.y) > 3.0 else ground, at.z)
	return field


## Marks where a heavy attack will land.
func warn(at: Vector3, radius: float, seconds: float) -> void:
	var disc := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.05
	disc.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.25, 0.12, 0.08)
	disc.material_override = material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	disc.global_position = at + Vector3.UP * 0.12
	var tween := disc.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.42, seconds)
	tween.tween_callback(disc.queue_free)


func show_number(at: Vector3, text: String, color: Color, size: int = 40) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.outline_size = 10
	label.modulate = color
	label.outline_modulate = Color(0.05, 0.05, 0.06, 0.8)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0009
	add_child(label)
	label.global_position = at + Vector3(randf_range(-0.25, 0.25), 0.2, randf_range(-0.25, 0.25))
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", 0.8, 0.8).as_relative().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.5)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.35).set_delay(0.5)
	tween.chain().tween_callback(label.queue_free)


func _add_glow(parent: Node3D, color: Color, size: float) -> void:
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	ball.mesh = mesh
	ball.material_override = _make_glow_material(color)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ball)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 5.0
	parent.add_child(light)
	var trail := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.gravity = Vector3.ZERO
	process.spread = 180.0
	process.initial_velocity_max = 0.5
	process.scale_min = 0.5
	process.scale_max = 1.2
	trail.process_material = process
	trail.draw_pass_1 = make_spark(color, true)
	trail.amount = 24
	trail.lifetime = 0.35
	parent.add_child(trail)


func _make_glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 4.0
	return material


static func _get_soft_dot() -> GradientTexture2D:
	if not _soft_dot:
		_soft_dot = GradientTexture2D.new()
		_soft_dot.width = 32
		_soft_dot.height = 32
		_soft_dot.fill = GradientTexture2D.FILL_RADIAL
		_soft_dot.fill_from = Vector2(0.5, 0.5)
		_soft_dot.fill_to = Vector2(1.0, 0.5)
		_soft_dot.gradient = Gradient.new()
		_soft_dot.gradient.offsets = [0.0, 0.45, 1.0]
		_soft_dot.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)]
	return _soft_dot


static func make_spark(color: Color, is_glowing: bool) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	material.albedo_color = color
	material.albedo_texture = _get_soft_dot()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Fades before it can fill the view of a camera close by.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 0.3
	material.distance_fade_max_distance = 1.2
	if is_glowing:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 3.0
	mesh.material = material
	return mesh
