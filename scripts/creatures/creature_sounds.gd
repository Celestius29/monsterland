class_name CreatureSounds
extends RefCounted
## A creature's voice, its steps, its wings, and what it does when it is at peace.

## Its element is heard under its voice, this much quieter.
const AURA_VOLUME: float = -7.0
const STEP_REACH: float = 24.0
## Bodies wider than this shake the ground.
const HEAVY: float = 0.52
const CALL_REACH: float = 70.0
const HOWL_REACH: float = 190.0
const LOUD_KINDS: Array[StringName] = [&"howl", &"warn"]
const PASTIMES: Dictionary[BodyAnimator.Pose, StringName] = {BodyAnimator.Pose.SLEEP: &"slumber", BodyAnimator.Pose.EAT: &"munch"}
const PASTIME_PAUSE: Dictionary[BodyAnimator.Pose, float] = {BodyAnimator.Pose.SLEEP: 3.6, BodyAnimator.Pose.EAT: 1.5}

var creature: Creature

var _until_pastime: float = 0.0
var _hum: AudioStreamPlayer3D


func _init(new_creature: Creature) -> void:
	creature = new_creature


## The recordings for one kind of call. Every voice has "idle".
static func get_voice(definition: CreatureDefinition, kind: StringName) -> StringName:
	var sound := StringName("voice_%s_%s" % [definition.voice, kind])
	return sound if SoundBank.has(sound) else StringName("voice_%s_idle" % definition.voice)


func call_out(kind: StringName, volume: float) -> void:
	var definition := creature.state.get_definition()
	var pitch := definition.voice_pitch / creature.state.size
	var reach := HOWL_REACH if kind == &"howl" else (CALL_REACH * 1.4 if kind in LOUD_KINDS else CALL_REACH)
	var at := creature.combatant.get_aim_point()
	var sounds := creature.context.sounds
	if not sounds:
		return
	sounds.play_at(get_voice(definition, kind), at, pitch, volume, reach)
	if definition.element != Elements.Id.NONE:
		sounds.play_at(StringName("aura_" + Elements.get_key(definition.element)), at, clampf(pitch, 0.7, 1.3), volume + AURA_VOLUME, reach * 0.6)


func listen_to(animator: BodyAnimator) -> void:
	animator.stepped.connect(_on_stepped)
	animator.wing_beat.connect(_on_wing_beat)


func update(delta: float) -> void:
	for pose: BodyAnimator.Pose in PASTIMES:
		if creature.is_doing(pose):
			_until_pastime -= delta
			if _until_pastime <= 0.0:
				_until_pastime = PASTIME_PAUSE[pose] * randf_range(0.85, 1.2)
				_play_body(PASTIMES[pose], -4.0, 16.0)
	if creature.state.get_definition().voice == &"wasp" and creature.context.sounds:
		_update_hum()


func _on_stepped() -> void:
	var definition := creature.state.get_definition()
	var weight := definition.collision_radius * creature.state.size
	var is_running := Vector2(creature.velocity.x, creature.velocity.z).length() > 4.2
	var volume := lerpf(-22.0, -6.0, clampf(inverse_lerp(0.12, 0.6, weight), 0.0, 1.0)) + (3.0 if is_running else 0.0)
	Footsteps.play(creature.context, creature, creature.global_position, is_running or weight > HEAVY, clampf(1.45 - weight, 0.6, 1.4), volume, STEP_REACH)
	if weight > HEAVY and is_running:
		_play_body(&"stomp", -12.0, STEP_REACH * 1.5)


func _on_wing_beat() -> void:
	_play_body(&"wing", -9.0, STEP_REACH)


func _play_body(sound: StringName, volume: float, reach: float) -> void:
	if creature.context.sounds:
		var size := creature.state.get_definition().collision_radius * creature.state.size
		creature.context.sounds.play_at(sound, creature.global_position + Vector3.UP * 0.3, clampf(1.5 - size * 1.4, 0.55, 1.5), volume, reach)


## Wings too fast to be heard one by one.
func _update_hum() -> void:
	if not _hum:
		_hum = AudioStreamPlayer3D.new()
		_hum.bus = SoundPlayer.WORLD_BUS
		_hum.stream = SoundBank.pick_loop(&"buzz")
		_hum.unit_size = 2.4
		_hum.max_distance = 24.0
		_hum.volume_db = -6.0
		_hum.position.y = 0.6
		creature.add_child(_hum)
		_hum.play(randf() * 2.0)
	_hum.pitch_scale = lerpf(_hum.pitch_scale, 1.22 if creature.brain.target else 1.0, 0.1)
