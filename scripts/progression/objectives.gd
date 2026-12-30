class_name Objectives
extends RefCounted
## Leads the player through the game one step at a time. Events are counted from
## the start, so work done early is not lost.

signal changed
signal completed(objective: ObjectiveDefinition)

var current: int = 0

var _steps: Array[ObjectiveDefinition] = []
var _counts: Dictionary[StringName, int] = {}


func _init() -> void:
	for file: String in _sorted(ResourceLoader.list_directory("res://data/objectives")):
		_steps.append(load("res://data/objectives/" + file))


func get_current() -> ObjectiveDefinition:
	return _steps[current] if current < _steps.size() else null


func get_count(event: StringName) -> int:
	return _counts.get(event, 0)


func notify(event: StringName, amount: int = 1) -> void:
	_counts[event] = get_count(event) + amount
	_advance()


## For things that are measured and not counted. Keeps the highest value.
func set_value(event: StringName, value: int) -> void:
	_counts[event] = maxi(get_count(event), value)
	_advance()


func to_data() -> Dictionary:
	return {"current": _steps[current].id if current < _steps.size() else &"", "counts": _counts}


func load_data(data: Dictionary) -> void:
	_counts.assign(data["counts"])
	current = _steps.size()
	for i in _steps.size():
		if _steps[i].id == data["current"]:
			current = i
	changed.emit()


func _advance() -> void:
	while current < _steps.size() and get_count(_steps[current].event) >= _steps[current].amount:
		current += 1
		completed.emit(_steps[current - 1])
	changed.emit()


func _sorted(files: PackedStringArray) -> PackedStringArray:
	files.sort()
	return files
