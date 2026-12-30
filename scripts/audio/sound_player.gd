class_name SoundPlayer
extends Node3D
## Plays sound effects, day and night ambience, and music.

const FOLDER: String = "res://assets/audio/"
const MAX_VOICES: int = 28

var _streams: Dictionary[StringName, AudioStream] = {}
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
var _voices: int = 0


func play_at(sound: StringName, position: Vector3, pitch: float = 1.0, volume: float = 0.0) -> void:
	if _voices >= MAX_VOICES or not _has(sound):
		return
	var player := AudioStreamPlayer3D.new()
	player.unit_size = 6.0
	player.max_distance = 55.0
	player.attenuation_filter_cutoff_hz = 9000.0
	player.bus = &"Effects"
	player.stream = _get_stream(sound)
	player.pitch_scale = pitch * randf_range(0.95, 1.05)
	player.volume_db = volume
	add_child(player)
	player.global_position = position
	_track(player, player.finished)
	player.play()


func play(sound: StringName, volume: float = 0.0) -> void:
	if not _has(sound):
		return
	var player := AudioStreamPlayer.new()
	player.bus = &"Effects"
	player.stream = _get_stream(sound)
	player.volume_db = volume
	add_child(player)
	_track(player, player.finished)
	player.play()


## Fades a looping sound towards a volume. Below -50 dB it stops.
func set_loop(sound: StringName, volume: float, fade_seconds: float = 3.0) -> void:
	if not _loops.has(sound):
		if volume <= -50.0:
			return
		var stream: AudioStreamWAV = _get_stream(sound).duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		var player := AudioStreamPlayer.new()
		player.bus = get_loop_bus(sound)
		player.stream = stream
		player.volume_db = -60.0
		add_child(player)
		player.play()
		_loops[sound] = player
	var loop := _loops[sound]
	if not is_equal_approx(loop.get_meta(&"goal", -60.0), volume):
		loop.set_meta(&"goal", volume)
		create_tween().tween_property(loop, "volume_db", volume, fade_seconds)


static func get_loop_bus(sound: StringName) -> StringName:
	if sound.begins_with("music_"):
		return &"Music"
	return &"Nature" if sound.begins_with("ambience_") else &"Effects"


func _track(player: Node, finished: Signal) -> void:
	_voices += 1
	finished.connect(func() -> void:
		_voices -= 1
		player.queue_free())


func _has(sound: StringName) -> bool:
	return _streams.has(sound) or ResourceLoader.exists(FOLDER + sound + ".wav")


func _get_stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		_streams[sound] = load(FOLDER + sound + ".wav")
	return _streams[sound]
