class_name StatusEffects
extends RefCounted
## The statuses one combatant is under. The same status does not stack: being hit
## again only makes it last longer.

signal changed

## A drain never takes the last of a target's health, so that wearing a creature down
## to bond with it does not end with it fainting on its own.
const DRAIN_FLOOR: float = 0.08
## After a status ends the target shrugs the same one off for this long.
const RESPITE: float = 2.0

var _left: Dictionary[StatusDefinition, float] = {}
var _respite: Dictionary[StatusDefinition, float] = {}


func apply(status: StatusDefinition) -> bool:
	if _respite.has(status):
		return false
	var is_new := not _left.has(status)
	_left[status] = status.seconds
	if is_new:
		changed.emit()
	return true


func has(id: StringName) -> bool:
	return get_active().any(func(status: StatusDefinition) -> bool: return status.id == id)


func get_active() -> Array[StatusDefinition]:
	return _left.keys()


func clear() -> void:
	if not _left.is_empty():
		_left.clear()
		changed.emit()


func update(delta: float, vitals: Vitals) -> void:
	for status: StatusDefinition in _respite.keys():
		_respite[status] -= delta
		if _respite[status] <= 0.0:
			_respite.erase(status)
	if _left.is_empty():
		return
	for status: StatusDefinition in _left.keys():
		var room := vitals.health - vitals.max_health * DRAIN_FLOOR
		vitals.damage(clampf(vitals.max_health * status.drain * delta, 0.0, maxf(room, 0.0)))
		_left[status] -= delta
		if _left[status] <= 0.0:
			_left.erase(status)
			_respite[status] = RESPITE
			changed.emit()


func get_speed_factor() -> float:
	return _multiply(func(status: StatusDefinition) -> float: return status.speed_factor)


func get_attack_factor() -> float:
	return _multiply(func(status: StatusDefinition) -> float: return status.attack_factor)


func get_defence_factor() -> float:
	return _multiply(func(status: StatusDefinition) -> float: return status.defence_factor)


func describe() -> String:
	return ", ".join(get_active().map(func(status: StatusDefinition) -> String: return status.display_name))


func _multiply(get_factor: Callable) -> float:
	var result := 1.0
	for status: StatusDefinition in _left:
		result *= get_factor.call(status)
	return result
