class_name MapScreen
extends PanelContainer
## The land the player has seen, drawn from the generator on worker threads.
## Drag to move about, and use the wheel to come closer.

## Metres to a point of the drawing, and how many points it has each way.
const METRES_PER_POINT: float = 6.0
const POINTS: int = 300
## The drawing is made again when the player is this far from its middle.
const REDRAW_DISTANCE: float = 420.0
const VIEW := Vector2(940, 620)

var context: GameContext

var _view := Control.new()
var _land: ImageTexture
var _cover: ImageTexture
var _middle := Vector2.INF
## One PackedColorArray for each row, so that rows never write to the same one.
var _rows: Array[PackedColorArray] = []
var _task: int = -1
var _drawing_middle: Vector2
var _center: Vector2
var _zoom: float = 1.0
var _note := UiTheme.make_label("", 19, UiTheme.MUTED)


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(UiTheme.make_title("Map"))
	_view.custom_minimum_size = VIEW
	_view.clip_contents = true
	_view.draw.connect(_draw_map)
	_view.gui_input.connect(_on_view_input)
	column.add_child(_view)
	column.add_child(_note)
	context.landmarks.seen_changed.connect(func() -> void: _cover = null)


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1


func refresh() -> void:
	var at := context.player.controller.global_position
	_center = Vector2(at.x, at.z)
	_start_drawing(_center)
	context.objectives.notify(&"opened_map")
	var danger := context.spawner.get_danger(at)
	var words := "Gentle country" if danger < 3.5 else ("Keep your eyes open" if danger < 7.0 else ("Dangerous country" if danger < 12.0 else "Deadly country"))
	_note.text = "%s. %s, creatures around level %d." % [context.world.generator.biome_at(at.x, at.z).display_name, words, roundi(danger)]


func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_group_task_completed(_task):
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
		var image := Image.create(POINTS, POINTS, false, Image.FORMAT_RGB8)
		for z in POINTS:
			for x in POINTS:
				image.set_pixel(x, z, _rows[z][x])
		_land = ImageTexture.create_from_image(image)
		_middle = _drawing_middle
		_cover = null
	if is_visible_in_tree():
		_view.queue_redraw()


func _start_drawing(around: Vector2) -> void:
	if _task >= 0 or (_middle.is_finite() and _middle.distance_to(around) < REDRAW_DISTANCE):
		return
	_drawing_middle = (around / 60.0).round() * 60.0
	_rows.resize(POINTS)
	_task = WorkerThreadPool.add_group_task(_draw_row, POINTS, -1, false, "Map")


## Each row writes only its own points, so rows need not wait for one another.
func _draw_row(row: int) -> void:
	var generator := context.world.generator
	var from := _drawing_middle - Vector2.ONE * POINTS * METRES_PER_POINT * 0.5
	var z := from.y + row * METRES_PER_POINT
	var colors := PackedColorArray()
	colors.resize(POINTS)
	var before := generator.height_at(from.x - METRES_PER_POINT, z)
	for i in POINTS:
		var x := from.x + i * METRES_PER_POINT
		var column := generator.sample(x, z)
		var color := Color(0.16, 0.30, 0.36).lerp(Color(0.09, 0.19, 0.26), clampf((ChunkData.SEA_LEVEL - column.height) / 7.0, 0.0, 1.0))
		if column.height >= ChunkData.SEA_LEVEL:
			color = column.biome.grass_color if column.biome.grass_density > 0.0 else TerrainMaterial.get_map_color(column.biome.surface)
			color = color.lerp(Color(0.55, 0.50, 0.40), 0.30)
			# Light from the west brings out the hills.
			color = color.lightened(clampf((column.height - before) * 0.05, 0.0, 0.35)).darkened(clampf((before - column.height) * 0.06, 0.0, 0.45))
			if column.height > TerrainGenerator.SNOW_LINE:
				color = color.lerp(Color(0.88, 0.90, 0.92), 0.7)
		before = column.height
		colors[i] = color
	_rows[row] = colors


