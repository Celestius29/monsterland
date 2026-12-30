class_name PersonMoves
extends RefCounted
## The clips people move with, shared by everyone. From the CC0 Universal Animation
## Library, carried over to our skeleton by tools/build_people.py.

const FILE: String = "res://assets/models/people/moves.glb"
## Clips that repeat, besides those the import already marks as loops.
const REPEATED: Array[String] = ["Sword_Idle"]

static var _library: AnimationLibrary


static func get_library() -> AnimationLibrary:
	if _library:
		return _library
	var scene: Node = (load(FILE) as PackedScene).instantiate()
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	_library = AnimationLibrary.new()
	for clip: StringName in player.get_animation_list():
		var animation: Animation = player.get_animation(clip).duplicate()
		for track in animation.get_track_count():
			var bone := animation.track_get_path(track).get_concatenated_subnames()
			animation.track_set_path(track, NodePath("Skeleton3D:" + bone))
		if String(clip) in REPEATED:
			animation.loop_mode = Animation.LOOP_LINEAR
		_library.add_animation(clip, animation)
	scene.free()
	return _library
