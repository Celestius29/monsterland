class_name GameContext
extends RefCounted
## The shared parts of one running game, passed to whatever needs them. This takes
## the place of global singletons, so tests can supply only what they use.

var world: TerrainWorld
## A world for building and looking around: nothing runs out and nothing hurts the player.
var is_creative: bool = false
var cycle: DayNightCycle
var ids := EntityIds.new()
var random := RandomNumberGenerator.new()
var sounds: SoundPlayer
var effects: CombatEffects
var water: WaterEffects
var settlement: Settlement
var party: CompanionParty
var spawner: CreatureSpawner
var objectives: Objectives
var player: PlayerCharacter
var encounter: WardenEncounter
var quests: QuestLog
var trading: Trading
var guide: Guide
var landmarks: Landmarks
var starters: Starters
## What the weather is doing, as one of Surroundings.ALL, or empty when it is calm.
var weather_kind: StringName
## Camps and hamlets, by id. Empty in worlds from before people lived there.
var places: Dictionary[StringName, SettledPlace] = {}

## Shown to the player for a few seconds.
signal message_posted(text: String)
## Someone wants to show the player a screen, such as what they have for sale.
signal screen_requested(kind: StringName, npc: Npc)


func post(text: String) -> void:
	message_posted.emit(text)


func play(sound: StringName, position: Vector3, pitch: float = 1.0, volume: float = 0.0) -> void:
	if sounds:
		sounds.play_at(sound, position, pitch, volume)
