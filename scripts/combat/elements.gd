class_name Elements
extends RefCounted
## The seven elements and how they affect each other.

enum Id { NONE, EMBER, VERDANT, TIDE, GALE, STONE, FROST, GLOOM }

const NAMES: Array[String] = ["Plain", "Ember", "Verdant", "Tide", "Gale", "Stone", "Frost", "Gloom"]
const COLORS: Array[Color] = [
	Color(0.85, 0.83, 0.78), Color(1.0, 0.45, 0.14), Color(0.55, 0.78, 0.28), Color(0.22, 0.66, 0.80),
	Color(0.72, 0.84, 0.95), Color(0.72, 0.60, 0.45), Color(0.60, 0.88, 1.0), Color(0.58, 0.42, 0.95)]

const STRONG: float = 1.5
const WEAK: float = 0.65

## Attacker to the elements it is strong against.
const STRENGTHS: Dictionary[int, Array] = {
	Id.EMBER: [Id.VERDANT, Id.FROST],
	Id.VERDANT: [Id.TIDE, Id.STONE],
	Id.TIDE: [Id.EMBER, Id.STONE],
	Id.GALE: [Id.VERDANT, Id.GLOOM],
	Id.STONE: [Id.EMBER, Id.GALE],
	Id.FROST: [Id.GALE, Id.TIDE],
	Id.GLOOM: [Id.FROST, Id.GLOOM],
}


static func multiplier(attacker: Id, defender: Id) -> float:
	if defender in STRENGTHS.get(attacker, []):
		return STRONG
	if attacker in STRENGTHS.get(defender, []):
		return WEAK
	return 1.0
