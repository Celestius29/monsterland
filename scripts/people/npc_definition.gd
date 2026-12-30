class_name NpcDefinition
extends Resource
## Who somebody is: looks, trade, habits and what they say.

enum Temper { WARM, GRUFF, DREAMY, LIVELY, CAREFUL }

@export var id: StringName
@export var display_name: String
@export var trade: String
@export var temper: Temper = Temper.WARM
## The settled place where they live.
@export var place: StringName
## The same data a player's appearance is saved as.
@export var appearance: Dictionary = {}
@export_range(0.5, 1.8) var voice_pitch: float = 1.0

@export_group("Days")
@export var bed: StringName
## Until this event has happened they stay here, as "spot activity", so they are easy to find.
@export var waits_at: String
@export var waits_for: StringName
## Places to work, as "spot activity".
@export var work: PackedStringArray
@export var meals: PackedStringArray
@export var leisure: PackedStringArray
@export var wakes_at: float = 6.0
@export var works_from: float = 7.5
@export var works_until: float = 17.5
@export var sleeps_at: float = 21.5

@export_group("Talk")
## What they say in passing, when the player comes near.
@export var greetings: PackedStringArray
## See Dialogue for the format.
@export var dialogue: Dictionary = {}

@export_group("Trade")
## What they sell: item to how many they have each morning.
@export var goods: Dictionary[StringName, int] = {}
## The kinds of items they buy, as ItemDefinition categories. Empty buys nothing.
@export var buys: PackedInt32Array
