class_name QuestDefinition
extends Resource
## Something a person asks of the player.

@export var id: StringName
@export var title: String
## Who gives it, and who to come back to.
@export var giver: StringName
@export_multiline var description: String
## Shown while it is open, with the count behind it.
@export var goal: String
## What to do once it is done, such as "Tell Hesta".
@export var report: String
## The event that counts from the moment it is accepted. Empty if only items matter.
@export var event: StringName
@export var amount: int = 1
## Handed over at the end.
@export var items: Dictionary[StringName, int] = {}
@export var rewards: Dictionary[StringName, int] = {}
@export var coins: int = 0
@export var experience: int = 40
## Recipes learned at the end.
@export var teaches: Array[StringName] = []
## A quest that must be done first.
@export var after: StringName
