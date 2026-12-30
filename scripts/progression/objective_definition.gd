class_name ObjectiveDefinition
extends Resource
## One step of the story.

@export var id: StringName
@export var title: String
@export_multiline var hint: String
## The event that counts, such as "collect:wood" or "bond".
@export var event: StringName
@export var amount: int = 1
@export var experience: int = 30
## Item id to amount, given on completion.
@export var rewards: Dictionary[StringName, int] = {}
## Whether the compass should point to the shrine.
@export var marks_shrine: bool = false
