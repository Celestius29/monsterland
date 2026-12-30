class_name Dialogue
extends RefCounted
## One conversation. What people say is data, in this form:
##
##   "start": [{"if": "!starter", "go": "hello"}, {"go": "chat"}]
##   "hello": {"say": ["First line.", "Second line."],
##             "choices": [{"say": "Show me.", "do": "starter"}, {"say": "Later.", "go": ""}]}
##
## "start" is a list and the first entry whose condition holds is taken. A condition is
## one or more terms joined by " & ". A term is a story event that has happened, such as
## "starter", or "item:wood>=5", "coins>=10", "quest:id:open", "can:quest", "night".
## A "!" before a term turns it around. A choice without "go" ends the talk.

signal ended

var npc: Npc
var context: GameContext
var lines: PackedStringArray
var choices: Array[Dictionary] = []


func _init(with: Npc) -> void:
	npc = with
	context = with.context


func begin() -> void:
	for entry: Dictionary in npc.definition.dialogue["start"]:
		if holds(context, entry.get("if", "")):
			_go(entry["go"])
			return
	ended.emit()


func choose(index: int) -> void:
	var choice := choices[index]
	for order: String in str(choice.get("do", "")).split("; ", false):
		_do(order)
	var next: String = choice.get("go", "")
	if next.is_empty():
		ended.emit()
	else:
		_go(next)


func _go(node_name: String) -> void:
	var node: Dictionary = npc.definition.dialogue[node_name]
	# A node can lead straight on, so that several ways in share what follows.
	lines = PackedStringArray()
	for line: String in node["say"]:
		lines.append(line.replace("{name}", context.player.appearance.person_name))
	for order: String in str(node.get("do", "")).split("; ", false):
		_do(order)
	choices.clear()
	for choice: Dictionary in node.get("choices", [{"say": "Goodbye."}]):
		if holds(context, choice.get("if", "")):
			choices.append(choice)


func _do(order: String) -> void:
	var verb := order.get_slice(":", 0)
	var what := order.trim_prefix(verb).trim_prefix(":")
	match verb:
		"event":
			context.objectives.notify(StringName(what))
		"give":
			context.player.collect(StringName(what.get_slice(" ", 0)), maxi(what.get_slice(" ", 1).to_int(), 1))
		"quest":
			context.quests.accept(StringName(what))
		"finish":
			context.quests.finish(StringName(what))
		"learn":
			context.player.learn(StringName(what))
		"heal":
			context.player.combatant.vitals.restore()
			context.party.tend()
			context.objectives.notify(&"service")
		"pay":
			context.player.spend(what.to_int())
		"rest":
			context.player.actions.sleep_at(npc.global_position + Vector3.UP * 0.3, false)
			context.objectives.notify(&"service")
		_:
			# Screens belong to the interface.
			context.screen_requested.emit(StringName(verb), npc)


static func holds(in_context: GameContext, condition: String) -> bool:
	for term: String in condition.split(" & ", false):
		var is_turned := term.begins_with("!")
		if _is_true(in_context, term.trim_prefix("!")) == is_turned:
			return false
	return true


static func _is_true(in_context: GameContext, term: String) -> bool:
	var wanted := 1
	if term.contains(">="):
		wanted = term.get_slice(">=", 1).to_int()
		term = term.get_slice(">=", 0)
	if term.begins_with("item:"):
		return in_context.player.inventory.count(StringName(term.trim_prefix("item:"))) >= wanted
	if term.begins_with("can:"):
		return in_context.quests.can_accept(StringName(term.trim_prefix("can:")))
	if term.begins_with("knows:"):
		return in_context.player.knows(StringName(term.trim_prefix("knows:")))
	if term.begins_with("quest:"):
		var status := in_context.quests.get_status(StringName(term.get_slice(":", 1)))
		return status == [QuestLog.Status.OPEN, QuestLog.Status.READY, QuestLog.Status.DONE][["open", "ready", "done"].find(term.get_slice(":", 2))]
	match term:
		"night":
			return in_context.cycle.is_night()
		"coins":
			return in_context.player.coins >= wanted
		"companion":
			return not in_context.party.members.is_empty()
	return in_context.objectives.get_count(StringName(term)) >= wanted
