class_name CreatureState
extends RefCounted
## One individual creature: its level, genes, personality and history. Holds no
## nodes, so it can be saved, stored away or sent over a network.

signal leveled_up(new_level: int)
signal changed

enum Personality { STEADY, BOLD, TIMID, GENTLE, FIERCE, CURIOUS }

const PERSONALITY_NAMES: Array[String] = ["Steady", "Bold", "Timid", "Gentle", "Fierce", "Curious"]
## Multipliers for health, attack, defence and speed.
const PERSONALITY_STATS: Array[Vector4] = [
	Vector4(1.05, 1.0, 1.05, 1.0), Vector4(1.0, 1.1, 1.0, 1.0), Vector4(0.95, 0.95, 1.0, 1.15),
	Vector4(1.12, 0.92, 1.05, 1.0), Vector4(0.95, 1.18, 0.92, 1.0), Vector4(1.0, 1.0, 0.95, 1.1)]
const MAX_LEVEL: int = 40
const MAX_GENE: int = 31
const GENE_NAMES: Array[StringName] = [&"vigour", &"might", &"hide", &"swiftness"]
const MUTATION_CHANCE: float = 0.12

static var _no_passive := PassiveDefinition.new()

var id: int = 0
var species: StringName
var nickname: String = ""
var level: int = 1
var experience: int = 0
## Four values from 0 to MAX_GENE that raise health, attack, defence and speed.
var genes: Dictionary[StringName, int] = {&"vigour": 0, &"might": 0, &"hide": 0, &"swiftness": 0}
## Coat colour shift in radians, and body scale. Inherited like genes.
var hue: float = 0.0
var size: float = 1.0
var personality: Personality = Personality.STEADY
var health_share: float = 1.0
## 0 to 100. How much a wild creature trusts the player.
var trust: float = 0.0
## 0 to 100. How close a companion is to the player. Grows with time spent together.
var bond: float = 0.0
var generation: int = 1
var parents: Array[int] = []
## Hours until it hatches. Zero for creatures that are already born.
var hatch_hours: float = 0.0


static func create_wild(new_species: StringName, new_level: int, random: RandomNumberGenerator) -> CreatureState:
	var state := CreatureState.new()
	state.species = new_species
	state.level = clampi(new_level, 1, MAX_LEVEL)
	for gene: StringName in GENE_NAMES:
		# Average of two rolls: most are ordinary, a few are exceptional.
		state.genes[gene] = (random.randi_range(0, MAX_GENE) + random.randi_range(0, MAX_GENE)) / 2
	state.hue = clampf(random.randfn(0.0, 0.10), -0.35, 0.35)
	state.size = clampf(random.randfn(1.0, 0.06), 0.85, 1.18)
	state.personality = random.randi_range(0, Personality.size() - 1) as Personality
	return state


## Empty if the two can raise young together, otherwise the reason they cannot.
static func get_breeding_obstacle(a: CreatureState, b: CreatureState) -> String:
	if a == b:
		return "Needs two companions"
	if a.is_egg() or b.is_egg():
		return "An egg cannot be a parent"
	if a.get_definition().lineage.is_empty() or a.get_definition().lineage != b.get_definition().lineage:
		return "They are not of the same lineage"
	if a.level < 5 or b.level < 5:
		return "Both must be level 5 or higher"
	return ""


## Each gene comes from one parent at random, with a small chance to mutate.
static func breed(a: CreatureState, b: CreatureState, random: RandomNumberGenerator) -> CreatureState:
	var child := CreatureState.new()
	child.species = get_youngest_form(a.species)
	for gene: StringName in GENE_NAMES:
		var value: int = (a if random.randf() < 0.5 else b).genes[gene]
		if random.randf() < MUTATION_CHANCE:
			value += random.randi_range(-3, 7)
		child.genes[gene] = clampi(value, 0, MAX_GENE)
	child.hue = clampf(lerpf(a.hue, b.hue, random.randf()) + random.randfn(0.0, 0.06), -PI, PI)
	child.size = clampf(lerpf(a.size, b.size, random.randf()) + random.randfn(0.0, 0.02), 0.8, 1.25)
	child.personality = (
			random.randi_range(0, Personality.size() - 1) as Personality if random.randf() < 0.25
			else (a if random.randf() < 0.5 else b).personality)
	child.generation = maxi(a.generation, b.generation) + 1
	child.parents = [a.id, b.id]
	child.trust = 100.0
	child.hatch_hours = 6.0
	return child


