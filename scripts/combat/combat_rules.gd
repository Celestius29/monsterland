class_name CombatRules
extends RefCounted
## Damage arithmetic. Pure functions, so results can be checked in tests and later
## decided by the host in multiplayer.


static func damage(power: float, attack: float, defence: float,
		element: Elements.Id, target_element: Elements.Id) -> float:
	var ratio := (20.0 + attack) / (20.0 + maxf(defence, 0.0))
	return maxf(power * ratio * Elements.multiplier(element, target_element), 1.0)
