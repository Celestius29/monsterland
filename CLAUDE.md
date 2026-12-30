# MONSTERLAND — Project Instructions

## 1. Project Identity

MONSTERLAND is an original 3D sandbox creature-collection
adventure RPG for Windows PC.

The game combines:
- Exploration of diggable terrain, and construction from snapping pieces.
- Procedurally generated infinite terrain.
- Original collectible creatures.
- Real-time action combat.
- Creature evolution and genetics.
- Crafting and settlement development.
- Cooperative multiplayer in a later milestone.

The game must have its own identity, creature designs,
world lore, mechanics and visual assets.

Do not reproduce copyrighted Pokemon characters,
designs, names, sounds or assets.

## 2. Development Environment

Engine: Godot 4.8 Stable
Language: GDScript
Renderer: Forward+
Platform: Windows 11 x86_64
Development GPU: NVIDIA RTX 5070 8GB
Target resolution: 1920x1080
Initial target: 60 FPS

Use Godot's built-in physics.

Voxel Tools 1.7 GDExtension is an experimental
candidate dependency. Do not install it into the
main branch without a successful compatibility test.

## 3. Design Decisions

Camera:
- Third-person by default.
- Optional first-person.
- Shared movement controller.
- Collision-aware camera.

World:
- Deterministic procedural generation.
- Infinite chunk streaming.
- Digging and raising ground. Building with snapping pieces.
- Persistent world modifications.
- Multiple climate-based biomes.

Combat:
- Real-time player combat.
- Creature companion commands.
- Elemental abilities.
- Enemy AI and boss encounters.

Creatures:
- Original, realistic organic models with fur.
- Data-driven species definitions.
- Individual creature identities.
- Personality and behaviour.
- Hybrid capture mechanics.
- Evolution and genetics.

Survival:
- Adventure RPG.
- No hunger or thirst.
- Health, stamina, equipment and resources.

Multiplayer:
- Designed for future 2-4 player co-op.
- Authoritative host simulation.
- Unique persistent entity IDs.

## 4. Architecture

Use modular systems.

Required modules:

scripts/core/
scripts/player/
scripts/world/
scripts/creatures/
scripts/combat/
scripts/inventory/
scripts/building/
scripts/progression/
scripts/networking/

Use separate scenes for major gameplay entities.

Use custom Resource classes for:
- CreatureDefinition
- BuildPieceDefinition
- PropDefinition
- ItemDefinition
- BiomeDefinition
- AbilityDefinition

Separate species data from individual creature state.

Avoid monolithic scripts.

## 5. Coding Standards

- Use typed GDScript wherever practical.
- Use descriptive class and variable names.
- Keep functions focused.
- Avoid unnecessary singletons.
- Use signals for decoupled communication.
- Use dependency injection where appropriate.
- Avoid circular dependencies.
- Document non-obvious algorithms.
- Handle errors explicitly.
- Keep scene ownership clear.
- Avoid unnecessary dependencies.

Never fabricate APIs.

Verify Godot API methods against the installed
Godot 4.8 documentation.

## 6. Performance

- Avoid one scene node per terrain sample.
- Use chunk-based terrain representation.
- Mesh the density field with Surface Nets on worker threads.
- Prioritise nearby chunks.
- Keep distant creature simulation inexpensive.
- Use instancing for repeated objects.
- Avoid expensive physics calculations.
- Profile before optimising.
- Keep memory usage bounded.

Never access the active scene tree unsafely
from worker threads.

## 7. Development Workflow

Before implementing a feature:

1. Inspect the existing architecture.
2. Identify affected files.
3. Explain the proposed implementation.
4. Identify dependencies.
5. Define acceptance criteria.

After implementation:

1. Run Godot headless validation.
2. Run relevant automated tests.
3. Check runtime errors.
4. Inspect changed files.
5. Report unresolved issues.
6. Update documentation.

Never claim a feature works without testing it.

Never overwrite functioning systems without justification.

Do not implement multiple major milestones
in a single task.

## 8. Git

Use meaningful commits.

Commit only after a feature passes its tests.

Do not commit generated caches, temporary builds,
editor data or local secrets.

Never delete user-created assets.

## 9. Current Development Stage

Stage: Single-player game playable from start to finish

Done: player and camera, realistic streamed world, digging, inventory,
crafting, building, creatures, combat, companions, evolution, breeding,
the Hollow Warden, objectives, menus, audio and saving.

Art direction: realistic, not voxel. CC0 photo-scanned nature, listed in
CREDITS.md, and original models made by the scripts in tools/.

Next milestone:
Cooperative multiplayer with an authoritative host.

## 10. Communication

Act as a senior game-engineering collaborator.

Explain architectural trade-offs.
Identify risky implementation choices.
Prefer maintainable solutions over quick hacks.
Ask before introducing major dependencies.

The priority is a polished, playable game,
not maximum code generation.
