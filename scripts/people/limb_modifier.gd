class_name LimbModifier
extends SkeletonModifier3D
## Bends arms and legs so that hands and feet end up where they are wanted.

var _bones: Dictionary[String, int] = {}


## Two bones that share one bend. `elbow` pulls the joint that way, or zero keeps it.
func _reach(skeleton: Skeleton3D, bones: Array[String], goal: Vector3, elbow: Vector3) -> void:
	var first := _find(skeleton, bones[0])
	var second := _find(skeleton, bones[1])
	var end := _find(skeleton, bones[2])
	var last_basis := skeleton.get_bone_global_pose(end).basis
	var a := skeleton.get_bone_global_pose(first)
	var b := skeleton.get_bone_global_pose(second)
	var tip := skeleton.get_bone_global_pose(end).origin
	if tip.distance_squared_to(goal) < 0.000004 and elbow == Vector3.ZERO:
		return
	var upper := a.origin.distance_to(b.origin)
	var lower := b.origin.distance_to(tip)
	var way := goal - a.origin
	var far := clampf(way.length(), absf(upper - lower) + 0.01, upper + lower - 0.004)
	way = way.normalized()
	var bend := elbow if elbow != Vector3.ZERO else b.origin - a.origin
	bend = (bend - way * bend.dot(way)).normalized()
	var along := (upper * upper + far * far - lower * lower) / (2.0 * far)
	var knee := a.origin + way * along + bend * sqrt(maxf(upper * upper - along * along, 0.0))
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (knee - a.origin).normalized())) * a.basis
	skeleton.set_bone_global_pose(first, a)
	b = skeleton.get_bone_global_pose(second)
	tip = skeleton.get_bone_global_pose(end).origin
	b.basis = Basis(Quaternion((tip - b.origin).normalized(), (a.origin + way * far - b.origin).normalized())) * b.basis
	skeleton.set_bone_global_pose(second, b)
	var last := skeleton.get_bone_global_pose(end)
	last.basis = last_basis
	skeleton.set_bone_global_pose(end, last)


## Closes the left hand around a handle at `goal` that runs `along`.
func _hold_with_left(skeleton: Skeleton3D, goal: Vector3, along: Vector3, share: float) -> void:
	var way := goal - _at(skeleton, "upperarm_l")
	var fingers := (way - along * way.dot(along)).normalized()
	var left := Basis(fingers.cross(along), fingers, along)
	_place_hand(skeleton, "l", goal - left * (HeldItem.GRIP * Vector3(-1.0, 1.0, 1.0)), left, share, Vector3(0.7, -0.7, -0.2))
	for finger: String in ["index", "middle", "ring", "pinky", "thumb"]:
		for joint: String in ["_01_", "_02_", "_03_"]:
			var from := skeleton.get_bone_pose_rotation(_find(skeleton, finger + joint + "r"))
			var index := _find(skeleton, finger + joint + "l")
			skeleton.set_bone_pose_rotation(index, skeleton.get_bone_pose_rotation(index).slerp(
					Quaternion(from.x, -from.y, -from.z, from.w), share))


func _place_hand(skeleton: Skeleton3D, side: String, wrist: Vector3, turn: Basis, share: float, elbow: Vector3) -> void:
	var hand := "hand_" + side
	_reach(skeleton, ["upperarm_" + side, "lowerarm_" + side, hand], _at(skeleton, hand).lerp(wrist, share), elbow)
	var index := _find(skeleton, hand)
	var place := skeleton.get_bone_global_pose(index)
	place.basis = Basis(place.basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), share))
	skeleton.set_bone_global_pose(index, place)


func _turn(skeleton: Skeleton3D, bone: String, by: Basis) -> void:
	var index := _find(skeleton, bone)
	var place := skeleton.get_bone_global_pose(index)
	place.basis = by * place.basis
	skeleton.set_bone_global_pose(index, place)


func _at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(_find(skeleton, bone)).origin


func _find(skeleton: Skeleton3D, bone: String) -> int:
	if not _bones.has(bone):
		_bones[bone] = skeleton.find_bone(bone)
	return _bones[bone]
