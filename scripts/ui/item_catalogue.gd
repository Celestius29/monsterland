class_name ItemCatalogue
extends VBoxContainer
## Every item there is, for creative worlds. A click puts a full stack into the bag, and
## a stack dropped here is gone.

var _inventory: Inventory
var _context: GameContext
var _slots: Dictionary[StringName, ItemSlot] = {}


func setup(context: GameContext) -> void:
	_context = context
	_inventory = context.player.inventory
	add_theme_constant_override("separation", 14)
	var search := LineEdit.new()
	search.placeholder_text = "Search"
	search.max_length = 28
	search.text_changed.connect(show_matches)
	add_child(search)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(640, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for item: ItemDefinition in _sort_items():
		var slot := ItemSlot.new()
		slot.show_stack(item.id, 1)
		slot.clicked.connect(func(_index: int) -> void: take(item.id))
		_slots[item.id] = slot
		grid.add_child(slot)
	for target: Control in [scroll, grid] + _slots.values():
		target.set_drag_forwarding(Callable(), _can_discard, _discard)
	add_child(UiTheme.make_label("Click for a full stack. Drag a stack here to get rid of it.", 18, UiTheme.MUTED))


func take(item: StringName) -> void:
	var stack := Definitions.items[item].max_stack
	if _inventory.add(item, stack) == stack:
		_context.post("Your bag is full. Drag something out of it first.")
	elif _context.sounds:
		_context.sounds.play(&"pickup", -8.0)


func show_matches(text: String) -> void:
	var wanted := text.strip_edges()
	for item: StringName in _slots:
		_slots[item].visible = wanted.is_empty() or Definitions.items[item].display_name.containsn(wanted)


func get_shown() -> Array[StringName]:
	var shown: Array[StringName] = []
	for item: StringName in _slots:
		if _slots[item].visible:
			shown.append(item)
	return shown


func _sort_items() -> Array[ItemDefinition]:
	var items: Array[ItemDefinition] = []
	items.assign(Definitions.items.values())
	items.sort_custom(func(a: ItemDefinition, b: ItemDefinition) -> bool:
		return a.category < b.category if a.category != b.category else a.display_name < b.display_name)
	return items


func _can_discard(_at: Vector2, data: Variant) -> bool:
	return data is ItemSlot and (data as ItemSlot).inventory == _inventory


func _discard(_at: Vector2, data: Variant) -> void:
	_inventory.discard((data as ItemSlot).index)
