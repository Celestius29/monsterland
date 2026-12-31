class_name Furnace
extends Node
## Burns fuel to melt ore and to char wood. Works by itself, whether anyone watches or not.

signal finished(item: StringName)

var slots := FurnaceSlots.new()
var fire: Fire
## Seconds of fire left from the last piece of fuel, and how long that piece burns in all.
var burn_left: float = 0.0
var burn_total: float = 0.0
## Seconds put into what is melting now.
var progress: float = 0.0


func _ready() -> void:
	_show_fire()


func _process(delta: float) -> void:
	advance(delta)


func is_burning() -> bool:
	return burn_left > 0.0


## From 0 to 1, how much of the last piece of fuel is left.
func get_burn_share() -> float:
	return clampf(burn_left / burn_total, 0.0, 1.0) if burn_total > 0.0 else 0.0


## From 0 to 1, how far along the next piece is.
func get_progress_share() -> float:
	var input := slots.slots[FurnaceSlots.INPUT]
	return clampf(progress / Definitions.items[input.item].smelt_seconds, 0.0, 1.0) if not input.is_empty() else 0.0


## Empty if it is at work, otherwise what it is waiting for.
func get_obstacle() -> String:
	var input := slots.slots[FurnaceSlots.INPUT]
	if input.is_empty():
		return "Put in ore to melt, or wood to char."
	if not slots.has_room_for_result(Definitions.items[input.item].smelts_into):
		return "Take out what is finished first."
	if not is_burning() and slots.slots[FurnaceSlots.FUEL].is_empty():
		return "Needs fuel: coal, charcoal or wood."
	return ""


## Works for this long at once, however long that is.
func advance(seconds: float) -> void:
	var was_burning := is_burning()
	while seconds > 0.0:
		var input := slots.slots[FurnaceSlots.INPUT]
		if input.is_empty() or not slots.has_room_for_result(Definitions.items[input.item].smelts_into):
			# Nothing to do, so the fire burns down, and no new fuel is wasted on it.
			burn_left = maxf(burn_left - seconds, 0.0)
			if input.is_empty():
				progress = 0.0
			break
		if burn_left <= 0.0 and not _feed():
			break
		var definition := Definitions.items[input.item]
		var step := minf(seconds, minf(burn_left, maxf(definition.smelt_seconds - progress, 0.0)))
		seconds -= step
		burn_left -= step
		progress += step
		if progress >= definition.smelt_seconds - 0.001:
			progress = 0.0
			slots.take_from_slot(FurnaceSlots.INPUT)
			slots.add_result(definition.smelts_into)
			finished.emit(definition.smelts_into)
		elif burn_left < 0.001:
			burn_left = 0.0
	if is_burning() != was_burning:
		_show_fire()


func to_data() -> Dictionary:
	return {"burn_left": burn_left, "burn_total": burn_total, "progress": progress}


func load_data(data: Dictionary) -> void:
	burn_left = data.get("burn_left", 0.0)
	burn_total = data.get("burn_total", 0.0)
	progress = data.get("progress", 0.0)
	_show_fire()


func _feed() -> bool:
	var fuel := slots.slots[FurnaceSlots.FUEL]
	if fuel.is_empty():
		return false
	burn_total = Definitions.items[fuel.item].burn_seconds
	burn_left = burn_total
	return slots.take_from_slot(FurnaceSlots.FUEL)


func _show_fire() -> void:
	if fire:
		fire.set_burning(is_burning())
