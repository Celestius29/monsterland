class_name BuildGrid
extends RefCounted
## Where building pieces go. Cells are 2 x 2 m on a grid shared by the whole
## world, so separate buildings can always be joined. Heights are free for the
## first piece, and follow the neighbours in steps of half a storey after that.

const CELL: float = 2.0
const STOREY: float = 2.5
const STEP: float = STOREY * 0.5


## The place for a cell or edge piece. `base` is a height to line up with, and
## `on_top_of` is the structure being pointed at, if any.
static func get_place(piece: BuildPieceDefinition, aim: Vector3, base: float,
		turns: int, on_top_of: Structure = null) -> Transform3D:
	var height := base + roundf((aim.y - base) / STEP) * STEP
	if on_top_of and on_top_of.definition.snap != BuildPieceDefinition.Snap.FREE:
		height = on_top_of.position.y
		if on_top_of.definition.snap == BuildPieceDefinition.Snap.EDGE:
			height += STOREY
	if piece.snap == BuildPieceDefinition.Snap.CELL:
		var center := Vector3((floorf(aim.x / CELL) + 0.5) * CELL, height, (floorf(aim.z / CELL) + 0.5) * CELL)
		return Transform3D(Basis(Vector3.UP, turns * PI * 0.5), center)
	return _get_edge(aim, height, turns)


## A key that two pieces share only if they would fill the same place.
static func get_key(piece: BuildPieceDefinition, place: Transform3D) -> Vector4i:
	var at := Vector3i((place.origin * 10.0).round())
	var kind := 0
	if piece.snap == BuildPieceDefinition.Snap.EDGE:
		kind = 1
	elif piece.id == &"thatch_roof":
		kind = 2
	elif piece.id == &"timber_stairs":
		kind = 3
	return Vector4i(at.x, at.y, at.z, kind)


## The four cells beside a place, nearest to the aim first.
static func get_neighbours(place: Transform3D, aim: Vector3) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		places.append(Transform3D(place.basis, place.origin + side * CELL))
	places.sort_custom(func(a: Transform3D, b: Transform3D) -> bool:
		return a.origin.distance_squared_to(aim) < b.origin.distance_squared_to(aim))
	return places


static func _get_edge(aim: Vector3, height: float, turns: int) -> Transform3D:
	var line_x := roundf(aim.x / CELL) * CELL
	var line_z := roundf(aim.z / CELL) * CELL
	var flip := PI if turns % 2 == 1 else 0.0
	if absf(aim.z - line_z) <= absf(aim.x - line_x):
		return Transform3D(Basis(Vector3.UP, flip),
				Vector3((floorf(aim.x / CELL) + 0.5) * CELL, height, line_z))
	return Transform3D(Basis(Vector3.UP, PI * 0.5 + flip),
			Vector3(line_x, height, (floorf(aim.z / CELL) + 0.5) * CELL))
