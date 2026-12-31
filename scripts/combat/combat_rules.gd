class_name CombatRules
extends RefCounted
## Damage arithmetic. Pure functions, so results can be checked in tests and later
## decided by the host in multiplayer.

## A blow at someone who has lost their balance.
const CRITICAL: float = 1.5
## No mix of passives, food and gear keeps out more of an element than this.
const MOST_RESISTANCE: float = 0.8


## Physical damage and elemental damage are added up here and nowhere else.
##
## `matchup` comes from the chart and `resistance` from the target, and both touch only the
## elemental part. Attack, defence and a critical blow apply to the sum.
static func damage(physical: float, elemental: float, attack: float, defence: float,
		matchup: float = 1.0, resistance: float = 0.0, critical: float = 1.0) -> float:
	var power := physical + elemental * matchup * (1.0 - minf(resistance, MOST_RESISTANCE))
	if power <= 0.0:
		return 0.0
	return maxf(power * (20.0 + attack) / (20.0 + maxf(defence, 0.0)) * critical, 1.0)
