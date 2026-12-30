class_name Nourishment
extends RefCounted
## What the last meal and the last drink still do. There is room for one of each, so good
## food is a choice and not a stack. Nobody ever has to eat.

signal changed

enum Boost {
	NONE,
	MENDING,  ## Health each second.
	VIGOUR,  ## Share added to how fast stamina returns.
	WARDING,  ## Share added to defence.
	SWIFTNESS,  ## Share added to speed.
	GATHERING,  ## Share added to how fast work goes.
	RESISTANCE,  ## Share of one element's damage kept out.
	KINDNESS,  ## Share added to the trust and bond that food and strokes earn.
	PERSUASION,  ## Added to the chance of a charm.
}

const MOST_SPEED: float = 0.12
const MOST_PERSUASION: float = 0.08


class Portion:
	var item: ItemDefinition
	var seconds_left: float


var meal: Portion
var drink: Portion


func take(item: ItemDefinition) -> void:
	if item.boost == Boost.NONE:
		return
	var portion := Portion.new()
	portion.item = item
	portion.seconds_left = item.boost_seconds
	if item.is_drink:
		drink = portion
	else:
		meal = portion
	changed.emit()


func update(delta: float) -> void:
	var before := get_portions().size()
	for portion: Portion in get_portions():
		portion.seconds_left -= delta
	if meal and meal.seconds_left <= 0.0:
		meal = null
	if drink and drink.seconds_left <= 0.0:
		drink = null
	if get_portions().size() != before:
		changed.emit()


func get_portions() -> Array[Portion]:
	var portions: Array[Portion] = []
	for portion: Portion in [meal, drink]:
		if portion:
			portions.append(portion)
	return portions


## The stronger of the two. The same effect twice does not add up.
func get_strength(boost: Boost, element: Elements.Id = Elements.Id.NONE) -> float:
	var strongest := 0.0
	for portion: Portion in get_portions():
		if portion.item.boost == boost and (boost != Boost.RESISTANCE or portion.item.resists == element):
			strongest = maxf(strongest, portion.item.boost_strength)
	match boost:
		Boost.SWIFTNESS:
			return minf(strongest, MOST_SPEED)
		Boost.PERSUASION:
			return minf(strongest, MOST_PERSUASION)
	return strongest


func clear() -> void:
	meal = null
	drink = null
	changed.emit()


## What a dish does, in words, or empty.
static func describe(item: ItemDefinition) -> String:
	var share := roundi(item.boost_strength * 100.0)
	var text := ""
	match item.boost:
		Boost.MENDING:
			text = "Heals %.1f a second" % item.boost_strength
		Boost.VIGOUR:
			text = "Stamina returns %d%% faster" % share
		Boost.WARDING:
			text = "%d%% more defence" % share
		Boost.SWIFTNESS:
			text = "%d%% faster on your feet" % share
		Boost.GATHERING:
			text = "%d%% faster at gathering" % share
		Boost.RESISTANCE:
			text = "%d%% less harm from %s" % [share, Elements.get_name_of(item.resists)]
		Boost.KINDNESS:
			text = "Creatures warm to you %d%% faster" % share
		Boost.PERSUASION:
			text = "Charms hold %d%% more often" % share
	return text


static func describe_time(seconds: float) -> String:
	return "%d min" % ceili(seconds / 60.0) if seconds > 90.0 else "%d s" % ceili(seconds)


func to_data() -> Array:
	return get_portions().map(func(portion: Portion) -> Array: return [portion.item.id, portion.seconds_left])


func load_data(data: Array) -> void:
	for entry: Array in data:
		var item: ItemDefinition = Definitions.items.get(StringName(entry[0]))
		if item and item.boost != Boost.NONE:
			take(item)
			(drink if item.is_drink else meal).seconds_left = clampf(entry[1], 0.0, item.boost_seconds)
	changed.emit()
