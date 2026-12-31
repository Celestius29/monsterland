class_name FurnaceSlots
extends Inventory
## What is in a furnace: something to melt or char, something to burn, and what came of it.

const INPUT: int = 0
const FUEL: int = 1
const RESULT: int = 2


func _init() -> void:
	super._init(3)


func accepts(index: int, item: StringName) -> bool:
	match index:
		INPUT:
			return not Definitions.items[item].smelts_into.is_empty()
		FUEL:
			return Definitions.items[item].burn_seconds > 0.0
	return false


## Sorts things into the place they belong. Wood can be charred or burnt: into an empty
## furnace it goes half and half, and otherwise wherever something is still missing.
func add(item: StringName, amount: int) -> int:
	if not Definitions.items.has(item) or amount <= 0:
		return amount
	if accepts(INPUT, item) and accepts(FUEL, item):
		if slots[INPUT].is_empty() and slots[FUEL].is_empty() and amount > 1:
			var kindling := amount / 2
			amount = _put(INPUT, item, amount - kindling) + _put(FUEL, item, kindling)
		elif slots[INPUT].is_empty():
			amount = _put(INPUT, item, amount)
		amount = _put(INPUT, item, _put(FUEL, item, amount))
	elif accepts(INPUT, item):
		amount = _put(INPUT, item, amount)
	elif accepts(FUEL, item):
		amount = _put(FUEL, item, amount)
	changed.emit()
	return amount


func has_room_for_result(item: StringName) -> bool:
	var slot := slots[RESULT]
	return slot.is_empty() or slot.item == item and slot.amount < Definitions.items[item].max_stack


func add_result(item: StringName) -> void:
	_put(RESULT, item, 1)
	changed.emit()


## Returns what did not fit.
func _put(index: int, item: StringName, amount: int) -> int:
	var slot := slots[index]
	if amount <= 0 or not slot.is_empty() and slot.item != item:
		return amount
	var moved := mini(amount, Definitions.items[item].max_stack - slot.amount)
	slot.item = item
	slot.amount += moved
	return amount - moved
