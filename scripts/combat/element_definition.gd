class_name ElementDefinition
extends Resource
## One of the nine elements.

@export var id: Elements.Id
@export var display_name: String
@export var identity: String
@export var color: Color
## Attacks of this element do more damage to these.
@export var strong_against: Array[Elements.Id] = []
## What its attacks can leave behind on whoever they hit.
@export var status: StatusDefinition
