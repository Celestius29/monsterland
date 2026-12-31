class_name Harvesting
extends RefCounted
## Working on trees, rocks and ground: progress, tool rules and what it yields.

signal progress_changed(share: float)

const DIG_RADIUS: float = 1.15
const RAISE_RADIUS: float = 0.95
const RAISE_COST: int = 2
## For work that is no stroke with a tool: seconds from one blow to the next, and into each
## until it lands.
const BEAT: float = 0.62
const CONTACT: float = 0.29
## How much faster work goes in creative worlds.
const CREATIVE_SPEED: float = 8.0

var context: GameContext

var _work_key: String = ""
var _work_done: float = 0.0
## Seconds from one blow to the next with this tool, and until it bites.
var _beat: float = BEAT
var _contact: float = CONTACT
var _beat_time: float = BEAT
var _has_struck: bool = true


## Empty if the item can harvest the prop, otherwise the reason.
static func get_obstacle(prop: PropDefinition, item: ItemDefinition) -> String:
	if prop.is_picked:
		return "Picked clean. It will bear again in a few days."
	if not prop.is_harvestable():
		return "Nothing to gather"
	if prop.required_tier > 0 and (not item or item.tool != prop.preferred_tool or item.tier < prop.required_tier):
		return "Needs a better %s" % prop.preferred_tool if item and item.tool == prop.preferred_tool \
				else "Needs a %s" % prop.preferred_tool
	return ""


static func get_work_speed(tool: StringName, item: ItemDefinition) -> float:
	return item.work_speed if item and not tool.is_empty() and item.tool == tool else 1.0


## How the body moves for this, once per beat.
func make_action(target: TargetFinder.Target, item: ItemDefinition) -> PersonAction:
	var prop := target.get_prop()
	var stroke := get_stroke(prop.definition if prop else null, item)
	if stroke:
		return stroke.make_action()
	var action := PersonAction.new()
	action.clip = &"Punch_Cross"
	action.beats = [Vector2(0.0, 0.05), Vector2(CONTACT, 0.24), Vector2(BEAT, 0.75)]
	action.fade_in = 0.10
	return action


## How this is worked with both hands, or null for a plain blow.
static func get_stroke(prop: PropDefinition, item: ItemDefinition) -> WorkStroke:
	match item.tool if item else &"":
		&"shovel":
			return WorkStroke.get_stroke(&"dig")
		&"pickaxe":
			return WorkStroke.get_stroke(&"mine")
		&"axe":
			return WorkStroke.get_stroke(&"chop")
	return WorkStroke.get_stroke(&"pick") if prop and prop.preferred_tool.is_empty() else null


## Works for one tick. Returns true at the start of each blow, so the body can swing. The
## work itself is done when the tool lands.
func work(target: TargetFinder.Target, item: ItemDefinition, delta: float) -> bool:
	var prop := target.get_prop()
	var needed: float
	var speed: float
	var key: String
	var material := TerrainMaterial.Id.DIRT
	if prop:
		if not get_obstacle(prop.definition, item).is_empty():
			stop()
			return false
		needed = prop.definition.hardness
		speed = get_work_speed(prop.definition.preferred_tool, item)
		key = "prop%d" % prop.id
	elif target.is_ground():
		material = context.world.material_at(target.point - target.normal * 0.4)
		needed = TerrainMaterial.HARDNESS[material]
		speed = get_work_speed(TerrainMaterial.preferred_tool(material), item)
		key = "ground%s" % Vector3i(target.point.round())
	else:
		stop()
		return false
	if key != _work_key:
		stop()
		_work_key = key
		var stroke := get_stroke(prop.definition if prop else null, item)
		_beat = stroke.length if stroke else BEAT
		_contact = stroke.contact if stroke else CONTACT
		_beat_time = _beat
	_beat_time += delta
	var is_strike := _beat_time >= _beat and _has_struck
	if is_strike:
		_beat_time = 0.0
		_has_struck = false
	if _has_struck or _beat_time < _contact:
		return is_strike
	_has_struck = true
	_work_done += speed * _beat * (1.0 + context.player.nourishment.get_strength(Nourishment.Boost.GATHERING))
	if context.is_creative:
		_work_done += speed * _beat * (CREATIVE_SPEED - 1.0)
	progress_changed.emit(clampf(_work_done / needed, 0.0, 1.0))
	_show_strike(target, prop, material)
	if _work_done >= needed:
		stop()
		if prop:
			_finish_prop(prop)
		else:
			_finish_dig(target)
	return is_strike


