extends SceneTree
## Writes the licence notices that must accompany a build of the game.
## godot --headless --path . --script res://scripts/tools/write_licenses.gd -- <file>


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.is_empty():
		push_error("Give the file to write.")
		quit(1)
		return
	var file := FileAccess.open(arguments[0], FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s: %s" % [arguments[0], error_string(FileAccess.get_open_error())])
		quit(1)
		return
	file.store_string("Monsterland is made with Godot Engine (https://godotengine.org).\n\n")
	file.store_string(Engine.get_license_text() + "\n\n")
	file.store_string("Godot Engine includes the following parts.\n")
	for component: Dictionary in Engine.get_copyright_info():
		file.store_string("\n%s\n" % component.name)
		for part: Dictionary in component.parts:
			for holder: String in part.copyright:
				file.store_string("  Copyright (c) %s\n" % holder)
			file.store_string("  Licence: %s\n" % part.license)
	var licenses := Engine.get_license_info()
	for title: String in licenses:
		file.store_string("\n\n=== %s ===\n\n%s\n" % [title, licenses[title]])
	quit()
