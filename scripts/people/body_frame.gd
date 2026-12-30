class_name BodyFrame
extends Resource
## The bones of one body, and where they move when the body changes shape. Written by
## tools/build_people.py.

@export var id: StringName
@export var bones: PackedStringArray
## Where each bone starts, in metres, standing at rest.
@export var places: PackedVector3Array
## Shape to how far it moves each bone at full strength.
@export var shifts: Dictionary[StringName, PackedVector3Array] = {}


## Where each bone starts in a body of this shape.
func measure(shapes: Dictionary[StringName, float]) -> PackedVector3Array:
	var found := places.duplicate()
	for shape: StringName in shapes:
		if not shifts.has(shape):
			continue
		var shift := shifts[shape]
		var amount := shapes[shape]
		for i in found.size():
			found[i] += shift[i] * amount
	return found
