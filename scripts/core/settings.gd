class_name Settings
extends RefCounted
## The player's preferences, kept outside any world.

signal changed

enum Quality { LOW, MEDIUM, HIGH }

const DEFAULT_PATH: String = "user://settings.cfg"

var volume: float = 0.8
var music_volume: float = 1.0
var nature_volume: float = 1.0
var effects_volume: float = 1.0
var mouse_sensitivity: float = 0.12
var invert_y: bool = false
## Whether one press starts sprinting, instead of holding the key.
var is_sprint_toggled: bool = false
## Keys the player has changed. See KeyBindings.
var keys: Dictionary[StringName, String] = {}
var field_of_view: float = 72.0
var view_distance: int = 9
var quality: Quality = Quality.MEDIUM
var is_fullscreen: bool = false

var _path: String


func _init(path: String = DEFAULT_PATH) -> void:
	_path = path
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	volume = clampf(file.get_value("audio", "volume", volume), 0.0, 1.0)
	music_volume = clampf(file.get_value("audio", "music", music_volume), 0.0, 1.0)
	nature_volume = clampf(file.get_value("audio", "nature", nature_volume), 0.0, 1.0)
	effects_volume = clampf(file.get_value("audio", "effects", effects_volume), 0.0, 1.0)
	mouse_sensitivity = clampf(file.get_value("controls", "mouse_sensitivity", mouse_sensitivity), 0.02, 0.5)
	invert_y = file.get_value("controls", "invert_y", invert_y)
	is_sprint_toggled = file.get_value("controls", "sprint_toggled", is_sprint_toggled)
	var loaded_keys := {}
	if file.has_section("keys"):
		for action: String in file.get_section_keys("keys"):
			loaded_keys[StringName(action)] = file.get_value("keys", action)
	keys = KeyBindings.clean(loaded_keys)
	field_of_view = clampf(file.get_value("video", "field_of_view", field_of_view), 55.0, 100.0)
	view_distance = clampi(file.get_value("video", "view_distance", view_distance), 6, 16)
	quality = clampi(file.get_value("video", "quality", quality), 0, 2) as Quality
	is_fullscreen = file.get_value("video", "fullscreen", is_fullscreen)


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("audio", "music", music_volume)
	file.set_value("audio", "nature", nature_volume)
	file.set_value("audio", "effects", effects_volume)
	file.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	file.set_value("controls", "invert_y", invert_y)
	file.set_value("controls", "sprint_toggled", is_sprint_toggled)
	for action: StringName in keys:
		file.set_value("keys", action, keys[action])
	file.set_value("video", "field_of_view", field_of_view)
	file.set_value("video", "view_distance", view_distance)
	file.set_value("video", "quality", quality)
	file.set_value("video", "fullscreen", is_fullscreen)
	var error := file.save(_path)
	if error != OK:
		push_warning("Settings were not saved: %s" % error_string(error))


## Applies what concerns the whole window. Games read the rest themselves.
func apply(viewport: Viewport) -> void:
	_set_bus_volume(&"Master", volume)
	_set_bus_volume(&"Music", music_volume)
	_set_bus_volume(&"Nature", nature_volume)
	_set_bus_volume(&"Effects", effects_volume)
	KeyBindings.apply(keys)
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if quality != Quality.HIGH else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = [0.59, 0.75, 1.0][quality]
	# FSR 2 smooths edges by itself.
	viewport.msaa_3d = Viewport.MSAA_2X if quality == Quality.HIGH else Viewport.MSAA_DISABLED
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.window_get_mode()
		if is_fullscreen and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif not is_fullscreen and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	changed.emit()


func restore_sound() -> void:
	var defaults := Settings.new("")
	volume = defaults.volume
	music_volume = defaults.music_volume
	nature_volume = defaults.nature_volume
	effects_volume = defaults.effects_volume


func restore_controls() -> void:
	var defaults := Settings.new("")
	mouse_sensitivity = defaults.mouse_sensitivity
	invert_y = defaults.invert_y
	is_sprint_toggled = defaults.is_sprint_toggled
	keys.clear()


func restore_graphics() -> void:
	var defaults := Settings.new("")
	field_of_view = defaults.field_of_view
	view_distance = defaults.view_distance
	quality = defaults.quality
	is_fullscreen = defaults.is_fullscreen


func _set_bus_volume(bus: StringName, share: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, share <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(share, 0.0001)))
