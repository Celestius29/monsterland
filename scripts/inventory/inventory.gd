class_name Inventory
extends RefCounted
## A fixed number of slots, each holding a stack of one item. The first slots are
## the hotbar.

signal changed

const HOTBAR_SIZE: int = 8

class Slot:
	var item: StringName
	var amount: int = 0

	func is_empty() -> bool:
		return amount <= 0

var slots: Array[Slot] = []
## Set in creative worlds: using something does not use it up.
var is_endless: bool = false


func _init(size: int = 32) -> void:
	for i in size:
		slots.append(Slot.new())


## Whether a certain slot may hold this. Furnaces are particular about it.
func accepts(_index: int, _item: StringName) -> bool:
	return true


## Adds as much as fits and returns what did not.
func add(item: StringName, amount: int) -> int:
	if not Definitions.items.has(item) or amount <= 0:
		return amount
	var limit := Definitions.items[item].max_stack
	# Top up existing stacks before starting new ones.
	for wants_empty: bool in [false, true]:
		for slot: Slot in slots:
			if amount == 0:
				break
			if slot.is_empty() != wants_empty or (not wants_empty and slot.item != item):
				continue
			var moved := mini(amount, limit - slot.amount)
			if moved > 0:
				slot.item = item
				slot.amount += moved
				amount -= moved
	changed.emit()
	return amount


func count(item: StringName) -> int:
	var total := 0
	for slot: Slot in slots:
		if slot.item == item:
			total += slot.amount
	return total


func has_all(items: Dictionary[StringName, int]) -> bool:
	for item: StringName in items:
		if count(item) < items[item]:
			return false
	return true


## Removes exactly `amount`, or nothing if there is not enough.
func remove(item: StringName, amount: int) -> bool:
	if is_endless:
		return amount > 0 and count(item) > 0
	if amount <= 0 or count(item) < amount:
		return false
	for i in range(slots.size() - 1, -1, -1):
		var slot := slots[i]
		if slot.item == item and amount > 0:
			var taken := mini(slot.amount, amount)
			slot.amount -= taken
			amount -= taken
			_clear_if_empty(slot)
	changed.emit()
	return true


## Removes from one slot, so using a held item uses up that stack.
func take_from_slot(index: int, amount: int = 1) -> bool:
	var slot := slots[index]
	if is_endless:
		return amount > 0 and not slot.is_empty()
	if amount <= 0 or slot.amount < amount:
		return false
	slot.amount -= amount
	_clear_if_empty(slot)
	changed.emit()
	return true


## Gets rid of a whole stack, also of one that never runs out.
func discard(index: int) -> void:
	slots[index].amount = 0
	_clear_if_empty(slots[index])
	changed.emit()


## Merges the stacks if they match, and swaps them otherwise.
func move(from: int, to: int) -> void:
	if from == to or slots[from].is_empty():
		return
	var a := slots[from]
	var b := slots[to]
	if not accepts(to, a.item) or not b.is_empty() and not accepts(from, b.item):
		return
	if a.item == b.item and not b.is_empty():
		var moved := mini(a.amount, Definitions.items[a.item].max_stack - b.amount)
		b.amount += moved
		a.amount -= moved
		_clear_if_empty(a)
	else:
		slots[from] = b
		slots[to] = a
	changed.emit()


## Moves as much of a stack as fits into another inventory.
func send(index: int, to: Inventory) -> void:
	var slot := slots[index]
	if slot.is_empty():
		return
	var left := to.add(slot.item, slot.amount)
	slot.amount = left
	_clear_if_empty(slot)
	changed.emit()


## Puts a stack into a certain slot of another inventory, and takes what was there.
func swap_with(index: int, to: Inventory, to_index: int) -> void:
	if to == self:
		move(index, to_index)
		return
	var mine := slots[index]
	var theirs := to.slots[to_index]
	if not mine.is_empty() and not to.accepts(to_index, mine.item) or not theirs.is_empty() and not accepts(index, theirs.item):
		return
	if mine.item == theirs.item and not mine.is_empty():
		var moved := mini(mine.amount, Definitions.items[mine.item].max_stack - theirs.amount)
		theirs.amount += moved
		mine.amount -= moved
		_clear_if_empty(mine)
	else:
		slots[index] = theirs
		to.slots[to_index] = mine
	changed.emit()
	to.changed.emit()


func is_all_empty() -> bool:
	return slots.all(func(slot: Slot) -> bool: return slot.is_empty())


func to_data() -> Array:
	return slots.map(func(slot: Slot) -> Array: return [slot.item, slot.amount])


func load_data(data: Array) -> void:
	for i in slots.size():
		var entry: Array = data[i] if i < data.size() else [&"", 0]
		# Skip items that no longer exist instead of failing to load the save.
		var is_known := Definitions.items.has(StringName(entry[0]))
		slots[i].item = StringName(entry[0]) if is_known else &""
		slots[i].amount = int(entry[1]) if is_known else 0
	changed.emit()


func _clear_if_empty(slot: Slot) -> void:
	if slot.amount <= 0:
		slot.item = &""
		slot.amount = 0
