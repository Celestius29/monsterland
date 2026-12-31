class_name PlayerSounds
extends Node
## What the traveller's own body sounds like: feet, breath and water.

## Speeds above this are a run.
const RUN_SPEED: float = 5.0
## Below this share of stamina, breath can be heard.
const WINDED: float = 0.55
const BREATH_PAUSE := Vector2(0.75, 1.5)

var player: PlayerCharacter
var context: GameContext

var _until_breath: float = 0.0
var _was_swimming: bool = false
var _was_under: bool = false


func setup(new_context: GameContext, new_player: PlayerCharacter) -> void:
	context = new_context
	player = new_player
	var controller := player.controller
	controller.model.stepped.connect(_on_stepped)
	controller.model.stroked.connect(func() -> void: context.play(&"swim", controller.global_position + Vector3.UP, 1.0, -6.0))
	controller.landed.connect(_on_landed)


func _physics_process(delta: float) -> void:
	var controller := player.controller
	var share := player.combatant.vitals.stamina / player.combatant.vitals.max_stamina
	_until_breath -= delta
	if _until_breath <= 0.0 and share < WINDED and player.combatant.is_alive() and not _was_under:
		_until_breath = lerpf(BREATH_PAUSE.x, BREATH_PAUSE.y, share / WINDED)
		context.play(&"breath", controller.global_position + Vector3.UP * 1.5, 1.0, lerpf(0.0, -14.0, share / WINDED))
	if controller.is_swimming != _was_swimming:
		_was_swimming = controller.is_swimming
		var speed := absf(controller.velocity.y)
		if _was_swimming:
			context.play(&"splash", controller.global_position + Vector3.UP, 1.0, clampf(-12.0 + speed * 1.6, -12.0, 2.0))
	var is_under := context.world.is_in_water(controller.global_position + Vector3.UP * 1.6)
	if is_under != _was_under:
		_was_under = is_under
		if not is_under:
			context.play(&"surface", controller.global_position + Vector3.UP * 1.5, 1.0, -6.0)
			_until_breath = 0.4


func _on_stepped(_is_left: bool) -> void:
	var controller := player.controller
	var is_running := Vector2(controller.velocity.x, controller.velocity.z).length() > RUN_SPEED
	var volume := -19.0 if controller.is_crouching else (-3.0 if is_running else -6.0)
	Footsteps.play(context, controller, controller.global_position, is_running, 1.0, volume)


func _on_landed(impact_speed: float) -> void:
	Footsteps.play(context, player.controller, player.controller.global_position, true, 0.86, clampf(-12.0 + impact_speed, -8.0, 2.0))
	if impact_speed > 9.0:
		context.play(&"stomp", player.controller.global_position, 1.3, -10.0)