## Unseen land stays under a cover with soft edges.
func _make_cover() -> ImageTexture:
	var side := ceili(POINTS * METRES_PER_POINT / Landmarks.SEEN_CELL)
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var from := _middle - Vector2.ONE * POINTS * METRES_PER_POINT * 0.5
	for z in side:
		for x in side:
			var at := from + (Vector2(x, z) + Vector2.ONE * 0.5) * Landmarks.SEEN_CELL
			var is_seen := context.landmarks.seen.has(Landmarks.get_cell(Vector3(at.x, 0, at.y)))
			image.set_pixel(x, z, Color(0.115, 0.108, 0.090, 0.0 if is_seen else 1.0))
	return ImageTexture.create_from_image(image)


func _draw_map() -> void:
	_view.draw_rect(Rect2(Vector2.ZERO, _view.size), Color(0.115, 0.108, 0.090))
	if not _land:
		return
	if not _cover:
		_cover = _make_cover()
	var side := POINTS * METRES_PER_POINT
	var area := Rect2(_to_view(_middle - Vector2.ONE * side * 0.5), Vector2.ONE * side * _get_scale())
	_view.draw_texture_rect(_land, area, false)
	_view.draw_texture_rect(_cover, area, false)
	var generator := context.world.generator
	for i in range(0, generator.road.size(), 2):
		if _is_seen(generator.road[i]):
			_view.draw_line(_to_view(generator.road[i]), _to_view(generator.road[i + 1]), Color(0.50, 0.39, 0.25), 2.5, true)
	for place: SettledPlace in context.places.values():
		var at := place.global_place()
		if _is_seen(Vector2(at.x, at.z)) or context.objectives.get_count(StringName("place:" + place.site.definition.id)) > 0:
			_mark(at, UiTheme.TEXT, place.site.definition.display_name)
	var stones := context.landmarks.get_stones()
	for id: Vector2i in stones:
		var stone := stones[id]
		if id in context.landmarks.found:
			_mark(stone, Color(0.55, 0.80, 0.95), context.landmarks.get_stone_name(id))
		elif _is_seen(Vector2(stone.x, stone.z)):
			_mark(stone, Color(0.55, 0.80, 0.95, 0.6), "")
	if _is_seen(Vector2(generator.shrine_position.x, generator.shrine_position.z)):
		_mark(generator.shrine_position, Color(0.4, 0.82, 1.0), "Shrine of the Hollow")
	if context.settlement.get_best_comfort() > 0:
		_mark(context.player.respawn_position, UiTheme.ACCENT, "Home")
	var step := context.objectives.get_current()
	var goal := context.guide.get_mark(step.mark) if step else Vector3.INF
	if goal.is_finite():
		_mark(goal, UiTheme.ACCENT, "")
	_draw_player()


func _draw_player() -> void:
	var controller := context.player.controller
	var at := _to_view(Vector2(controller.global_position.x, controller.global_position.z))
	var ahead := Vector2.UP.rotated(-controller.camera_controller.yaw)
	var side := ahead.orthogonal()
	_view.draw_colored_polygon(PackedVector2Array([at + ahead * 12.0, at - ahead * 7.0 + side * 7.0, at - ahead * 3.0, at - ahead * 7.0 - side * 7.0]), Color(0.98, 0.95, 0.86))


func _mark(place: Vector3, color: Color, text: String) -> void:
	var at := _to_view(Vector2(place.x, place.z))
	_view.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)]), color)
	if not text.is_empty():
		var font := UiTheme.get_theme().default_font
		_view.draw_string_outline(font, at + Vector2(-120, 26), text, HORIZONTAL_ALIGNMENT_CENTER, 240, 18, 5, Color(0, 0, 0, 0.75))
		_view.draw_string(font, at + Vector2(-120, 26), text, HORIZONTAL_ALIGNMENT_CENTER, 240, 18, UiTheme.TEXT)


func _is_seen(at: Vector2) -> bool:
	return context.landmarks.seen.has(Landmarks.get_cell(Vector3(at.x, 0, at.y)))


## Points of the screen for each metre.
func _get_scale() -> float:
	return 1.15 * _zoom


func _to_view(at: Vector2) -> Vector2:
	return (at - _center) * _get_scale() + _view.size * 0.5


func _on_view_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_center -= motion.relative / _get_scale()
		_start_drawing(_center)
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom * (1.2 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 0.45, 4.0)
