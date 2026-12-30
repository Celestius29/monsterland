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


## How each looks from far above.
const MAP_COLORS: Array[Color] = [
	Color(0.36, 0.42, 0.20), Color(0.25, 0.30, 0.15), Color(0.42, 0.33, 0.22), Color(0.45, 0.43, 0.40),
	Color(0.76, 0.66, 0.46), Color(0.88, 0.90, 0.92), Color(0.62, 0.52, 0.28), Color(0.48, 0.46, 0.42)]


static func get_map_color(material: int) -> Color:
	return MAP_COLORS[material]


static func preferred_tool(material: int) -> StringName:
	return &"pickaxe" if material == Id.ROCK else &"shovel"


static func footstep(material: int) -> StringName:
	match material:
		Id.ROCK, Id.GRAVEL:
			return &"step_stone"
		Id.SAND, Id.SNOW:
			return &"step_sand"
	return &"step_grass"
