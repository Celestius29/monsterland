class_name PhysicsLayers
extends RefCounted
## Collision layer bits. Names are in Project Settings > Layer Names.

const WORLD: int = 1
const PLAYER: int = 2
const PROPS: int = 4
const CREATURES: int = 8
const STRUCTURES: int = 16
## Low plants. They can be pointed at, but nothing bumps into them.
const PLANTS: int = 32

const SOLID: int = WORLD | PROPS | STRUCTURES
