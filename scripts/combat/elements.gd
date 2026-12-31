class_name Elements
extends RefCounted
## The nine elements, and the chart of how well seven of them work on each other.
##
## The chart is data: each element's row is in res://data/elements. It is read from the
## attacker's side, and the two directions differ. Umbral and Astral stand outside it, so
## ask has_matchup() before anything that is only about the chart.

## The order is only used by data files. Add new ones at the end.
enum Id { NONE, EMBER, VERDANT, TIDE, GALE, TERRA, FROST, TEMPEST, UMBRAL, ASTRAL }
## What a matchup is called on screen.
enum Rating { NONE, IMMUNE, STRONGLY_RESISTED, RESISTED, NEUTRAL, EFFECTIVE, SUPER_EFFECTIVE }

const PLAIN_COLOR: Color = Color(0.85, 0.83, 0.78)
const BEST: int = 10
const IMMUNITY: int = -10
## The least effectiveness of each damage tier, best first, and what it multiplies damage by.
const TIERS: Array[int] = [9, 6, 3, 1, 0, -2, -5, -8, -9, -10]
const DAMAGE_FACTORS: Array[float] = [2.0, 1.6, 1.3, 1.1, 1.0, 0.9, 0.7, 0.4, 0.2, 0.0]
## The same tiers for the chance of leaving a status behind.
const STATUS_FACTORS: Array[float] = [1.25, 1.15, 1.0, 1.0, 1.0, 0.85, 0.6, 0.35, 0.15, 0.0]
const RATING_NAMES: Array[String] = ["", "Immune", "Strongly resisted", "Resisted", "Neutral", "Effective", "Super effective"]
const RATING_COLORS: Array[Color] = [
	Color(1.0, 0.96, 0.88), Color(0.52, 0.56, 0.64), Color(0.60, 0.64, 0.72), Color(0.72, 0.74, 0.78),
	Color(1.0, 0.96, 0.88), Color(1.0, 0.84, 0.46), Color(1.0, 0.62, 0.20)]


static func get_name_of(element: Id) -> String:
	return Definitions.elements[element].display_name if Definitions.elements.has(element) else "Plain"


## Name of an element inside file names, such as "ember".
static func get_key(element: Id) -> String:
	return (Id.keys()[element] as String).to_lower()


static func get_color(element: Id) -> Color:
	return Definitions.elements[element].color if Definitions.elements.has(element) else PLAIN_COLOR


## Whether the chart says anything about this attack on this defender.
static func has_matchup(attacker: Id, defender: Id) -> bool:
	return Definitions.elements.has(attacker) and Definitions.elements[attacker].effectiveness.has(defender)


## From -10 to 10. Only for pairs that has_matchup().
static func get_effectiveness(attacker: Id, defender: Id) -> int:
	assert(has_matchup(attacker, defender), "The chart does not cover this pair.")
	return Definitions.elements[attacker].effectiveness[defender]


## What an attack's elemental damage is multiplied by. Pairs outside the chart are left
## as they are.
static func get_damage_factor(attacker: Id, defender: Id) -> float:
	return get_tier_factor(get_effectiveness(attacker, defender)) if has_matchup(attacker, defender) else 1.0


static func get_status_factor(attacker: Id, defender: Id) -> float:
	return STATUS_FACTORS[_get_tier(get_effectiveness(attacker, defender))] if has_matchup(attacker, defender) else 1.0


static func get_tier_factor(effectiveness: int) -> float:
	return DAMAGE_FACTORS[_get_tier(effectiveness)]


static func _get_tier(effectiveness: int) -> int:
	for i in TIERS.size():
		if effectiveness >= TIERS[i]:
			return i
	return TIERS.size() - 1


static func get_rating(attacker: Id, defender: Id) -> Rating:
	return rate(get_effectiveness(attacker, defender)) if has_matchup(attacker, defender) else Rating.NONE


static func rate(effectiveness: int) -> Rating:
	if effectiveness >= 6:
		return Rating.SUPER_EFFECTIVE
	if effectiveness > 0:
		return Rating.EFFECTIVE
	if effectiveness == 0:
		return Rating.NEUTRAL
	if effectiveness >= -5:
		return Rating.RESISTED
	return Rating.STRONGLY_RESISTED if effectiveness > IMMUNITY else Rating.IMMUNE


## For example "×1.6", or "×0".
static func format_factor(factor: float) -> String:
	return "×" + String.num(factor, 2).trim_suffix(".0")


## Every matchup of an element with its exact multiplier, attacking and defending.
static func describe_matchups(element: Id) -> String:
	if not Definitions.elements.has(element) or Definitions.elements[element].effectiveness.is_empty():
		return "Outside the circle of seven. No element strengthens or resists it."
	var others: Array = Definitions.elements[element].effectiveness.keys().filter(func(other: Id) -> bool: return other != element)
	return "Attacking: %s.\nAttacked by: %s." % [
			_list(others, func(other: Id) -> int: return get_effectiveness(element, other)),
			_list(others, func(other: Id) -> int: return get_effectiveness(other, element))]


## Best first, as "Verdant ×2, Frost ×1.6".
static func _list(others: Array, rank: Callable) -> String:
	var sorted := others.duplicate()
	sorted.sort_custom(func(a: Id, b: Id) -> bool: return rank.call(a) > rank.call(b))
	return ", ".join(sorted.map(func(other: Id) -> String:
		return "%s %s" % [get_name_of(other), format_factor(get_tier_factor(rank.call(other)))]))
