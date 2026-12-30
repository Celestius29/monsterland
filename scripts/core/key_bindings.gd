class_name KeyBindings
extends RefCounted
## Which key or mouse button does what.
##
## The input map in project.godot holds the defaults. The player's changes are a
## dictionary of action to code, such as "key:87" or "mouse:1", kept in Settings.
## Every action has exactly one key, so changing to a key in use swaps the two.

## The actions a player can change, by heading.
const GROUPS: Dictionary[String, Dictionary] = {
	"Moving": {
		&"move_forward": "Forward", &"move_backward": "Back", &"move_left": "Left", &"move_right": "Right",
		&"sprint": "Sprint", &"walk": "Walk slowly", &"jump": "Jump, or swim up",
		&"dodge": "Dodge", &"crouch": "Crouch or stand"},
	"Hands": {
		&"primary_action": "Strike, gather, dig, build. Hold for a heavy blow",
		&"secondary_action": "Guard, eat, feed, throw, raise ground",
		&"interact": "Use what you point at",
		&"rotate_piece": "Turn a building piece", &"dismantle": "Take down a building piece"},
	"Companions": {
		&"summon": "Call or send back", &"command_attack": "Send to attack",
		&"companion_ability": "Its strongest skill", &"companion_stay": "Stay or follow"},
	"Screens and view": {
		&"inventory": "Bag and crafting", &"companions": "Companions", &"map": "Map", &"journal": "Journal",
		&"toggle_camera": "First or third person", &"zoom_in": "Zoom in", &"zoom_out": "Zoom out"},
	"Bar": {
		&"hotbar_1": "Slot 1", &"hotbar_2": "Slot 2", &"hotbar_3": "Slot 3", &"hotbar_4": "Slot 4",
		&"hotbar_5": "Slot 5", &"hotbar_6": "Slot 6", &"hotbar_7": "Slot 7", &"hotbar_8": "Slot 8"},
}

## Actions that are held down. The mouse wheel can't be held.
const HELD_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_backward", &"move_left", &"move_right", &"sprint", &"walk", &"jump", &"primary_action", &"secondary_action"]
## Actions that also close a screen, so they must leave the mouse free to use it.
const SCREEN_ACTIONS: Array[StringName] = [&"inventory", &"companions", &"map", &"journal"]
## Escape always pauses, so that no change can lock the player out of the menu.
const RESERVED_KEYS: Array[Key] = [KEY_NONE, KEY_ESCAPE, KEY_META, KEY_PRINT]

const MOUSE_NAMES: Dictionary[int, String] = {
	MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_WHEEL_UP: "Wheel up", MOUSE_BUTTON_WHEEL_DOWN: "Wheel down",
	MOUSE_BUTTON_WHEEL_LEFT: "Wheel left", MOUSE_BUTTON_WHEEL_RIGHT: "Wheel right",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4", MOUSE_BUTTON_XBUTTON2: "Mouse 5"}


static func get_label(action: StringName) -> String:
	for group: Dictionary in GROUPS.values():
		if group.has(action):
			return group[action]
	return ""


## Makes the input map match the defaults plus these changes.
static func apply(changes: Dictionary[StringName, String]) -> void:
	for action: StringName in _get_actions():
		var code := get_code(action, changes)
		var events := InputMap.action_get_events(action)
		if events.size() == 1 and _to_code(events[0]) == code:
			continue
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, _to_event(code))


static func get_code(action: StringName, changes: Dictionary[StringName, String]) -> String:
	return changes.get(action, _get_default(action))


