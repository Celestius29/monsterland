class_name AttackMove
extends Resource
## One blow a person can strike: which stretch of which clip, and how it lands.
##
## `from`, `hit_from`, `hit_to` and `to` are moments in the clip. The three lengths say
## how many seconds each stretch takes, so every weapon has its own weight even when two
## of them share a clip.

@export var clip: StringName
@export var from: float = 0.0
@export var hit_from: float = 0.2
@export var hit_to: float = 0.3
@export var to: float = 0.6
@export_group("Seconds")
@export var wind_up: float = 0.2
@export var strike: float = 0.12
@export var recovery: float = 0.3
@export_group("Effect")
## Multiplies the weapon's damage and stamina cost.
@export var power: float = 1.0
@export var stamina: float = 1.0
@export var push: float = 4.0
## Wears down a creature's balance. At 1 most common creatures stagger.
@export var stagger: float = 0.35
## How far the body steps in, at most. Negative steps away.
@export var step: float = 0.7
## Hits everyone this close to where the blow lands, besides those the weapon meets.
@export var slam_radius: float = 0.0
@export var is_left_hand: bool = false
@export var swing_pitch: float = 1.0


func get_length() -> float:
	return wind_up + strike + recovery


func make_action() -> PersonAction:
	var action := PersonAction.new()
	action.clip = clip
	action.beats = [Vector2(0.0, from), Vector2(wind_up, hit_from), Vector2(wind_up + strike, hit_to), Vector2(get_length(), to)]
	action.fade_out = minf(0.28, recovery * 0.8)
	return action
