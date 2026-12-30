class_name PhysicsLayers
extends RefCounted
## Collision layer bits. Names are in Project Settings > Layer Names.

const WORLD: int = 1
const PLAYER: int = 2
const PROPS: int = 4
const CREATURES: int = 8
const STRUCTURES: int = 16

const SOLID: int = WORLD | PROPS | STRUCTURES
