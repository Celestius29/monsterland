class_name Objectives
extends RefCounted
## Leads the player through the game one step at a time, first the lessons and then the
## story. Events are counted from the start, so work done early is not lost.

signal changed
signal completed(objective: ObjectiveDefinition)

var current: int = 0
## Lessons can be put off, or left out for good.
var is_paused: bool = false
var has_skipped: bool = false

var _steps: Array[ObjectiveDefinition] = []
var _counts: Dictionary[StringName, int] = {}


## Worlds from before people lived here do without the steps that need them.
func _init(has_people: bool = true) -> void:
	for file: String in _sorted(ResourceLoader.list_directory("res://data/objectives")):
		var step: ObjectiveDefinition = load("res://data/objectives/" + file)
		if has_people or not step.needs_people:
			_steps.append(step)


func get_current() -> ObjectiveDefinition:
	return _steps[current] if current < _steps.size() else null


func get_count(event: StringName) -> int:
	return _counts.get(event, 0)


func is_teaching() -> bool:
	var step := get_current()
	return step != null and step.is_lesson


## Every lesson passed so far, to read again.
func get_past_lessons() -> Array[ObjectiveDefinition]:
	var past: Array[ObjectiveDefinition] = []
	for i in mini(current, _steps.size()):
		if _steps[i].is_lesson:
			past.append(_steps[i])
	return past


## Which lesson of its chapter this is, and how many the chapter has.
func get_stage_progress(step: ObjectiveDefinition) -> Vector2i:
	var total := 0
	var number := 0
	for other: ObjectiveDefinition in _steps:
		if other.is_lesson and other.stage == step.stage:
			total += 1
			if other == step:
				number = total
	return Vector2i(number, total)


func notify(event: StringName, amount: int = 1) -> void:
	_counts[event] = get_count(event) + amount
	_advance()


## For things that are measured and not counted. Keeps the highest value.
func set_value(event: StringName, value: int) -> void:
	if value <= get_count(event):
		return
	_counts[event] = value
	_advance()


## Leaves out the lessons that are still to come. Returns those that were dropped.
func skip_lessons() -> Array[ObjectiveDefinition]:
	has_skipped = true
	is_paused = false
	var dropped: Array[ObjectiveDefinition] = []
	for i in range(current, _steps.size()):
		if _steps[i].is_lesson and not _steps[i].is_essential:
			dropped.append(_steps[i])
	_advance()
	return dropped


func to_data() -> Dictionary:
	return {"current": _steps[current].id if current < _steps.size() else &"", "counts": _counts,
			"is_paused": is_paused, "has_skipped": has_skipped}


func load_data(data: Dictionary) -> void:
	_counts.assign(data["counts"])
	is_paused = data.get("is_paused", false)
	has_skipped = data.get("has_skipped", false)
	current = _steps.size()
	for i in _steps.size():
		if _steps[i].id == data["current"]:
			current = i
	changed.emit()


func _advance() -> void:
	while current < _steps.size():
		var step := _steps[current]
		var is_left_out := has_skipped and step.is_lesson and not step.is_essential
		if not is_left_out and get_count(step.event) < step.amount:
			break
		current += 1
		if not is_left_out:
			completed.emit(step)
	changed.emit()


func _sorted(files: PackedStringArray) -> PackedStringArray:
	files.sort()
	return files
