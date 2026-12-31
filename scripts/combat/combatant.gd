class_name Combatant
extends Node
## Lets a body fight and be hurt. Players and creatures each have one, so combat
## code never needs to know which it is dealing with.

signal hit_taken(amount: float, hit: Hit)
signal died(killer: Combatant)
signal afflicted(status: StatusDefinition)
## It rushes this far, in one go, and hurts whoever it runs into.
signal rushed(path: Vector3, ability: AbilityDefinition)
## A raised guard took this much of a blow, or turned it aside completely.
signal guarded(hit: Hit, prevented: float, is_parry: bool)
## A blow missed because its target was quick enough.
signal evaded(hit: Hit)
## An element this body cannot be hurt by struck it, with nothing else behind the blow.
signal shrugged_off(hit: Hit)
## Knocked off balance for this long.
signal staggered(seconds: float)

enum Team { WILD, PLAYER, HOSTILE }

const GROUP: StringName = &"combatants"
## A guard covers this much to either side.
const GUARD_ANGLE: float = deg_to_rad(80.0)

var body: CharacterBody3D
var vitals := Vitals.new()
var team: Team = Team.WILD
var element: Elements.Id = Elements.Id.NONE
var attack: float = 10.0
var defence: float = 10.0
var statuses := StatusEffects.new()
## What this one is always good at, or null.
var passive: PassiveDefinition
## Set by whoever knows the hour. Applies the passive's night and day factors.
var is_night: bool = false
## Height of the point to aim at, above the feet.
var aim_height: float = 1.0
var radius: float = 0.4

## Set by whoever controls the body. Blows pass through while it dodges.
var is_evading: bool = false
## Share of a blow a raised guard keeps out, from the direction it faces.
var guard_share: float = 0.0
var guard_facing: Vector3 = Vector3.FORWARD
var is_parrying: bool = false
## How much it takes to knock it off balance. Zero never staggers.
var toughness: float = 0.0
## Seconds in which nothing else hurts, after a blow has.
var grace: float = 0.0

## Multiplies defence, for example after a good meal.
var defence_factor: float = 1.0
## Share of each element's damage that is kept out.
var resistances: Dictionary[Elements.Id, float] = {}

## Off balance, so that blows find the weak spots.
var is_open: bool = false

## Damage that a ward still soaks up.
var ward: float = 0.0

var _ward_left: float = 0.0
## Good spirits lend strength for a while.
var _spirits: float = 1.0
var _spirits_left: float = 0.0
var _clock: float = 0.0
## When each attack now aimed at this one will be over.
var _attack_ends: PackedFloat64Array = []
var _last_source: Combatant
var _imbalance: float = 0.0
var _steady_left: float = 0.0
var _grace_left: float = 0.0


static func create(for_body: CharacterBody3D) -> Combatant:
	var combatant := Combatant.new()
	combatant.name = "Combatant"
	combatant.body = for_body
	combatant.add_to_group(GROUP)
	for_body.set_meta(GROUP, combatant)
	for_body.add_child(combatant)
	combatant.vitals.depleted.connect(func() -> void:
		# Whoever struck last may be gone by the time fire or frost finishes the job.
		combatant.died.emit(combatant._last_source if is_instance_valid(combatant._last_source) else null))
	return combatant


## The combatant that a collider belongs to, or null.
static func of(collider: Object) -> Combatant:
	return collider.get_meta(GROUP) if collider and collider.has_meta(GROUP) else null


func is_alive() -> bool:
	return vitals.is_alive()


func can_harm(other: Combatant) -> bool:
	if other == self or not other.is_alive() or other.team == team:
		return false
	return team == Team.PLAYER or other.team == Team.PLAYER


func get_aim_point() -> Vector3:
	return body.global_position + Vector3.UP * aim_height


func _physics_process(delta: float) -> void:
	_clock += delta
	if is_alive():
		statuses.update(delta, vitals)
	_imbalance = maxf(_imbalance - delta * 0.28, 0.0)
	_steady_left -= delta
	_grace_left -= delta
	_ward_left -= delta
	if _ward_left <= 0.0:
		ward = 0.0
	_spirits_left -= delta
	if _spirits_left <= 0.0:
		_spirits = 1.0


## Enemies take turns. An attack may start only while fewer than `limit` others are under
## way, and it holds its place for `seconds`.
func claim_attack(limit: int, seconds: float) -> bool:
	for i in range(_attack_ends.size() - 1, -1, -1):
		if _attack_ends[i] <= _clock:
			_attack_ends.remove_at(i)
	if _attack_ends.size() >= limit:
		return false
	_attack_ends.append(_clock + seconds)
	return true


func raise_ward(amount: float, seconds: float) -> void:
	ward = maxf(ward, amount)
	_ward_left = seconds


