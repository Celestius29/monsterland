class_name TerrainMaterial
extends RefCounted
## The kinds of ground. Values are saved in worlds and match the order of the
## texture layers, so they must not be reordered.

enum Id { GRASS, FOREST, DIRT, ROCK, SAND, SNOW, SAVANNA, GRAVEL }

const COUNT: int = 8
const TEXTURE_NAMES: Array[String] = [
	"grass", "forest", "dirt", "rock", "sand", "snow", "savanna", "gravel"]
## Item given for digging. Rock gives stone, everything loose gives earth.
const DROPS: Array[StringName] = [
	&"earth", &"earth", &"earth", &"stone", &"earth", &"earth", &"earth", &"stone"]
## Seconds to dig one scoop by hand.
const HARDNESS: Array[float] = [0.7, 0.7, 0.6, 2.2, 0.5, 0.4, 0.7, 0.9]


static func preferred_tool(material: int) -> StringName:
	return &"pickaxe" if material == Id.ROCK else &"shovel"


static func footstep(material: int) -> StringName:
	match material:
		Id.ROCK, Id.GRAVEL:
			return &"step_stone"
		Id.SAND, Id.SNOW:
			return &"step_sand"
	return &"step_grass"
