class_name CreatureDefinition
extends Resource
## What all members of a species share. Everything that differs between individuals
## is in CreatureState.

enum Temperament {
	CALM,         ## Ignores the player. Fights back when hurt.
	SKITTISH,     ## Runs from the player and from danger.
	TERRITORIAL,  ## Attacks anyone who comes too close.
	HOSTILE,      ## Hunts the player on sight.
}

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var element: Elements.Id = Elements.Id.NONE
@export var temperament: Temperament = Temperament.CALM
## Its place in the family: 1 is the youngest form.
@export_range(1, 5) var stage: int = 1
@export var rarity: ItemDefinition.Rarity = ItemDefinition.Rarity.COMMON
## False for spirits and guardians, which are not among the 27 regular species.
@export var is_regular: bool = true
## Species with the same lineage can raise young together.
@export var lineage: StringName
@export var is_nocturnal: bool = false
## Set for animals and enemies that can never be befriended.
@export var mob: MobProfile

@export_group("Body")
@export_file("*.glb") var model: String
@export var collision_radius: float = 0.3
@export var collision_height: float = 0.8
@export var hovers: bool = false
@export var fur_length: float = 1.0
## A set of recordings named voice_<this>_<kind>.
@export var voice: StringName
@export var voice_pitch: float = 1.0

@export_group("Stats at Level 1")
@export var health: float = 40.0
@export var attack: float = 10.0
@export var defence: float = 10.0
@export var move_speed: float = 4.5
## How much it takes to make it stagger. Zero works it out from its size.
@export var toughness: float = 0.0

@export_group("Growth")
## Ways it can change into another form. More than one gives the player a choice.
@export var evolutions: Array[EvolutionPath] = []
## 0 bonds easily, 1 almost never.
@export_range(0.0, 1.0, 0.01) var bond_difficulty: float = 0.3

@export_group("Combat")
@export var abilities: Array[AbilityDefinition] = []
@export var passive: PassiveDefinition
@export var experience_reward: int = 20
@export var loot: Array[LootEntry] = []
