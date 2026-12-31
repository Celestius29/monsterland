class_name PersonMoves
extends RefCounted
## The clips people move with, shared by everyone. From the CC0 Universal Animation
## Library, carried over to our skeleton by tools/build_people.py. Walking and running are
## recorded from real people, by tools/build_gaits.py.

const FILES: Array[String] = ["res://assets/models/people/moves.glb", "res://assets/models/people/gaits.glb"]
## Clips that repeat, besides those the import already marks as loops.
const REPEATED: Array[String] = ["Sword_Idle"]

static var _library: AnimationLibrary


static func get_library() -> AnimationLibrary:
	if _library:
		return _library
	_library = AnimationLibrary.new()
	for file: String in FILES:
		_take_clips(load(file) as PackedScene)
	return _library


static func _take_clips(from: PackedScene) -> void:
	var scene := from.instantiate()
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	for clip: StringName in player.get_animation_list():
		var animation: Animation = player.get_animation(clip).duplicate()
		for track in animation.get_track_count():
			var bone := animation.track_get_path(track).get_concatenated_subnames()
			animation.track_set_path(track, NodePath("Skeleton3D:" + bone))
		if String(clip) in REPEATED:
			animation.loop_mode = Animation.LOOP_LINEAR
		_library.add_animation(clip, animation)
	scene.free()
