extends Node
## Plays Main.tscn with synthetic keyboard and mouse events and checks the result.
##
## Run: godot --headless --path . res://tests/test_player_foundation.tscn
## Add "-- --shard=1/4" to run only the first quarter of the tests, so that several
## headless processes can share the work. Each test starts from a fresh scene.
## Exits with code 0 when every check passes and 1 otherwise.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/Main.tscn")
## Open floor, away from every obstacle.
const OPEN_FLOOR := Vector3(-20.0, 0.05, 22.0)

var _main: Main
var _player: PlayerController
var _camera: CameraController
var _held_keys: Array[Key] = []
var _check_count: int = 0
var _failure_count: int = 0
var _current_test: String = ""


func _ready() -> void:
	for method_name: String in _get_tests_to_run():
		_current_test = method_name
		print(method_name)
		await _start_game()
		await call(method_name)
		await _stop_game()
	print("\n%d checks, %d failed" % [_check_count, _failure_count])
	get_tree().quit(1 if _failure_count > 0 or _check_count == 0 else 0)


# --- Input ---

func test_input_map_has_required_actions() -> void:
	for action: StringName in [
			&"move_forward", &"move_backward", &"move_left", &"move_right",
			&"jump", &"sprint", &"toggle_camera", &"interact"]:
		_check(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty(),
				"%s is bound" % action)


func test_interact_is_reported() -> void:
	var count := [0]
	_player.input.interact_requested.connect(func() -> void: count[0] += 1)
	await _tap(KEY_E)
	_check_equal(count[0], 1, "E requests one interaction")


func test_escape_releases_and_click_recaptures() -> void:
	_check(_player.input.is_mouse_captured, "mouse is captured at launch")
	_check_cursor(Input.MOUSE_MODE_CAPTURED)
	_check(not _main.hud.paused_prompt.visible, "no prompt while playing")

	await _tap(KEY_ESCAPE)
	_check(not _player.input.is_mouse_captured, "Esc releases the mouse")
	_check_cursor(Input.MOUSE_MODE_VISIBLE)
	_check(_main.hud.paused_prompt.visible, "prompt appears when released")

	var yaw_before := _camera.yaw
	await _move_mouse(Vector2(200, 0))
	_check_equal(_camera.yaw, yaw_before, "camera ignores a released mouse")
	await _tap(KEY_V)
	_check_equal(_camera.mode, CameraController.Mode.THIRD_PERSON, "V is ignored while released")
	_hold(KEY_W)
	await _ticks(20)
	_check(_player.get_horizontal_velocity().length() < 0.01, "movement is ignored while released")
	_release(KEY_W)

	await _click(MOUSE_BUTTON_LEFT)
	_check(_player.input.is_mouse_captured, "click captures the mouse again")
	_check_cursor(Input.MOUSE_MODE_CAPTURED)
	await _tap(KEY_ESCAPE)
	await _tap(KEY_ESCAPE)
	_check(_player.input.is_mouse_captured, "a second Esc captures the mouse again")


# --- Movement ---

func test_wasd_directions() -> void:
	var expected: Dictionary[Key, Vector3] = {
		KEY_W: Vector3.FORWARD, KEY_S: Vector3.BACK,
		KEY_A: Vector3.LEFT, KEY_D: Vector3.RIGHT,
	}
	for key: Key in expected:
		await _place(OPEN_FLOOR)
		_hold(key)
		await _ticks(30)
		_check_near(_player.velocity.distance_to(expected[key] * _player.walk_speed), 0.0, 0.05,
				"%s moves %s at walk speed" % [OS.get_keycode_string(key), expected[key]])
		_release(key)
		await _ticks(20)
		_check_near(_player.velocity.length(), 0.0, 0.01, "player stops after release")


func test_diagonal_is_not_faster() -> void:
	_hold(KEY_W)
	_hold(KEY_D)
	await _ticks(30)
	_check_near(_player.get_horizontal_velocity().length(), _player.walk_speed, 0.05,
			"diagonal speed equals walk speed")
	_check_near(_player.velocity.x, -_player.velocity.z, 0.05, "diagonal is 45 degrees")


func test_acceleration_is_gradual() -> void:
	_hold(KEY_W)
	await _ticks(2)
	var early_speed := _player.get_horizontal_velocity().length()
	_check(early_speed > 0.0 and early_speed < _player.walk_speed, "speed ramps up")


