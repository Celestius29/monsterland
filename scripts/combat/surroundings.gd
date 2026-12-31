class_name Surroundings
extends RefCounted
## What kind of place a fighter stands in. A few abilities draw on it.

const WATER: StringName = &"water"
const SNOW: StringName = &"snow"
const STORM: StringName = &"storm"
const VOLCANIC: StringName = &"volcanic"
const ALL: Array[StringName] = [WATER, SNOW, STORM, VOLCANIC]


## `context` may be null, as in tests of the rules alone.
static func is_in(kind: StringName, context: GameContext, body: Node3D) -> bool:
	if kind.is_empty() or not context or not context.world:
		return false
	var at := body.global_position
	match kind:
		WATER:
			return context.world.is_in_water(at + Vector3.UP * 0.1) or is_finite(context.world.get_brook_level(at.x, at.z))
		SNOW:
			return context.world.material_at(at + Vector3.DOWN * 0.4) == TerrainMaterial.Id.SNOW
		_:
			# Climates name what else they are, and weather adds to it for a while.
			return kind == context.weather_kind or kind in context.world.generator.biome_at(at.x, at.z).surroundings


## What the elemental part of an ability is multiplied by here.
static func get_favour(ability: AbilityDefinition, context: GameContext, body: Node3D) -> float:
	return 1.0 + ability.favour_bonus if is_in(ability.favoured_in, context, body) else 1.0
