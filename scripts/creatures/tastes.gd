class_name Tastes
extends RefCounted
## What each element's creatures like to eat.

enum Liking { DISLIKES, EATS, LOVES }

const LOVED: Dictionary[Elements.Id, Array] = {
	Elements.Id.EMBER: [&"meat", &"spice"], Elements.Id.VERDANT: [&"herb", &"vegetable"], Elements.Id.TIDE: [&"fish", &"sea"],
	Elements.Id.GALE: [&"fruit", &"grain"], Elements.Id.TERRA: [&"root", &"mushroom"], Elements.Id.FROST: [&"dairy", &"sweet"],
	Elements.Id.TEMPEST: [&"egg", &"meat"], Elements.Id.UMBRAL: [&"mushroom", &"fish"], Elements.Id.ASTRAL: [&"flower", &"sweet"]}
const DISLIKED: Dictionary[Elements.Id, Array] = {
	Elements.Id.EMBER: [&"sea", &"dairy"], Elements.Id.VERDANT: [&"meat"], Elements.Id.TIDE: [&"spice", &"grain"],
	Elements.Id.GALE: [&"root"], Elements.Id.TERRA: [&"fish"], Elements.Id.FROST: [&"spice"],
	Elements.Id.TEMPEST: [&"herb"], Elements.Id.UMBRAL: [&"sweet"], Elements.Id.ASTRAL: [&"meat"]}
const FACTORS: Dictionary[Liking, float] = {Liking.DISLIKES: 0.45, Liking.EATS: 1.0, Liking.LOVES: 1.6}
const WORDS: Dictionary[StringName, String] = {
	&"meat": "meat", &"spice": "anything hot", &"herb": "herbs", &"vegetable": "vegetables", &"fish": "fish", &"sea": "kelp",
	&"fruit": "fruit", &"grain": "anything baked", &"root": "roots", &"mushroom": "mushrooms", &"dairy": "milk", &"sweet": "honey",
	&"egg": "eggs", &"flower": "flowers"}


## A dish of a creature's own element is always a treat, and sunberries please everyone.
static func get_liking(element: Elements.Id, food: ItemDefinition) -> Liking:
	if food.element != Elements.Id.NONE and food.element == element:
		return Liking.LOVES
	if _shares(LOVED.get(element, []), food):
		return Liking.LOVES
	if _shares(DISLIKED.get(element, []), food) and &"berry" not in food.tags:
		return Liking.DISLIKES
	return Liking.EATS


static func get_factor(element: Elements.Id, food: ItemDefinition) -> float:
	return FACTORS[get_liking(element, food)]


## Such as "meat and anything hot".
static func describe(element: Elements.Id) -> String:
	return " and ".join(LOVED.get(element, []).map(func(tag: StringName) -> String: return WORDS[tag]))


static func _shares(tags: Array, food: ItemDefinition) -> bool:
	return tags.any(func(tag: StringName) -> bool: return tag in food.tags)
