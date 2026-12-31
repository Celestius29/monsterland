class_name FurnaceScreen
extends PanelContainer
## A furnace above the player's bag: what melts, what burns, and what is done.

const SLOT_TITLES: Array[String] = ["To melt or char", "Fuel", "Finished"]

var context: GameContext
var station: Structure

var _slots: Array[ItemSlot] = []
var _fire := ProgressBar.new()
var _work := ProgressBar.new()
var _state := UiTheme.make_label("", 18, UiTheme.MUTED)
var _bag := GridContainer.new()


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(UiTheme.make_title("Furnace"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	column.add_child(row)
	for i in SLOT_TITLES.size():
		var place := VBoxContainer.new()
		place.custom_minimum_size.x = 150
		place.add_theme_constant_override("separation", 6)
		var title := UiTheme.make_label(SLOT_TITLES[i], 18, UiTheme.MUTED)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place.add_child(title)
		var slot := ItemSlot.new(i)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		slot.clicked.connect(_take_out)
		_slots.append(slot)
		place.add_child(slot)
		if i < 2:
			place.add_child(_make_bar([_work, _fire][i], [UiTheme.ACCENT, Color(0.90, 0.42, 0.14)][i]))
		row.add_child(place)
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_state)
	column.add_child(UiTheme.make_label("Your bag", 20, UiTheme.MUTED))
	_bag.columns = 8
	_bag.add_theme_constant_override("h_separation", 6)
	_bag.add_theme_constant_override("v_separation", 6)
	for i in context.player.inventory.slots.size():
		var slot := ItemSlot.new(i)
		slot.inventory = context.player.inventory
		slot.clicked.connect(_put_in)
		_bag.add_child(slot)
	column.add_child(_bag)
	column.add_child(UiTheme.make_label("Click a stack to move it across, or drag it. It goes on working while you are away.", 18, UiTheme.MUTED))
	context.player.inventory.changed.connect(_on_changed)


func show_station(new_station: Structure) -> void:
	if is_instance_valid(station) and station.contents.changed.is_connected(_on_changed):
		station.contents.changed.disconnect(_on_changed)
	station = new_station
	station.contents.changed.connect(_on_changed)


func refresh() -> void:
	if not is_instance_valid(station):
		return
	for i in _slots.size():
		_slots[i].inventory = station.contents
		_slots[i].show_stack(station.contents.slots[i].item, station.contents.slots[i].amount)
	for slot: ItemSlot in _bag.get_children():
		var stack := context.player.inventory.slots[slot.index]
		slot.show_stack(stack.item, stack.amount)
		var is_useful := stack.is_empty() or station.contents.accepts(FurnaceSlots.INPUT, stack.item) or station.contents.accepts(FurnaceSlots.FUEL, stack.item)
		slot.modulate.a = 1.0 if is_useful else 0.4


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(station):
		return
	_fire.value = station.furnace.get_burn_share()
	_work.value = station.furnace.get_progress_share()
	var obstacle := station.furnace.get_obstacle()
	if obstacle.is_empty():
		var input := Definitions.items[station.contents.slots[FurnaceSlots.INPUT].item]
		obstacle = "%s: %d left, %d seconds each" % [Definitions.items[input.smelts_into].display_name,
				station.contents.slots[FurnaceSlots.INPUT].amount, roundi(input.smelt_seconds)]
	_state.text = obstacle


func _on_changed() -> void:
	if is_visible_in_tree():
		refresh.call_deferred()


func _put_in(index: int) -> void:
	var slot := context.player.inventory.slots[index]
	if slot.is_empty():
		return
	if not station.contents.accepts(FurnaceSlots.INPUT, slot.item) and not station.contents.accepts(FurnaceSlots.FUEL, slot.item):
		context.post("That neither melts nor burns.")
		return
	context.player.inventory.send(index, station.contents)
	context.play(&"place", station.global_position, 1.1, -8.0)


func _take_out(index: int) -> void:
	station.contents.send(index, context.player.inventory)


func _make_bar(bar: ProgressBar, color: Color) -> ProgressBar:
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(130, 9)
	bar.add_theme_stylebox_override("background", UiTheme.make_box(UiTheme.SLOT, 4, 0))
	bar.add_theme_stylebox_override("fill", UiTheme.make_box(color, 4, 0))
	return bar
