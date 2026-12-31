class_name CreatureSpawner
extends Node3D
## Keeps the land around the player populated, and lets creatures that are left
## far behind go. Creatures that can be befriended, enemies and wildlife each have
## their own share of the land.

const MAX_WILD: int = 10
const MAX_ENEMIES: int = 5
const MAX_WILDLIFE: int = 7
const NEAREST: float = 22.0
const FARTHEST: float = 44.0
const FORGET_DISTANCE: float = 85.0
const SETTLEMENT_PEACE: float = 26.0
const SHORE_REACH: float = 9.0
const HIGHEST_LEVEL: int = 36
## Defeating the same kind in the same stretch of land yields less each time. The land
## recovers by this share every hour.
const HUNTING_CELL: float = 96.0
const RECOVERY_PER_HOUR: float = 0.10

## A charm was shaken off.
signal bond_failed(creature: Creature)

var context: GameContext
var is_enabled: bool = true

var _time_left: float = 1.0
## How heavily each kind has been hunted in each cell.
var _hunted: Dictionary[StringName, float] = {}


func _physics_process(delta: float) -> void:
	if not is_enabled:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = 1.5
	_release_distant()
	var counts := _count()
	if counts[0] < MAX_WILD:
		_try_spawn()
	if counts[1] < MAX_ENEMIES and context.random.randf() < 0.30:
		_try_spawn_mobs(false)
	if counts[2] < MAX_WILDLIFE and context.random.randf() < 0.55:
		_try_spawn_mobs(true)


func get_wild() -> Array[Creature]:
	var wild: Array[Creature] = []
	for child: Node in get_children():
		if child is Creature and not child.is_queued_for_deletion() and not (child as Creature).is_leaving:
			wild.append(child)
	return wild


func spawn(species: StringName, level: int, at: Vector3, brain: CreatureBrain = null) -> Creature:
	var state := CreatureState.create_wild(species, level, context.random)
	state.id = context.ids.allocate()
	if not brain:
		brain = MobBrain.new() if state.get_definition().mob else WildBrain.new()
	var creature := Creature.create(state, context, brain)
	# Set before entering the tree, because the brain remembers it as home.
	creature.position = at
	add_child(creature)
	creature.reset_physics_interpolation()
	creature.fainted.connect(_on_fainted)
	return creature


## The chance of a charm on this creature right now, from 0 to 1.
func get_bond_chance(creature: Creature, charm: ItemDefinition) -> float:
	var chance := BondRules.get_charm_chance(creature.state, creature.combatant.vitals.get_health_share(),
			not creature.combatant.statuses.get_active().is_empty(), charm.bond_bonus if charm else 0.0)
	chance = clampf(chance + context.player.nourishment.get_strength(Nourishment.Boost.PERSUASION), 0.0, 0.98) if chance > 0.0 else 0.0
	return context.guide.help_with(creature, chance) if context.guide else chance


func try_bond(creature: Creature, charm: ItemDefinition = null) -> void:
	var chance := get_bond_chance(creature, charm)
	if creature.state.get_definition().lineage.is_empty():
		context.post("The charm goes dark. This one cannot be bonded.")
	elif context.random.randf() < chance:
		bond(creature)
	else:
		context.post("%s shook off the charm (%d%% chance)." % [creature.state.get_display_name(), roundi(chance * 100.0)])
		context.effects.burst(creature.combatant.get_aim_point(), Color(0.7, 0.7, 0.75), 12, 2.0)
		if context.sounds:
			context.sounds.play(&"bond_fail")
		bond_failed.emit(creature)


