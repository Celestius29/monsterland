class_name Vitals
extends RefCounted
## Health and stamina with regeneration.

signal changed
signal depleted

var max_health: float = 100.0
var health: float = 100.0
var max_stamina: float = 100.0
var stamina: float = 100.0
var health_regeneration: float = 0.0
var stamina_regeneration: float = 22.0

## Set in creative worlds: never hurt and never out of breath.
var is_endless: bool = false

var _stamina_delay: float = 0.0


func is_alive() -> bool:
	return health > 0.0


func get_health_share() -> float:
	return health / max_health


func update(delta: float) -> void:
	if not is_alive():
		return
	_stamina_delay -= delta
	var before := health + stamina
	health = minf(health + health_regeneration * delta, max_health)
	if _stamina_delay <= 0.0:
		stamina = minf(stamina + stamina_regeneration * delta, max_stamina)
	if health + stamina != before:
		changed.emit()


func damage(amount: float) -> void:
	if is_endless or not is_alive() or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	changed.emit()
	if health == 0.0:
		depleted.emit()


func heal(amount: float) -> void:
	if is_alive():
		health = clampf(health + amount, 0.0, max_health)
		changed.emit()


func use_stamina(amount: float) -> bool:
	if is_endless:
		return true
	if stamina < amount:
		return false
	stamina -= amount
	_stamina_delay = 0.7
	changed.emit()
	return true


func restore() -> void:
	health = max_health
	stamina = max_stamina
	changed.emit()


## Changes the maximum and keeps the same share of health.
func set_max_health(value: float) -> void:
	health = health / max_health * value
	max_health = value
	changed.emit()
