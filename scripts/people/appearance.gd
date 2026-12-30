class_name Appearance
extends RefCounted
## How a person looks, kept as lasting ids and plain numbers, so it can be saved.

signal changed

const FRAMES: Array[StringName] = [&"broad", &"slight"]
const HEIGHT_RANGE := Vector2(0.92, 1.08)
## Skin: which scan it starts from, and how it is tinted.
const TONES: Array[Dictionary] = [
	{"kin": "c", "tint": Color(1.08, 1.05, 1.05)}, {"kin": "c", "tint": Color(1.0, 0.96, 0.92)},
	{"kin": "b", "tint": Color(1.0, 0.96, 0.90)}, {"kin": "b", "tint": Color(0.92, 0.82, 0.70)},
	{"kin": "c", "tint": Color(0.82, 0.68, 0.54)}, {"kin": "b", "tint": Color(0.70, 0.54, 0.41)},
	{"kin": "a", "tint": Color(2.0, 1.85, 1.65)}, {"kin": "a", "tint": Color(1.45, 1.36, 1.25)},
	{"kin": "a", "tint": Color(1.0, 0.98, 0.95)}]
const HAIR_COLORS: Array[Color] = [
	Color(0.030, 0.024, 0.022), Color(0.075, 0.045, 0.030), Color(0.16, 0.090, 0.050), Color(0.28, 0.165, 0.085),
	Color(0.46, 0.31, 0.16), Color(0.66, 0.50, 0.30), Color(0.36, 0.105, 0.040), Color(0.50, 0.20, 0.065),
	Color(0.42, 0.41, 0.40), Color(0.78, 0.76, 0.72), Color(0.10, 0.17, 0.22), Color(0.22, 0.07, 0.14)]
const EYE_COLORS: Array[Color] = [
	Color(0.17, 0.085, 0.040), Color(0.32, 0.17, 0.07), Color(0.42, 0.30, 0.12), Color(0.24, 0.32, 0.13),
	Color(0.16, 0.36, 0.26), Color(0.22, 0.40, 0.56), Color(0.12, 0.22, 0.46), Color(0.42, 0.48, 0.50),
	Color(0.60, 0.38, 0.09), Color(0.36, 0.22, 0.46)]
const MARKING_COLORS: Array[Color] = [
	Color(0.05, 0.11, 0.17), Color(0.32, 0.045, 0.030), Color(0.72, 0.68, 0.60), Color(0.06, 0.20, 0.10), Color(0.55, 0.36, 0.07)]
const SCARS: Array[String] = ["None", "Across the eye", "Three claws", "Nose and lip"]
const MARKINGS: Array[String] = ["None", "Cheek bars", "Pathfinder", "Shadow band", "Falling stars"]
## What the face sliders change, by the part of the face they belong to.
const FACE_SHAPES: Dictionary[String, Array] = {
	"Face": [[&"face_square", "Shape: oval to square"], [&"face_round", "Shape: narrow to round"], [&"face_full", "Fullness"],
		[&"cheekbones", "Cheekbones"], [&"jaw_width", "Jaw width"], [&"chin_length", "Chin length"], [&"chin_forward", "Chin depth"]],
	"Eyes": [[&"eye_size", "Size"], [&"eye_open", "Opening"], [&"eye_tilt", "Tilt"], [&"eye_fold", "Lid fold"], [&"eye_spacing", "Spacing"],
		[&"brow_height", "Brow height"], [&"brow_angle", "Brow angle"]],
	"Nose and mouth": [[&"nose_width", "Nose width"], [&"nose_length", "Nose length"], [&"nose_depth", "Nose depth"],
		[&"nose_bridge", "Nose bridge"], [&"nose_tip", "Nose tip"], [&"mouth_width", "Mouth width"], [&"lips", "Lip fullness"]],
	"Ears": [[&"ear_size", "Size"], [&"ear_point", "Point"]],
}

var person_name: String = "Traveller"
var frame: StringName = &"broad"
var height: float = 1.0
## Shape to strength. Shapes that are not listed are at rest.
var shapes: Dictionary[StringName, float] = {}
var age: float = 0.0
var tone: int = 1
var hair_color := HAIR_COLORS[2]
var beard_color := HAIR_COLORS[2]
var eye_color := EYE_COLORS[1]
var stubble: float = 0.0
var freckles: float = 0.0
var scar: int = 0
var marking: int = 0
var marking_color := MARKING_COLORS[0]
var lip_color := Color(0.55, 0.20, 0.18)
var lip_strength: float = 0.0
## Slot to the id of what is worn there.
var parts: Dictionary[LookPart.Slot, StringName] = {}
## Slot to its dye. Missing slots keep the garment's own colour.
var dyes: Dictionary[LookPart.Slot, Color] = {}


