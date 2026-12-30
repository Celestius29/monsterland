class_name DialoguePanel
extends PanelContainer
## A conversation at the bottom of the screen. Lines appear letter by letter; a click or
## a key shows the rest, and then the next.

signal finished

const LETTERS_PER_SECOND: float = 46.0

var dialogue: Dialogue

var _name := UiTheme.make_title("", 28)
var _trade := UiTheme.make_label("", 18, UiTheme.MUTED)
var _text := RichTextLabel.new()
var _choices := VBoxContainer.new()
var _line: int = 0
var _shown: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(980, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(_name)
	_trade.size_flags_vertical = Control.SIZE_SHRINK_END
	head.add_child(_trade)
	column.add_child(head)
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(930, 64)
	_text.add_theme_font_size_override("normal_font_size", 23)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_text)
	_choices.add_theme_constant_override("separation", 6)
	column.add_child(_choices)


func begin(npc: Npc) -> void:
	dialogue = Dialogue.new(npc)
	dialogue.ended.connect(finished.emit)
	_name.text = npc.definition.display_name
	_trade.text = npc.definition.trade
	npc.begin_talk()
	dialogue.begin()
	_show_node()


## Call when the panel closes, however that happened.
func leave() -> void:
	if dialogue and is_instance_valid(dialogue.npc):
		dialogue.npc.end_talk()
	dialogue = null


func _process(delta: float) -> void:
	if not dialogue or not is_visible_in_tree():
		return
	var length := _text.get_total_character_count()
	if _shown < length:
		_shown += LETTERS_PER_SECOND * delta
		_text.visible_characters = mini(int(_shown), length)
		if _shown >= length:
			_finish_line()


func _input(event: InputEvent) -> void:
	if not dialogue or not is_visible_in_tree() or _choices.get_child_count() > 0:
		return
	var click := event as InputEventMouseButton
	if (click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		advance()


## Shows the whole line, or goes on to the next.
func advance() -> void:
	if not dialogue:
		return
	if _shown < _text.get_total_character_count():
		_shown = INF
		_text.visible_characters = -1
		_finish_line()
	elif _line + 1 < dialogue.lines.size():
		_line += 1
		_show_line()


func pick(index: int) -> void:
	dialogue.choose(index)
	if dialogue and is_visible_in_tree():
		_show_node()


func _show_node() -> void:
	_line = 0
	_show_line()


func _show_line() -> void:
	_clear_choices()
	if dialogue.lines.is_empty():
		return
	_text.text = dialogue.lines[_line]
	_text.visible_characters = 0
	_shown = 0.0
	dialogue.npc.speak(true)


func _finish_line() -> void:
	dialogue.npc.speak(false)
	if _line + 1 < dialogue.lines.size():
		return
	for i in dialogue.choices.size():
		var button := UiTheme.make_button("  " + str(dialogue.choices[i]["say"]), pick.bind(i))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_choices.add_child(button)
		if i == 0:
			button.grab_focus.call_deferred()


func _clear_choices() -> void:
	for child: Node in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
