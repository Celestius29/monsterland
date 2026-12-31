class_name PassiveDefinition
extends Resource
## Something a creature is always good at. Several species can share one.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String

@export_group("Stats")
@export var health_factor: float = 1.0
@export var attack_factor: float = 1.0
@export var defence_factor: float = 1.0
@export var speed_factor: float = 1.0

@export_group("In Combat")
## Share of maximum health regained each second.
@export_range(0.0, 0.05, 0.001) var regeneration: float = 0.0
## Share of the damage of close attacks that hurts the attacker too.
@export_range(0.0, 1.0, 0.01) var thorns: float = 0.0
## Share of the damage it deals that heals it.
@export_range(0.0, 1.0, 0.01) var leech: float = 0.0
## Added to the chance that its attacks leave a status behind.
@export_range(0.0, 1.0, 0.01) var status_bonus: float = 0.0
## Chance to shrug off a status.
@export_range(0.0, 1.0, 0.01) var status_resistance: float = 0.0
## Share of each element's damage that it keeps out, on top of the chart.
@export var resistances: Dictionary[Elements.Id, float] = {}
## Attack multiplier while it has less than a third of its health.
@export var desperation: float = 1.0
## Attack multiplier after dark, or by day.
@export var night_factor: float = 1.0
@export var day_factor: float = 1.0
