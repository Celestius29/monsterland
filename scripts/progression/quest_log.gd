class_name QuestLog
extends RefCounted
## The quests the player has accepted and finished. Progress is counted by Objectives,
## from the moment a quest is accepted.

signal changed

enum Status { UNKNOWN, OPEN, READY, DONE }

var context: GameContext

## Quest to the event count when it was accepted.
var _open: Dictionary[StringName, int] = {}
var _done: Array[StringName] = []


func get_status(id: StringName) -> Status:
	if id in _done:
		return Status.DONE
	if not _open.has(id):
		return Status.UNKNOWN
	var quest := Definitions.quests[id]
	var is_ready := get_progress(quest) >= quest.amount if not quest.event.is_empty() else true
	return Status.READY if is_ready and context.player.inventory.has_all(quest.items) else Status.OPEN


func get_progress(quest: QuestDefinition) -> int:
	if quest.event.is_empty():
		var had := 0
		for item: StringName in quest.items:
			had += mini(context.player.inventory.count(item), quest.items[item])
		return had
	return mini(context.objectives.get_count(quest.event) - _open.get(quest.id, 0), quest.amount)


func get_target_amount(quest: QuestDefinition) -> int:
	if not quest.event.is_empty():
		return quest.amount
	var wanted := 0
	for item: StringName in quest.items:
		wanted += quest.items[item]
	return wanted


func get_open() -> Array[QuestDefinition]:
	var open: Array[QuestDefinition] = []
	for id: StringName in _open:
		open.append(Definitions.quests[id])
	return open


func get_done() -> Array[QuestDefinition]:
	var done: Array[QuestDefinition] = []
	for id: StringName in _done:
		done.append(Definitions.quests[id])
	return done


func can_accept(id: StringName) -> bool:
	var quest := Definitions.quests[id]
	return get_status(id) == Status.UNKNOWN and (quest.after.is_empty() or quest.after in _done)


func accept(id: StringName) -> void:
	if not can_accept(id):
		return
	var quest := Definitions.quests[id]
	_open[id] = context.objectives.get_count(quest.event)
	context.post("New task: %s" % quest.title)
	context.objectives.notify(&"quest_accepted")
	changed.emit()


## Hands over what was asked for and gives the reward. False if it is not ready.
func finish(id: StringName) -> bool:
	if get_status(id) != Status.READY:
		return false
	var quest := Definitions.quests[id]
	for item: StringName in quest.items:
		context.player.inventory.remove(item, quest.items[item])
	_open.erase(id)
	_done.append(id)
	context.post("Task done: %s" % quest.title)
	context.sounds.play(&"objective", -4.0)
	context.player.progress.gain_experience(quest.experience)
	context.player.earn(quest.coins)
	for item: StringName in quest.rewards:
		context.player.collect(item, quest.rewards[item])
	for recipe: StringName in quest.teaches:
		context.player.learn(recipe)
	context.objectives.notify(&"quest_done")
	changed.emit()
	return true


func to_data() -> Dictionary:
	return {"open": _open, "done": _done}


func load_data(data: Dictionary) -> void:
	_open.clear()
	_done.clear()
	var open: Dictionary = data.get("open", {})
	for id: Variant in open:
		if Definitions.quests.has(StringName(id)):
			_open[StringName(id)] = int(open[id])
	for id: Variant in data.get("done", []):
		if Definitions.quests.has(StringName(id)):
			_done.append(StringName(id))
	changed.emit()
