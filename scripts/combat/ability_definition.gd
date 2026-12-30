class_name AbilityDefinition
extends Resource
## One attack or skill, usable by creatures and by staffs.

enum Kind {
	STRIKE,      ## Hits one target in reach.
	PROJECTILE,  ## Flies until it hits something.
	BURST,       ## Hits every enemy around the user.
	MEND,        ## Heals the user and nearby allies.
}

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var element: Elements.Id = Elements.Id.NONE
@export var kind: Kind = Kind.STRIKE
@export var power: float = 10.0
@export var cooldown: float = 2.0
@export var reach: float = 2.0
@export var projectile_speed: float = 18.0
@export var radius: float = 3.5
## Delay before it takes effect, so that it can be seen coming.
@export var wind_up: float = 0.3
