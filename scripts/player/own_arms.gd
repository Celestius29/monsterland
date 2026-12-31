class_name OwnArms
extends Node3D
## The player's arms as they see them: their own sleeves, hands and gloves, hung below a
## first-person camera. HandView says where the hands are, and the arms follow.

const WORN: Array[LookPart.Slot] = [LookPart.Slot.SHIRT, LookPart.Slot.OUTER, LookPart.Slot.GLOVES]
## Their armholes would only get in the way.
const SLEEVELESS: Array[StringName] = [&"jerkin", &"tunic"]
## Where the eyes are, against the camera. Behind it, so that the chest stays out of sight.
const EYES := Vector3(0.0, -0.03, 0.16)

## Follows the item in hand. In the left hand for a bow.
var held_item := HeldItem.new()
var limbs := OwnLimbs.new()

var _body := PersonBody.new()
var _right := BoneAttachment3D.new()
var _left := BoneAttachment3D.new()


func _ready() -> void:
	held_item.gives_light = false
	held_item.shadow_setting = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_right.add_child(held_item)
	_body.rebuilt.connect(_mount)
	_body.set_shadow_setting(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	add_child(_body)
	visibility_changed.connect(_rest_unless_seen)


func _exit_tree() -> void:
	for loose: Node in [_right, _left, limbs]:
		if not loose.get_parent():
			loose.queue_free()


func show_person(look: Appearance) -> void:
	var arms := look.duplicate()
	for slot: LookPart.Slot in arms.parts.keys():
		if slot not in WORN or arms.parts[slot] in SLEEVELESS:
			arms.parts.erase(slot)
	_body.show_person(arms)
	_body.position = EYES - Vector3.UP * _body.get_eye_height()


func show_item(item: ItemDefinition) -> void:
	var is_bow := item != null and item.style == &"bow"
	held_item.is_left = is_bow
	held_item.reparent(_left if is_bow else _right, false)
	held_item.show_item(item)


## Hands are given in the camera's space: where the wrist is, and how the hand turns.
func place_hands(right: Transform3D, left: Transform3D) -> void:
	var into := (transform * _body.transform * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)).affine_inverse()
	limbs.right = into * right
	limbs.left = into * left


## Arms that nobody sees need no bending.
func _rest_unless_seen() -> void:
	limbs.active = is_visible_in_tree()


func _mount(skeleton: Skeleton3D) -> void:
	for entry: Array in [[_right, "hand_r"], [_left, "hand_l"]]:
		var hand: BoneAttachment3D = entry[0]
		if hand.get_parent():
			hand.get_parent().remove_child(hand)
		skeleton.add_child(hand)
		hand.bone_name = entry[1]
	if limbs.get_parent():
		limbs.get_parent().remove_child(limbs)
	skeleton.add_child(limbs)
	_rest_unless_seen()
