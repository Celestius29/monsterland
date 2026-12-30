extends SceneTree
## Photographs each tree against transparency for use beyond the detailed chunks.
## Run windowed: godot --path . --script res://scripts/tools/bake_distant_trees.gd


func _init() -> void:
	_bake.call_deferred()


func _bake() -> void:
	Definitions.load_all()
	var library := PropLibrary.new(WorldMaterials.new())
	var size := DistantTerrain.TREE_CARD_SIZE
	for biome: BiomeDefinition in Definitions.biomes:
		var view := SubViewport.new()
		view.size = Vector2i(512, 512)
		view.transparent_bg = true
		view.own_world_3d = true
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = size
		camera.position = Vector3(0, size * 0.5, 40)
		var environment := Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color.WHITE
		environment.ambient_light_energy = 0.75
		camera.environment = environment
		view.add_child(camera)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-55, 30, 0)
		sun.light_energy = 0.7
		view.add_child(sun)
		var tree := MeshInstance3D.new()
		var variant := library.get_variant(biome.tree, 0)
		tree.mesh = variant.mesh
		tree.transform = variant.local
		view.add_child(tree)
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.fix_alpha_edges()
		image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/textures/foliage/distant_%s.png" % biome.tree)
		view.queue_free()
	quit()
