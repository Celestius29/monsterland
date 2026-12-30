class_name EntityIds
extends RefCounted
## Hands out ids that are never reused within a world, even after loading. Saves
## and, later, network messages refer to creatures and buildings by these ids.

var next_id: int = 1


func allocate() -> int:
	next_id += 1
	return next_id - 1