func test_sprint() -> void:
	_hold(KEY_W)
	_hold(KEY_SHIFT)
	await _ticks(40)
	_check_near(_player.get_horizontal_velocity().length(), _player.sprint_speed, 0.05,
			"sprint speed reached")
	_release(KEY_SHIFT)
	await _ticks(20)
	_check_near(_player.get_horizontal_velocity().length(), _player.walk_speed, 0.05,
			"walk speed after releasing sprint")


func test_movement_follows_camera() -> void:
	await _turn_to(-90.0)
	_hold(KEY_W)
	await _ticks(30)
	_check(_player.velocity.normalized().dot(Vector3.RIGHT) > 0.999,
			"forward is where the camera looks")
	var model_forward := -_player.model.global_basis.z
	_check(model_forward.dot(Vector3.RIGHT) > 0.98, "model turns to face its movement")


func test_jump_and_land() -> void:
	var events: Array[String] = []
	_player.jumped.connect(func() -> void: events.append("jumped"))
	_player.landed.connect(func(_speed: float) -> void: events.append("landed"))
	var floor_height := _player.global_position.y
	await _tap(KEY_SPACE)
	var peak := floor_height
	for i in 90:
		await _ticks(1)
		peak = maxf(peak, _player.global_position.y)
	_check(peak - floor_height > 1.05, "jump clears a 1 m block (rose %.2f m)" % (peak - floor_height))
	_check(peak - floor_height <= _player.jump_height + 0.02, "jump respects jump_height")
	_check(_player.is_on_floor(), "player lands")
	_check_near(_player.global_position.y, floor_height, 0.02, "lands at floor height")
	_check_equal(events, ["jumped", "landed"] as Array[String], "one jump, one landing")


func test_no_double_jump() -> void:
	var count := [0]
	_player.jumped.connect(func() -> void: count[0] += 1)
	await _tap(KEY_SPACE)
	await _ticks(12)
	await _tap(KEY_SPACE)
	await _ticks(60)
	_check_equal(count[0], 1, "second press in the air does nothing")


func test_jump_pressed_just_before_landing() -> void:
	var count := [0]
	_player.jumped.connect(func() -> void: count[0] += 1)
	await _place(OPEN_FLOOR + Vector3.UP * 2.0, 0)
	while _player.global_position.y > 0.5:
		await _ticks(1)
	await _tap(KEY_SPACE)
	await _ticks(15)
	_check_equal(count[0], 1, "early press is buffered until landing")


func test_air_control() -> void:
	await _tap(KEY_SPACE)
	await _ticks(3)
	_check(not _player.is_on_floor(), "player is airborne")
	_hold(KEY_D)
	await _ticks(12)
	_check(not _player.is_on_floor(), "player is still airborne")
	_check(_player.velocity.x > 1.0, "player can steer in the air")
	_check(_player.velocity.x < _player.walk_speed, "air steering is weaker than on the ground")


func test_jump_onto_block() -> void:
	await _place(Vector3(8.0, 0.05, -2.5))
	_hold(KEY_W)
	await _ticks(30)
	_check_near(_player.global_position.y, 0.0, 0.05, "a 1 m step blocks walking")
	await _tap(KEY_SPACE)
	await _ticks(40)
	_check_near(_player.global_position.y, 1.0, 0.05, "jumping gets onto a 1 m step")


func test_slopes() -> void:
	await _place(Vector3(-8.0, 0.05, -4.0))
	_hold(KEY_W)
	await _ticks(150)
	_check_near(_player.global_position.y, 4.0, 0.1, "30 degree ramp can be walked up")
	_release(KEY_W)
	await _place(Vector3(-14.0, 0.05, -4.0))
	_hold(KEY_W)
	await _ticks(150)
	_check(_player.global_position.y < 0.8, "60 degree ramp cannot be walked up")


func test_falling_out_of_the_world_respawns() -> void:
	_player.teleport(Vector3(0.0, _main.fall_limit - 1.0, 0.0))
	await _ticks(30)
	_check(_player.global_position.length() < 0.5, "player returns to the start")


# --- Camera ---

