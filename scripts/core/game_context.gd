class_name GameContext
extends RefCounted
## The shared parts of one running game, passed to whatever needs them. This takes
## the place of global singletons, so tests can supply only what they use.

var world: TerrainWorld
var cycle: DayNightCycle
var ids := EntityIds.new()
var random := RandomNumberGenerator.new()
var sounds: SoundPlayer
var effects: CombatEffects
var settlement: Settlement
var party: CompanionParty
var spawner: CreatureSpawner
var objectives: Objectives
var player: PlayerCharacter
var encounter: WardenEncounter

## Shown to the player for a few seconds.
signal message_posted(text: String)


func post(text: String) -> void:
	message_posted.emit(text)


func play(sound: StringName, position: Vector3, pitch: float = 1.0, volume: float = 0.0) -> void:
	if sounds:
		sounds.play_at(sound, position, pitch, volume)
