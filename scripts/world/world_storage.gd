class_name WorldStorage
extends RefCounted
## Saves what players changed. Untouched terrain is never stored, because the
## generator can rebuild it.
##
## One small file per changed chunk, loaded only when that chunk is needed, so
## memory and save time depend on what was changed nearby, not on world size.

const FORMAT: int = 1

class Changes:
	## Sample index to density | material << 8.
	var samples: Dictionary[int, int] = {}
	## Ids of harvested props, to the day they were removed.
	var removed_props: Dictionary[int, int] = {}
	## Places kept free of small plants, as (x, z, radius).
	var clearings: PackedVector3Array
	var is_dirty: bool = false

	func is_empty() -> bool:
		return samples.is_empty() and removed_props.is_empty() and clearings.is_empty()

var _folder: String
var _loaded: Dictionary[Vector2i, Changes] = {}


func _init(world_folder: String) -> void:
	_folder = world_folder.path_join("chunks")
	var error := DirAccess.make_dir_recursive_absolute(_folder)
	if error != OK:
		push_error("Cannot create %s: %s" % [_folder, error_string(error)])


func get_changes(coord: Vector2i) -> Changes:
	if not _loaded.has(coord):
		_loaded[coord] = _read(coord)
	return _loaded[coord]


## Writes every changed chunk. Returns false if any could not be written.
func save_all() -> bool:
	var all_saved := true
	for coord: Vector2i in _loaded:
		all_saved = _write(coord) and all_saved
	return all_saved


func release(coord: Vector2i) -> void:
	if _loaded.has(coord) and _write(coord):
		_loaded.erase(coord)


func _path(coord: Vector2i) -> String:
	return _folder.path_join("%d_%d.bin" % [coord.x, coord.y])


func _read(coord: Vector2i) -> Changes:
	var changes := Changes.new()
	var data := SafeFile.read(_path(coord))
	if data.get("format", 0) == FORMAT:
		changes.samples.assign(data["samples"])
		changes.removed_props.assign(data["removed_props"])
		changes.clearings = data["clearings"]
	return changes


func _write(coord: Vector2i) -> bool:
	var changes := _loaded[coord]
	if not changes.is_dirty:
		return true
	var error := SafeFile.write(_path(coord), {
		"format": FORMAT, "samples": changes.samples, "removed_props": changes.removed_props,
		"clearings": changes.clearings})
	changes.is_dirty = error != OK
	return error == OK
