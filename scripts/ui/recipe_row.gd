class_name RecipeRow
extends PanelContainer
## One craftable item with its ingredients.

signal craft_requested(item: ItemDefinition)

var item: ItemDefinition

var _needs := HBoxContainer.new()
var _note := UiTheme.make_label("", 17, UiTheme.MUTED)
var _button: Button


func _init(new_item: ItemDefinition) -> void:
	item = new_item
	add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.14, 0.14, 0.128, 0.9), 6, 10))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	row.add_child(_make_icon(item.id, 52))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	var amount := " x%d" % item.crafted_amount if item.crafted_amount > 1 else ""
	column.add_child(UiTheme.make_label(item.display_name + amount, 20))
	_needs.add_theme_constant_override("separation", 5)
	column.add_child(_needs)
	row.add_child(column)
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_note)
	_button = UiTheme.make_button("Craft", func() -> void: craft_requested.emit(item))
	_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_button)
	for ingredient: StringName in item.ingredients:
		_needs.add_child(_make_icon(RecipeDefinition.get_example(ingredient), 26))
		var label := UiTheme.make_label("", 17)
		label.set_meta(&"ingredient", ingredient)
		_needs.add_child(label)


func refresh(inventory: Inventory, stations: Array[StringName]) -> void:
	tooltip_text = item.describe()
	for child: Node in _needs.get_children():
		if child is Label:
			var ingredient: StringName = child.get_meta(&"ingredient")
			var has := Cooking.count_available(ingredient, inventory)
			var needed := item.ingredients[ingredient]
			(child as Label).text = "%s %d/%d  " % [RecipeDefinition.get_ingredient_name(ingredient), has, needed]
			(child as Label).add_theme_color_override("font_color", UiTheme.TEXT if has >= needed else Color(0.86, 0.5, 0.4))
	var obstacle := Crafting.get_obstacle(item, inventory, stations)
	_button.disabled = not obstacle.is_empty()
	_note.text = obstacle if obstacle.begins_with("Needs") else ""
	modulate.a = 1.0 if obstacle.is_empty() else 0.72


func _make_icon(id: StringName, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = UiTheme.get_item_icon(id)
	icon.custom_minimum_size = Vector2(side, side)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon
