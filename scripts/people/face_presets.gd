class_name FacePresets
extends RefCounted
## Ready-made faces to start from, and chance ones.

const FACES: Array[Dictionary] = [
	{"name": "Rowan", "shapes": {&"jaw_width": 0.15, &"nose_bridge": 0.2, &"brow_height": -0.1}},
	{"name": "Sable", "shapes": {&"kin_a": 1.0, &"cheekbones": 0.4, &"lips": 0.2, &"face_square": -0.2}},
	{"name": "Wren", "shapes": {&"kin_b": 1.0, &"face_round": 0.2, &"eye_fold": 0.4, &"nose_width": -0.2}},
	{"name": "Hale", "shapes": {&"kin_a": -0.8, &"kin_b": -0.8, &"face_square": 0.5, &"chin_length": 0.3, &"nose_length": 0.25, &"eye_size": -0.15}},
	{"name": "Isla", "shapes": {&"kin_a": -0.6, &"kin_b": 0.3, &"face_square": -0.5, &"eye_size": 0.3, &"nose_depth": -0.3, &"lips": 0.35, &"chin_length": -0.2}},
	{"name": "Bram", "shapes": {&"kin_a": 0.3, &"kin_b": -0.6, &"face_full": 0.6, &"nose_width": 0.4, &"jaw_width": 0.4, &"brow_height": -0.3}},
	{"name": "Fen", "shapes": {&"kin_b": 0.6, &"kin_a": -0.4, &"cheekbones": 0.7, &"face_full": -0.6, &"eye_tilt": 0.5, &"chin_forward": 0.3}},
	{"name": "Moss", "shapes": {&"ear_point": 0.9, &"eye_tilt": 0.5, &"eye_size": 0.25, &"face_round": -0.5, &"cheekbones": 0.5, &"nose_tip": 0.3}},
]
const FIGURES: Array[Dictionary] = [
	{"name": "Lean", "shapes": {&"slim": 0.6, &"muscle": 0.15}}, {"name": "Even", "shapes": {}},
	{"name": "Athletic", "shapes": {&"muscle": 0.55}}, {"name": "Strong", "shapes": {&"muscle": 0.75, &"heavy": 0.22}},
	{"name": "Sturdy", "shapes": {&"heavy": 0.42, &"muscle": 0.2}}, {"name": "Full", "shapes": {&"heavy": 0.70}},
]
## What a traveller might set out in. Slots that are not listed stay empty.
const OUTFITS: Array[Dictionary] = [
	{"name": "Traveller", "parts": {LookPart.Slot.SHIRT: &"linen_shirt", LookPart.Slot.OUTER: &"jerkin", LookPart.Slot.TROUSERS: &"wool_trousers",
		LookPart.Slot.BOOTS: &"traveller_boots", LookPart.Slot.BELT: &"belt_pouches"}},
	{"name": "Forester", "parts": {LookPart.Slot.SHIRT: &"undershirt", LookPart.Slot.OUTER: &"tunic", LookPart.Slot.TROUSERS: &"leather_trousers",
		LookPart.Slot.BOOTS: &"cuffed_boots", LookPart.Slot.GLOVES: &"bracers", LookPart.Slot.BELT: &"belt_plain", LookPart.Slot.CLOAK: &"cloak"}},
	{"name": "Coast", "parts": {LookPart.Slot.SHIRT: &"sweater", LookPart.Slot.TROUSERS: &"loose_trousers", LookPart.Slot.BOOTS: &"ankle_boots",
		LookPart.Slot.BELT: &"satchel"}},
	{"name": "Hill", "parts": {LookPart.Slot.SHIRT: &"sweater", LookPart.Slot.OUTER: &"jerkin", LookPart.Slot.TROUSERS: &"leather_trousers",
		LookPart.Slot.BOOTS: &"traveller_boots", LookPart.Slot.GLOVES: &"gauntlets", LookPart.Slot.BELT: &"belt_plain"}},
	{"name": "Scholar", "parts": {LookPart.Slot.SHIRT: &"linen_shirt", LookPart.Slot.OUTER: &"tunic", LookPart.Slot.TROUSERS: &"wool_trousers",
		LookPart.Slot.BOOTS: &"ankle_boots", LookPart.Slot.BELT: &"satchel", LookPart.Slot.JEWELLERY: &"pendant"}},
]
const CLOTHES: Array[LookPart.Slot] = [LookPart.Slot.SHIRT, LookPart.Slot.OUTER, LookPart.Slot.TROUSERS, LookPart.Slot.BOOTS,
	LookPart.Slot.GLOVES, LookPart.Slot.CLOAK, LookPart.Slot.BELT, LookPart.Slot.JEWELLERY]
## A calm, open expression. The scanned face frowns a little.
const REST: Dictionary[StringName, float] = {&"brow_angle": 0.28, &"smile": 0.35, &"eye_open": 0.3}
const FIGURE_SHAPES: Array[StringName] = [&"slim", &"muscle", &"heavy"]
## Sensible limits for each slider's far ends.
const REACH: float = 1.0