func get_part(slot: LookPart.Slot) -> LookPart:
	return Definitions.looks.get(parts.get(slot, &""))


func wear(slot: LookPart.Slot, id: StringName) -> void:
	if id.is_empty():
		parts.erase(slot)
	else:
		parts[slot] = id
	changed.emit()


func set_shape(shape: StringName, amount: float) -> void:
	if is_zero_approx(amount):
		shapes.erase(shape)
	else:
		shapes[shape] = amount
	changed.emit()


func to_data() -> Dictionary:
	var saved_shapes := {}
	for shape: StringName in shapes:
		saved_shapes[String(shape)] = shapes[shape]
	var saved_parts := {}
	for slot: LookPart.Slot in parts:
		saved_parts[_name_slot(slot)] = String(parts[slot])
	var saved_dyes := {}
	for slot: LookPart.Slot in dyes:
		saved_dyes[_name_slot(slot)] = dyes[slot].to_html(false)
	return {
		"name": person_name, "frame": String(frame), "height": height, "shapes": saved_shapes, "age": age, "tone": tone,
		"hair_color": hair_color.to_html(false), "beard_color": beard_color.to_html(false), "eye_color": eye_color.to_html(false),
		"stubble": stubble, "freckles": freckles, "scar": scar, "marking": marking, "marking_color": marking_color.to_html(false),
		"lip_color": lip_color.to_html(false), "lip_strength": lip_strength, "parts": saved_parts, "dyes": saved_dyes,
	}


## Unknown ids are dropped and numbers kept in range, so an old or damaged save still
## gives a whole person.
static func from_data(data: Dictionary) -> Appearance:
	var look := Appearance.new()
	if data.is_empty():
		return FacePresets.make_default()
	look.person_name = str(data.get("name", look.person_name)).left(24)
	look.frame = StringName(str(data.get("frame", "broad")))
	if look.frame not in FRAMES:
		look.frame = FRAMES[0]
	look.height = clampf(float(data.get("height", 1.0)), HEIGHT_RANGE.x, HEIGHT_RANGE.y)
	var saved_shapes: Dictionary = data.get("shapes", {})
	for shape: String in saved_shapes:
		look.shapes[StringName(shape)] = clampf(float(saved_shapes[shape]), -1.5, 1.5)
	look.age = clampf(float(data.get("age", 0.0)), 0.0, 1.0)
	look.tone = clampi(int(data.get("tone", 1)), 0, TONES.size() - 1)
	look.hair_color = Color.from_string(str(data.get("hair_color", "")), look.hair_color)
	look.beard_color = Color.from_string(str(data.get("beard_color", "")), look.hair_color)
	look.eye_color = Color.from_string(str(data.get("eye_color", "")), look.eye_color)
	look.marking_color = Color.from_string(str(data.get("marking_color", "")), look.marking_color)
	look.lip_color = Color.from_string(str(data.get("lip_color", "")), look.lip_color)
	look.stubble = clampf(float(data.get("stubble", 0.0)), 0.0, 1.0)
	look.freckles = clampf(float(data.get("freckles", 0.0)), 0.0, 1.0)
	look.lip_strength = clampf(float(data.get("lip_strength", 0.0)), 0.0, 1.0)
	look.scar = clampi(int(data.get("scar", 0)), 0, SCARS.size() - 1)
	look.marking = clampi(int(data.get("marking", 0)), 0, MARKINGS.size() - 1)
	var saved_parts: Dictionary = data.get("parts", {})
	var saved_dyes: Dictionary = data.get("dyes", {})
	for slot: LookPart.Slot in LookPart.Slot.values():
		var key := _name_slot(slot)
		var part: LookPart = Definitions.looks.get(StringName(str(saved_parts.get(key, ""))))
		if part and part.slot == slot:
			look.parts[slot] = part.id
		if saved_dyes.has(key):
			look.dyes[slot] = Color.from_string(str(saved_dyes[key]), Color.GRAY)
	return look


func duplicate() -> Appearance:
	return from_data(to_data())


static func _name_slot(slot: LookPart.Slot) -> String:
	return String(LookPart.Slot.find_key(slot)).to_lower()
