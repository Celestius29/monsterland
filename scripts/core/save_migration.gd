class_name SaveMigration
extends RefCounted
## Brings the data of an older world up to date, one version at a time. Worlds from
## before versions were recorded count as version 1.

const LATEST: int = 2


static func needs_upgrade(data: Dictionary) -> bool:
	return data.get("version", 1) < LATEST


## False for worlds saved by a newer game than this one.
static func can_read(data: Dictionary) -> bool:
	return data.get("version", 1) <= LATEST


static func upgrade(data: Dictionary) -> void:
	if data.get("version", 1) < 2:
		_add_bonds(data)
	data["version"] = LATEST


## Version 2 measures how close companions are to the player. Those that were already
## travelling along have earned some of that.
static func _add_bonds(data: Dictionary) -> void:
	var party: Dictionary = data.get("party", {})
	for group: String in ["members", "resting"]:
		for creature: Dictionary in party.get(group, []):
			creature["bond"] = clampf(10.0 + float(creature.get("level", 1)) * 1.5, 10.0, 60.0)
