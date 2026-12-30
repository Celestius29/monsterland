class_name TerrainMesher
extends RefCounted
## Turns density samples into a smooth mesh using the Surface Nets method.
##
## Every grid cell that the surface passes through gets one vertex, placed at the
## average of the points where the surface crosses the cell's edges. Every grid edge
## the surface crosses then gets one quad joining the four cells around it.
## Neighbouring chunks compute identical vertices along their border, so there are
## no seams.
##
## All functions are pure, so they can run on worker threads.

## Samples per side: the chunk's own 16, one before and one after.
const SIDE: int = ChunkData.SIZE + 2
const LAYER: int = SIDE * SIDE
## Rows of samples handled at once, limited by the 63 usable bits of an int.
const WINDOW: int = 60

const CORNERS: Array[Vector3] = [
	Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1),
	Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(0, 1, 1), Vector3(1, 1, 1)]
const EDGES: PackedInt32Array = [
	0, 1, 2, 3, 4, 5, 6, 7, 0, 2, 1, 3, 4, 6, 5, 7, 0, 4, 1, 5, 2, 6, 3, 7]

class Result:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	## Material weights: layers 0 to 3 in colours, 4 to 7 in custom.
	var colors := PackedColorArray()
	var custom := PackedByteArray()
	## x is how open the point is to the sky.
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	func to_arrays() -> Array:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_CUSTOM0] = custom
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		return arrays

	func to_faces() -> PackedVector3Array:
		var faces := PackedVector3Array()
		faces.resize(indices.size())
		for i in indices.size():
			faces[i] = vertices[indices[i]]
		return faces


## `chunks` holds the 3 x 3 neighbourhood ordered z, x, with the chunk in the middle.
static func build(chunks: Array[ChunkData]) -> Result:
	var bounds := _find_vertical_bounds(chunks)
	var rows := bounds.y - bounds.x + 1
	var density := _gather(chunks, bounds, false)
	var materials := _gather(chunks, bounds, true)
	var tops := _gather_tops(chunks)

	var result := Result.new()
	var vertex_of_cell := PackedInt32Array()
	vertex_of_cell.resize(rows * LAYER)
	var cells := PackedInt32Array()
	var start := 0
	while start < rows - 1:
		_find_surface_cells(density, start, mini(WINDOW, rows - 1 - start), cells)
		start += WINDOW
	for cell: int in cells:
		vertex_of_cell[cell] = result.vertices.size()
		_add_vertex(result, cell, density, materials, tops, bounds.x)
	for cell: int in cells:
		_add_quads(result.indices, cell, density, vertex_of_cell)
	return result


## Lowest and highest rows that can contain surface.
static func _find_vertical_bounds(chunks: Array[ChunkData]) -> Vector2i:
	var lowest := ChunkData.HEIGHT
	var highest := 0
	for chunk: ChunkData in chunks:
		for top: int in chunk.tops:
			highest = maxi(highest, top)
		var row := 0
		while row < lowest and _is_row_solid(chunk.density, row):
			row += 1
		lowest = mini(lowest, row)
	return Vector2i(maxi(lowest - 2, 0), mini(highest + 2, ChunkData.HEIGHT - 1))


static func _is_row_solid(density: PackedByteArray, row: int) -> bool:
	var from := row * ChunkData.AREA
	# Generated rock is exactly 255, which count() can check natively.
	return density.slice(from, from + ChunkData.AREA).count(255) == ChunkData.AREA


static func _gather(chunks: Array[ChunkData], bounds: Vector2i, want_materials: bool) -> PackedByteArray:
	var sources: Array[PackedByteArray] = []
	for chunk: ChunkData in chunks:
		sources.append(chunk.materials if want_materials else chunk.density)
	var out := PackedByteArray()
	for y in range(bounds.x, bounds.y + 1):
		for z in range(-1, ChunkData.SIZE + 1):
			var row := 0 if z < 0 else (2 if z >= ChunkData.SIZE else 1)
			var from := y * ChunkData.AREA + (z & 15) * ChunkData.SIZE
			out.append(sources[row * 3][from + 15])
			out.append_array(sources[row * 3 + 1].slice(from, from + ChunkData.SIZE))
			out.append(sources[row * 3 + 2][from])
	return out


static func _gather_tops(chunks: Array[ChunkData]) -> PackedByteArray:
	var out := PackedByteArray()
	for z in range(-1, ChunkData.SIZE + 1):
		var row := 0 if z < 0 else (2 if z >= ChunkData.SIZE else 1)
		var from := (z & 15) * ChunkData.SIZE
		out.append(chunks[row * 3].tops[from + 15])
		out.append_array(chunks[row * 3 + 1].tops.slice(from, from + ChunkData.SIZE))
		out.append(chunks[row * 3 + 2].tops[from])
	return out


