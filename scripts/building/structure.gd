class_name Structure
extends StaticBody3D
## One placed building piece.

var id: int
var definition: BuildPieceDefinition
## Part of a settlement: the player can use it, but not take it down.
var is_kept: bool = false
## What a chest holds, or null for everything else.
var contents: Inventory
## What a furnace is doing, or null for everything else.
var furnace: Furnace
var fire: Fire

const CHEST_SLOTS: int = 24


static func create(new_id: int, piece: BuildPieceDefinition, place: Transform3D) -> Structure:
	var structure := Structure.new()
	structure.id = new_id
	structure.definition = piece
	structure.name = "Structure_%d" % new_id
	structure.transform = place
	structure.collision_layer = PhysicsLayers.STRUCTURES
	structure.collision_mask = 0
	if piece.station == &"chest":
		structure.contents = Inventory.new(CHEST_SLOTS)
	structure.add_child(make_model(piece))
	for i in piece.box_centers.size():
		var shape := BoxShape3D.new()
		shape.size = piece.box_sizes[i]
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.transform = get_box_transform(piece, i)
		structure.add_child(collider)
	if piece.light_energy > 0.0 or piece.flames > 0.0:
		structure.fire = Fire.create(piece.flames, piece.light_energy, piece.light_color, piece.flames_offset, piece.light_offset)
		structure.add_child(structure.fire)
	if piece.station == &"furnace":
		structure.furnace = Furnace.new()
		structure.contents = structure.furnace.slots
		structure.furnace.fire = structure.fire
		structure.add_child(structure.furnace)
	return structure


## Whether it gives light at the moment.
func is_shining() -> bool:
	return definition.light_energy > 0.0 and fire.visible


static func make_model(piece: BuildPieceDefinition) -> Node3D:
	var model: Node3D = (load(piece.model) as PackedScene).instantiate()
	ItemMaterials.apply(model, piece.tint)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.layers |= GroundMark.RECEIVERS
	return model


static func get_box_transform(piece: BuildPieceDefinition, index: int) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(piece.box_tilts[index])), piece.box_centers[index])
