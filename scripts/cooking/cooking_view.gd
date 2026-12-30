class_name CookingView
extends Node3D
## What can be seen of a dish while it cooks: the food on the fire, and steam that
## thickens, and turns to smoke when it burns.

const SHOWN_ON: Array[StringName] = [&"campfire", &"grill", &"stove", &"range"]
const FOOD_SIZE: float = 0.34

var _steam := GPUParticles3D.new()
var _look := StandardMaterial3D.new()
var _food := Node3D.new()


static func create(station: Structure) -> CookingView:
	var view := CookingView.new()
	var piece := station.definition
	var top := piece.box_centers[0].y + piece.box_sizes[0].y * 0.5
	view.position.y = top + 0.04
	view._food.visible = piece.station in SHOWN_ON
	view._build_steam()
	view.add_child(view._food)
	station.add_child(view)
	return view


func show_food(item: ItemDefinition) -> void:
	for child: Node in _food.get_children():
		child.queue_free()
	var model: Node3D = (load(item.model) as PackedScene).instantiate()
	ItemMaterials.apply(model, item.tint)
	var bounds := ItemMaterials.get_bounds(model)
	var size := minf(FOOD_SIZE / maxf(bounds.get_longest_axis_size(), 0.01), 2.0)
	model.scale = Vector3.ONE * size
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * size
	_food.add_child(model)


## `heat` is from 0 to 1, and `burning` is how far past done it is.
func show_heat(heat: float, burning: float) -> void:
	_steam.amount_ratio = clampf(0.15 + heat, 0.0, 1.0)
	_look.albedo_color = Color(0.92, 0.92, 0.90, 0.30).lerp(Color(0.07, 0.06, 0.055, 0.85), burning)


## The food hops when it is stirred.
func stir() -> void:
	var tween := create_tween()
	tween.tween_property(_food, "position:y", 0.09, 0.10).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_food, "rotation:y", _food.rotation.y + 1.1, 0.24)
	tween.tween_property(_food, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)


func finish() -> void:
	_steam.emitting = false
	_food.hide()
	get_tree().create_timer(3.0).timeout.connect(queue_free)


func _build_steam() -> void:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.14
	process.direction = Vector3.UP
	process.spread = 14.0
	process.initial_velocity_min = 0.25
	process.initial_velocity_max = 0.6
	process.gravity = Vector3(0.12, 0.25, 0.0)
	process.angle_min = -180.0
	process.angle_max = 180.0
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	grow.curve.add_point(Vector2(0.0, 0.25))
	grow.curve.add_point(Vector2(1.0, 1.0))
	process.scale_curve = grow
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	process.color_ramp = fade
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	puff.gradient = Gradient.new()
	puff.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	_look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_look.vertex_color_use_as_albedo = true
	_look.albedo_texture = puff
	_look.proximity_fade_enabled = true
	_look.proximity_fade_distance = 0.3
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.75)
	quad.material = _look
	_steam.process_material = process
	_steam.draw_pass_1 = quad
	_steam.amount = 34
	_steam.lifetime = 2.2
	add_child(_steam)
	show_heat(0.0, 0.0)
