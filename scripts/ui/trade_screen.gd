class_name TradeScreen
extends PanelContainer
## What a merchant sells on the left, and what they would take off your hands on the right.

var context: GameContext
var npc: NpcDefinition

var _title := UiTheme.make_title("")
var _coins := UiTheme.make_label("", 22, UiTheme.ACCENT)
var _goods := VBoxContainer.new()
var _bag := VBoxContainer.new()


func setup(new_context: GameContext) -> void:
	context = new_context
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var head := HBoxContainer.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	head.add_child(_coins)
	column.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	column.add_child(row)
	row.add_child(_make_list("For sale", _goods))
	row.add_child(_make_list("Your bag", _bag))
	column.add_child(UiTheme.make_label("Fresh stock every morning. Hold Shift to trade five at a time.", 18, UiTheme.MUTED))


func show_merchant(new_npc: NpcDefinition) -> void:
	npc = new_npc
	refresh()


func refresh() -> void:
	if not npc:
		return
	_title.text = npc.display_name
	_coins.text = "%d coins" % context.player.coins
	for list: VBoxContainer in [_goods, _bag]:
		for child: Node in list.get_children():
			child.queue_free()
	for item: StringName in context.trading.get_goods(npc):
		var stock := context.trading.get_stock(npc, item)
		var price := context.trading.get_price(npc, item)
		_goods.add_child(_make_row(item, "%d left" % stock if stock > 0 else "Sold out", "Buy  %d" % price,
				stock > 0 and context.player.coins >= price, _trade.bind(item, true)))
	var seen: Array[StringName] = []
	for slot: Inventory.Slot in context.player.inventory.slots:
		if slot.is_empty() or slot.item in seen:
			continue
		var offer := context.trading.get_offer(npc, slot.item)
		if offer > 0:
			seen.append(slot.item)
			_bag.add_child(_make_row(slot.item, "You have %d" % context.player.inventory.count(slot.item), "Sell  %d" % offer, true, _trade.bind(slot.item, false)))
	if seen.is_empty():
		_bag.add_child(UiTheme.make_label("Nothing they would buy.", 19, UiTheme.MUTED))


func _trade(item: StringName, is_buying: bool) -> void:
	for i in 5 if Input.is_key_pressed(KEY_SHIFT) else 1:
		if not (context.trading.buy(npc, item) if is_buying else context.trading.sell(npc, item)):
			break
	refresh.call_deferred()


func _make_list(title: String, list: VBoxContainer) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.add_child(UiTheme.make_label(title, 20, UiTheme.MUTED))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	column.add_child(scroll)
	return column


func _make_row(id: StringName, note: String, action: String, is_possible: bool, on_pressed: Callable) -> Control:
	var item := Definitions.items[id]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.14, 0.14, 0.128, 0.9), 6, 8))
	panel.tooltip_text = "%s\n%s" % [item.display_name, item.describe()]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.texture = UiTheme.get_item_icon(id)
	icon.custom_minimum_size = Vector2(46, 46)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UiTheme.make_label(item.display_name, 20, ItemDefinition.RARITY_COLORS[item.rarity]))
	texts.add_child(UiTheme.make_label(note, 17, UiTheme.MUTED))
	row.add_child(texts)
	var button := UiTheme.make_button(action, on_pressed)
	button.disabled = not is_possible
	button.custom_minimum_size.x = 108
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(button)
	return panel
