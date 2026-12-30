class_name CharacterCreator
extends Control
## Where the player decides who they are. Everything shows on the figure at once.

signal confirmed(look: Appearance)
signal cancelled

enum Page { BODY, FACE, EYES, MOUTH, HAIR, MARKS, CLOTHES }

const PAGE_NAMES: Array[String] = ["Body", "Face", "Eyes", "Nose, mouth", "Hair", "Marks", "Clothes"]
const PANEL_WIDTH: float = 560.0
const SWATCH := Vector2(38, 38)
const NAMES: Array[String] = [
	"Aldren", "Bryn", "Corin", "Dara", "Eamon", "Fenna", "Garrick", "Hesper", "Ilsa", "Joren", "Kestrel", "Linden",
	"Maren", "Nerys", "Orin", "Perrin", "Quill", "Rhea", "Soren", "Tamsin", "Ulric", "Vesper", "Wynn", "Yara"]
const SLOT_NAMES: Dictionary[LookPart.Slot, String] = {
	LookPart.Slot.SHIRT: "Shirt", LookPart.Slot.OUTER: "Over it", LookPart.Slot.TROUSERS: "Trousers", LookPart.Slot.BOOTS: "Boots",
	LookPart.Slot.GLOVES: "Hands", LookPart.Slot.BELT: "Belt", LookPart.Slot.CLOAK: "Cloak", LookPart.Slot.JEWELLERY: "Jewellery"}
## Nobody sets out without these.
const NEEDED: Array[LookPart.Slot] = [LookPart.Slot.SHIRT, LookPart.Slot.TROUSERS, LookPart.Slot.BOOTS, LookPart.Slot.BROWS]

var look: Appearance
var stage := PersonStage.new()
var page: Page = Page.BODY

var _original: Appearance
var _name_edit := LineEdit.new()
var _tabs: Array[Button] = []
var _content := VBoxContainer.new()
var _scroll := ScrollContainer.new()
var _random := RandomNumberGenerator.new()


func setup(start_look: Appearance, confirm_text: String, back_text: String = "Back") -> void:
	theme = UiTheme.get_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_random.randomize()
	_original = start_look
	look = start_look.duplicate()
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	add_child(row)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	row.add_child(_build_panel(confirm_text, back_text))
	_add_stage_hint()
	stage.show_person(look)
	show_page(Page.BODY)


func show_page(new_page: Page) -> void:
	var kept := _scroll.scroll_vertical if new_page == page else 0
	page = new_page
	for entry in _tabs.size():
		_tabs[entry].set_pressed_no_signal(entry == page)
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	match page:
		Page.BODY:
			_build_body()
		Page.FACE:
			_build_face()
		Page.EYES:
			_add_heading("Colour")
			_add_swatches(Appearance.EYE_COLORS, look.eye_color, func(color: Color) -> void: look.eye_color = color)
			_add_shapes("Eyes")
		Page.MOUTH:
			_add_shapes("Nose and mouth")
			_add_heading("Lip colour")
			_add_slider("Strength", look.lip_strength, 0.0, 1.0, func(value: float) -> void: look.lip_strength = value)
			_add_swatches([Color(0.55, 0.20, 0.18), Color(0.45, 0.08, 0.10), Color(0.62, 0.30, 0.24), Color(0.30, 0.09, 0.14), Color(0.16, 0.10, 0.13)] as Array[Color],
					look.lip_color, func(color: Color) -> void:
						look.lip_color = color
						look.lip_strength = maxf(look.lip_strength, 0.5))
			_add_heading("Ears")
			_add_shapes("Ears")
		Page.HAIR:
			_build_hair()
		Page.MARKS:
			_build_marks()
		Page.CLOTHES:
			_build_clothes()
	if new_page != Page.BODY and new_page != Page.CLOTHES:
		stage.closeness = maxf(stage.closeness, 0.92)
	elif kept == 0:
		stage.closeness = 0.0
	_scroll.set_deferred(&"scroll_vertical", kept)


func randomise() -> void:
	var kept_name := _name_edit.text
	FacePresets.randomise(look, _random)
	look.person_name = kept_name
	_refresh(true)


func reset() -> void:
	look = _original.duplicate()
	_name_edit.text = look.person_name
	stage.face_forward()
	_refresh(true)


func confirm() -> void:
	var person_name := _name_edit.text.strip_edges()
	look.person_name = person_name if not person_name.is_empty() else NAMES.pick_random()
	confirmed.emit(look)


# --- Pages ---

