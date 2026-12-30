class_name PersonStage
extends SubViewportContainer
## A lit stand with a person on it. Drag to turn them, and use the wheel to come closer.

const FULL_VIEW := Vector2(0.98, 3.9)
const FACE_VIEW := Vector2(1.60, 0.95)
const TURN_SPEED: float = 0.009

var body := PersonBody.new()
var animator: PersonAnimator
## From 0, the whole figure, to 1, the face.
var closeness: float = 0.0

var _stage := SubViewport.new()
var _camera := Camera3D.new()
var _stand := Node3D.new()
var _shown_closeness: float = 0.0
var _turn: float = 0.35
var _shown_turn: float = 0.35


func _ready() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_stage.add_child(_make_backdrop())
	add_child(_stage)
	var surroundings := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = -1
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	environment.ambient_light_energy = 0.40
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.ssao_enabled = true
	environment.ssao_radius = 0.35
	surroundings.environment = environment
	_stage.add_child(surroundings)
	_add_light(Vector3(-38, 38, 0), Color(1.0, 0.91, 0.79), 1.05, true)
	_add_light(Vector3(-12, -62, 0), Color(0.60, 0.72, 0.95), 0.32, false)
	_add_light(Vector3(-24, 168, 0), Color(1.0, 0.80, 0.56), 0.9, false)
	_stage.add_child(_stand)
	_stand.add_child(body)
	_stage.add_child(_camera)
	_camera.fov = 30.0
	_camera.make_current()


func show_person(look: Appearance) -> void:
	body.show_person(look)
	if not animator:
		animator = PersonAnimator.new(body)


func face_forward() -> void:
	_turn = 0.35


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_turn += motion.relative.x * TURN_SPEED
		accept_event()
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		closeness = clampf(closeness + (0.12 if button.button_index == MOUSE_BUTTON_WHEEL_UP else -0.12), 0.0, 1.0)
		accept_event()


func _process(delta: float) -> void:
	if not animator or not is_visible_in_tree():
		return
	_shown_closeness = lerpf(_shown_closeness, closeness, 1.0 - exp(-7.0 * delta))
	_shown_turn = lerpf(_shown_turn, _turn, 1.0 - exp(-14.0 * delta))
	# The person faces -Z, and the camera stands there.
	_stand.rotation.y = PI + _shown_turn
	var eyes := body.get_eye_height()
	var height := lerpf(FULL_VIEW.x * body.scale.y, eyes - 0.03, smoothstep(0.0, 0.9, _shown_closeness))
	_camera.position = Vector3(0.0, height, lerpf(FULL_VIEW.y, FACE_VIEW.y, _shown_closeness))
	# Follows the viewer with the eyes, and a little with the head.
	var away := wrapf(-_shown_turn, -PI, PI)
	animator.pose.look_goal = Vector2(clampf(away, -0.8, 0.8), 0.16) if absf(away) < 1.5 else Vector2.ZERO
	animator.update(delta)


## The title picture out of focus, behind the figure.
func _make_backdrop() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = -1
	var picture := TextureRect.new()
	picture.texture = load("res://assets/textures/ui/title.jpg")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/soft_backdrop.gdshader")
	picture.material = material
	layer.add_child(picture)
	return layer


func _add_light(turn: Vector3, color: Color, energy: float, has_shadow: bool) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = turn
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = has_shadow
	light.directional_shadow_max_distance = 8.0
	_stage.add_child(light)
