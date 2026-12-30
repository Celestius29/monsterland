class_name TestSuite
extends Node
## Runs every method whose name starts with "test_" and quits with code 0 if all
## checks pass, or 1 otherwise. "-- --shard=1/4" runs a quarter of the tests, so
## that several headless processes can share the work. "--only=name" runs the tests
## whose names contain that text.

var _held_keys: Array[Key] = []
var _check_count: int = 0
var _failure_count: int = 0
var _current_test: String = ""


func _ready() -> void:
	await _before_all()
	for method_name: String in _get_tests_to_run():
		_current_test = method_name
		print(method_name)
		await _before_each()
		await call(method_name)
		for key: Key in _held_keys.duplicate():
			_release(key)
		Input.flush_buffered_events()
		await _after_each()
	await _after_all()
	print("\n%d checks, %d failed" % [_check_count, _failure_count])
	get_tree().quit(1 if _failure_count > 0 or _check_count == 0 else 0)


func _before_all() -> void:
	pass


func _before_each() -> void:
	pass


func _after_each() -> void:
	pass


func _after_all() -> void:
	pass


func _get_tests_to_run() -> Array[String]:
	var tests: Array[String] = []
	for method: Dictionary in get_method_list():
		var method_name: String = method["name"]
		if method_name.begins_with("test_"):
			tests.append(method_name)

	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			return tests.filter(func(test: String) -> bool: return argument.trim_prefix("--only=") in test)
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


## Delivers each event at once. Otherwise it waits for the next drawn frame, which
## on a busy computer can come after several physics ticks.
func _tap(key: Key) -> void:
	_send_key(key, true)
	Input.flush_buffered_events()
	await _ticks(1)
	_send_key(key, false)
	Input.flush_buffered_events()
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
