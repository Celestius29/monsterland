class_name ChestScreen
extends PanelContainer
## A chest above the player's bag. Clicking moves a stack across, and dragging puts it
## in a certain place.

var context: GameContext
var chest: Structure

var _chest_grid := GridContainer.new()
var _bag_grid := GridContainer.new()


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)
	column.add_child(UiTheme.make_title("Chest"))
	column.add_child(_chest_grid)
	column.add_child(UiTheme.make_label("Your bag", 20, UiTheme.MUTED))
	column.add_child(_bag_grid)
	column.add_child(UiTheme.make_label("Click a stack to move it across, or drag it.", 18, UiTheme.MUTED))
	for grid: GridContainer in [_chest_grid, _bag_grid]:
		grid.columns = 8
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
	context.player.inventory.changed.connect(_on_changed)


func show_chest(new_chest: Structure) -> void:
	if is_instance_valid(chest) and chest.contents.changed.is_connected(_on_changed):
		chest.contents.changed.disconnect(_on_changed)
	chest = new_chest
	chest.contents.changed.connect(_on_changed)


func refresh() -> void:
	if not is_instance_valid(chest):
		return
	_fill(_chest_grid, chest.contents, context.player.inventory)
	_fill(_bag_grid, context.player.inventory, chest.contents)


func _on_changed() -> void:
	if is_visible_in_tree():
		refresh.call_deferred()


func _fill(grid: GridContainer, from: Inventory, to: Inventory) -> void:
	if grid.get_child_count() != from.slots.size():
		for child: Node in grid.get_children():
			child.free()
		for i in from.slots.size():
			var slot := ItemSlot.new(i)
			slot.clicked.connect(func(index: int) -> void: slot.inventory.send(index, _get_other(slot.inventory)))
			grid.add_child(slot)
	for i in from.slots.size():
		var slot: ItemSlot = grid.get_child(i)
		slot.inventory = from
		slot.show_stack(from.slots[i].item, from.slots[i].amount)


func _get_other(inventory: Inventory) -> Inventory:
	return chest.contents if inventory == context.player.inventory else context.player.inventory
