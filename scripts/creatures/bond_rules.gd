class_name BondRules
extends RefCounted
## Two ways to win a creature over, which add up: earning its trust with food, or
## wearing it down in a fight and throwing a charm.


## Common young creatures are within anyone's reach once they are a little tired. Rare and
## grown ones ask for a good charm, trust, or a long fight.
static func get_charm_chance(state: CreatureState, health_share: float, is_afflicted: bool = false, bonus: float = 0.0) -> float:
	var definition := state.get_definition()
	if definition.lineage.is_empty():
		return 0.0
	var weariness := (1.0 - health_share) * 0.50
	var trust := state.trust / 100.0 * 0.70
	var level_penalty := state.level * 0.008
	return clampf(0.46 + weariness + trust + bonus + (0.08 if is_afflicted else 0.0)
			- definition.bond_difficulty - level_penalty, 0.03, 0.98)


## How much trust one feeding earns.
static func get_feeding_trust(state: CreatureState, item: ItemDefinition) -> float:
	var openness := 1.0 - state.get_definition().bond_difficulty * 0.7
	match state.personality:
		CreatureState.Personality.CURIOUS, CreatureState.Personality.GENTLE:
			openness *= 1.35
		CreatureState.Personality.TIMID, CreatureState.Personality.FIERCE:
			openness *= 0.75
	return item.trust * openness


## Fully trusting creatures join without a charm.
static func joins_freely(state: CreatureState) -> bool:
	return state.trust >= 100.0 and not state.get_definition().lineage.is_empty()
