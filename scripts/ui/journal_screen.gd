class_name JournalScreen
extends PanelContainer
## What there is to do, what has been done, and every lesson to read again.

enum Page { TASKS, LESSONS }

var context: GameContext

var _tabs := HBoxContainer.new()
var _body := VBoxContainer.new()
var _page: Page = Page.TASKS


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	column.add_child(UiTheme.make_title("Journal"))
	_tabs.add_theme_constant_override("separation", 8)
	column.add_child(_tabs)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(860, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	scroll.add_child(_body)
	column.add_child(scroll)


func refresh() -> void:
	for box: Node in [_tabs, _body]:
		for child: Node in box.get_children():
			child.queue_free()
	for entry: Array in [["Tasks", Page.TASKS], ["Lessons", Page.LESSONS]]:
		var tab := UiTheme.make_button(entry[0], func() -> void:
			_page = entry[1]
			refresh())
		if _page == entry[1]:
			tab.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.26, 0.24, 0.19), 6, 10, UiTheme.ACCENT))
		_tabs.add_child(tab)
	if _page == Page.TASKS:
		_show_tasks()
	else:
		_show_lessons()


func _show_tasks() -> void:
	var step := context.objectives.get_current()
	if step:
		_add_entry(step.title, KeyBindings.fill_in(step.hint), "Lesson" if step.is_lesson else "Your path", UiTheme.ACCENT)
	for quest: QuestDefinition in context.quests.get_open():
		var is_ready := context.quests.get_status(quest.id) == QuestLog.Status.READY
		var note := quest.report if is_ready else "%s   %d / %d" % [quest.goal, context.quests.get_progress(quest), context.quests.get_target_amount(quest)]
		_add_entry(quest.title, quest.description + "\n" + note, Definitions.people[quest.giver].display_name, UiTheme.STAMINA.lightened(0.2) if is_ready else UiTheme.TEXT)
	if not step and context.quests.get_open().is_empty():
		_add_entry("Nothing pressing", "Explore, build, and raise companions as you like. People in the hamlet may need a hand.", "", UiTheme.TEXT)
	for quest: QuestDefinition in context.quests.get_done():
		_add_entry(quest.title, "Done for %s." % Definitions.people[quest.giver].display_name, "", UiTheme.MUTED)


func _show_lessons() -> void:
	if context.objectives.is_teaching():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var is_paused := context.objectives.is_paused
		row.add_child(UiTheme.make_button("Go on with the lessons" if is_paused else "Put lessons off", func() -> void:
			context.guide.set_paused(not is_paused)
			refresh()))
		var skip := Button.new()
		skip.text = "Skip the lessons"
		skip.tooltip_text = "You get what the lessons would have given you. Meeting Maren and choosing a companion stay."
		skip.pressed.connect(func() -> void:
			if skip.text == "Skip the lessons":
				skip.text = "Really skip them?"
			else:
				context.guide.skip_lessons()
				refresh())
		row.add_child(skip)
		_body.add_child(row)
	var past := context.objectives.get_past_lessons()
	if past.is_empty():
		_body.add_child(UiTheme.make_label("What you learn is written down here.", 19, UiTheme.MUTED))
	var stage := ""
	for lesson: ObjectiveDefinition in past:
		if lesson.stage != stage:
			stage = lesson.stage
			_body.add_child(UiTheme.make_title(stage, 25))
		_add_entry(lesson.title, KeyBindings.fill_in(lesson.tip if not lesson.tip.is_empty() else lesson.hint), "", UiTheme.TEXT)


func _add_entry(title: String, text: String, source: String, color: Color) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.14, 0.14, 0.128, 0.9), 6, 12))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	var head := HBoxContainer.new()
	var label := UiTheme.make_label(title, 21, color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	head.add_child(UiTheme.make_label(source, 18, UiTheme.MUTED))
	column.add_child(head)
	var body := UiTheme.make_label(text, 19, UiTheme.MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 780
	column.add_child(body)
	_body.add_child(panel)
