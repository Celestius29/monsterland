class_name EvolutionPlace
extends RefCounted
## Where and when a creature is asked to evolve, and what the player carries.

var is_night: bool = false
var biome: StringName
var inventory: Inventory


static func from_context(context: GameContext) -> EvolutionPlace:
	var place := EvolutionPlace.new()
	var at := context.player.controller.global_position
	place.is_night = context.cycle.is_night()
	place.biome = context.world.generator.biome_at(at.x, at.z).id
	place.inventory = context.player.inventory
	return place


func get_amount(item: StringName) -> int:
	return inventory.count(item) if inventory else 0
