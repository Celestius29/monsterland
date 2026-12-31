class_name SoundPlayer
extends Node3D
## Plays sounds in the world and in the interface, and sounds that go on. Players are
## used again instead of being made for every sound.

const MAX_VOICES: int = 40
## How far an ordinary sound carries.
const REACH: float = 55.0
const SILENT: float = -60.0
## Bus of what happens in the world. Caves echo on it, and water muffles it.
const WORLD_BUS: StringName = &"World"

var _idle_3d: Array[AudioStreamPlayer3D] = []
var _idle: Array[AudioStreamPlayer] = []
var _voices: int = 0
var _loops: Dictionary[StringName, AudioStreamPlayer] = {}
## Sounds that go on at a place, by what they belong to.
var _places: Dictionary[StringName, AudioStreamPlayer3D] = {}


## `reach` is where the sound can no longer be heard. It is as loud as recorded at a
## ninth of that.
func play_at(sound: StringName, position: Vector3, pitch: float = 1.0, volume: float = 0.0, reach: float = REACH) -> AudioStreamPlayer3D:
	if _voices >= MAX_VOICES or not is_audible(position, reach):
		return null
	var stream := SoundBank.pick(sound)
	if not stream:
		return null
	var player: AudioStreamPlayer3D = _idle_3d.pop_back()
	if not player:
		player = AudioStreamPlayer3D.new()
		player.bus = WORLD_BUS
		add_child(player)
		player.finished.connect(_put_back.bind(player, _idle_3d))
	_set_reach(player, reach)
	player.stream = stream
	player.pitch_scale = maxf(pitch * randf_range(0.95, 1.05), 0.05)
	player.volume_db = volume
	player.global_position = position
	_voices += 1
	player.play()
	return player


## Without a place, for the interface.
func play(sound: StringName, volume: float = 0.0, bus: StringName = &"Effects") -> void:
	var stream := SoundBank.pick(sound)
	if _voices >= MAX_VOICES or not stream:
		return
	var player: AudioStreamPlayer = _idle.pop_back()
	if not player:
		player = AudioStreamPlayer.new()
		add_child(player)
		player.finished.connect(_put_back.bind(player, _idle))
	player.bus = bus
	player.stream = stream
	player.volume_db = volume
	_voices += 1
	player.play()


func is_audible(position: Vector3, reach: float) -> bool:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	return not camera or camera.global_position.distance_squared_to(position) < reach * reach


## Fades a sound that goes on towards a volume. Silent ones stop, and start afresh later.
func set_loop(sound: StringName, volume: float, fade_seconds: float = 3.0) -> void:
	var player: AudioStreamPlayer = _loops.get(sound)
	if not player:
		if volume <= SILENT or not SoundBank.has(sound):
			return
		player = AudioStreamPlayer.new()
		player.bus = get_loop_bus(sound)
		player.stream = SoundBank.pick_loop(sound)
		player.volume_db = SILENT
		add_child(player)
		_loops[sound] = player
	_fade(player, volume, fade_seconds)


func get_loop_volume(sound: StringName) -> float:
	return _loops[sound].get_meta(&"goal", SILENT) if _loops.has(sound) else SILENT


## A sound that goes on at a place, such as a brook or a fire. One name belongs to one
## source, which may move or change its sound.
func set_place(source: StringName, sound: StringName, position: Vector3, volume: float, reach: float = REACH, fade_seconds: float = 1.0) -> void:
	var player: AudioStreamPlayer3D = _places.get(source)
	if not player:
		if volume <= SILENT or not SoundBank.has(sound):
			return
		player = AudioStreamPlayer3D.new()
		player.bus = &"Nature" if sound.begins_with("water_") else WORLD_BUS
		player.volume_db = SILENT
		add_child(player)
		_places[source] = player
	if volume > SILENT:
		_set_reach(player, reach)
		if player.get_meta(&"sound", &"") != sound:
			player.set_meta(&"sound", sound)
			player.stream = SoundBank.pick_loop(sound)
			player.volume_db = SILENT
			player.set_meta(&"goal", SILENT)
		if player.playing:
			# Drifts rather than jumps to where the nearest water now is.
			player.global_position = player.global_position.lerp(position, 0.35)
		else:
			player.global_position = position
	_fade(player, volume, fade_seconds)


func get_place_sound(source: StringName) -> StringName:
	var player: AudioStreamPlayer3D = _places.get(source)
	return player.get_meta(&"sound", &"") if player and player.get_meta(&"goal", SILENT) > SILENT else &""


static func get_loop_bus(sound: StringName) -> StringName:
	if sound.begins_with("music_"):
		return &"Music"
	return &"Nature" if sound.begins_with("ambience_") or sound.begins_with("water_") else WORLD_BUS


func _fade(player: Node, volume: float, seconds: float) -> void:
	if is_equal_approx(player.get_meta(&"goal", SILENT), volume):
		return
	player.set_meta(&"goal", volume)
	if player.has_meta(&"tween"):
		(player.get_meta(&"tween") as Tween).kill()
	if volume > SILENT and not player.get(&"playing"):
		player.call(&"play", randf() * (player.get(&"stream") as AudioStream).get_length() * 0.9)
	var tween := create_tween()
	player.set_meta(&"tween", tween)
	# From the depths of silence nothing is heard at first, so rising starts higher up.
	if volume > SILENT:
		player.set(&"volume_db", maxf(player.get(&"volume_db"), volume - 30.0))
	tween.tween_property(player, "volume_db", volume if volume > SILENT else maxf(player.get(&"volume_db") - 35.0, SILENT), seconds)
	if volume <= SILENT:
		tween.tween_callback(player.call.bind(&"stop"))


func _put_back(player: Node, idle: Array) -> void:
	_voices -= 1
	idle.append(player)


func _set_reach(player: AudioStreamPlayer3D, reach: float) -> void:
	player.unit_size = reach / 9.0
	player.max_distance = reach
	# Air takes the high notes out of what is far away.
	player.attenuation_filter_cutoff_hz = 7000.0
	player.attenuation_filter_db = -18.0
