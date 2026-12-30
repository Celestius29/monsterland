class_name SoundPreview
extends AudioStreamPlayer
## Lets the player hear a volume while changing it. The game is silent when paused.

const SECONDS: float = 2.5
## A sound for each bus, with the level it has in the game.
const SOUNDS: Dictionary[StringName, Array] = {
	&"Master": [&"pickup", 0.0], &"Music": [&"music_explore", -21.0],
	&"Nature": [&"ambience_day", -20.0], &"Effects": [&"chop", 0.0]}

var _time_left: float = 0.0


func _process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			stop()


func play_for(for_bus: StringName) -> void:
	_time_left = SECONDS
	if playing and bus == for_bus:
		return
	bus = for_bus
	stream = load(SoundPlayer.FOLDER + SOUNDS[for_bus][0] + ".wav")
	volume_db = SOUNDS[for_bus][1]
	play()
