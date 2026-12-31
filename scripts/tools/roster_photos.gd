extends SceneTree
## Photographs companion forms on a clear background, for the roster sheets. Needs a window:
## godot --path . --script res://scripts/tools/roster_photos.gd -- <folder> [part/parts] [id[:turn[:lift]] ...]
## `turn` moves the camera around the creature in degrees, `lift` up or down.
## tools/build_roster_sheets.py puts the pictures together.

const SIZE: int = 1500
const TURN: float = 34.0
const LIFT: float = 9.0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	Definitions.load_all()
	var view := _make_studio()
	var camera := Camera3D.new()
	camera.fov = 24.0
	camera.near = 0.02
	view.add_child(camera)
	var wanted: Array[String] = []
	var part := [1, 1]
	for argument: String in arguments.slice(1):
		if "/" in argument:
			part = [argument.get_slice("/", 0).to_int(), argument.get_slice("/", 1).to_int()]
		else:
			wanted.append(argument)
	if wanted.is_empty():
		for form: CreatureDefinition in Definitions.creatures.values():
			if form.is_regular:
				wanted.append(form.id)
		wanted.sort()
	for i in range(part[0] - 1, wanted.size(), part[1]):
		var words := wanted[i].split(":")
		var turn := words[1].to_float() if words.size() > 1 else TURN
		var lift := words[2].to_float() if words.size() > 2 else LIFT
		await _photograph(view, camera, StringName(words[0]), turn, lift, arguments[0])
	quit()


func _photograph(view: SubViewport, camera: Camera3D, id: StringName, turn: float, lift: float, folder: String) -> void:
	var state := CreatureState.new()
	state.species = id
	var model := CreatureModel.new()
	view.add_child(model)
	model.setup(state)
	# Long enough for loose tails, veils and feelers to come to rest.
	for step in 45:
		model.animator.update(0.03, 0.0, false, Vector2(0.25, 0.0))
		model.update_look(0.03, 3.0)
		if step % 3 == 0:
			await process_frame
	var bounds := ItemMaterials.get_bounds(model)
	var middle := bounds.get_center()
	var distance := bounds.size.length() * 0.5 / sin(deg_to_rad(camera.fov * 0.5)) * 1.12
	camera.position = middle + Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(lift)).rotated(Vector3.UP, deg_to_rad(-turn)) * distance
	camera.look_at(middle)
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("%s/%s.png" % [folder, id])
	model.free()


func _make_studio() -> SubViewport:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	# A warm key from the front, a cool fill, and two lights behind that draw the outline of dark coats.
	for lamp: Array in [[Vector3(-38, 175, 0), 1.7, Color(1.0, 0.95, 0.87)], [Vector3(-12, 260, 0), 0.5, Color(0.80, 0.88, 1.0)],
			[Vector3(-28, 20, 0), 1.5, Color(0.88, 0.93, 1.0)], [Vector3(-20, -60, 0), 0.9, Color(1.0, 0.92, 0.82)]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_energy = lamp[1]
		light.light_color = lamp[2]
		light.shadow_enabled = view.get_child_count() == 0
		view.add_child(light)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var look := ProceduralSkyMaterial.new()
	look.sky_top_color = Color(0.46, 0.56, 0.72)
	look.sky_horizon_color = Color(0.86, 0.86, 0.84)
	look.ground_horizon_color = Color(0.56, 0.52, 0.46)
	look.ground_bottom_color = Color(0.26, 0.24, 0.22)
	sky.sky_material = look
	environment.sky = sky
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.75
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.25
	environment.ssao_enabled = true
	world.environment = environment
	view.add_child(world)
	return view
