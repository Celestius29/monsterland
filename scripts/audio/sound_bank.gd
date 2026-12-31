class_name SoundBank
extends RefCounted
## Finds recordings by name. A sound may have several, numbered _1, _2 and so on, and
## the same one is never picked twice in a row.

const FOLDER: String = "res://assets/audio/"

## Name to the files that hold it.
static var _files: Dictionary[StringName, PackedStringArray] = {}
static var _last: Dictionary[StringName, int] = {}


static func has(sound: StringName) -> bool:
	return _get_files().has(sound)


## Every sound that can be asked for, without the numbers.
static func get_names() -> Array[StringName]:
	return _get_files().keys()


static func count(sound: StringName) -> int:
	return _get_files()[sound].size() if has(sound) else 0


## One of the recordings of a sound, or null if there is none.
static func pick(sound: StringName) -> AudioStream:
	if not has(sound):
		return null
	var files := _files[sound]
	var index := 0
	if files.size() > 1:
		index = randi() % (files.size() - 1)
		if index >= _last.get(sound, files.size()):
			index += 1
		_last[sound] = index
	return load(FOLDER + files[index])


## The same recording, but going round for ever.
static func pick_loop(sound: StringName) -> AudioStream:
	var stream := pick(sound)
	if stream is AudioStreamOggVorbis:
		stream = stream.duplicate()
		(stream as AudioStreamOggVorbis).loop = true
	return stream


static func _get_files() -> Dictionary[StringName, PackedStringArray]:
	if _files.is_empty():
		for file: String in ResourceLoader.list_directory(FOLDER):
			if file.get_extension() not in ["wav", "ogg"]:
				continue
			var stem := file.get_basename()
			var number := stem.get_slice("_", stem.get_slice_count("_") - 1)
			var sound := StringName(stem.trim_suffix("_" + number) if number.is_valid_int() else stem)
			if not _files.has(sound):
				_files[sound] = PackedStringArray()
			_files[sound].append(file)
	return _files