func bond(creature: Creature) -> void:
	creature.state.health_share = maxf(creature.combatant.vitals.get_health_share(), CompanionParty.RECOVERY_SHARE)
	creature.state.trust = 100.0
	creature.state.bond = 10.0
	context.effects.shock_wave(creature.global_position, 2.5, Color(0.6, 0.95, 1.0), 0.9)
	context.effects.burst(creature.combatant.get_aim_point(), Color(0.6, 0.95, 1.0), 40, 3.5)
	if context.sounds:
		context.sounds.play(&"bond_success")
	context.post("%s joined you! It is %s." % [creature.state.get_definition().display_name,
			CreatureState.PERSONALITY_NAMES[creature.state.personality].to_lower()])
	context.party.add(creature.state)
	context.objectives.notify(&"found_creature")
	context.objectives.notify(&"bond")
	context.player.progress.gain_experience(creature.state.get_definition().experience_reward)
	creature.leave_happily()


func feed(creature: Creature, item: ItemDefinition) -> void:
	var element := creature.state.get_definition().element
	var trust := BondRules.get_feeding_trust(creature.state, item) * Tastes.get_factor(element, item)
	trust *= 1.0 + context.player.nourishment.get_strength(Nourishment.Boost.KINDNESS)
	creature.state.trust = minf(creature.state.trust + trust, 100.0)
	creature.combatant.vitals.heal(12.0)
	(creature.brain as WildBrain).calm()
	context.effects.burst(creature.combatant.get_aim_point(), Color(1.0, 0.55, 0.45), 10, 1.5)
	creature.call_out(&"happy", -8.0)
	creature.spend_time(BodyAnimator.Pose.EAT, 2.5)
	creature.rejoice(4.0)
	if BondRules.joins_freely(creature.state):
		bond(creature)
		return
	var text := "%s trusts you more (%d%%)."
	match Tastes.get_liking(element, item):
		Tastes.Liking.LOVES:
			text = "%s loves it! It trusts you much more (%d%%)."
		Tastes.Liking.DISLIKES:
			text = "%s eats a little, and looks at you (%d%%). It would rather have " + Tastes.describe(element) + "."
	context.post(text % [creature.state.get_display_name(), roundi(creature.state.trust)])


## A group that lives together: a pack, a herd or a swarm.
func spawn_group(species: StringName, level: int, at: Vector3, count: int) -> Array[Creature]:
	var members: Array[Creature] = []
	var group: Array[MobBrain] = []
	for i in count:
		var place := at
		var ground := at.y
		for attempt in 4:  # Closer in where the land falls away.
			var spread := 0.0 if i == 0 else (1.4 + count * 0.3) / (1.0 + attempt)
			place = at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count) * spread
			ground = context.world.ground_height(place.x, place.z)
			if not is_nan(ground) and absf(ground - at.y) < 3.0 and is_firm(Vector3(place.x, ground, place.z), 1.6):
				break
			ground = NAN
		var brain := MobBrain.new()
		brain.group = group
		group.append(brain)
		var company := Definitions.creatures[species].mob.company
		members.append(spawn(species if i == 0 or company.is_empty() else company, maxi(level + context.random.randi_range(-1, 1), 1), (at if is_nan(ground) else Vector3(place.x, ground, place.z)) + Vector3.UP * 0.4, brain))
	return members


## False beside a pit, a cave mouth or a cliff, where whatever appears would fall.
func is_firm(at: Vector3, reach: float = 3.2) -> bool:
	for distance: float in [reach * 0.5, reach]:
		for i in 8:
			var side := at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * distance
			var ground := context.world.ground_height(side.x, side.z)
			if is_nan(ground) or ground < at.y - 1.0 - distance * 0.8:
				return false
	return true


func pass_hour() -> void:
	for key: StringName in _hunted.keys():
		_hunted[key] -= RECOVERY_PER_HOUR
		if _hunted[key] <= 0.0:
			_hunted.erase(key)


## The share of its usual yield that hunting this kind here still gives.
func get_yield_share(species: StringName, at: Vector3) -> float:
	return 1.0 / (1.0 + 0.5 * _hunted.get(_get_hunting_key(species, at), 0.0))


func to_data() -> Dictionary:
	return {"hunted": _hunted}


func load_data(data: Dictionary) -> void:
	_hunted.assign(data.get("hunted", {}))


func _get_hunting_key(species: StringName, at: Vector3) -> StringName:
	return StringName("%s@%d,%d" % [species, floori(at.x / HUNTING_CELL), floori(at.z / HUNTING_CELL)])


