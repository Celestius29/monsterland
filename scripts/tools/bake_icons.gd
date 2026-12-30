extends SceneTree
## Renders item and creature icons. Needs a window:
## godot --path . --script res://scripts/tools/bake_icons.gd

const SIZE: int = 256


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	Definitions.load_all()
	# With "-- new", only what has no icon yet.
	var only_new := "new" in OS.get_cmdline_user_args()
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE) * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	for angles: Vector3 in [Vector3(-50, 40, 0), Vector3(-15, -110, 0)]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = angles
		light.light_energy = 1.6 if angles.x < -40 else 0.8
		view.add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	environment.environment.ambient_light_energy = 0.55
	environment.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.environment.tonemap_exposure = 1.3
	view.add_child(environment)
	for folder: String in ["items", "creatures"]:
		DirAccess.make_dir_recursive_absolute("res://assets/textures/icons/" + folder)
	for id: StringName in Definitions.items:
		if only_new and FileAccess.file_exists("res://assets/textures/icons/items/%s.png" % id):
			continue
		var model: Node3D = (load(Definitions.items[id].model) as PackedScene).instantiate()
		ItemMaterials.apply(model, Definitions.items[id].tint)
		var is_tool := Definitions.items[id].category in [ItemDefinition.Category.TOOL, ItemDefinition.Category.WEAPON]
		await _bake(view, camera, model, "items/" + id, Vector3(-28, 35, 0), 42.0 if is_tool else 0.0)
	for id: StringName in Definitions.creatures:
		if only_new and FileAccess.file_exists("res://assets/textures/icons/creatures/%s.png" % id):
			continue
		var model := CreatureModel.new()
		view.add_child(model)
		var state := CreatureState.new()
		state.species = id
		model.setup(state)
		view.remove_child(model)
		await _bake(view, camera, model, "creatures/" + id, Vector3(-12, 215, 0), 0.0)
	quit()


func _bake(view: SubViewport, camera: Camera3D, model: Node3D, path: String, angles: Vector3, roll: float) -> void:
	view.add_child(model)
	var bounds := ItemMaterials.get_bounds(model)
	var center := bounds.get_center()
	camera.rotation_degrees = angles
	camera.rotate_object_local(Vector3.BACK, deg_to_rad(roll))
	camera.position = center + camera.basis.z * 20.0
	var extent := Vector2.ZERO
	for i in 8:
		var local := camera.basis.inverse() * (bounds.get_endpoint(i) - center)
		extent = extent.max(Vector2(absf(local.x), absf(local.y)))
	camera.size = maxf(extent.x, extent.y) * 2.12
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://assets/textures/icons/%s.png" % path)
	model.free()