static func make_default(frame: StringName = &"broad") -> Appearance:
	var look := Appearance.new()
	look.frame = frame
	look.parts = {
		LookPart.Slot.HAIR: &"hair_tousled" if frame == &"broad" else &"hair_braid", LookPart.Slot.BROWS: &"brow_straight" if frame == &"broad" else &"brow_soft",
	}
	set_outfit(look, 0)
	set_face(look, 0)
	look.stubble = 0.35 if frame == &"broad" else 0.0
	return look


static func set_face(look: Appearance, index: int) -> void:
	for shape: StringName in look.shapes.keys():
		if shape not in FIGURE_SHAPES:
			look.shapes.erase(shape)
	look.shapes.merge(REST)
	look.shapes.merge(_typed(FACES[index]["shapes"]), true)
	look.changed.emit()


static func set_outfit(look: Appearance, index: int) -> void:
	for slot: LookPart.Slot in CLOTHES:
		look.parts.erase(slot)
		look.dyes.erase(slot)
	look.parts.merge(OUTFITS[index]["parts"])
	look.changed.emit()


static func set_figure(look: Appearance, index: int) -> void:
	for shape: StringName in FIGURE_SHAPES:
		look.shapes.erase(shape)
	look.shapes.merge(_typed(FIGURES[index]["shapes"]))
	look.changed.emit()


## A chance person who still looks like someone. Uses `random`, so villagers can be the
## same every time.
static func randomise(look: Appearance, random: RandomNumberGenerator, with_clothes: bool = true) -> void:
	look.frame = Appearance.FRAMES[random.randi() % 2]
	var is_broad := look.frame == &"broad"
	look.shapes.clear()
	var kin := Vector3(random.randf(), random.randf(), random.randf())
	kin = Vector3(pow(kin.x, 2.0), pow(kin.y, 2.0), pow(kin.z, 2.0))
	kin /= maxf(kin.x + kin.y + kin.z, 0.01)
	# Shares of three families, where an equal mix is the face at rest.
	look.shapes[&"kin_a"] = kin.x - kin.z
	look.shapes[&"kin_b"] = kin.y - kin.z
	for group: Array in Appearance.FACE_SHAPES.values():
		for entry: Array in group:
			if entry[0] != &"ear_point":
				look.shapes[entry[0]] = clampf(random.randfn(0.0, 0.32), -0.8, 0.8)
	for shape: StringName in REST:
		look.shapes[shape] = look.shapes.get(shape, 0.0) + REST[shape]
	look.shapes.merge(_typed(FIGURES[random.randi() % FIGURES.size()]["shapes"]))
	look.height = clampf(random.randfn(1.0, 0.03), Appearance.HEIGHT_RANGE.x, Appearance.HEIGHT_RANGE.y)
	var tones: Array[int] = [0, 1, 2]
	if kin.x > maxf(kin.y, kin.z):
		tones = [6, 7, 8]
	elif kin.y > kin.z:
		tones = [2, 3, 5]
	elif random.randf() < 0.3:
		tones = [4]
	look.tone = tones[random.randi() % tones.size()]
	look.age = maxf(random.randfn(0.05, 0.22), 0.0)
	var natural := 9 if look.tone < 3 else 4
	look.hair_color = Appearance.HAIR_COLORS[8 + random.randi() % 2 if look.age > 0.5 else random.randi() % natural]
	look.beard_color = look.hair_color
	look.eye_color = Appearance.EYE_COLORS[random.randi() % (9 if look.tone < 3 else 3)]
	look.freckles = random.randf() if look.tone < 3 and random.randf() < 0.3 else 0.0
	look.stubble = random.randf() * 0.8 if is_broad else 0.0
	look.scar = 1 + random.randi() % 3 if random.randf() < 0.15 else 0
	look.marking = 1 + random.randi() % 4 if random.randf() < 0.15 else 0
	look.marking_color = Appearance.MARKING_COLORS[random.randi() % Appearance.MARKING_COLORS.size()]
	var slots: Array[LookPart.Slot] = [LookPart.Slot.HAIR, LookPart.Slot.BROWS]
	if with_clothes:
		slots.append_array([LookPart.Slot.SHIRT, LookPart.Slot.TROUSERS, LookPart.Slot.BOOTS, LookPart.Slot.OUTER, LookPart.Slot.BELT])
	for slot: LookPart.Slot in slots:
		var choices := Definitions.get_looks(slot).filter(func(part: LookPart) -> bool: return part.is_starting)
		if choices.is_empty():
			continue
		var part: LookPart = choices[random.randi() % choices.size()]
		look.parts[slot] = part.id
		if not part.dyes.is_empty():
			look.dyes[slot] = part.dyes[random.randi() % part.dyes.size()]
	look.parts.erase(LookPart.Slot.BEARD)
	if is_broad and random.randf() < 0.4:
		var beards := Definitions.get_looks(LookPart.Slot.BEARD)
		look.parts[LookPart.Slot.BEARD] = beards[random.randi() % beards.size()].id
	look.changed.emit()


static func _typed(shapes: Dictionary) -> Dictionary[StringName, float]:
	var typed: Dictionary[StringName, float] = {}
	typed.assign(shapes)
	return typed
