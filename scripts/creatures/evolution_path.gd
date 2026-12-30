class_name EvolutionPath
extends Resource
## One way a creature can change into another form, and what that asks for. A species
## with two of these lets the player choose.
##
## An evolution stone of the right element stands in for the level and for nothing else.

enum Hour { ANY, DAY, NIGHT }

@export var into: StringName
@export var level: int = 12
## How close the companion must be to the player, from 0 to 100.
@export_range(0, 100) var bond: int = 0
@export var hour: Hour = Hour.ANY
## Biome it has to happen in, or empty for anywhere.
@export var biome: StringName
## Items it uses up.
@export var items: Dictionary[StringName, int] = {}
## Says what this branch is good at, where there is a choice.
@export var calling: String


## Everything that is still missing, in words. Empty when it can evolve.
func get_obstacles(state: CreatureState, place: EvolutionPlace, has_stone: bool = false) -> PackedStringArray:
	var missing := PackedStringArray()
	if state.level < level and not has_stone:
		missing.append("level %d" % level)
	if state.bond < bond:
		missing.append("a closer bond (%d of %d)" % [floori(state.bond), bond])
	if hour == Hour.DAY and place.is_night:
		missing.append("daylight")
	elif hour == Hour.NIGHT and not place.is_night:
		missing.append("the dark of night")
	if not biome.is_empty() and biome != place.biome:
		missing.append("to be in %s" % Definitions.get_biome(biome).display_name)
	for item: StringName in items:
		if place.get_amount(item) < items[item]:
			missing.append("%d %s" % [items[item], Definitions.items[item].display_name])
	return missing
