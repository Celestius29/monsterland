class_name HandView
extends Node3D
## The held item as seen in first person, where the body is hidden. A child of the
## camera.

const REST_POSITION := Vector3(0.44, -0.50, -0.66)

var held_item := HeldItem.new()

var _strike: float = 0.0
var _strike_length: float = 0.4
var _time: float = 0.0


func _ready() -> void:
	held_item.shadow_setting = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(held_item)
	position = REST_POSITION


func strike(seconds: float) -> void:
	_strike_length = maxf(seconds, 0.1)
	_strike = 1.0


func _process(delta: float) -> void:
	_time += delta
	_strike = maxf(_strike - delta / _strike_length, 0.0)
	# Swings down and across the view, then drifts back.
	var swing := sin(pow(1.0 - _strike, 0.6) * PI) if _strike > 0.0 else 0.0
	position = REST_POSITION + Vector3(-0.18 * swing, sin(_time * 1.6) * 0.006, -0.10 * swing)
	rotation = Vector3(0.55 - 0.85 * swing, 0.12 + 0.3 * swing, 0.0)