func _build_body() -> void:
	_add_heading("Build")
	_add_choices(["Broad", "Slight"], Appearance.FRAMES.find(look.frame), func(index: int) -> void: look.frame = Appearance.FRAMES[index])
	_add_heading("Figure")
	var names: Array = FacePresets.FIGURES.map(func(entry: Dictionary) -> String: return entry["name"])
	_add_choices(names, -1, func(index: int) -> void: FacePresets.set_figure(look, index))
	for entry: Array in [[&"muscle", "Muscle"], [&"heavy", "Weight"], [&"slim", "Leanness"]]:
		_add_slider(entry[1], look.shapes.get(entry[0], 0.0), 0.0, 1.0, func(value: float) -> void: look.set_shape(entry[0], value))
	_add_slider("Height", look.height, Appearance.HEIGHT_RANGE.x, Appearance.HEIGHT_RANGE.y, func(value: float) -> void: look.height = value)
	_add_slider("Age", look.age, 0.0, 1.0, func(value: float) -> void: look.age = value)
	_add_heading("Skin")
	var tones: Array[Color] = []
	for color: Color in SKIN_SWATCHES:
		tones.append(color)
	_add_swatches(tones, tones[look.tone], func(color: Color) -> void: look.tone = tones.find(color))


func _build_face() -> void:
	_add_heading("Start from")
	var names: Array = FacePresets.FACES.map(func(entry: Dictionary) -> String: return entry["name"])
	_add_choices(names, -1, func(index: int) -> void:
		FacePresets.set_face(look, index)
		show_page.call_deferred(Page.FACE))
	_add_shapes("Face")


func _build_hair() -> void:
	_add_heading("Style")
	_add_parts(LookPart.Slot.HAIR, "Shaven", false)
	_add_heading("Colour")
	_add_swatches(Appearance.HAIR_COLORS, look.hair_color, func(color: Color) -> void:
		if look.beard_color.is_equal_approx(look.hair_color):
			look.beard_color = color
		look.hair_color = color)
	_add_heading("Brows")
	_add_parts(LookPart.Slot.BROWS, "", false)
	_add_heading("Beard")
	_add_parts(LookPart.Slot.BEARD, "None", false)
	_add_slider("Stubble", look.stubble, 0.0, 1.0, func(value: float) -> void: look.stubble = value)
	_add_swatches(Appearance.HAIR_COLORS, look.beard_color, func(color: Color) -> void: look.beard_color = color)


func _build_marks() -> void:
	_add_slider("Freckles", look.freckles, 0.0, 1.0, func(value: float) -> void: look.freckles = value)
	_add_heading("Scar")
	_add_choices(Appearance.SCARS, look.scar, func(index: int) -> void: look.scar = index)
	_add_heading("Tattoo")
	_add_choices(Appearance.MARKINGS, look.marking, func(index: int) -> void: look.marking = index)
	_add_swatches(Appearance.MARKING_COLORS, look.marking_color, func(color: Color) -> void: look.marking_color = color)


func _build_clothes() -> void:
	_add_heading("Outfit")
	var names: Array = FacePresets.OUTFITS.map(func(entry: Dictionary) -> String: return entry["name"])
	_add_choices(names, -1, func(index: int) -> void:
		FacePresets.set_outfit(look, index)
		show_page.call_deferred(Page.CLOTHES))
	for slot: LookPart.Slot in SLOT_NAMES:
		_add_heading(SLOT_NAMES[slot])
		_add_parts(slot, "" if slot in NEEDED else "None", true)
		var part := look.get_part(slot)
		if part and not part.dyes.is_empty():
			var dyes: Array[Color] = [part.color]
			for dye: Color in part.dyes:
				dyes.append(dye)
			_add_swatches(dyes, look.dyes.get(slot, part.color), func(color: Color) -> void: look.dyes[slot] = color)


# --- Building blocks ---

const SKIN_SWATCHES: Array[Color] = [
	Color(0.93, 0.78, 0.70), Color(0.88, 0.70, 0.59), Color(0.85, 0.67, 0.53), Color(0.76, 0.56, 0.41), Color(0.66, 0.46, 0.33),
	Color(0.55, 0.37, 0.25), Color(0.44, 0.28, 0.19), Color(0.32, 0.20, 0.14), Color(0.22, 0.135, 0.10)]


