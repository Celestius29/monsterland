class_name OwnLimbs
extends LimbModifier
## Bends the arms of OwnArms to where the hands are, and leaves out what the player cannot
## see of themselves.

const HIDDEN: Array[String] = ["neck_01", "thigh_l", "thigh_r"]
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky", "thumb"]

## The hands in the skeleton's space.
var right := Transform3D(Basis.IDENTITY, Vector3(-0.3, 0.8, 0.2))
var left := Transform3D(Basis.IDENTITY, Vector3(0.3, 0.8, 0.2))


## How the joints of a closed hand turn, by bone. Taken from a clip that holds a sword, and
## mirrored for the left hand.
var _closed: Dictionary[StringName, Quaternion] = {}


func _init() -> void:
	var clip := PersonMoves.get_library().get_animation(&"Sword_Idle")
	for finger: String in FINGERS:
		for joint: String in ["_01_", "_02_", "_03_"]:
			var track := clip.find_track(NodePath("Skeleton3D:%s%sr" % [finger, joint]), Animation.TYPE_ROTATION_3D)
			if track < 0:
				continue
			var turn := clip.rotation_track_interpolate(track, 0.4)
			_closed[finger + joint + "r"] = turn
			_closed[finger + joint + "l"] = Quaternion(turn.x, -turn.y, -turn.z, turn.w)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	for bone: String in HIDDEN:
		skeleton.set_bone_pose_scale(_find(skeleton, bone), Vector3.ONE * 0.001)
	for joint: StringName in _closed:
		skeleton.set_bone_pose_rotation(_find(skeleton, joint), _closed[joint])
	_stretch(skeleton, "r", right.origin)
	_place_hand(skeleton, "r", right.origin, right.basis, 1.0, Vector3(-0.8, -1.0, -0.3))
	_stretch(skeleton, "l", left.origin)
	_place_hand(skeleton, "l", left.origin, left.basis, 1.0, Vector3(0.8, -1.0, -0.3))


## Brings a shoulder forward when the hand is further off than the arm is long. Shoulders are
## never in view, and a hand that stops short of its handle would be.
func _stretch(skeleton: Skeleton3D, side: String, wrist: Vector3) -> void:
	var index := _find(skeleton, "upperarm_" + side)
	var shoulder := skeleton.get_bone_global_pose(index)
	var elbow := _at(skeleton, "lowerarm_" + side)
	var length := shoulder.origin.distance_to(elbow) + elbow.distance_to(_at(skeleton, "hand_" + side))
	var way := wrist - shoulder.origin
	var short := way.length() - length * 0.96
	if short > 0.0:
		shoulder.origin += way.normalized() * short
		skeleton.set_bone_global_pose(index, shoulder)
