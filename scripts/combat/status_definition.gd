class_name StatusDefinition
extends Resource
## A lasting effect of an attack, such as burning or being chilled.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var seconds: float = 4.0
## Share of maximum health lost each second.
@export_range(0.0, 0.1, 0.001) var drain: float = 0.0
@export var speed_factor: float = 1.0
@export var attack_factor: float = 1.0
@export var defence_factor: float = 1.0
## Breaks off whatever the target was winding up to do.
@export var interrupts: bool = false
