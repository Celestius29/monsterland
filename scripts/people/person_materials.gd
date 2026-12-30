class_name PersonMaterials
extends RefCounted
## Makes and colours the materials of people. Every person has their own, because each
## has their own skin, dyes and scars.

const TEXTURES: String = "res://assets/textures/people/%s"


static func make(model: String, frame: StringName, part: LookPart) -> ShaderMaterial:
	match model:
		"body":
			var skin := WorldMaterials.make_shader_material("person_skin")
			skin.set_shader_parameter(&"young_normal", _load("skin_%s_young_normal.jpg" % frame))
			skin.set_shader_parameter(&"old_normal", _load("skin_%s_old_normal.jpg" % frame))
			skin.set_shader_parameter(&"zones", _load("face_zones.png"))
			skin.set_shader_parameter(&"scars", _load("face_scars.png"))
			skin.set_shader_parameter(&"markings", _load("face_markings.png"))
			return skin
		"eyes":
			var eye := WorldMaterials.make_shader_material("person_eye")
			eye.set_shader_parameter(&"picture", _load("eyes.jpg"))
			return eye
		"teeth", "tongue":
			var mouth := WorldMaterials.make_shader_material("person_mouth")
			mouth.set_shader_parameter(&"picture", _load(model + ".jpg"))
			return mouth
		"lashes":
			return _make_hair(model, 0.3)
	if part.slot in [LookPart.Slot.HAIR, LookPart.Slot.BEARD, LookPart.Slot.BROWS]:
		return _make_hair(model, part.cut)
	return _make_cloth(model, part)


static func colour_skin(skin: ShaderMaterial, look: Appearance) -> void:
	var tone: Dictionary = Appearance.TONES[look.tone]
	skin.set_shader_parameter(&"young", _load("skin_%s_%s_young.jpg" % [look.frame, tone["kin"]]))
	skin.set_shader_parameter(&"old", _load("skin_%s_%s_old.jpg" % [look.frame, tone["kin"]]))
	var tint: Color = tone["tint"]
	skin.set_shader_parameter(&"tone", Vector3(tint.r, tint.g, tint.b))
	skin.set_shader_parameter(&"age", clampf(look.age, 0.0, 1.0))
	skin.set_shader_parameter(&"hair_color", look.hair_color)
	skin.set_shader_parameter(&"stubble", look.stubble)
	var hair := look.get_part(LookPart.Slot.HAIR)
	skin.set_shader_parameter(&"scalp", hair.scalp if hair else 0.35)
	skin.set_shader_parameter(&"freckles", look.freckles)
	skin.set_shader_parameter(&"lip_color", look.lip_color)
	skin.set_shader_parameter(&"lip_strength", look.lip_strength)
	var scar := Vector3.ZERO
	if look.scar > 0:
		scar[look.scar - 1] = 1.0
	skin.set_shader_parameter(&"scar", scar)
	var marking := Vector4.ZERO
	if look.marking > 0:
		marking[look.marking - 1] = 1.0
	skin.set_shader_parameter(&"marking", marking)
	skin.set_shader_parameter(&"marking_color", look.marking_color)


static func colour_part(material: ShaderMaterial, part: LookPart, look: Appearance) -> void:
	match part.slot:
		LookPart.Slot.HAIR, LookPart.Slot.BROWS, LookPart.Slot.BEARD:
			var color := look.beard_color if part.slot == LookPart.Slot.BEARD else look.hair_color
			if part.slot == LookPart.Slot.BROWS:
				color = color.darkened(0.25)
			material.set_shader_parameter(&"color", color)
			material.set_shader_parameter(&"tips", color.lightened(0.10))
		_:
			material.set_shader_parameter(&"color", look.dyes.get(part.slot, part.color))


static func _make_hair(model: String, cut: float) -> ShaderMaterial:
	var is_fine := model == "lashes" or model.begins_with("brow_")
	var hair := WorldMaterials.make_shader_material("person_lash" if is_fine else "person_hair")
	hair.set_shader_parameter(&"strands", _load(model + ".png"))
	if not is_fine:
		hair.set_shader_parameter(&"cut", cut)
	if model == "lashes":
		hair.set_shader_parameter(&"color", Color(0.02, 0.015, 0.012))
	return hair


static func _make_cloth(model: String, part: LookPart) -> ShaderMaterial:
	var cloth := WorldMaterials.make_shader_material("person_cloth")
	if ResourceLoader.exists(TEXTURES % (model + ".jpg")):
		cloth.set_shader_parameter(&"folds", _load(model + ".jpg"))
		cloth.set_shader_parameter(&"folds_normal", _load(model + "_normal.jpg"))
	else:
		cloth.set_shader_parameter(&"folds", _load("creases.jpg"))
		cloth.set_shader_parameter(&"folds_normal", _load("creases_normal.jpg"))
	cloth.set_shader_parameter(&"fold_strength", part.fold_strength)
	cloth.set_shader_parameter(&"weave", _load("fabric_%s.jpg" % part.fabric))
	cloth.set_shader_parameter(&"weave_normal", _load("fabric_%s_normal.jpg" % part.fabric))
	cloth.set_shader_parameter(&"weave_scale", part.weave_scale)
	cloth.set_shader_parameter(&"roughness", part.roughness)
	cloth.set_shader_parameter(&"sheen", part.sheen)
	return cloth


## Makes the straps ("trim") or buckles ("metal") of a garment.
static func make_fitting(surface: String, part: LookPart) -> ShaderMaterial:
	var fitting := WorldMaterials.make_shader_material("person_cloth")
	fitting.set_shader_parameter(&"weave", _load("fabric_leather.jpg"))
	fitting.set_shader_parameter(&"weave_normal", _load("fabric_leather_normal.jpg"))
	fitting.set_shader_parameter(&"fold_strength", 0.0)
	fitting.set_shader_parameter(&"weave_scale", 5.0)
	var is_metal := surface == "metal"
	fitting.set_shader_parameter(&"color", part.metal if is_metal else part.trim)
	fitting.set_shader_parameter(&"roughness", 0.38 if is_metal else 0.6)
	fitting.set_shader_parameter(&"metallic", 0.95 if is_metal else 0.0)
	return fitting


static func _load(file: String) -> Texture2D:
	return load(TEXTURES % file)