## Appends the index of every cell with both solid and open corners. Each column of
## samples is packed into one integer, so whole columns are compared at once.
static func _find_surface_cells(density: PackedByteArray, start: int, count: int,
		cells: PackedInt32Array) -> void:
	var columns := PackedInt64Array()
	columns.resize(LAYER)
	for row in count + 1:
		var from := (start + row) * LAYER
		var bit := 1 << row
		for i in LAYER:
			if density[from + i] >= ChunkData.SURFACE:
				columns[i] |= bit
	var mask := (1 << count) - 1
	for z in SIDE - 1:
		for x in SIDE - 1:
			var i := z * SIDE + x
			var a := columns[i]
			var b := columns[i + 1]
			var c := columns[i + SIDE]
			var d := columns[i + SIDE + 1]
			var any_solid := a | b | c | d
			var all_solid := a & b & c & d
			var active := (any_solid | (any_solid >> 1)) & ~(all_solid & (all_solid >> 1)) & mask
			var row := start
			while active != 0:
				if active & 1:
					cells.append(row * LAYER + i)
				active >>= 1
				row += 1


static func _add_vertex(result: Result, cell: int, density: PackedByteArray,
		materials: PackedByteArray, tops: PackedByteArray, base_row: int) -> void:
	var corner := PackedInt32Array([cell, cell + 1, cell + SIDE, cell + SIDE + 1,
			cell + LAYER, cell + LAYER + 1, cell + LAYER + SIDE, cell + LAYER + SIDE + 1])
	var value := PackedFloat32Array()
	value.resize(8)
	var weights := PackedFloat32Array()
	weights.resize(TerrainMaterial.COUNT)
	var weight_sum := 0.0
	for i in 8:
		value[i] = density[corner[i]] - ChunkData.SURFACE + 0.5
		if value[i] > 0.0:
			# Samples just under the surface matter more than those deep below it.
			var weight := 1.0 / (value[i] + 8.0)
			weights[materials[corner[i]]] += weight
			weight_sum += weight

	var sum := Vector3.ZERO
	var crossings := 0
	for i in range(0, 24, 2):
		var a := value[EDGES[i]]
		var b := value[EDGES[i + 1]]
		if (a > 0.0) != (b > 0.0):
			sum += CORNERS[EDGES[i]].lerp(CORNERS[EDGES[i + 1]], a / (a - b))
			crossings += 1
	var offset := sum / crossings

	var x := cell % SIDE
	var z := (cell / SIDE) % SIDE
	var y := cell / LAYER + base_row
	result.vertices.append(Vector3(x - 1, y, z - 1) + offset)
	result.normals.append(Vector3(
			value[0] + value[2] + value[4] + value[6] - value[1] - value[3] - value[5] - value[7],
			value[0] + value[1] + value[2] + value[3] - value[4] - value[5] - value[6] - value[7],
			value[0] + value[1] + value[4] + value[5] - value[2] - value[3] - value[6] - value[7],
	).normalized())
	result.colors.append(Color(weights[0], weights[1], weights[2], weights[3]) / weight_sum)
	for i in range(4, 8):
		result.custom.append(roundi(weights[i] / weight_sum * 255.0))
	var column := z * SIDE + x
	var roof := mini(mini(tops[column], tops[column + 1]),
			mini(tops[column + SIDE], tops[column + SIDE + 1]))
	result.uvs.append(Vector2(clampf(1.0 - (roof - y - offset.y - 1.0) / 7.0, 0.0, 1.0), 0.0))


## Adds the quads for the three grid edges that start at the cell's lowest corner.
static func _add_quads(indices: PackedInt32Array, cell: int, density: PackedByteArray,
		vertex_of_cell: PackedInt32Array) -> void:
	# The first row and column of samples belong to the neighbouring chunks.
	if cell % SIDE == 0 or (cell / SIDE) % SIDE == 0 or cell < LAYER:
		return
	var is_solid := density[cell] >= ChunkData.SURFACE
	if is_solid != (density[cell + 1] >= ChunkData.SURFACE):
		_add_quad(indices, vertex_of_cell, cell, LAYER, SIDE, is_solid)
	if is_solid != (density[cell + LAYER] >= ChunkData.SURFACE):
		_add_quad(indices, vertex_of_cell, cell, SIDE, 1, is_solid)
	if is_solid != (density[cell + SIDE] >= ChunkData.SURFACE):
		_add_quad(indices, vertex_of_cell, cell, 1, LAYER, is_solid)


## `u` and `v` step to the neighbouring cells around the edge, ordered so that
## u x v points along it.
static func _add_quad(indices: PackedInt32Array, vertex_of_cell: PackedInt32Array,
		cell: int, u: int, v: int, faces_forward: bool) -> void:
	var a := vertex_of_cell[cell - u - v]
	var b := vertex_of_cell[cell - v]
	var c := vertex_of_cell[cell]
	var d := vertex_of_cell[cell - u]
	if faces_forward:
		indices.append_array([a, c, b, a, d, c])
	else:
		indices.append_array([a, b, c, a, c, d])