func get_definition() -> CreatureDefinition:
	return Definitions.creatures[species]


func get_display_name() -> String:
	return nickname if not nickname.is_empty() else get_definition().display_name


func is_egg() -> bool:
	return hatch_hours > 0.0


func get_max_health() -> float:
	return _stat(get_definition().health, &"vigour", PERSONALITY_STATS[personality].x, 0.09) * size * _passive().health_factor


func get_attack() -> float:
	return _stat(get_definition().attack, &"might", PERSONALITY_STATS[personality].y, 0.075) * _passive().attack_factor


func get_defence() -> float:
	return _stat(get_definition().defence, &"hide", PERSONALITY_STATS[personality].z, 0.075) * _passive().defence_factor


func get_speed() -> float:
	return _stat(get_definition().move_speed, &"swiftness", PERSONALITY_STATS[personality].w, 0.004) * _passive().speed_factor


func get_experience_to_next() -> int:
	return 20 + level * level * 4 + level * 10


func gain_experience(amount: int) -> void:
	if is_egg() or level >= MAX_LEVEL:
		return
	experience += amount
	while level < MAX_LEVEL and experience >= get_experience_to_next():
		experience -= get_experience_to_next()
		level += 1
		leveled_up.emit(level)
	changed.emit()


## Paths that are open right now. A stone of the creature's element stands in for the
## level, but not for anything else a path asks for.
func get_open_paths(place: EvolutionPlace, has_stone: bool = false) -> Array[EvolutionPath]:
	var open: Array[EvolutionPath] = []
	if not is_egg():
		for path: EvolutionPath in get_definition().evolutions:
			if path.get_obstacles(self, place, has_stone).is_empty():
				open.append(path)
	return open


## Keeps everything that makes the individual itself, and changes the species. The level
## stays the same, however it was reached.
func evolve(path: EvolutionPath, place: EvolutionPlace, has_stone: bool = false) -> bool:
	if path not in get_open_paths(place, has_stone):
		return false
	species = path.into
	health_share = 1.0
	changed.emit()
	return true


func grow_closer(amount: float) -> void:
	bond = clampf(bond + amount, 0.0, 100.0)


func to_data() -> Dictionary:
	return {
		"id": id, "species": species, "nickname": nickname, "level": level, "experience": experience,
		"genes": genes, "hue": hue, "size": size, "personality": personality, "health_share": health_share,
		"trust": trust, "bond": bond, "generation": generation, "parents": parents, "hatch_hours": hatch_hours}


## Returns null if the species no longer exists.
static func from_data(data: Dictionary) -> CreatureState:
	if not Definitions.creatures.has(StringName(data.get("species", ""))):
		push_warning("Skipping a saved creature of unknown species %s" % data.get("species"))
		return null
	var state := CreatureState.new()
	state.id = data["id"]
	state.species = StringName(data["species"])
	state.nickname = data["nickname"]
	state.level = clampi(data["level"], 1, MAX_LEVEL)
	state.experience = data["experience"]
	state.genes.assign(data["genes"])
	state.hue = data["hue"]
	state.size = data["size"]
	state.personality = data["personality"] as Personality
	state.health_share = data["health_share"]
	state.trust = data["trust"]
	state.bond = data.get("bond", 0.0)
	state.generation = data["generation"]
	state.parents.assign(data["parents"])
	state.hatch_hours = data["hatch_hours"]
	return state


func _passive() -> PassiveDefinition:
	var passive := get_definition().passive
	return passive if passive else _no_passive


func _stat(base: float, gene: StringName, personality_factor: float, growth: float) -> float:
	var gene_factor := 1.0 + 0.25 * genes[gene] / MAX_GENE
	return base * (1.0 + growth * (level - 1)) * gene_factor * personality_factor


static func get_youngest_form(species_id: StringName) -> StringName:
	for other: StringName in Definitions.creatures:
		for path: EvolutionPath in Definitions.creatures[other].evolutions:
			if path.into == species_id:
				return get_youngest_form(other)
	return species_id
