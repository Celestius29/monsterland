class_name Settings
extends RefCounted
## The player's preferences, kept outside any world.

signal changed

enum Quality { LOW, MEDIUM, HIGH }

const DEFAULT_PATH: String = "user://settings.cfg"

var volume: float = 0.8
var mouse_sensitivity: float = 0.12
var invert_y: bool = false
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
	mouse_sensitivity = clampf(file.get_value("controls", "mouse_sensitivity", mouse_sensitivity), 0.02, 0.5)
	invert_y = file.get_value("controls", "invert_y", invert_y)
	field_of_view = clampf(file.get_value("video", "field_of_view", field_of_view), 55.0, 100.0)
	view_distance = clampi(file.get_value("video", "view_distance", view_distance), 6, 16)
	quality = clampi(file.get_value("video", "quality", quality), 0, 2) as Quality
	is_fullscreen = file.get_value("video", "fullscreen", is_fullscreen)


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("audio", "volume", volume)
	file.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	file.set_value("controls", "invert_y", invert_y)
	file.set_value("video", "field_of_view", field_of_view)
	file.set_value("video", "view_distance", view_distance)
	file.set_value("video", "quality", quality)
	file.set_value("video", "fullscreen", is_fullscreen)
	var error := file.save(_path)
	if error != OK:
		push_warning("Settings were not saved: %s" % error_string(error))


## Applies what concerns the whole window. Games read the rest themselves.
func apply(viewport: Viewport) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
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
