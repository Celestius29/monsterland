class_name Senses
extends RefCounted
## What a creature knows about someone nearby. It sees ahead of itself, not through
## hills or trunks, and hears steps on every side. Noticing takes a moment, longer from
## afar, and it forgets again. So keeping low, going slowly and breaking its view all work.

## How far steps carry, in metres.
const CROUCH_NOISE: float = 1.6
const STROLL_NOISE: float = 3.5
const WALK_NOISE: float = 6.5
const RUN_NOISE: float = 13.0
## Nobody is overlooked this close.
const TOUCH: float = 2.2
## And sooner or later it smells them this close.
const SCENT: float = 4.0
## Share of its sight left against someone crouching, and in the dark. Hunters and
## creatures of the night see as well as ever.
const LOW_SHARE: float = 0.5
const DARK_SHARE: float = 0.65
## Someone it already fights is followed further, and all around.
const HUNT_SHARE: float = 1.5
const FORGET_PER_SECOND: float = 0.22

var creature: Creature
var sight: float = 14.0
## Half the width of its view, in radians.
var view: float = deg_to_rad(80.0)
var hearing: float = 1.0

## From 0 to 1. At 1 it knows, until it has forgotten completely.
var awareness: float = 0.0
var is_aware: bool = false
var last_known: Vector3
## Seconds since it last saw or heard them.
var unnoticed: float = INF


func _init(for_creature: Creature) -> void:
	creature = for_creature


## Takes in what there is to notice about `other` during `delta` seconds.
func observe(other: Combatant, delta: float, is_hunting: bool = false) -> void:
	if creature.context.is_creative and _get_player(other):
		# Animals go about their day as if nobody were there.
		forget()
		return
	var distance := creature.combatant.get_distance_to(other)
	var reach := get_sight_of(other) * (HUNT_SHARE if is_hunting else 1.0)
	var gain := 0.0
	if distance <= TOUCH:
		gain = 6.0
	elif distance <= reach and (is_hunting or _is_ahead(other)) and AbilityExecutor.has_line_of_sight(creature.combatant, other):
		gain = lerpf(0.7, 4.0, 1.0 - distance / reach)
	elif distance <= get_noise(other) * hearing:
		gain = 1.3
	elif distance <= SCENT:
		gain = 0.45
	if gain > 0.0:
		awareness = minf(awareness + gain * delta, 1.0)
		unnoticed = 0.0
		last_known = other.body.global_position
		is_aware = is_aware or awareness >= 1.0
		return
	unnoticed += delta
	awareness = maxf(awareness - FORGET_PER_SECOND * delta, 0.0)
	if awareness <= 0.0:
		is_aware = false


## Told by one of its own, or by a blow.
func alert(to: Vector3) -> void:
	awareness = 1.0
	is_aware = true
	unnoticed = 0.0
	last_known = to


func forget() -> void:
	awareness = 0.0
	is_aware = false
	unnoticed = INF


func get_sight_of(other: Combatant) -> float:
	var reach := sight
	var player := _get_player(other)
	if player and player.controller.is_crouching:
		reach *= LOW_SHARE
	var habits := creature.state.get_definition()
	if creature.combatant.is_night and not habits.is_nocturnal and habits.temperament != CreatureDefinition.Temperament.HOSTILE:
		reach *= DARK_SHARE
	return reach


func get_noise(other: Combatant) -> float:
	var speed := Vector2(other.body.velocity.x, other.body.velocity.z).length()
	if speed < 0.5:
		return 0.0
	var player := _get_player(other)
	if player and player.controller.is_crouching:
		return CROUCH_NOISE
	if speed < 2.6:
		return STROLL_NOISE
	return WALK_NOISE if speed < 6.0 else RUN_NOISE


func _get_player(other: Combatant) -> PlayerCharacter:
	var player := creature.context.player
	return player if player and other == player.combatant else null


func _is_ahead(other: Combatant) -> bool:
	var toward := (other.body.global_position - creature.global_position) * Vector3(1, 0, 1)
	return toward.length() < 0.1 or (-creature.model.global_basis.z).angle_to(toward.normalized()) <= view
