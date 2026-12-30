class_name Hit
extends RefCounted
## One blow, before the target's defence is applied.

var power: float
var element: Elements.Id
var source: Combatant
var push: Vector3
## Chance to leave the status of its element behind.
var status_chance: float = 0.0
## Close blows can be answered by thorns.
var is_close: bool = false
## Wears down the balance of whoever it hits.
var stagger: float = 0.0
## Where it struck, or INF if that is not known.
var point: Vector3 = Vector3.INF


static func create(new_power: float, new_element: Elements.Id, new_source: Combatant, new_push: Vector3 = Vector3.ZERO,
		new_status_chance: float = 0.0) -> Hit:
	var hit := Hit.new()
	hit.power = new_power
	hit.element = new_element
	hit.source = new_source
	hit.push = new_push
	hit.status_chance = new_status_chance
	return hit
