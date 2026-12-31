class_name AbilityDefinition
extends Resource
## One attack or skill, usable by creatures and by staffs.

enum Kind {
	STRIKE,      ## Hits one target in reach.
	PROJECTILE,  ## Flies until it hits something.
	BURST,       ## Hits every enemy around the user.
	MEND,        ## Heals the user and nearby allies.
	DASH,        ## Rushes `reach` metres ahead and hits everyone on the way.
	CONE,        ## A breath that hits everyone in front, up to `reach` away.
	VOLLEY,      ## `count` projectiles in a fan.
	WARD,        ## A shield on the user that soaks up damage for `seconds`.
	ZONE,        ## Leaves the ground where the target stands harmful for `seconds`.
}

## How a body carries it out. StrikePose shows it.
enum Motion {
	BITE,     ## Head first, jaws open.
	CLAW,     ## Rears a little and swipes with one paw, a different one each time.
	RAM,      ## Head down, then up through the target.
	PECK,     ## Wings out, beak or talons first.
	PUNCH,    ## One arm, right down.
	LASH,     ## Whips round with the tail.
	STAMP,    ## Rears up and comes down, or both fists at once.
	POUNCE,   ## Crouches, then leaps.
	CHARGE,   ## Paws the ground, then runs with its head down.
	SPIT,     ## Throws the head, and something with it.
	BREATHE,  ## Fills its chest and lets go.
	CALL,     ## Head up, for howls, wards and mending.
}

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var element: Elements.Id = Elements.Id.NONE
## The part of its power that is plain force. The elements decide only about the rest.
@export_range(0.0, 1.0, 0.01) var physical_share: float = 0.0
## Surroundings that strengthen its elemental part, one of Surroundings.ALL, and by how much.
@export var favoured_in: StringName
@export_range(0.0, 1.0, 0.01) var favour_bonus: float = 0.0
@export var kind: Kind = Kind.STRIKE
@export var motion: Motion = Motion.BITE
@export var power: float = 10.0
@export var cooldown: float = 2.0
@export var reach: float = 2.0
## Metres per second of a shot, or of the body in a dash.
@export var projectile_speed: float = 18.0
@export var radius: float = 3.5
## Delay before it takes effect, so that it can be seen coming.
@export var wind_up: float = 0.3
## Seconds after it in which the user can do nothing else. This is when to hit back.
@export var recovery: float = 0.4
@export var count: int = 1
@export var seconds: float = 0.0
## Chance to leave the status of its element behind on whoever it hits.
@export_range(0.0, 1.0, 0.01) var status_chance: float = 0.0
