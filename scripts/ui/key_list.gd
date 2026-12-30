class_name KeyList
extends VBoxContainer
## Every action with its key. Clicking a key waits for a new one.

signal keys_changed

var _keys: Dictionary[StringName, String]
var _buttons: Dictionary[StringName, Button] = {}
var _note := UiTheme.make_label("", 18, UiTheme.MUTED)
## The action waiting for a key, or empty.
var _waiting: StringName


func setup(keys: Dictionary[StringName, String]) -> void:
	_keys = keys
	add_theme_constant_override("separation", 10)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Room for two lines, so that a long message does not move the list. A plain
	# Control, because a wrapping label asks for a huge height before it has a width.
	var note_space := Control.new()
	note_space.custom_minimum_size.y = 52
	note_space.add_child(_note)
	add_child(note_space)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	scroll.add_child(rows)
	for group: String in KeyBindings.GROUPS:
		rows.add_child(UiTheme.make_label(group, 20, UiTheme.ACCENT))
		for action: StringName in KeyBindings.GROUPS[group]:
			rows.add_child(_make_row(action))
	_show("")


func _make_row(action: StringName) -> Control:
	var row := HBoxContainer.new()
	var label := UiTheme.make_label(KeyBindings.get_label(action))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := UiTheme.make_button("", _wait_for.bind(action))
	button.custom_minimum_size.x = 190
	_buttons[action] = button
	row.add_child(button)
	# Keeps the buttons clear of the scroll bar.
	var gap := Control.new()
	gap.custom_minimum_size.x = 10
	row.add_child(gap)
	return row


## Runs before the screens see the event, because children get input first.
func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var action := _waiting
	_waiting = &""
	var key := event as InputEventKey
	if key and KEY_ESCAPE in [key.physical_keycode, key.keycode]:
		_show("")
		return
	var message := KeyBindings.change(_keys, action, event)
	keys_changed.emit()
	_show(message)


func _wait_for(action: StringName) -> void:
	_waiting = action
	_show("Press a key or mouse button for \"%s\". Esc cancels." % KeyBindings.get_label(action))


func _show(message: String) -> void:
	_note.text = message if not message.is_empty() else "Click a key to change it. Esc always pauses, and can't be changed."
	for action: StringName in _buttons:
		var is_waiting := action == _waiting
		_buttons[action].text = "Press a key" if is_waiting else KeyBindings.get_code_text(KeyBindings.get_code(action, _keys))
		_buttons[action].add_theme_color_override("font_color", UiTheme.ACCENT if is_waiting else UiTheme.TEXT)
