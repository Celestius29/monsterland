class_name SafeFile
extends RefCounted
## Stores a Dictionary so that a crash or power cut cannot leave a broken file:
## data goes to a temporary file first, and the previous version is kept.


static func write(path: String, data: Dictionary) -> Error:
	var bytes := var_to_bytes(data)
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if not file:
		push_error("Cannot write %s: %s" % [path, error_string(FileAccess.get_open_error())])
		return FileAccess.get_open_error()
	file.store_buffer(_digest(bytes))
	file.store_buffer(bytes)
	var error := file.get_error()
	file.close()
	if error != OK:
		push_error("Cannot write %s: %s" % [path, error_string(error)])
		return error
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(temporary, path)


## Returns an empty Dictionary if there is no readable version.
static func read(path: String) -> Dictionary:
	for candidate: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var content := FileAccess.get_file_as_bytes(candidate)
		var body := content.slice(32)
		if content.size() > 32 and content.slice(0, 32) == _digest(body):
			var data: Variant = bytes_to_var(body)
			if data is Dictionary:
				return data
		push_warning("%s is damaged, trying the backup." % candidate)
	return {}


static func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish()
