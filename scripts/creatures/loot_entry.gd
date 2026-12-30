class_name LootEntry
extends Resource
## One line of a loot table. Each line is rolled on its own.

@export var item: StringName
@export_range(0.0, 1.0, 0.0001) var chance: float = 1.0
@export_range(1, 99) var least: int = 1
@export_range(1, 99) var most: int = 1


## `yield_share` scales every chance, for places that have been hunted too much.
static func roll(table: Array[LootEntry], random: RandomNumberGenerator, yield_share: float = 1.0) -> Dictionary[StringName, int]:
	var found: Dictionary[StringName, int] = {}
	for entry: LootEntry in table:
		if random.randf() < entry.chance * yield_share:
			found[entry.item] = found.get(entry.item, 0) + random.randi_range(entry.least, entry.most)
	return found
