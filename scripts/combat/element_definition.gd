class_name ElementDefinition
extends Resource
## One of the nine elements.

@export var id: Elements.Id
@export var display_name: String
@export var identity: String
@export var color: Color
## This element's row in the chart: how well its attacks work on each other element, from
## -10 to 10. Empty for elements that are not part of the chart.
@export var effectiveness: Dictionary[Elements.Id, int] = {}
## What its attacks can leave behind on whoever they hit.
@export var status: StatusDefinition
