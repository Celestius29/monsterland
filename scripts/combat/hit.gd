class_name Hit
extends RefCounted
## One blow, before the target's defence is applied.

## Plain force, and what the element adds to it.
var physical: float
var elemental: float
var element: Elements.Id
var source: Combatant
var push: Vector3
## Chance to leave the status of its element behind.
var status_chance: float = 0.0
## Struck someone who was off balance.
var is_critical: bool = false
## Strikes an opening, whether or not its target is off balance.
var is_sure: bool = false
## Close blows can be answered by thorns.
var is_close: bool = false
## Wears down the balance of whoever it hits.
var stagger: float = 0.0
## Where it struck, or INF if that is not known.
var point: Vector3 = Vector3.INF


## Carries an ability. `favour` strengthens its elemental part.
static func from_ability(ability: AbilityDefinition, new_source: Combatant, new_push: Vector3, favour: float = 1.0) -> Hit:
	var hit := create(ability.power, ability.element, new_source, new_push, ability.status_chance)
	hit.split(ability.physical_share)
	hit.elemental *= favour
	return hit


## A blow without an element is all force. One with an element is all element until split().
static func create(new_power: float, new_element: Elements.Id, new_source: Combatant, new_push: Vector3 = Vector3.ZERO,
		new_status_chance: float = 0.0) -> Hit:
	var hit := Hit.new()
	hit.element = new_element
	hit.physical = new_power if new_element == Elements.Id.NONE else 0.0
	hit.elemental = new_power - hit.physical
	hit.source = new_source
	hit.push = new_push
	hit.status_chance = new_status_chance
	return hit


## Makes this share of the whole plain force.
func split(physical_share: float) -> void:
	if element == Elements.Id.NONE:
		return
	var whole := physical + elemental
	physical = whole * physical_share
	elemental = whole - physical
