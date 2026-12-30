class_name Ambience
extends Node
## Chooses background sounds and music for the time, place and danger.

const SILENT: float = -60.0

var context: GameContext

var _time_left: float = 0.0


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = 1.0
	var is_night := context.cycle.is_night()
	var is_boss := context.encounter.is_active()
	var sounds := context.sounds
	sounds.set_loop(&"ambience_day", SILENT if is_night else -20.0)
	sounds.set_loop(&"ambience_night", -20.0 if is_night else SILENT)
	sounds.set_loop(&"music_boss", -10.0 if is_boss else SILENT, 1.5)
	sounds.set_loop(&"music_explore", SILENT if is_boss else -21.0)
	sounds.set_loop(&"fire", -16.0 if _is_by_fire() else SILENT, 1.0)


func _is_by_fire() -> bool:
	return &"hearth" in context.settlement.get_stations_near(context.player.controller.global_position)
