class_name CreatureStage
extends SubViewportContainer
## A lit stand with a living creature on it. Drag to turn it.

const TURN_SPEED: float = 0.009

var model := CreatureModel.new()

var _stage := SubViewport.new()
var _camera := Camera3D.new()
var _stand := Node3D.new()
var _turn: float = 0.6
var _shown_turn: float = 0.6
var _height: float = 0.6
var _state: CreatureState
var _until_change: float = 2.0


func _ready() -> void:
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_stage)
	var surroundings := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.105, 0.108, 0.095)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	surroundings.environment = environment
	_stage.add_child(surroundings)
	for entry: Array in [[Vector3(-38, 38, 0), Color(1.0, 0.91, 0.79), 1.1, true], [Vector3(-12, -62, 0), Color(0.60, 0.72, 0.95), 0.35, false], [Vector3(-24, 168, 0), Color(1.0, 0.80, 0.56), 0.9, false]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = entry[0]
		light.light_color = entry[1]
		light.light_energy = entry[2]
		light.shadow_enabled = entry[3]
		light.directional_shadow_max_distance = 12.0
		_stage.add_child(light)
	var ground := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.05
	disc.height = 0.06
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.20, 0.19, 0.165)
	stone.roughness = 0.95
	disc.material = stone
	ground.mesh = disc
	ground.position.y = -0.03
	_stage.add_child(ground)
	_stage.add_child(_stand)
	_stand.add_child(model)
	_stage.add_child(_camera)
	_camera.fov = 28.0
	_camera.make_current()


func show_creature(state: CreatureState) -> void:
	_state = state
	model.setup(state)
	_height = state.get_definition().collision_height * state.size
	_until_change = 1.5


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += motion.relative.x * TURN_SPEED
		accept_event()


func _process(delta: float) -> void:
	if not _state or not is_visible_in_tree():
		return
	_shown_turn = lerpf(_shown_turn, _turn, 1.0 - exp(-14.0 * delta))
	_stand.rotation.y = PI + _shown_turn
	var size := maxf(_height, 0.5)
	_camera.position = Vector3(0.0, size * 0.95, size * 4.1)
	_camera.look_at(Vector3(0.0, size * 0.52, 0.0))
	_until_change -= delta
	if _until_change <= 0.0:
		_until_change = randf_range(3.0, 5.5)
		model.animator.pose = [BodyAnimator.Pose.NONE, BodyAnimator.Pose.SIT, BodyAnimator.Pose.PLAY, BodyAnimator.Pose.NONE][randi() % 4]
	model.update_look(delta, 3.0)
	model.animator.update(delta, 0.0, false, Vector2(clampf(wrapf(-_shown_turn, -PI, PI), -0.7, 0.7), 0.1))
