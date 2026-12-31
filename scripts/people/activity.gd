class_name Activity
extends RefCounted
## The things people do at a spot, and how that looks.

## Clip, the stretch of it to repeat, and what is in the hand. `rise` lifts the body off
## the ground, onto a bed.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"stand": {}, &"look": {"clip": &"Idle_FoldArms", "from": 0.2, "to": 2.6},
	&"talk": {"clip": &"Idle_Talking", "from": 0.1, "to": 2.4},
	&"sit": {"clip": &"Sitting_Idle", "from": 0.0, "to": 1.6, "is_whole": true},
	&"sit_talk": {"clip": &"Sitting_Talking", "from": 0.0, "to": 2.0, "is_whole": true},
	&"eat": {"clip": &"Sitting_Idle", "from": 0.0, "to": 1.6, "is_whole": true, "bites": true},
	&"sleep": {"clip": &"LayToIdle", "from": 0.02, "is_whole": true, "rise": 0.56, "is_asleep": true},
	&"hammer": {"clip": &"Sword_Idle", "from": 0.4, "stroke": &"forge", "item": &"stone_hammer", "sound": &"anvil", "beat": 0.67},
	&"mend": {"clip": &"Fixing_Kneeling", "from": 0.2, "to": 3.0, "is_whole": true},
	&"harvest": {"clip": &"Farm_Harvest", "from": 0.1, "to": 2.2, "is_whole": true},
	&"plant": {"clip": &"Farm_PlantSeed", "from": 0.1, "to": 2.2, "is_whole": true},
	&"water": {"clip": &"Farm_Watering", "from": 0.1, "to": 2.4},
	&"cook": {"clip": &"Interact", "from": 0.35, "to": 1.15},
	&"arrange": {"clip": &"PickUp_Table", "from": 0.05, "to": 1.0},
}


static func make_action(kind: StringName) -> PersonAction:
	var how := KINDS[kind]
	if not how.has("clip"):
		return null
	var action := PersonAction.hold(how["clip"], how["from"], how.get("to", -1.0))
	action.is_whole = how.get("is_whole", false)
	if how.has("stroke"):
		action.stroke = WorkStroke.get_stroke(how["stroke"])
		action.is_looped = true
	action.fade_in = 0.35
	action.fade_out = 0.35
	return action
