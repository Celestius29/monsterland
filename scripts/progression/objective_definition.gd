class_name ObjectiveDefinition
extends Resource
## One step of the story, or of the lessons that come before it.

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
## What to point at. See Guide.get_mark.
@export var mark: StringName

@export_group("Lesson")
@export var is_lesson: bool = false
## The chapter it belongs to, such as "Moving about".
@export var stage: String
## Skipping the lessons does not skip this one.
@export var is_essential: bool = false
## Only makes sense in worlds where people live.
@export var needs_people: bool = false
## More about it, kept in the journal.
@export_multiline var tip: String
