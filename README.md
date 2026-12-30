![A timber house, a campfire, the traveller and a fox-like Cindlet, under the title Monsterland](docs/images/banner.jpg)

# Monsterland

A single-player adventure for Windows, set in an endless wilderness. Gather, dig and build a home.
Win the trust of wild creatures, raise them, and face the Hollow Warden together.

Made with Godot 4.8 and GDScript. Every picture on this page is from the game itself.

**[Play it](#play) · [Controls](#controls) · [Creatures](#creatures) · [How it is built](#how-it-is-built)**

![The traveller and a Pyremane fight the Hollow Warden in a snowy stone circle](docs/images/warden_fight.webp)

## What you can do

| | |
| --- | --- |
| ![Seven creatures in a clearing](docs/images/creatures.jpg) | **Befriend creatures.** Feed them until they trust you, or wear them down and throw a bond charm. They follow, fight, evolve and raise young that inherit their traits. |
| ![A house and campfire at night](docs/images/night.jpg) | **Make a home.** Snap together floors, walls, roofs and stairs. A comfortable home heals you faster, and its lights keep wisps away. |
| ![A see-through wall showing where it will be built](docs/images/building.jpg) | **Shape the land.** Dig into any hillside or raise the ground. The world remembers every change. |
| ![The bag and crafting screen](docs/images/crafting.jpg) | **Craft.** Start with a club and work up to iron tools and a staff that throws light. |
| ![The Hollow Warden and a Pyremane](docs/images/warden.jpg) | **Wake the Warden.** Carry five lumen shards to the shrine for a fight in three phases. |

## One world, six climates

Each world grows from a seed, so the same seed always gives the same land.

| | | |
| --- | --- | --- |
| ![Green riverbank](docs/images/biome_meadow.jpg)<br>Greenvale Meadow | ![Dense broadleaf forest](docs/images/biome_elderwood.jpg)<br>Elderwood | ![Pines beside a snowy ridge](docs/images/biome_redpine_highlands.jpg)<br>Redpine Highlands |
| ![Snowfield above a river](docs/images/biome_frostfell.jpg)<br>Frostfell | ![Sandy slope with cacti](docs/images/biome_dunes.jpg)<br>Sunscorch Dunes | ![Golden grass above a lake](docs/images/biome_savanna.jpg)<br>Amber Savanna |

## Creatures

| Young | Grown | Species | Element | Nature |
| --- | --- | --- | --- | --- |
| <img src="assets/textures/icons/creatures/cindlet.png" width="96" alt="Cindlet"> | <img src="assets/textures/icons/creatures/pyremane.png" width="96" alt="Pyremane"> | **Cindlet** becomes **Pyremane** at level 12 | Ember | A kit with a coal-bright mane. It naps in old campfires and wakes hungry. |
| <img src="assets/textures/icons/creatures/mossling.png" width="96" alt="Mossling"> | <img src="assets/textures/icons/creatures/bramblehart.png" width="96" alt="Bramblehart"> | **Mossling** becomes **Bramblehart** at level 11 | Verdant | Slow, round and half garden. Birds nest on the older ones. |
| <img src="assets/textures/icons/creatures/rillet.png" width="96" alt="Rillet"> | <img src="assets/textures/icons/creatures/torrusk.png" width="96" alt="Torrusk"> | **Rillet** becomes **Torrusk** at level 12 | Tide | Never far from water, and never quite dry. Collects smooth stones. |
| <img src="assets/textures/icons/creatures/zephkin.png" width="96" alt="Zephkin"> | <img src="assets/textures/icons/creatures/galecrest.png" width="96" alt="Galecrest"> | **Zephkin** becomes **Galecrest** at level 11 | Gale | Runs before it flies, and argues with the wind. |
| <img src="assets/textures/icons/creatures/pebblit.png" width="96" alt="Pebblit"> | <img src="assets/textures/icons/creatures/cragback.png" width="96" alt="Cragback"> | **Pebblit** becomes **Cragback** at level 13 | Stone | Eats gravel for its plates. Rolls downhill for fun. |
| <img src="assets/textures/icons/creatures/frostuft.png" width="96" alt="Frostuft"> | <img src="assets/textures/icons/creatures/rimehorn.png" width="96" alt="Rimehorn"> | **Frostuft** becomes **Rimehorn** at level 12 | Frost | Its breath leaves flowers of ice on the ground. |

![The companion screen, with stats, inherited traits and skills](docs/images/companions.jpg)

Two more to watch for: **Gloamwisps** come out after dark, and **the Hollow Warden** waits at the shrine: "It was set here to guard something. It has forgotten what."

## Play

**[Download Monsterland for Windows](https://github.com/Celestius29/monsterland/releases/latest)** (154 MB, 64-bit)

1. Under **Assets**, choose the file ending in `windows.zip`.
2. Extract it, then open `Monsterland.exe`. There is nothing to install.
3. If Windows says "Windows protected your PC", choose **More info**, then **Run anyway**. It appears
   because the game is not signed with a paid certificate.

The game was made and tested on Windows 11 with an RTX 5070 laptop graphics card, where it usually
runs at 115 to 145 frames a second. On a slower computer, choose **Settings > Graphics > Fast**.

## Controls

These are the starting keys. Change any of them, except Esc, under **Settings > Controls**, along with mouse
sensitivity. **Settings > Sound** has separate volumes for music, nature and effects.

| Key | Action |
| --- | --- |
| W A S D, Shift, Space | Move, sprint, jump or swim up |
| Left click | Strike, gather, dig, build |
| Right click | Eat, feed a creature, throw a bond charm, raise ground |
| 1 to 8 | Choose from the bar |
| E | Use a hearth, workbench, nest or the altar |
| Tab, B | Bag and crafting, companions |
| F, Q, C, G | Call a companion, send it to attack, use its strongest skill, stay or follow |
| R, X | Turn or take down a building piece |
| V, mouse wheel | First or third person, zoom |
| Esc | Pause, settings, save and leave |

The game saves every two minutes and when you leave. Worlds are kept in
`%APPDATA%\Godot\app_userdata\MONSTERLAND\worlds`.

## What is next

- Co-op for two to four players, with one player hosting.
- Balancing. Difficulty and levelling are first guesses and need more play.
- Not there yet: gamepad support, and buildings that need support.

## How it is built

<details>
<summary>Folders and systems</summary>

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

</details>

<details>
<summary>Running from source and building the download</summary>

1. Get [Godot 4.8](https://godotengine.org/download/windows/), the standard version.
2. Clone this repository. In Godot, choose **Import** and pick `project.godot`. The first import takes a while.
3. Press **F5** to play.

To build the Windows zip, install the export templates (**Editor > Manage Export Templates**), then run
this from Git Bash with Python installed. The zip lands in `build/`.

```
sh tools/build_windows.sh <Godot console executable>
```

</details>

<details>
<summary>Running the tests</summary>

```
sh tools/run_tests.sh <Godot console executable> <folder for logs>
```

This runs three suites without a window, in ten parallel processes: rules and data, movement and
camera, and the full game played through simulated input. Add `-- --only=<text>` to a test scene to
run single tests.

</details>

Nature scans are from [Poly Haven](https://polyhaven.com). The creatures, tools, building models,
sounds and music were made for this game. See [CREDITS.md](CREDITS.md) for the full list.
