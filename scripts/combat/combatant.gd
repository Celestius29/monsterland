class_name Combatant
extends Node
## Lets a body fight and be hurt. Players and creatures each have one, so combat
## code never needs to know which it is dealing with.

signal hit_taken(amount: float, hit: Hit)
signal died(killer: Combatant)

enum Team { WILD, PLAYER, HOSTILE }

const GROUP: StringName = &"combatants"

var body: CharacterBody3D
var vitals := Vitals.new()
var team: Team = Team.WILD
var element: Elements.Id = Elements.Id.NONE
var attack: float = 10.0
var defence: float = 10.0
## Height of the point to aim at, above the feet.
var aim_height: float = 1.0
var radius: float = 0.4

var _last_source: Combatant


static func create(for_body: CharacterBody3D) -> Combatant:
	var combatant := Combatant.new()
	combatant.name = "Combatant"
	combatant.body = for_body
	combatant.add_to_group(GROUP)
	for_body.set_meta(GROUP, combatant)
	for_body.add_child(combatant)
	combatant.vitals.depleted.connect(func() -> void: combatant.died.emit(combatant._last_source))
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


## Applies a hit and returns the damage dealt.
func take_hit(hit: Hit) -> float:
	if not is_alive():
		return 0.0
	var source_attack := hit.source.attack if is_instance_valid(hit.source) else 10.0
	var amount := CombatRules.damage(hit.power, source_attack, defence, hit.element, element)
	_last_source = hit.source
	# Listeners hear about the blow before a death it may cause.
	hit_taken.emit(minf(amount, vitals.health), hit)
	vitals.damage(amount)
	return amount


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
