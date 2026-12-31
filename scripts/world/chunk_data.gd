class_name ChunkData
extends RefCounted
## The ground of one 16 x 16 m column, stored as samples on a 1 m grid.
##
## Each sample has a density and a material. Densities of SURFACE and above are
## solid, and the surface runs where the density crosses that value, so ground can
## be smooth instead of stepping from cell to cell.

const SIZE: int = 16
const HEIGHT: int = 128
const AREA: int = SIZE * SIZE
const SEA_LEVEL: int = 40
const SURFACE: int = 128
## Density change per metre. Samples saturate two metres from the surface.
const DENSITY_PER_METRE: float = 62.0

var coord: Vector2i
## Both ordered y, z, x.
var density: PackedByteArray
var materials: PackedByteArray
## Highest solid sample per column, ordered z, x. Tells caves apart from open air.
var tops: PackedByteArray
## 1 for every column that is under water, ordered z, x.
var water: PackedByteArray
## Which way water runs, and how fast from 0 to 1, at the 17 x 17 corners of the columns.
## Empty without water.
var currents: PackedVector2Array
## From 0 for ponds and rivers to 1 for the open sea, at the same corners.
var openness: PackedFloat32Array
## Colour of the water at the chunk's corners, ordered as grass_colors. Alpha is how far
## one sees through it, in twelfths of 12 m.
var water_colors: PackedColorArray
## Brooks that touch this ground.
var brooks: Array[Brooks.Reach] = []
var props: Array[PlacedProp] = []
## Picked, and growing back.
var resting: Array[PlacedProp] = []
## Transforms of small plants by prop id.
var decorations: Dictionary[StringName, Array] = {}
## Colour of living ground at the corners (0, 0), (1, 0), (0, 1) and (1, 1), so it
## changes smoothly across the land.
var grass_colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])


func get_current(x: int, z: int) -> Vector2:
	return Vector2.ZERO if currents.is_empty() else currents[z * (SIZE + 1) + x]


func get_openness(x: int, z: int) -> float:
	return 0.0 if openness.is_empty() else openness[z * (SIZE + 1) + x]


static func index_of(x: int, y: int, z: int) -> int:
	return y * AREA + z * SIZE + x


static func coord_of(point: Vector3i) -> Vector2i:
	return Vector2i(floori(point.x / 16.0), floori(point.z / 16.0))


static func coord_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / 16.0), floori(point.z / 16.0))


static func encode_density(metres_inside: float) -> int:
	return clampi(roundi(SURFACE + metres_inside * DENSITY_PER_METRE), 0, 255)


func rebuild_top(x: int, z: int) -> void:
	var y := HEIGHT - 1
	while y > 0 and density[y * AREA + z * SIZE + x] < SURFACE:
		y -= 1
	tops[z * SIZE + x] = y


func rebuild_all_tops() -> void:
	tops.resize(AREA)
	for z in SIZE:
		for x in SIZE:
			rebuild_top(x, z)