func test_mouse_look() -> void:
	var yaw_before := _camera.yaw
	var pitch_before := _camera.pitch
	await _move_mouse(Vector2(100, -50))
	_check_near(rad_to_deg(yaw_before - _camera.yaw), 100.0 * _camera.mouse_sensitivity, 0.01,
			"mouse right turns right by the configured sensitivity")
	_check_near(rad_to_deg(_camera.pitch - pitch_before), 50.0 * _camera.mouse_sensitivity, 0.01,
			"mouse up looks up")
	await _move_mouse(Vector2(0, -5000))
	_check_near(rad_to_deg(_camera.pitch), _camera.max_pitch, 0.01, "pitch stops at the top")
	await _move_mouse(Vector2(0, 10000))
	_check_near(rad_to_deg(_camera.pitch), _camera.min_pitch, 0.01, "pitch stops at the bottom")


func test_third_person_orbit_and_follow() -> void:
	for degrees: float in [0.0, 90.0, 180.0]:
		await _turn_to(degrees)
		await _frames_for(0.5)
		var pivot := _player.global_position + Vector3.UP * _camera.third_person_height
		var camera_position := _camera.camera.global_position
		_check_near(camera_position.distance_to(pivot), _camera.default_zoom, 0.05,
				"orbit distance at yaw %d" % degrees)
		_check((-_camera.camera.global_basis.z).dot(camera_position.direction_to(pivot)) > 0.999,
				"camera looks at the player at yaw %d" % degrees)
	_hold(KEY_W)
	_hold(KEY_SHIFT)
	await _ticks(60)
	var lag := _camera.global_position.distance_to(
			_player.global_position + Vector3.UP * _camera.third_person_height)
	_check(lag < 0.6, "camera keeps up while sprinting (lag %.2f m)" % lag)


func test_zoom() -> void:
	await _click(MOUSE_BUTTON_WHEEL_DOWN)
	_check_near(_camera.target_zoom, _camera.default_zoom + _camera.zoom_step, 0.001,
			"scroll down zooms out one step")
	for i in 40:
		await _click(MOUSE_BUTTON_WHEEL_DOWN)
	_check_near(_camera.target_zoom, _camera.max_zoom, 0.001, "zoom out is limited")
	for i in 40:
		await _click(MOUSE_BUTTON_WHEEL_UP)
	_check_near(_camera.target_zoom, _camera.min_zoom, 0.001, "zoom in is limited")
	await _frames_for(1.0)
	_check_near(_camera.camera.position.z, _camera.min_zoom, 0.05, "camera reaches the new zoom")


func test_camera_collision() -> void:
	# CameraWall's north face is at z = 8. The player stands 1.5 m in front of it.
	await _place(Vector3(-10.0, 0.05, 6.5))
	await _turn_to(0.0)
	await _frames_for(0.5)
	_check(_camera.camera.global_position.z < 8.0 - _camera.camera.near,
			"camera stays in front of the wall (z %.2f)" % _camera.camera.global_position.z)
	_check(_camera.camera.position.z > 0.5, "camera uses the space that is available")

	var deepest := -INF
	for i in 72:
		await _turn_to(i * 5.0)
		deepest = maxf(deepest, _camera.camera.global_position.z)
	_check(deepest < 8.0 - _camera.camera.near, "camera never enters the wall during a full orbit")

	await _turn_to(180.0)
	await _frames_for(1.0)
	_check_near(_camera.camera.position.z, _camera.default_zoom, 0.05,
			"camera returns to its zoom when clear")

	await _move_mouse(Vector2(0, -5000))
	await _frames_for(0.3)
	_check(_camera.camera.global_position.y > 0.05, "camera stays above the floor")


func test_model_hides_when_camera_is_too_close() -> void:
	await _place(Vector3(-10.0, 0.05, 7.6))
	await _turn_to(0.0)
	await _frames_for(0.3)
	_check(_camera.camera.position.z < _camera.hide_target_distance, "wall pushes camera in close")
	_check(not _is_model_visible(), "model is hidden from a camera inside it")
	await _place(OPEN_FLOOR)
	await _frames_for(1.0)
	_check(_is_model_visible(), "model is shown again")


