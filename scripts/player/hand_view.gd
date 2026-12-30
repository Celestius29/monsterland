class_name HandView
extends Node3D
## The held item as seen in first person, where the body is hidden. A child of the
## camera. Follows the same actions as the body, so what is seen is what strikes.

const REST_POSITION := Vector3(0.40, -0.46, -0.66)
const REST_TURN := Vector3(0.55, 0.12, 0.0)
## Where the hand winds up and where the blow ends, by clip: place, then turn.
const SWINGS: Dictionary[StringName, Array] = {
	&"Sword_Regular_A": [Vector3(0.52, -0.22, -0.55), Vector3(0.9, -0.5, -0.9), Vector3(-0.42, -0.42, -0.72), Vector3(-0.5, 0.9, 1.0)],
	&"Sword_Regular_B": [Vector3(-0.38, -0.30, -0.60), Vector3(0.7, 0.8, 1.1), Vector3(0.50, -0.38, -0.72), Vector3(-0.5, -0.7, -1.0)],
	&"Sword_Regular_C": [Vector3(0.40, -0.05, -0.50), Vector3(1.2, -0.2, -0.4), Vector3(-0.22, -0.55, -0.75), Vector3(-1.1, 0.4, 0.4)],
	&"Sword_Attack": [Vector3(0.22, 0.10, -0.45), Vector3(1.5, 0.0, -0.1), Vector3(0.08, -0.55, -0.80), Vector3(-1.2, 0.1, 0.1)],
	&"Sword_Dash": [Vector3(0.36, -0.36, -0.35), Vector3(-0.9, 0.1, 0.0), Vector3(0.14, -0.28, -1.05), Vector3(-1.35, 0.1, 0.0)],
	&"OverhandThrow": [Vector3(0.36, 0.02, -0.35), Vector3(1.4, -0.2, -0.2), Vector3(0.10, -0.35, -0.90), Vector3(-0.9, 0.2, 0.1)],
	&"Consume": [Vector3(0.16, -0.30, -0.48), Vector3(0.7, 0.3, 0.2), Vector3(0.05, -0.22, -0.42), Vector3(0.9, 0.4, 0.3)],
	&"Roll": [REST_POSITION + Vector3(0.0, -0.3, 0.1), REST_TURN, REST_POSITION + Vector3(0.0, -0.35, 0.1), REST_TURN],
}
const OTHER_SWING: Array = [Vector3(0.46, -0.24, -0.50), Vector3(1.1, -0.2, -0.3), Vector3(-0.05, -0.48, -0.80), Vector3(-0.8, 0.4, 0.5)]
const GUARD_POSITION := Vector3(0.10, -0.26, -0.58)
const GUARD_TURN := Vector3(0.15, 0.2, 1.05)

var held_item := HeldItem.new()
var is_guarding: bool = false

var _action: PersonAction
var _action_time: float = 0.0
var _time: float = 0.0
var _place := REST_POSITION
var _turn := REST_TURN


func _ready() -> void:
	held_item.shadow_setting = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(held_item)
	position = REST_POSITION


func follow(action: PersonAction) -> void:
	_action = action
	_action_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	_action_time += delta
	var place := GUARD_POSITION if is_guarding else REST_POSITION + Vector3(0.0, sin(_time * 1.6) * 0.006, 0.0)
	var turn := GUARD_TURN if is_guarding else REST_TURN
	var response := 14.0
	if _action and _action_time < _action.get_length():
		var swing: Array = SWINGS.get(_action.clip, OTHER_SWING)
		var beats := _action.beats
		var hit_from := beats[1].x if beats.size() > 3 else _action.get_length() * 0.40
		var hit_to := beats[2].x if beats.size() > 3 else _action.get_length() * 0.62
		if _action_time < hit_from:
			place = swing[0]
			turn = swing[1]
			response = 3.2 / hit_from
		elif _action_time < hit_to + 0.07:
			place = swing[2]
			turn = swing[3]
			response = 26.0
	else:
		_action = null
	_place = _place.lerp(place, 1.0 - exp(-response * delta))
	_turn = _turn.lerp(turn, 1.0 - exp(-response * delta))
	position = _place
	rotation = _turn