## How many creatures, enemies and animals there are.
func _count() -> Array[int]:
	var counts: Array[int] = [0, 0, 0]
	for creature: Creature in get_wild():
		var mob := creature.state.get_definition().mob
		counts[0 if not mob else (2 if mob.kind == MobProfile.Kind.WILDLIFE else 1)] += 1
	return counts


## A free spot around the player, out of sight if possible, or INF.
func _find_spot(peace: float) -> Vector3:
	var center := context.player.controller.global_position
	var angle := context.random.randf() * TAU
	var distance := context.random.randf_range(NEAREST, FARTHEST)
	var at := center + Vector3(cos(angle), 0, sin(angle)) * distance
	at.y = context.world.ground_height(at.x, at.z)
	if is_nan(at.y) or not context.world.is_ready_at(at) or context.world.is_in_water(at):
		return Vector3.INF
	if context.world.generator.is_near_shrine(at.x, at.z, 8.0) or context.settlement.get_distance_to_nearest(at) < peace:
		return Vector3.INF
	# Hares may graze by the fence. Nothing with teeth comes near.
	if context.world.generator.is_settled(at.x, at.z, 24.0 if peace >= SETTLEMENT_PEACE else 3.0):
		return Vector3.INF
	return at if is_firm(at) else Vector3.INF


func _try_spawn_mobs(is_wildlife: bool) -> void:
	var at := _find_spot(12.0 if is_wildlife else SETTLEMENT_PEACE)
	if not at.is_finite():
		return
	var biome := context.world.generator.biome_at(at.x, at.z)
	var table := biome.mobs
	if _is_shore(at) and not biome.shore_mobs.is_empty() and context.random.randf() < 0.7:
		table = biome.shore_mobs
	var level := _pick_level(at)
	var choices: Dictionary[StringName, float] = {}
	for species: StringName in table:
		var definition := Definitions.creatures[species]
		if (definition.mob.kind == MobProfile.Kind.WILDLIFE) == is_wildlife and definition.mob.least_level <= level and _can_live_now(definition, at):
			choices[species] = table[species]
	var species := _pick(choices)
	if species.is_empty():
		return
	var mob := Definitions.creatures[species].mob
	# Packs near where a journey starts are small.
	var most := mob.most if is_wildlife else clampi(1 + level / 2, mob.fewest, mob.most)
	spawn_group(species, level, at, context.random.randi_range(mob.fewest, most))


func _can_live_now(definition: CreatureDefinition, at: Vector3) -> bool:
	if definition.is_nocturnal and not context.cycle.is_night():
		return false
	if definition.mob.fears_light and context.settlement.is_lit(at, 40.0):
		return false
	return not definition.mob.needs_rock or _is_by_rock(at)


func _is_by_rock(at: Vector3) -> bool:
	return context.world.get_props_near(at, 11.0).any(
			func(prop: PlacedProp) -> bool: return prop.definition.preferred_tool == &"pickaxe")


func _pick(weights: Dictionary[StringName, float]) -> StringName:
	var total := 0.0
	for species: StringName in weights:
		total += weights[species]
	var roll := context.random.randf() * total
	for species: StringName in weights:
		roll -= weights[species]
		if roll <= 0.0:
			return species
	return &""


func _try_spawn() -> void:
	var at := _find_spot(SETTLEMENT_PEACE)
	if not at.is_finite():
		return
	var family := _pick_family(context.world.generator.biome_at(at.x, at.z), _is_shore(at))
	if family.is_empty():
		return
	# Things of the dark keep away from lit homes.
	if Definitions.creatures[family].is_nocturnal and context.settlement.is_lit(at, 40.0):
		return
	var level := _pick_level(at)
	spawn(grow_up(family, level, context.random), level, at + Vector3.UP * 0.4)


