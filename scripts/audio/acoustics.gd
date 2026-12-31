class_name Acoustics
extends RefCounted
## How the place the listener is in changes what they hear: caves echo, and water takes
## everything but the low notes away. The effects are set up in default_bus_layout.tres.

const MUFFLE: int = 0
const ECHO: int = 1
const BUSES: Array[StringName] = [&"World", &"Nature"]


static func set_underwater(is_under: bool) -> void:
	for bus: StringName in BUSES:
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(bus), MUFFLE, is_under)
	AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(&"Music"), MUFFLE, is_under)


## From 0 in the open to 1 deep inside.
static func set_enclosure(share: float) -> void:
	for bus: StringName in BUSES:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_effect_enabled(index, ECHO, share > 0.02)
		var echo := AudioServer.get_bus_effect(index, ECHO) as AudioEffectReverb
		echo.wet = 0.32 * share
		echo.room_size = lerpf(0.35, 0.85, share)


static func reset() -> void:
	set_underwater(false)
	set_enclosure(0.0)