func _build_panel(confirm_text: String, back_text: String) -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = PANEL_WIDTH
	var box := UiTheme.make_box(Color(0.075, 0.078, 0.072, 0.96), 0, 28)
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(UiTheme.make_title("Who are you?"))
	_name_edit.text = look.person_name
	_name_edit.placeholder_text = "Your name"
	_name_edit.max_length = 24
	column.add_child(_name_edit)
	var bar := HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)
	var group := ButtonGroup.new()
	for entry: Page in Page.values():
		var tab := _make_choice(PAGE_NAMES[entry], group)
		tab.pressed.connect(show_page.bind(entry))
		_tabs.append(tab)
		bar.add_child(tab)
	column.add_child(bar)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	_scroll.add_child(_content)
	column.add_child(_scroll)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	for entry: Array in [["Surprise me", randomise], ["Start over", reset]]:
		var button := UiTheme.make_button(entry[0], entry[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tools.add_child(button)
	column.add_child(tools)
	var ends := HBoxContainer.new()
	ends.add_theme_constant_override("separation", 8)
	var back := UiTheme.make_button(back_text, func() -> void: cancelled.emit())
	ends.add_child(back)
	var done := UiTheme.make_button(confirm_text, confirm)
	done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.52, 0.34, 0.12), 6, 10))
	done.add_theme_stylebox_override("hover", UiTheme.make_box(Color(0.62, 0.42, 0.16), 6, 10))
	ends.add_child(done)
	column.add_child(ends)
	return panel


func _add_stage_hint() -> void:
	var hint := UiTheme.make_overlay_label(18, UiTheme.MUTED)
	hint.text = "Drag to turn. Scroll to come closer."
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 28
	hint.offset_top = -48
	hint.offset_bottom = -20
	add_child(hint)


func _add_heading(text: String) -> void:
	var label := UiTheme.make_label(text, 18, UiTheme.MUTED)
	_content.add_child(label)


func _add_shapes(group: String) -> void:
	for entry: Array in Appearance.FACE_SHAPES[group]:
		var low := 0.0 if entry[0] == &"ear_point" else -FacePresets.REACH
		_add_slider(entry[1], look.shapes.get(entry[0], 0.0), low, FacePresets.REACH, func(value: float) -> void: look.set_shape(entry[0], value))


func _add_choices(names: Array, current: int, pick: Callable) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var group := ButtonGroup.new()
	for i in names.size():
		var button := _make_choice(names[i], group)
		button.set_pressed_no_signal(i == current)
		button.pressed.connect(func() -> void:
			pick.call(i)
			_refresh())
		flow.add_child(button)
	_content.add_child(flow)


func _add_parts(slot: LookPart.Slot, none: String, has_dyes: bool) -> void:
	var parts := Definitions.get_looks(slot).filter(func(part: LookPart) -> bool: return part.is_starting)
	var ids: Array[StringName] = []
	var names: Array[String] = []
	if not none.is_empty():
		ids.append(&"")
		names.append(none)
	for part: LookPart in parts:
		ids.append(part.id)
		names.append(part.display_name)
	_add_choices(names, ids.find(look.parts.get(slot, &"")), func(index: int) -> void:
		look.dyes.erase(slot)
		look.wear(slot, ids[index])
		if has_dyes:
			# The colours on offer belong to the garment.
			show_page.call_deferred(page))


func _add_swatches(colors: Array[Color], current: Color, pick: Callable) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	var group := ButtonGroup.new()
	for color: Color in colors:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = SWATCH
		var shown := color
		if colors != SKIN_SWATCHES:
			# Dyes are kept as light reflects them, which looks too dark on a button.
			shown = color.linear_to_srgb() if maxf(color.r, maxf(color.g, color.b)) < 0.5 else color
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			var is_on := state.contains("pressed")
			button.add_theme_stylebox_override(state, UiTheme.make_box(shown, 19, 0, UiTheme.TEXT if is_on else (UiTheme.MUTED if state == "hover" else Color.TRANSPARENT)))
		button.set_pressed_no_signal(color.is_equal_approx(current))
		button.pressed.connect(func() -> void:
			pick.call(color)
			_refresh())
		flow.add_child(button)
	_content.add_child(flow)


func _add_slider(text: String, value: float, low: float, high: float, change: Callable) -> void:
	var row := HBoxContainer.new()
	var label := UiTheme.make_label(text)
	label.custom_minimum_size.x = 210
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.01
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size.y = 28
	# Scrolling the page must not change what the pointer happens to pass over.
	slider.scrollable = false
	slider.value_changed.connect(func(current: float) -> void:
		change.call(current)
		_refresh())
	row.add_child(slider)
	_content.add_child(row)


func _make_choice(text: String, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.add_theme_font_size_override("font_size", 18)
	for state: String in ["pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, UiTheme.make_box(Color(0.36, 0.25, 0.11), 6, 8, UiTheme.ACCENT))
	button.add_theme_stylebox_override("normal", UiTheme.make_box(Color(0.20, 0.195, 0.175, 0.95), 6, 8))
	button.add_theme_stylebox_override("hover", UiTheme.make_box(Color(0.29, 0.275, 0.235), 6, 8))
	button.add_theme_color_override("font_pressed_color", UiTheme.TEXT)
	button.add_theme_color_override("font_hover_pressed_color", UiTheme.TEXT)
	return button


func _refresh(has_new_page: bool = false) -> void:
	stage.show_person(look)
	if has_new_page:
		show_page(page)
