class_name TrainingPost
extends CharacterBody3D
## A straw figure that can be struck for practice. It never falls and never hits back.

var context: GameContext
var combatant: Combatant

var _figure: Node3D
var _swing: Vector3
var _swing_speed: Vector3


static func create(structure: Structure, new_context: GameContext) -> TrainingPost:
	var post := TrainingPost.new()
	post.context = new_context
	post.collision_layer = 0
	post.collision_mask = 0
	structure.add_child(post)
	# The figure sways, while what it is fixed to stays put.
	post._figure = structure.get_child(0)
	post.combatant = Combatant.create(post)
	post.combatant.team = Combatant.Team.HOSTILE
	post.combatant.radius = 0.3
	post.combatant.aim_height = 1.2
	post.combatant.vitals.set_max_health(1000000.0)
	post.combatant.vitals.restore()
	post.combatant.hit_taken.connect(post._on_hit_taken)
	# Pointing at the post is pointing at whoever can be struck there.
	structure.set_meta(Combatant.GROUP, post.combatant)
	return post


func _physics_process(delta: float) -> void:
	if _swing.length_squared() + _swing_speed.length_squared() < 0.00001:
		return
	_swing_speed += (-_swing * 120.0 - _swing_speed * 7.0) * delta
	_swing += _swing_speed * delta
	_figure.rotation = Vector3(_swing.z, 0.0, -_swing.x)


func _on_hit_taken(amount: float, hit: Hit) -> void:
	combatant.vitals.restore()
	combatant.statuses.clear()
	var away := global_position - hit.source.body.global_position if is_instance_valid(hit.source) else Vector3.FORWARD
	away.y = 0.0
	_swing_speed += global_basis.inverse() * away.normalized() * clampf(hit.stagger * 1.6 + 0.8, 0.8, 3.4)
	context.effects.show_number(global_position + Vector3.UP * 2.0, str(ceili(amount)), Color(1, 0.96, 0.88), 40)
	context.play(&"impact_blunt", global_position + Vector3.UP, 1.1, -6.0)
	if not is_instance_valid(hit.source):
		return
	if hit.source.body is Creature:
		context.objectives.notify(&"companion_hit")
	else:
		context.objectives.notify(&"hit_post")
