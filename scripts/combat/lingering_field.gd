class_name LingeringField
extends Node3D
## A patch of ground that keeps hurting enemies of whoever made it, until it fades.
## Walking out of it is all it takes to be safe.

const BEAT: float = 0.5
const TALLEST: float = 2.2

var ability: AbilityDefinition
var source: Combatant
## Set by whoever lays it, from where they stood.
var favour: float = 1.0

var _left: float
var _next: float = 0.35


func _ready() -> void:
	_left = ability.seconds
	var color := Elements.get_color(ability.element)
	var mark := GroundMark.create_patch(ability.radius, color.darkened(0.35), 0.35)
	add_child(mark)
	var motes := GPUParticles3D.new()
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	process.emission_ring_axis = Vector3.UP
	process.emission_ring_radius = ability.radius * 0.95
	process.emission_ring_inner_radius = 0.0
	process.emission_ring_height = 0.1
	process.direction = Vector3.UP
	process.spread = 12.0
	process.initial_velocity_min = 0.6
	process.initial_velocity_max = 1.6
	process.gravity = Vector3.ZERO
	process.scale_min = 0.6
	process.scale_max = 1.4
	motes.process_material = process
	motes.draw_pass_1 = CombatEffects.make_spark(color, true)
	motes.amount = 60
	motes.lifetime = 0.9
	add_child(motes)
	var tween := create_tween()
	tween.tween_method(mark.set_strength, 0.0, 0.85, 0.3)
	tween.tween_interval(maxf(_left - 0.9, 0.1))
	tween.tween_callback(func() -> void: motes.emitting = false)
	tween.tween_method(mark.set_strength, 0.85, 0.0, 0.6)


func _physics_process(delta: float) -> void:
	_left -= delta
	_next -= delta
	if _left <= 0.0:
		queue_free()
	elif _next <= 0.0 and is_instance_valid(source):
		_next = BEAT
		for enemy: Combatant in get_inside():
			enemy.take_hit(Hit.from_ability(ability, source, Vector3.ZERO, favour))


func get_inside() -> Array[Combatant]:
	var inside: Array[Combatant] = []
	for node: Node in get_tree().get_nodes_in_group(Combatant.GROUP):
		var other := node as Combatant
		var offset := other.body.global_position - global_position
		if absf(offset.y) < TALLEST and Vector2(offset.x, offset.z).length() <= ability.radius + other.radius and source.can_harm(other):
			inside.append(other)
	return inside
