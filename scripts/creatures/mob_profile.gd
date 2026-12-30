class_name MobProfile
extends Resource
## How an animal or enemy that cannot be befriended behaves. MobBrain reads it, so
## balancing one never means changing code.

enum Kind { WILDLIFE, ENEMY, HAZARD, GUARDIAN }

enum Tactic {
	GRAZE,    ## Feeds in a group and runs from anything that comes too close.
	CHARGE,   ## Warns once, then runs its enemy down.
	PACK,     ## Surrounds its enemy, a few at a time, and regroups when losing.
	STARTLE,  ## Harmless until it is hurt or trodden on. Then it lashes out and runs.
	GUARD,    ## Stays by its post and only fights whoever lingers there.
	AMBUSH,   ## Unseen until it strikes, and gone again after.
	STORM,    ## Keeps its distance and shoots.
	SWARM,    ## Darts in, stings and darts out.
	CREEP,    ## Slow. Fouls the ground it crosses, and divides when it bursts.
}

enum Aggression {
	PASSIVE,        ## Keeps out of the way.
	DEFENSIVE,      ## Only fights back.
	TERRITORIAL,    ## Fights whoever comes and stays too close, after a warning.
	OPPORTUNISTIC,  ## Picks on the hurt, the fleeing, and whoever is out after dark.
	AGGRESSIVE,     ## Hunts whoever it notices nearby.
	APEX,           ## As above, and far too strong for most. It announces itself.
}

@export var kind: Kind = Kind.ENEMY
@export var tactic: Tactic = Tactic.GRAZE
@export var aggression: Aggression = Aggression.PASSIVE
@export var fewest: int = 1
@export var most: int = 1
## How far away it notices someone.
@export var sight: float = 12.0
## How close someone may come before it minds. Running doubles this.
@export var patience: float = 6.0
## Half the width of its view, in degrees.
@export var view: float = 80.0
## Multiplies how far it hears steps.
@export var hearing: float = 1.0
## How far from home it follows someone.
@export var pursuit: float = 28.0
## Never met below this level, so never close to where a journey starts.
@export var least_level: int = 1
## The kind that makes up the rest of its group, if not its own.
@export var company: StringName = &""
## Leaves a fight below this share of its health.
@export_range(0.0, 1.0, 0.01) var retreat_share: float = 0.0
## Only lives where stone or ore is near.
@export var needs_rock: bool = false
@export var can_fly: bool = false
@export var fears_light: bool = false