## Puts an action on the key or button of an event. Returns what to tell the
## player: why it can't be done, which action moved, or nothing.
static func change(changes: Dictionary[StringName, String], action: StringName, event: InputEvent) -> String:
	var wanted := _to_code(event)
	var current := get_code(action, changes)
	if wanted == current:
		return ""
	if not _can_use(action, wanted):
		return "%s can't be used for that." % get_code_text(wanted)
	var swapped: Array[StringName] = []
	for other: StringName in _get_actions():
		if other != action and get_code(other, changes) == wanted:
			if not _can_use(other, current):
				return "%s is taken by \"%s\", which can't use %s instead." % [
						get_code_text(wanted), get_label(other), get_code_text(current)]
			swapped.append(other)
	_set_code(changes, action, wanted)
	for other: StringName in swapped:
		_set_code(changes, other, current)
	if swapped.is_empty():
		return ""
	return "Swapped: \"%s\" is now %s." % [get_label(swapped[0]), get_code_text(current)]


## Drops anything a damaged or hand-edited settings file should not contain.
static func clean(loaded: Dictionary) -> Dictionary[StringName, String]:
	var changes: Dictionary[StringName, String] = {}
	for action: StringName in _get_actions():
		var code: Variant = loaded.get(action)
		if code is String and _can_use(action, code):
			_set_code(changes, action, code)
	return changes


## The name of the key an action is on now, such as "E" or "Left click".
static func get_text(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	return get_code_text(_to_code(events[0])) if not events.is_empty() else "?"


static func get_code_text(code: String) -> String:
	var number := code.get_slice(":", 1).to_int()
	if code.begins_with("mouse:"):
		return MOUSE_NAMES.get(number, "Mouse %d" % number)
	# Keys are stored by position. Show what is printed on this keyboard there.
	var key := number as Key
	if DisplayServer.get_name() != "headless":
		var printed := DisplayServer.keyboard_get_label_from_physical(key)
		key = printed if printed != KEY_NONE else key
	var text := OS.get_keycode_string(key)
	return text if not text.is_empty() else "Key %d" % number


## Replaces names in braces with keys: "Press {interact}" becomes "Press E".
static func fill_in(text: String) -> String:
	var from := text.find("{")
	while from >= 0:
		var to := text.find("}", from)
		if to < 0:
			break
		var action := StringName(text.substr(from + 1, to - from - 1))
		var key_text := get_text(action) if InputMap.has_action(action) else String(action)
		# "Left click" inside a sentence becomes "left click".
		var starts_sentence := from == 0 or text.substr(0, from).ends_with(". ")
		if not starts_sentence and key_text.contains(" click"):
			key_text = key_text.to_lower()
		text = text.substr(0, from) + key_text + text.substr(to + 1)
		from = text.find("{", from + key_text.length())
	return text


static func _get_actions() -> Array[StringName]:
	var actions: Array[StringName] = []
	for group: Dictionary in GROUPS.values():
		actions.append_array(group.keys())
	return actions


static func _get_default(action: StringName) -> String:
	return _to_code(ProjectSettings.get_setting("input/" + action)["events"][0])


static func _set_code(changes: Dictionary[StringName, String], action: StringName, code: String) -> void:
	if code == _get_default(action):
		changes.erase(action)
	else:
		changes[action] = code


static func _can_use(action: StringName, code: String) -> bool:
	var number := code.get_slice(":", 1).to_int()
	if code.begins_with("key:"):
		return number not in RESERVED_KEYS and number > 0
	if not code.begins_with("mouse:") or not MOUSE_NAMES.has(number):
		return false
	var is_wheel := number >= MOUSE_BUTTON_WHEEL_UP and number <= MOUSE_BUTTON_WHEEL_RIGHT
	if action in SCREEN_ACTIONS:
		return not is_wheel and number not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	return not (is_wheel and action in HELD_ACTIONS)


static func _to_code(event: InputEvent) -> String:
	var key := event as InputEventKey
	if key:
		return "key:%d" % (key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	var button := event as InputEventMouseButton
	return "mouse:%d" % button.button_index if button else ""


static func _to_event(code: String) -> InputEvent:
	var number := code.get_slice(":", 1).to_int()
	if code.begins_with("mouse:"):
		var button := InputEventMouseButton.new()
		button.device = -1
		button.button_index = number as MouseButton
		return button
	var key := InputEventKey.new()
	key.device = -1
	key.physical_keycode = number as Key
	return key
