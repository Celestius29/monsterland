class_name InventoryScreen
extends PanelContainer
## The bag on the left and everything that can be made on the right.

var context: GameContext

var _slots: Array[ItemSlot] = []
var _recipes := VBoxContainer.new()
var _stations := UiTheme.make_label("", 18, UiTheme.MUTED)
var _picked: int = -1


func setup(new_context: GameContext) -> void:
	context = new_context
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	add_child(row)
	row.add_child(_build_bag())
	row.add_child(_build_pages() if context.is_creative else _build_crafting())
	context.player.inventory.changed.connect(func() -> void:
		if is_visible_in_tree():
			refresh.call_deferred())


func refresh() -> void:
	for i in _slots.size():
		var stack := context.player.inventory.slots[i]
		_slots[i].show_stack(stack.item, stack.amount)
		_slots[i].is_selected = i == _picked
	var stations := context.settlement.get_stations_near(context.player.controller.global_position)
	# Only the ones something can be crafted at.
	stations = stations.filter(func(id: StringName) -> bool: return Definitions.pieces.has(id))
	var names := stations.map(func(id: StringName) -> String: return Definitions.pieces[id].display_name.to_lower())
	_stations.text = "By hand" if names.is_empty() else "By hand, " + ", ".join(names)
	for row: RecipeRow in _recipes.get_children():
		row.refresh(context.player.inventory, stations)


func _build_bag() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.add_child(UiTheme.make_title("Bag"))
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	var bar := grid.duplicate()
	for i in context.player.inventory.slots.size():
		var slot := ItemSlot.new(i)
		slot.inventory = context.player.inventory
		slot.clicked.connect(_on_slot_clicked)
		_slots.append(slot)
		(bar if i < Inventory.HOTBAR_SIZE else grid).add_child(slot)
	column.add_child(grid)
	column.add_child(UiTheme.make_label("Your bar", 18, UiTheme.MUTED))
	column.add_child(bar)
	var tip := UiTheme.make_label("Drag items, or click one and then its new place.", 18, UiTheme.MUTED)
	column.add_child(tip)
	return column


## In creative worlds, everything there is stands beside what can be made.
func _build_pages() -> Control:
	var pages := TabContainer.new()
	var catalogue := ItemCatalogue.new()
	catalogue.name = "Everything"
	catalogue.setup(context)
	pages.add_child(catalogue)
	var crafting := _build_crafting()
	crafting.name = "Craft"
	pages.add_child(crafting)
	return pages


func _build_crafting() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.add_child(UiTheme.make_title("Craft"))
	column.add_child(_stations)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_recipes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipes.add_theme_constant_override("separation", 6)
	scroll.add_child(_recipes)
	column.add_child(scroll)
	for item: ItemDefinition in Crafting.get_recipes():
		var row := RecipeRow.new(item)
		row.craft_requested.connect(_craft)
		_recipes.add_child(row)
	return column


func _craft(item: ItemDefinition) -> void:
	var stations := context.settlement.get_stations_near(context.player.controller.global_position)
	if Crafting.craft(item, context.player.inventory, stations):
		context.sounds.play(&"craft", -6.0)
		context.objectives.notify(StringName("craft:" + item.id))
		context.player.progress.gain_experience(4)
	else:
		var reason := Crafting.get_obstacle(item, context.player.inventory, stations)
		context.post(reason + "." if not reason.is_empty() else "Your bag is full.")


func _on_slot_clicked(index: int) -> void:
	if _picked < 0:
		_picked = index if not context.player.inventory.slots[index].is_empty() else -1
		refresh()
	else:
		var from := _picked
		_picked = -1
		context.player.inventory.move(from, index)
		refresh()
