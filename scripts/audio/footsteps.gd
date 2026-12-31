class_name Footsteps
extends RefCounted
## The sound of a foot, hoof or paw coming down, by what it comes down on.

const GROUND: Dictionary[TerrainMaterial.Id, StringName] = {
	TerrainMaterial.Id.GRASS: &"grass", TerrainMaterial.Id.FOREST: &"leaves", TerrainMaterial.Id.DIRT: &"dirt",
	TerrainMaterial.Id.ROCK: &"stone", TerrainMaterial.Id.SAND: &"sand", TerrainMaterial.Id.SNOW: &"snow",
	TerrainMaterial.Id.SAVANNA: &"grass", TerrainMaterial.Id.GRAVEL: &"gravel",
}
const SOFT_GROUND: Array[TerrainMaterial.Id] = [TerrainMaterial.Id.DIRT, TerrainMaterial.Id.GRASS, TerrainMaterial.Id.FOREST]
## Earth this close above the water is wet.
const WET_HEIGHT: float = 0.55


## `position` is where the foot is.
static func get_surface(context: GameContext, body: Node3D, position: Vector3) -> StringName:
	var brook := context.world.get_brook_level(position.x, position.z)
	if context.world.is_in_water(position + Vector3.UP * 0.12) or not is_nan(brook) and position.y < brook:
		return &"water"
	var ray := PhysicsRayQueryParameters3D.create(position + Vector3.UP * 0.4, position + Vector3.DOWN * 0.5, PhysicsLayers.SOLID)
	var found := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if not found.is_empty():
		if found["collider"] is Structure:
			var piece: BuildPieceDefinition = (found["collider"] as Structure).definition
			return &"stone" if piece.is_stone else &"wood"
		if found["collider"] is PropBody:
			return &"wood" if (found["collider"] as PropBody).prop.definition.preferred_tool == &"axe" else &"stone"
	var material := context.world.material_at(position - Vector3.UP * 0.3)
	if material in SOFT_GROUND and position.y < ChunkBuild.WATER_HEIGHT + WET_HEIGHT:
		return &"mud"
	return GROUND[material]


static func play(context: GameContext, body: Node3D, position: Vector3, is_running: bool, pitch: float, volume: float, reach: float = 30.0) -> void:
	if context.sounds and context.sounds.is_audible(position, reach):
		var surface := get_surface(context, body, position)
		context.sounds.play_at(StringName(("run_" if is_running else "step_") + surface), position, pitch, volume, reach)
