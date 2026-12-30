class_name PlayerProgress
extends RefCounted
## The player's level and what it gives.

signal changed
signal leveled_up(level: int)

const MAX_LEVEL: int = 30

var level: int = 1
var experience: int = 0


func gain_experience(amount: int) -> void:
	if level >= MAX_LEVEL or amount <= 0:
		return
	experience += amount
	while level < MAX_LEVEL and experience >= get_experience_to_next():
		experience -= get_experience_to_next()
		level += 1
		leveled_up.emit(level)
	changed.emit()


func get_experience_to_next() -> int:
	return 40 + level * 30 + level * level * 5


func get_max_health() -> float:
	return 100.0 + (level - 1) * 8.0


func get_max_stamina() -> float:
	return 100.0 + (level - 1) * 4.0


func get_attack() -> float:
	return 10.0 + (level - 1) * 1.4


func get_defence() -> float:
	return 10.0 + (level - 1) * 1.2


func to_data() -> Dictionary:
	return {"level": level, "experience": experience}


func load_data(data: Dictionary) -> void:
	level = clampi(data["level"], 1, MAX_LEVEL)
	experience = maxi(data["experience"], 0)
	changed.emit()