func stop() -> void:
	if _work_key.is_empty():
		return
	_work_key = ""
	_work_done = 0.0
	_beat_time = _beat
	_has_struck = true
	progress_changed.emit(0.0)


## Adds ground where the player points. Returns whether it worked.
func raise(target: TargetFinder.Target, item: ItemDefinition) -> bool:
	var center := target.point + target.normal * 0.25
	var feet := context.player.controller.global_position
	if not target.is_ground() or not target.is_in_reach:
		return false
	if center.distance_to(feet + Vector3.UP * 0.9) < RAISE_RADIUS + 0.75:
		context.post("Too close to your feet.")
		return false
	if context.world.is_protected(center, RAISE_RADIUS):
		context.post("Something is growing here.")
		return false
	if not context.player.inventory.remove(item.id, RAISE_COST):
		context.post("Needs %d %s." % [RAISE_COST, item.display_name.to_lower()])
		return false
	var material := TerrainMaterial.Id.ROCK if item.id == &"stone" else TerrainMaterial.Id.DIRT
	context.world.raise(center, RAISE_RADIUS, material)
	context.play(&"dig", center)
	return true


func _show_strike(target: TargetFinder.Target, prop: PlacedProp, material: int) -> void:
	var sound: StringName = &"dig"
	var color := Color(0.30, 0.22, 0.14)
	if prop:
		var tool := prop.definition.preferred_tool
		sound = &"chop" if tool == &"axe" else (&"mine" if tool == &"pickaxe" else &"rustle")
		color = Color(0.45, 0.33, 0.2) if tool == &"axe" else (Color(0.5, 0.5, 0.5) if tool == &"pickaxe" else Color(0.3, 0.45, 0.15))
	elif TerrainMaterial.preferred_tool(material) == &"pickaxe":
		sound = &"mine"
		color = Color(0.5, 0.5, 0.5)
	context.play(sound, target.point, 1.0, -3.0)
	context.effects.burst(target.point, color, 8, 2.2, false)


func _finish_prop(prop: PlacedProp) -> void:
	var definition := prop.definition
	var middle := prop.transform.origin + Vector3.UP * minf(definition.collision_height * 0.4, 1.4)
	if definition.collision_height > 3.0:
		_fell(prop)
		context.play(&"tree_fall", middle)
	elif definition.preferred_tool == &"pickaxe":
		context.play(&"rock_break", middle)
		context.effects.burst(middle, Color(0.5, 0.49, 0.47), 30, 3.5, false)
	context.world.remove_prop(prop)
	for item: StringName in definition.drops:
		context.player.collect(item, definition.drops[item])
	context.player.progress.gain_experience(ceili(definition.hardness * 1.5))


func _finish_dig(target: TargetFinder.Target) -> void:
	var center := target.point - target.normal * 0.35
	if context.world.is_protected(center, DIG_RADIUS):
		context.post("Clear what stands here first." if center.y > 5.0 else "The rock below will not give.")
		return
	var result := context.world.dig(center, DIG_RADIUS)
	var volume: float = result["volume"]
	if volume > 0.05:
		context.player.collect(TerrainMaterial.DROPS[result["material"]], clampi(roundi(volume * 0.6), 1, 4))


## Leaves a copy of the tree toppling over in place of the one that was cut.
func _fell(prop: PlacedProp) -> void:
	var variant := context.world.library.get_variant(prop.definition.id, prop.variant)
	var pivot := Node3D.new()
	var tree := MeshInstance3D.new()
	tree.mesh = variant.mesh
	tree.transform = Transform3D(prop.transform.basis, Vector3.ZERO) * variant.local
	pivot.add_child(tree)
	context.effects.add_child(pivot)
	pivot.global_position = prop.transform.origin
	var away := prop.transform.origin - context.player.controller.global_position
	away.y = 0.0
	var axis := Vector3.UP.cross(away.normalized())
	if axis.is_zero_approx():
		axis = Vector3.RIGHT
	var tween := pivot.create_tween()
	tween.tween_property(pivot, "quaternion", Quaternion(axis.normalized(), PI * 0.48), 1.5) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.7)
	tween.tween_property(pivot, "position:y", -2.5, 0.8).as_relative().set_ease(Tween.EASE_IN)
	tween.tween_callback(pivot.queue_free)