## The form that a wild creature of this family has at a level. Some stay young.
static func grow_up(family: StringName, level: int, random: RandomNumberGenerator) -> StringName:
	var species := family
	while true:
		var ready := Definitions.creatures[species].evolutions.filter(
				func(path: EvolutionPath) -> bool: return level >= path.level)
		if ready.is_empty() or random.randf() < 0.35:
			break
		species = (ready[random.randi() % ready.size()] as EvolutionPath).into
	return species


func _pick_family(biome: BiomeDefinition, is_shore: bool) -> StringName:
	var is_night := context.cycle.is_night()
	var choices := biome.creatures
	if is_shore and not biome.shore_creatures.is_empty() and context.random.randf() < 0.6:
		choices = biome.shore_creatures
	var weights: Dictionary[StringName, float] = {}
	for species: StringName in choices:
		var definition := Definitions.creatures[species]
		if is_night or not definition.is_nocturnal:
			weights[species] = choices[species]
	return _pick(weights)


func _is_shore(at: Vector3) -> bool:
	for i in 6:
		var side := at + Vector3(cos(i * TAU / 6.0), 0.0, sin(i * TAU / 6.0)) * SHORE_REACH
		var ground := context.world.ground_height(side.x, side.z)
		if not is_nan(ground) and ground < ChunkBuild.WATER_HEIGHT:
			return true
	return false


## The usual level of what lives here. The land gets wilder further from where the player
## first woke, and some climates are harsher than others.
func get_danger(at: Vector3) -> float:
	var distance := Vector2(at.x, at.z).distance_to(context.player.start_position)
	var harshness := context.world.generator.biome_at(at.x, at.z).danger
	return 1.0 + distance / 65.0 + harshness * clampf(distance / 160.0, 0.0, 1.0)


func _pick_level(at: Vector3) -> int:
	var level := get_danger(at) + context.random.randf_range(-1.2, 1.4)
	# Someone who walks far on the first day meets strong creatures, but not hopeless odds.
	var distance := Vector2(at.x, at.z).distance_to(context.player.start_position)
	level = minf(level, context.player.progress.level + 4.0 + distance / 160.0)
	return clampi(roundi(level), 1, HIGHEST_LEVEL)


func _release_distant() -> void:
	var center := context.player.controller.global_position
	for creature: Creature in get_wild():
		if creature.global_position.distance_to(center) > FORGET_DISTANCE and not creature.brain is WardenBrain:
			creature.queue_free()
		elif creature.state.get_definition().is_nocturnal and not context.cycle.is_night() and not creature.brain.target:
			creature.queue_free()


## What was one is now two, each half the size. Those do not divide again.
func _divide(creature: Creature) -> void:
	for side: float in [-1.0, 1.0]:
		var half := spawn(creature.state.species, creature.state.level, creature.global_position + Vector3(side * 0.7, 0.3, 0.0))
		half.state.size = creature.state.size * 0.6
		half.state.health_share = 0.45
		half.refresh()
		half.combatant.vitals.health = half.combatant.vitals.max_health * 0.45


func _on_fainted(creature: Creature, killer: Combatant) -> void:
	var mob := creature.state.get_definition().mob
	var is_half := creature.state.size < 0.72
	if mob and mob.tactic == MobProfile.Tactic.CREEP and not is_half:
		_divide.call_deferred(creature)
	if not is_instance_valid(killer) or killer.team != Combatant.Team.PLAYER:
		return
	var definition := creature.state.get_definition()
	var reward := roundi(definition.experience_reward * (1.0 + creature.state.level * 0.22))
	context.player.progress.gain_experience(reward)
	context.party.share_experience(reward)
	context.objectives.notify(&"win")
	context.objectives.notify(StringName("defeat:" + creature.state.species))
	var share := get_yield_share(definition.id, creature.global_position)
	if mob and mob.tactic == MobProfile.Tactic.CREEP and is_half:
		share *= 0.35
	var key := _get_hunting_key(definition.id, creature.global_position)
	_hunted[key] = _hunted.get(key, 0.0) + 1.0
	var found := LootEntry.roll(definition.loot, context.random, share)
	for item: StringName in found:
		context.player.collect(item, found[item])
