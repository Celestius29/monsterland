class_name PlayerModel
extends Node3D
## The player's placeholder body. Faces -Z.


## Hides the body from the camera but keeps its shadow, so the player still has a
## shadow in first person.
func set_model_visible(should_show: bool) -> void:
	var setting := (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON if should_show
			else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	for part: Node in find_children("*", "GeometryInstance3D"):
		(part as GeometryInstance3D).cast_shadow = setting
