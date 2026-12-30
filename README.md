# MONSTERLAND

A single-player adventure in a realistic, endless wilderness: gather, dig, build a home, befriend
creatures, raise and evolve them, and face the Hollow Warden. Made with Godot 4.8 and GDScript.

## Play

Open the folder in Godot 4.8 and press F5, or run:

```
Godot_v4.8-stable_win64.exe --path <this folder>
```

The first start takes longer, because Godot has to import the assets.

| Key | Action |
| --- | --- |
| W A S D, Shift, Space | Move, sprint, jump or swim up |
| Left click | Strike, gather, dig, build |
| Right click | Eat, feed a creature, throw a bond charm, raise ground |
| 1 to 8 | Choose from the bar |
| E | Use a hearth, workbench, nest or the altar |
| Tab / B | Bag and crafting / companions |
| F, Q, C, G | Call a companion, send it to attack, use its strongest skill, stay or follow |
| R / X | Turn / take down a building piece |
| V, wheel | First or third person, zoom |
| Esc | Pause, settings, save and leave |

The game saves every two minutes and when you leave. Worlds are in
`%APPDATA%\Godot\app_userdata\MONSTERLAND\worlds`.

## How it is put together

| Folder | Contents |
| --- | --- |
| `scripts/core` | `Main` switches between menu and `Game`. `Game` creates every system and connects them through a `GameContext`, so there are no singletons |
| `scripts/world` | Seeded generator, density chunks, Surface Nets mesher, streaming, distant scenery, day and night, chunk saves |
| `scripts/creatures` | Species (`CreatureDefinition`) apart from individuals (`CreatureState`), brains, procedural animation, spawning, companions, the Warden |
| `scripts/combat` | Combatants, abilities, elements, projectiles, effects |
| `scripts/inventory`, `scripts/building` | Bag, crafting, snapping building pieces, settlement comfort |
| `scripts/player`, `scripts/progression`, `scripts/ui`, `scripts/audio` | Player, levels and objectives, screens, sound |
| `data` | Every item, piece, creature, ability, biome, plant and objective as an editable resource |
| `tools` | Python generators for models, textures and sounds |

`scenes/world/Greybox.tscn` is the original movement test area.

## Tests

```
sh tools/run_tests.sh <Godot console executable> <folder for logs>
```

This runs three suites headless in ten parallel processes: rules and data, movement and camera, and
the full game played through simulated input. Add `-- --only=<text>` to a test scene to run single
tests.

See [CREDITS.md](CREDITS.md) for asset sources.
