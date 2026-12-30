class_name ItemSlot
extends Control
## Shows one inventory slot. Can be dragged onto another slot when
## `inventory` is set.

signal clicked(index: int)

const SIZE: float = 64.0

var index: int
var inventory: Inventory
var is_selected: bool = false:
	set(value):
		is_selected = value
		queue_redraw()

var _icon := TextureRect.new()
var _amount := UiTheme.make_overlay_label(18)


func _init(new_index: int = 0) -> void:
	index = new_index
	custom_minimum_size = Vector2(SIZE, SIZE)
	_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	_amount.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_amount.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	add_child(_amount)


func show_stack(item: StringName, amount: int) -> void:
	var is_empty := item.is_empty() or amount <= 0
	_icon.texture = null if is_empty else UiTheme.get_item_icon(item)
	_amount.text = str(amount) if amount > 1 else ""
	tooltip_text = ""
	if not is_empty:
		var definition := Definitions.items[item]
		tooltip_text = "%s\n%s" % [definition.display_name, definition.describe()]


func _draw() -> void:
	var border := UiTheme.ACCENT if is_selected else Color(0.35, 0.33, 0.28, 0.55)
	draw_style_box(UiTheme.make_box(UiTheme.SLOT, 6, 0, border), Rect2(Vector2.ZERO, size))


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(index)


func _get_drag_data(_at: Vector2) -> Variant:
	if not inventory or inventory.slots[index].is_empty():
		return null
	var preview := TextureRect.new()
	preview.texture = _icon.texture
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = Vector2(SIZE, SIZE)
	set_drag_preview(preview)
	return self


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return inventory != null and data is ItemSlot


func _drop_data(_at: Vector2, data: Variant) -> void:
	var source: ItemSlot = data
	source.inventory.swap_with(source.index, inventory, index)
