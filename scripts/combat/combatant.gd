class_name Combatant
extends Node
## Lets a body fight and be hurt. Players and creatures each have one, so combat
## code never needs to know which it is dealing with.

signal hit_taken(amount: float, hit: Hit)
signal died(killer: Combatant)
signal afflicted(status: StatusDefinition)
## It rushes this far, in one go.
signal rushed(path: Vector3)

enum Team { WILD, PLAYER, HOSTILE }

const GROUP: StringName = &"combatants"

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

## Damage that a ward still soaks up.
var ward: float = 0.0

var _ward_left: float = 0.0
var _last_source: Combatant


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
	if is_alive():
		statuses.update(delta, vitals)
	_ward_left -= delta
	if _ward_left <= 0.0:
		ward = 0.0


func raise_ward(amount: float, seconds: float) -> void:
	ward = maxf(ward, amount)
	_ward_left = seconds


func get_effective_attack() -> float:
	var result := attack * statuses.get_attack_factor()
	if passive:
		result *= passive.night_factor if is_night else passive.day_factor
		if vitals.get_health_share() < 1.0 / 3.0:
			result *= passive.desperation
	return result


func get_effective_defence() -> float:
	return defence * statuses.get_defence_factor()


## Applies a hit and returns the damage dealt.
func take_hit(hit: Hit) -> float:
	if not is_alive():
		return 0.0
	var source := hit.source if is_instance_valid(hit.source) else null
	var source_attack := source.get_effective_attack() if source else 10.0
	var amount := CombatRules.damage(hit.power, source_attack, get_effective_defence(), hit.element, element)
	var soaked := minf(amount, ward)
	ward -= soaked
	amount -= soaked
	_last_source = source
	var dealt := minf(amount, vitals.health)
	# Listeners hear about the blow before a death it may cause.
	hit_taken.emit(dealt, hit)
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
	# Creatures shrug off the status of their own element more easily.
	chance *= 0.4 if hit.element == element else 1.0
	chance *= 1.0 - (passive.status_resistance if passive else 0.0)
	if ward <= 0.0 and randf() < chance and statuses.apply(definition.status):
		afflicted.emit(definition.status)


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
