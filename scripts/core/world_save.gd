class_name WorldSave
extends RefCounted
## One saved world on disk. Terrain changes are stored beside it by WorldStorage.

const FORMAT: int = 1
const ROOT: String = "user://worlds"

var folder: String
var data: Dictionary


static func create(world_name: String, world_seed: int, root: String = ROOT) -> WorldSave:
	var save := WorldSave.new()
	var base := world_name.validate_filename().strip_edges()
	base = base.replace(".", "_") if not base.is_empty() else "World"
	save.folder = root.path_join(base)
	var number := 2
	while DirAccess.dir_exists_absolute(save.folder):
		save.folder = root.path_join("%s %d" % [base, number])
		number += 1
	var error := DirAccess.make_dir_recursive_absolute(save.folder)
	if error != OK:
		push_error("Cannot create %s: %s" % [save.folder, error_string(error)])
	save.data = {"format": FORMAT, "version": SaveMigration.LATEST, "name": world_name, "seed": world_seed,
			"terrain_version": TerrainGenerator.LATEST_VERSION, "played_at": Time.get_unix_time_from_system()}
	save.write({})
	return save


## Returns null if the folder holds no readable world.
static func open(path: String) -> WorldSave:
	var save := WorldSave.new()
	save.folder = path
	save.data = SafeFile.read(path.path_join("world.dat"))
	if save.data.get("format", 0) != FORMAT:
		return null
	if not SaveMigration.can_read(save.data):
		push_warning("%s was saved by a newer version of the game." % path)
		return null
	if SaveMigration.needs_upgrade(save.data):
		save._keep_original()
		SaveMigration.upgrade(save.data)
	return save


## Most recently played first.
static func list(root: String = ROOT) -> Array[WorldSave]:
	var saves: Array[WorldSave] = []
	if not DirAccess.dir_exists_absolute(root):
		return saves
	for name: String in DirAccess.get_directories_at(root):
		var save := open(root.path_join(name))
		if save:
			saves.append(save)
	saves.sort_custom(func(a: WorldSave, b: WorldSave) -> bool: return a.data["played_at"] > b.data["played_at"])
	return saves


## Worlds from before versions were recorded all use the first one.
func get_terrain_version() -> int:
	return data.get("terrain_version", 1)


func is_creative() -> bool:
	return data.get("is_creative", false)


func has_progress() -> bool:
	return data.has("player")


func write(state: Dictionary) -> Error:
	data.merge(state, true)
	data["played_at"] = Time.get_unix_time_from_system()
	return SafeFile.write(folder.path_join("world.dat"), data)


## A copy of the world as it was before it was brought up to date, in case it is needed.
func _keep_original() -> void:
	var path := folder.path_join("world.dat")
	var copy := "%s.v%d" % [path, data.get("version", 1)]
	if FileAccess.file_exists(path) and not FileAccess.file_exists(copy):
		DirAccess.copy_absolute(path, copy)


## Moves the world to the recycle bin, so a mistake can be undone.
func discard() -> Error:
	return OS.move_to_trash(ProjectSettings.globalize_path(folder))
