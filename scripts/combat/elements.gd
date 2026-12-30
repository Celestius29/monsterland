class_name Elements
extends RefCounted
## The nine elements and how they affect each other. What each one is strong against
## is data, in res://data/elements.

## The order is only used by data files. Add new ones at the end.
enum Id { NONE, EMBER, VERDANT, TIDE, GALE, TERRA, FROST, TEMPEST, UMBRAL, ASTRAL }

const PLAIN_COLOR: Color = Color(0.85, 0.83, 0.78)

const STRONG: float = 1.5
const WEAK: float = 0.65
const SAME: float = 0.8


static func get_name_of(element: Id) -> String:
	return Definitions.elements[element].display_name if Definitions.elements.has(element) else "Plain"


static func get_color(element: Id) -> Color:
	return Definitions.elements[element].color if Definitions.elements.has(element) else PLAIN_COLOR


## How much of its damage an attack of one element does to a creature of another.
## Strength wins over resistance, so Umbral and Astral are dangerous to each other.
static func multiplier(attacker: Id, defender: Id) -> float:
	if not Definitions.elements.has(attacker) or not Definitions.elements.has(defender):
		return 1.0
	if defender in Definitions.elements[attacker].strong_against:
		return STRONG
	if attacker in Definitions.elements[defender].strong_against:
		return WEAK
	return SAME if attacker == defender else 1.0


## Elements whose attacks hurt this one most.
static func get_threats(defender: Id) -> Array[Id]:
	var threats: Array[Id] = []
	for attacker: Id in Definitions.elements:
		if defender in Definitions.elements[attacker].strong_against:
			threats.append(attacker)
	return threats


## For example "Strong against Tide and Terra. Wary of Ember and Gale."
static func describe_matchups(element: Id) -> String:
	if not Definitions.elements.has(element):
		return "Neither strong nor weak against any element."
	return "Strong against %s. Wary of %s." % [
			_join(Definitions.elements[element].strong_against), _join(get_threats(element))]


static func _join(elements: Array[Id]) -> String:
	return " and ".join(elements.map(func(element: Id) -> String: return get_name_of(element)))