func test_perspective_switch() -> void:
	_check_equal(_camera.mode, CameraController.Mode.THIRD_PERSON, "third person by default")
	_check_equal(_main.hud.camera_mode_label.text, "Third person", "HUD shows third person")
	await _turn_to(40.0)
	var yaw_before := _camera.yaw
	var pitch_before := _camera.pitch

	await _tap(KEY_V)
	await _frames_for(0.1)
	_check_equal(_camera.mode, CameraController.Mode.FIRST_PERSON, "V enters first person")
	_check_equal(_main.hud.camera_mode_label.text, "First person", "HUD shows first person")
	_check(_main.hud.crosshair.visible, "crosshair is shown in first person")
	_check_near(_camera.camera.global_position.distance_to(
			_player.global_position + Vector3.UP * _camera.eye_height), 0.0, 0.02,
			"camera is at eye height")
	_check(not _is_model_visible(), "own model is hidden in first person")
	_check_equal(Vector2(_camera.yaw, _camera.pitch), Vector2(yaw_before, pitch_before),
			"aim is unchanged by switching")

	await _tap(KEY_V)
	await _frames_for(1.0)
	_check_equal(_camera.mode, CameraController.Mode.THIRD_PERSON, "V returns to third person")
	_check_near(_camera.camera.position.z, _camera.default_zoom, 0.05, "zoom is restored")
	_check(_is_model_visible(), "own model is shown in third person")


func test_movement_is_identical_in_both_modes() -> void:
	var travelled: Array[Vector3] = []
	for i in 2:
		await _place(OPEN_FLOOR)
		await _turn_to(30.0)
		var start := _player.global_position
		_hold(KEY_W)
		_hold(KEY_A)
		await _ticks(40)
		travelled.append(_player.global_position - start)
		_release(KEY_W)
		_release(KEY_A)
		await _tap(KEY_V)
	_check(travelled[0].length() > 1.0, "player moved")
	_check_near(travelled[0].distance_to(travelled[1]), 0.0, 0.1, "same path in both modes")


# --- Helpers ---

func _get_tests_to_run() -> Array[String]:
	var tests: Array[String] = []
	for method: Dictionary in get_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_"):
			tests.append(method_name)

	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--shard="):
			var parts := argument.trim_prefix("--shard=").split("/")
			var shard := parts[0].to_int()
			var shard_count := parts[1].to_int() if parts.size() == 2 else 0
			if shard < 1 or shard > shard_count:
				printerr("Invalid %s, expected for example --shard=1/4" % argument)
				return []
			var selected: Array[String] = []
			for i in range(shard - 1, tests.size(), shard_count):
				selected.append(tests[i])
			return selected
	return tests


func _start_game() -> void:
	_main = MAIN_SCENE.instantiate()
	add_child(_main)
	_player = _main.player
	_camera = _player.camera_controller
	await _place(OPEN_FLOOR)


func _stop_game() -> void:
	for key: Key in _held_keys.duplicate():
		_release(key)
	Input.flush_buffered_events()
	_main.queue_free()
	await get_tree().process_frame


func _place(new_position: Vector3, settle_ticks: int = 15) -> void:
	_player.teleport(new_position)
	await _ticks(settle_ticks)


## Turns with real mouse events until the camera faces the given yaw.
func _turn_to(yaw_degrees: float) -> void:
	var difference := rad_to_deg(angle_difference(_camera.yaw, deg_to_rad(yaw_degrees)))
	await _move_mouse(Vector2(-difference / _camera.mouse_sensitivity, 0.0))


func _is_model_visible() -> bool:
	var part := _player.model.get_child(0) as GeometryInstance3D
	return part.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _frames_for(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
	await get_tree().process_frame


func _hold(key: Key) -> void:
	_held_keys.append(key)
	_send_key(key, true)


func _release(key: Key) -> void:
	_held_keys.erase(key)
	_send_key(key, false)


func _tap(key: Key) -> void:
	_send_key(key, true)
	await _ticks(1)
	_send_key(key, false)
	await _ticks(1)


func _send_key(key: Key, is_pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = is_pressed
	Input.parse_input_event(event)


func _move_mouse(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.relative = relative
	event.screen_relative = relative
	Input.parse_input_event(event)
	for i in 2:
		await get_tree().process_frame


func _click(button: MouseButton) -> void:
	for is_pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = is_pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


## The headless display has no cursor, so this only checks in a windowed run.
func _check_cursor(expected: Input.MouseMode) -> void:
	if DisplayServer.get_name() != "headless":
		_check_equal(Input.mouse_mode, expected, "system cursor mode")


func _check_near(actual: float, expected: float, tolerance: float, what: String) -> void:
	_check(absf(actual - expected) <= tolerance, "%s (got %.3f, expected %.3f)" % [
			what, actual, expected])


func _check_equal(actual: Variant, expected: Variant, what: String) -> void:
	_check(actual == expected, "%s (got %s, expected %s)" % [what, actual, expected])


func _check(passed: bool, what: String) -> void:
	_check_count += 1
	if not passed:
		_failure_count += 1
		printerr("  FAIL %s: %s" % [_current_test, what])
