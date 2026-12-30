extends Node3D
## Shows every creature up close, outside the game, to check models and animation.
## Run scenes/tools/CreatureViewer.tscn.

const HELP: String = "Left / Right   other creature      Drag   turn      Wheel   zoom      Up / Down   look higher or lower
Space   next pose      W   walk, run, stand      A   attack      F   jump      R   other individual      T   time of day"
const HOURS: Array[float] = [9.5, 17.9, 23.0, 6.4]

var _species: Array[StringName] = []
var _at: int = 0
var _model: CreatureModel
var _state: CreatureState
var _camera := Camera3D.new()
var _title := Label.new()
var _day := DayNightCycle.new()
var _angle := Vector2(0.6, 0.18)
var _zoom: float = 1.0
var _height: float = 0.5
var _speed: float = 0.0
var _air: float = 0.0
var _hour: int = 0
var _ability: int = -1
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	Definitions.load_all()
	_species.assign(Definitions.creatures.keys())
	_species.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	_day.day_length = 1.0e6
	_day.time_of_day = HOURS[0]
	add_child(_day)
	_day.set_quality(Settings.Quality.HIGH)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.17, 0.18, 0.13)
	material.roughness = 1.0
	plane.material = material
	ground.mesh = plane
	add_child(ground)
	_camera.fov = 34.0
	_camera.near = 0.01
	add_child(_camera)
	_camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	var box := VBoxContainer.new()
	box.position = Vector2(28, 22)
	layer.add_child(box)
	_title.add_theme_font_size_override(&"font_size", 30)
	box.add_child(_title)
	var help := Label.new()
	help.text = HELP
	help.modulate = Color(1, 1, 1, 0.75)
	box.add_child(help)
	_show(_species.find(&"cindlet"))


func _show(index: int) -> void:
	_at = wrapi(index, 0, _species.size())
	if _model:
		_model.free()
	_state = CreatureState.create_wild(_species[_at], 5, _random)
	_model = CreatureModel.new()
	add_child(_model)
	_model.setup(_state)
	_update_title()


## Steps through what the creature on show can do.
func _get_next_ability() -> AbilityDefinition:
	var abilities := _state.get_definition().abilities
	_ability = (_ability + 1) % abilities.size()
	return abilities[_ability]


func _update_title() -> void:
	var pose: String = BodyAnimator.Pose.keys()[_model.animator.pose].to_lower()
	var pace := "standing" if _speed == 0.0 else ("walking" if _speed < 3.0 else "running")
	_title.text = "%s   %d of %d   %s" % [_state.get_definition().display_name, _at + 1, _species.size(), pace if pose == "none" else pose]


func _process(delta: float) -> void:
	_air = maxf(_air - delta, 0.0)
	_model.position.y = sin(clampf(_air, 0.0, 1.0) * PI) * 0.6
	var look := Vector2(sin(Time.get_ticks_msec() * 0.0006) * 0.5, 0.0)
	_model.animator.update(delta, _speed, _air > 0.0, look)
	var tall := _state.get_definition().collision_height * _state.size
	var target := Vector3(0, tall * _height, 0)
	var away := Vector3(0, 0, -(tall * 2.2 + 0.6) / _zoom).rotated(Vector3.RIGHT, _angle.y).rotated(Vector3.UP, _angle.x)
	_camera.position = target + away
	_camera.position.y = maxf(_camera.position.y, 0.03)
	_camera.look_at(target)
	_model.update_look(delta, 2.0)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed:
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = minf(_zoom * 1.12, 7.0)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxf(_zoom / 1.12, 0.5)
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_angle.x -= motion.relative.x * 0.008
		_angle.y = clampf(_angle.y + motion.relative.y * 0.006, -0.3, 1.4)
	var key := event as InputEventKey
	if not key or not key.pressed:
		return
	match key.keycode:
		KEY_RIGHT:
			_show(_at + 1)
		KEY_LEFT:
			_show(_at - 1)
		KEY_UP:
			_height = minf(_height + 0.06, 1.3)
		KEY_DOWN:
			_height = maxf(_height - 0.06, 0.0)
		KEY_SPACE:
			_speed = 0.0
			_model.animator.pose = wrapi(_model.animator.pose + 1, 0, BodyAnimator.Pose.size()) as BodyAnimator.Pose
		KEY_W:
			_model.animator.pose = BodyAnimator.Pose.NONE
			_speed = 1.6 if _speed == 0.0 else (5.5 if _speed < 3.0 else 0.0)
		KEY_A:
			_model.animator.strike(_get_next_ability())
		KEY_F:
			_air = 1.0
		KEY_R:
			_show(_at)
		KEY_T:
			_hour = wrapi(_hour + 1, 0, HOURS.size())
			_day.time_of_day = HOURS[_hour]
	_update_title()
