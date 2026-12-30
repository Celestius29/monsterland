class_name Starters
extends Node3D
## The three young creatures at the keeper's camp. The player may take one, once.

const LEVEL: int = 3
const BOND: float = 25.0
const SPECIES: Array[StringName] = [&"cindlet", &"mossling", &"rillet"]
const PERSONALITIES: Array[CreatureState.Personality] = [
	CreatureState.Personality.CURIOUS, CreatureState.Personality.GENTLE, CreatureState.Personality.BOLD]
## How each likes to fight, and what it is like, for the choosing.
const ROLES: Array[String] = ["Strikes from afar, and sets things alight", "Stands firm, and mends you both", "Quick on its feet, hard to pin down"]
const NATURES: Array[String] = [
	"Curious to a fault. It has already been through your pack, and it would like you to know the berries were fine.",
	"Gentle and in no hurry. It leans on people it likes. Something small is flowering on its back.",
	"Bold and a little loud. It will bring you smooth stones, and expects you to keep them."]

var context: GameContext
var place: SettledPlace

var _waiting: Dictionary[StringName, Creature] = {}


func setup(new_context: GameContext, camp: SettledPlace) -> void:
	context = new_context
	place = camp


## Puts those that were not chosen at their spots. Call once the ground is there.
func gather() -> void:
	for i in SPECIES.size():
		if SPECIES[i] == context.player.starter or _waiting.has(SPECIES[i]):
			continue
		var creature := Creature.create(make_state(i), context, StarterBrain.new())
		creature.position = place.get_spot(StringName("starter_%d" % (i + 1))).origin + Vector3.UP * 0.25
		creature.model.rotation.y = place.get_spot(&"starter_1").basis.get_euler().y
		add_child(creature)
		creature.reset_physics_interpolation()
		_waiting[SPECIES[i]] = creature


## All three are ordinary examples of their kind, so that none is the better choice.
static func make_state(index: int) -> CreatureState:
	var state := CreatureState.new()
	state.species = SPECIES[index]
	state.level = LEVEL
	for gene: StringName in CreatureState.GENE_NAMES:
		state.genes[gene] = 17
	state.personality = PERSONALITIES[index]
	state.trust = 100.0
	state.bond = BOND
	return state


func is_open() -> bool:
	return context.player.starter.is_empty() and context.objectives.get_count(&"met_maren") > 0


func find(creature: Creature) -> int:
	for species: StringName in _waiting:
		if _waiting[species] == creature:
			return SPECIES.find(species)
	return -1


## Gives the player one of them. Returns false if they already have theirs.
func choose(index: int) -> bool:
	if not context.player.starter.is_empty():
		return false
	var species := SPECIES[index]
	context.player.starter = species
	var state := make_state(index)
	var at := Vector3.INF
	if _waiting.has(species) and is_instance_valid(_waiting[species]):
		at = _waiting[species].global_position
		_waiting[species].queue_free()
		_waiting.erase(species)
	context.party.add(state)
	context.party.select(context.party.members.find(state))
	if context.party.summon(state, at):
		var active := context.party.active
		active.rejoice(6.0)
		active.spend_time(BodyAnimator.Pose.CELEBRATE, 2.6)
		context.effects.shock_wave(active.global_position, 2.5, Elements.get_color(state.get_definition().element), 0.9)
	if context.sounds:
		context.sounds.play(&"bond_success")
	context.post("%s is with you now." % state.get_display_name())
	context.objectives.notify(&"starter")
	return true
