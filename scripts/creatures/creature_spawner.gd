class_name CreatureSpawner
extends Node3D
## Keeps the land around the player populated, and lets creatures that are left
## far behind go. Only untamed creatures live here.

const MAX_WILD: int = 14
const NEAREST: float = 22.0
const FARTHEST: float = 44.0
const FORGET_DISTANCE: float = 85.0
const SETTLEMENT_PEACE: float = 26.0

var context: GameContext
var is_enabled: bool = true

var _time_left: float = 1.0


func _physics_process(delta: float) -> void:
	if not is_enabled:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = 1.5
	_release_distant()
	if get_wild().size() < MAX_WILD:
		_try_spawn()


func get_wild() -> Array[Creature]:
	var wild: Array[Creature] = []
	for child: Node in get_children():
		if child is Creature and not child.is_queued_for_deletion() and not (child as Creature).is_leaving:
			wild.append(child)
	return wild


func spawn(species: StringName, level: int, at: Vector3, brain: CreatureBrain = null) -> Creature:
	var state := CreatureState.create_wild(species, level, context.random)
	state.id = context.ids.allocate()
	var creature := Creature.create(state, context, brain if brain else WildBrain.new())
	# Set before entering the tree, because the brain remembers it as home.
	creature.position = at
	add_child(creature)
	creature.reset_physics_interpolation()
	creature.fainted.connect(_on_fainted)
	return creature


func try_bond(creature: Creature) -> void:
	var chance := BondRules.get_charm_chance(creature.state, creature.combatant.vitals.get_health_share())
	if creature.state.get_definition().lineage.is_empty():
		context.post("The charm goes dark. This one cannot be bonded.")
	elif context.random.randf() < chance:
		bond(creature)
	else:
		context.post("%s shook off the charm (%d%% chance)." % [creature.state.get_display_name(), roundi(chance * 100.0)])
		context.effects.burst(creature.combatant.get_aim_point(), Color(0.7, 0.7, 0.75), 12, 2.0)
		if context.sounds:
			context.sounds.play(&"bond_fail")


func bond(creature: Creature) -> void:
	creature.state.health_share = maxf(creature.combatant.vitals.get_health_share(), CompanionParty.RECOVERY_SHARE)
	creature.state.trust = 100.0
	context.effects.shock_wave(creature.global_position, 2.5, Color(0.6, 0.95, 1.0), 0.9)
	context.effects.burst(creature.combatant.get_aim_point(), Color(0.6, 0.95, 1.0), 40, 3.5)
	if context.sounds:
		context.sounds.play(&"bond_success")
	context.post("%s joined you! It is %s." % [creature.state.get_definition().display_name,
			CreatureState.PERSONALITY_NAMES[creature.state.personality].to_lower()])
	context.party.add(creature.state)
	context.objectives.notify(&"bond")
	context.player.progress.gain_experience(creature.state.get_definition().experience_reward)
	creature.leave_happily()


func feed(creature: Creature, item: ItemDefinition) -> void:
	creature.state.trust = minf(creature.state.trust + BondRules.get_feeding_trust(creature.state, item), 100.0)
	creature.combatant.vitals.heal(12.0)
	(creature.brain as WildBrain).calm()
	context.effects.burst(creature.combatant.get_aim_point(), Color(1.0, 0.55, 0.45), 10, 1.5)
	creature.call_out(-8.0)
	creature.spend_time(BodyAnimator.Pose.EAT, 2.5)
	creature.rejoice(4.0)
	if BondRules.joins_freely(creature.state):
		bond(creature)
	else:
		context.post("%s trusts you more (%d%%)." % [creature.state.get_display_name(), roundi(creature.state.trust)])


func _try_spawn() -> void:
	var center := context.player.controller.global_position
	var angle := context.random.randf() * TAU
	var distance := context.random.randf_range(NEAREST, FARTHEST)
	var at := center + Vector3(cos(angle), 0, sin(angle)) * distance
	at.y = context.world.ground_height(at.x, at.z)
	if is_nan(at.y) or not context.world.is_ready_at(at) or context.world.is_in_water(at):
		return
	if context.world.generator.is_near_shrine(at.x, at.z, 8.0):
		return
	if context.settlement.get_distance_to_nearest(at) < SETTLEMENT_PEACE:
		return
	var species := _pick_species(context.world.generator.biome_at(at.x, at.z))
	if species == &"gloamwisp" and context.settlement.is_lit(at, 40.0):
		return
	if not species.is_empty():
		spawn(species, _pick_level(at), at + Vector3.UP * 0.4)


func _pick_species(biome: BiomeDefinition) -> StringName:
	var is_night := context.cycle.is_night()
	var weights: Dictionary[StringName, float] = biome.creatures.duplicate()
	if is_night:
		weights[&"gloamwisp"] = weights.get(&"gloamwisp", 0.0) + 2.5
	else:
		weights.erase(&"gloamwisp")
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := context.random.randf() * total
	for species: StringName in weights:
		roll -= weights[species]
		if roll <= 0.0:
			return species
	return &""


## The land gets wilder further from where the player first woke.
func _pick_level(at: Vector3) -> int:
	var distance := Vector2(at.x, at.z).distance_to(context.player.start_position)
	var level := 2.0 + distance / 55.0 + context.random.randf_range(-1.5, 2.0)
	return clampi(roundi(level), 1, 30)


func _release_distant() -> void:
	var center := context.player.controller.global_position
	for creature: Creature in get_wild():
		if creature.global_position.distance_to(center) > FORGET_DISTANCE and not creature.brain is WardenBrain:
			creature.queue_free()
		elif creature.state.get_definition().is_nocturnal and not context.cycle.is_night() and not creature.brain.target:
			creature.queue_free()


func _on_fainted(creature: Creature, killer: Combatant) -> void:
	if not is_instance_valid(killer) or killer.team != Combatant.Team.PLAYER:
		return
	var definition := creature.state.get_definition()
	var reward := roundi(definition.experience_reward * (1.0 + creature.state.level * 0.22))
	context.player.progress.gain_experience(reward)
	context.party.share_experience(reward)
	context.objectives.notify(&"win")
	for item: StringName in definition.drops:
		context.player.collect(item, definition.drops[item])
