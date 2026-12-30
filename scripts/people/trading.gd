class_name Trading
extends RefCounted
## Prices, and what each merchant has left. Stock comes back every morning. Merchants pay
## well under half of what they ask, and less for each more of the same on one day, so
## nothing can be bought and sold round and round for gain.

signal changed

const BUY_SHARE: float = 0.45
## How much each one already sold today takes off the price, and the least left of it.
const GLUT: float = 0.03
const LEAST_SHARE: float = 0.4
## And how much each one bought today adds.
const SCARCITY: float = 0.04

var context: GameContext

var _day: int = 0
## "person item" to how many were bought from them, or below zero sold to them, today.
var _moved: Dictionary[String, int] = {}


func get_stock(npc: NpcDefinition, item: StringName) -> int:
	_turn_day()
	return maxi(npc.goods.get(item, 0) - _moved.get(_key(npc, item), 0), 0)


## Everything on offer today, including what the player sold to them.
func get_goods(npc: NpcDefinition) -> Array[StringName]:
	_turn_day()
	var goods: Array[StringName] = []
	for item: StringName in npc.goods:
		goods.append(item)
	for key: String in _moved:
		var item := StringName(key.get_slice(" ", 1))
		if key.begins_with(npc.id + " ") and item not in goods and get_stock(npc, item) > 0:
			goods.append(item)
	return goods


func get_price(npc: NpcDefinition, item: StringName) -> int:
	_turn_day()
	var bought := maxi(_moved.get(_key(npc, item), 0), 0)
	return maxi(ceili(Definitions.items[item].value * (1.0 + SCARCITY * bought)), 1)


## What the merchant pays for one, or 0 if they do not want it.
func get_offer(npc: NpcDefinition, item: StringName) -> int:
	_turn_day()
	var wanted := Definitions.items[item]
	if wanted.value <= 0 or wanted.category not in npc.buys:
		return 0
	var sold := maxi(-_moved.get(_key(npc, item), 0), 0)
	return maxi(floori(wanted.value * BUY_SHARE * maxf(1.0 - GLUT * sold, LEAST_SHARE)), 1)


func buy(npc: NpcDefinition, item: StringName) -> bool:
	var price := get_price(npc, item)
	if get_stock(npc, item) <= 0 or context.player.coins < price:
		return false
	if context.player.inventory.add(item, 1) > 0:
		context.post("Your bag is full.")
		return false
	context.player.spend(price)
	_moved[_key(npc, item)] = _moved.get(_key(npc, item), 0) + 1
	context.objectives.notify(&"trade")
	context.objectives.notify(StringName("collect:" + item))
	changed.emit()
	return true


func sell(npc: NpcDefinition, item: StringName) -> bool:
	var offer := get_offer(npc, item)
	if offer <= 0 or not context.player.inventory.remove(item, 1):
		return false
	context.player.earn(offer)
	_moved[_key(npc, item)] = _moved.get(_key(npc, item), 0) - 1
	context.objectives.notify(&"trade")
	changed.emit()
	return true


func to_data() -> Dictionary:
	return {"day": _day, "moved": _moved}


func load_data(data: Dictionary) -> void:
	_day = data.get("day", 0)
	_moved.assign(data.get("moved", {}))


func _turn_day() -> void:
	if context.cycle.day_number != _day:
		_day = context.cycle.day_number
		_moved.clear()


static func _key(npc: NpcDefinition, item: StringName) -> String:
	return "%s %s" % [npc.id, item]