## Multiplies attack and defence for some time. A second treat only makes it last again.
func lift_spirits(factor: float, seconds: float) -> void:
	_spirits = maxf(_spirits, factor)
	_spirits_left = maxf(_spirits_left, seconds)


func is_in_high_spirits() -> bool:
	return _spirits > 1.0


## Wears down its balance. Once that is gone it staggers, and then stands firm a while,
## so that nobody can be kept helpless.
func shake_balance(amount: float) -> void:
	if toughness <= 0.0 or _steady_left > 0.0 or amount <= 0.0:
		return
	_imbalance += amount
	if _imbalance >= toughness:
		_imbalance = 0.0
		_steady_left = 3.2
		staggered.emit(0.85)


func is_guarding_against(source: Combatant) -> bool:
	if guard_share <= 0.0:
		return false
	if not source:
		return true
	var toward := (source.body.global_position - body.global_position) * Vector3(1, 0, 1)
	return toward.length() < 0.2 or guard_facing.angle_to(toward.normalized()) < GUARD_ANGLE


func get_effective_attack() -> float:
	var result := attack * statuses.get_attack_factor() * _spirits
	if passive:
		result *= passive.night_factor if is_night else passive.day_factor
		if vitals.get_health_share() < 1.0 / 3.0:
			result *= passive.desperation
	return result


func get_effective_defence() -> float:
	return defence * statuses.get_defence_factor() * defence_factor * _spirits


## Applies a hit and returns the damage dealt.
func take_hit(hit: Hit) -> float:
	if not is_alive():
		return 0.0
	var source := hit.source if is_instance_valid(hit.source) else null
	if is_evading:
		evaded.emit(hit)
		return 0.0
	if _grace_left > 0.0:
		return 0.0
	var source_attack := source.get_effective_attack() if source else 10.0
	hit.is_critical = (is_open or hit.is_sure) and hit.is_close
	var amount := CombatRules.damage(hit.physical, hit.elemental, source_attack, get_effective_defence(),
			Elements.get_damage_factor(hit.element, element), get_resistance(hit.element), CombatRules.CRITICAL if hit.is_critical else 1.0)
	if amount <= 0.0:
		_last_source = source
		shrugged_off.emit(hit)
		return 0.0
	if is_guarding_against(source):
		var prevented := amount * (1.0 if is_parrying else guard_share * (1.0 if hit.is_close else 0.7))
		amount -= prevented
		guarded.emit(hit, prevented, is_parrying)
		if amount < 0.5:
			return 0.0
		hit.push *= 0.3
		hit.status_chance *= 0.4
	var soaked := minf(amount, ward)
	ward -= soaked
	amount -= soaked
	_last_source = source
	_grace_left = grace
	var dealt := minf(amount, vitals.health)
	# Listeners hear about the blow before a death it may cause.
	hit_taken.emit(dealt, hit)
	shake_balance(hit.stagger)
	_afflict(hit, source)
	vitals.damage(amount)
	if source and source.is_alive():
		if source.passive and source.passive.leech > 0.0:
			source.vitals.heal(dealt * source.passive.leech)
		if passive and hit.is_close and passive.thorns > 0.0:
			source._last_source = self
			source.vitals.damage(dealt * passive.thorns)
	return amount


func _afflict(hit: Hit, source: Combatant) -> void:
	var definition: ElementDefinition = Definitions.elements.get(hit.element)
	if not definition or not definition.status or hit.status_chance <= 0.0:
		return
	var chance := hit.status_chance
	if source and source.passive:
		chance += source.passive.status_bonus
	chance = get_status_chance(hit.element, chance)
	if ward <= 0.0 and randf() < chance and statuses.apply(definition.status):
		afflicted.emit(definition.status)


## What passives, food and gear keep out of an element. The chart knows nothing of this.
func get_resistance(against: Elements.Id) -> float:
	return resistances.get(against, 0.0) + (passive.resistances.get(against, 0.0) if passive else 0.0)


## The chance that a status of this element takes hold here. Never above 1.
func get_status_chance(of_element: Elements.Id, chance: float) -> float:
	chance *= Elements.get_status_factor(of_element, element)
	chance *= 1.0 - (passive.status_resistance if passive else 0.0)
	return clampf(chance, 0.0, 1.0)


func get_enemies_within(distance: float) -> Array[Combatant]:
	var enemies: Array[Combatant] = []
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other := node as Combatant
		if can_harm(other) and get_distance_to(other) <= distance:
			enemies.append(other)
	return enemies


## Distance between the surfaces of the two bodies, along the ground.
func get_distance_to(other: Combatant) -> float:
	var offset := other.body.global_position - body.global_position
	var vertical := maxf(absf(offset.y) - 1.2, 0.0)
	offset.y = 0.0
	return maxf(offset.length() - radius - other.radius, 0.0) + vertical
