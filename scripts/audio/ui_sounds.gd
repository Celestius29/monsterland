class_name UiSounds
extends Node
## Small wooden and paper sounds of the interface. They also play while the game is
## paused, which is why they do not go through the world's SoundPlayer.

const VOICES: int = 4

static var _instance: UiSounds

var _players: Array[AudioStreamPlayer] = []


func _init() -> void:
	name = "UiSounds"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"Effects"
		add_child(player)
		_players.append(player)


static func play(sound: StringName, volume: float = 0.0) -> void:
	var stream := SoundBank.pick(sound)
	if not stream:
		return
	if not is_instance_valid(_instance):
		_instance = UiSounds.new()
		# The first sound may come while the tree is still being built.
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_instance)
	_instance._start.call_deferred(stream, volume)


func _start(stream: AudioStream, volume: float) -> void:
	for player: AudioStreamPlayer in _players:
		if not player.playing:
			player.stream = stream
			player.volume_db = volume
			player.play()
			return
