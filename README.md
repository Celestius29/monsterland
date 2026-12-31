![The traveller, a Cindlet and a grown Pyremane above a misty lake, under the title Monsterland](docs/images/banner.jpg)

# Monsterland

A single-player adventure for Windows, set in an endless wilderness. Gather, dig and build a home.
Win the trust of wild creatures, raise them, and face the Hollow Warden together.

Made with Godot 4.8 and GDScript. Every picture on this page is from the game itself.

> **The game is growing.** The pictures show the version in development, and some are older than its newest
> parts: the traveller, the hamlet, brooks and the furnace are not pictured yet. The Windows download is still
> 0.6.0, from before all of this. To play the new version today, [run it from source](#run-from-source).

**[Play it](#play) · [Controls](#controls) · [Creatures](#creatures) · [Wild neighbours](#wild-neighbours) · [Roadmap](#roadmap) · [How it is built](#how-it-is-built)**

![The traveller and a Pyremane fight the Hollow Warden in a snowy stone circle](docs/images/warden_fight.webp)

## What you can do

| | |
| --- | --- |
| | **Begin at a campfire.** Make your traveller, meet Maren the keeper, and choose Cindlet, Mossling or Rillet. Short lessons show you the rest. You can put them off, skip them, or read them again. |
| ![Young creatures in a clearing](docs/images/creatures.jpg) | **Befriend creatures.** Feed them until they trust you, or wear them down and throw a bond charm. They follow, fight, evolve and raise young that inherit their traits. |
| ![A house and campfire at night](docs/images/night.jpg) | **Make a home.** Snap together floors, walls, roofs and stairs. A comfortable home heals you faster, and its lights keep wisps away. |
| ![A see-through wall showing where it will be built](docs/images/building.jpg) | **Shape the land.** Dig into any hillside or raise the ground. The world remembers every change. |
| ![The bag and crafting screen](docs/images/crafting.jpg) | **Craft.** Start with a club and work up to iron tools and a staff that throws light. Dig coal or char wood, make torches, and feed a furnace that goes on working while you are away. |
| | **Or just build.** Switch on **Creative world** when you make a new one: fly, take any item, and nothing can hurt you. |
| | **Cook.** Pick what grows in each climate and watch the pan. A good dish lifts you, or a companion, for a while. You never go hungry. |
| | **Fight with weight.** Blades, daggers, axes, hammers, staffs, bows and fists each move in their own way, and a blow lands where the weapon does. Roll, guard, or parry at the last moment. |
| | **Visit Greenvale Hamlet.** Its people sleep, work, eat and talk by the hour. Trade with them and take on their tasks. |
| ![The Hollow Warden throws bolts of violet light](docs/images/warden.jpg) | **Wake the Warden.** Carry five lumen shards to the shrine for a fight in three phases. |

## One world, six climates

Each world grows from a seed, so the same seed always gives the same land.

| | | |
| --- | --- | --- |
| ![Birches in long grass by a lake](docs/images/biome_meadow.jpg)<br>Greenvale Meadow | ![Oaks at the edge of a sandy shore](docs/images/biome_elderwood.jpg)<br>Elderwood | ![Firs and tall pines](docs/images/biome_redpine_highlands.jpg)<br>Redpine Highlands |
| ![Snow above a still lake with firs](docs/images/biome_frostfell.jpg)<br>Frostfell | ![Dunes around a blue lagoon](docs/images/biome_dunes.jpg)<br>Sunscorch Dunes | ![Evening light on a savanna lake](docs/images/biome_savanna.jpg)<br>Amber Savanna |

## Creatures

![Mossback, Pyremane, Thornkin, Hoarfen and Drifthorn in a pine forest](docs/images/evolved.jpg)

There are nine elements. Seven of them stand on one chart: Ember, Verdant, Tide, Gale, Terra, Frost and
Tempest. It works in both directions separately, so Ember burns Verdant badly, while Verdant's own power does nothing to Ember.
At its best an attack's elemental damage doubles. At its worst it does nothing, and only the blow itself
counts. Umbral and Astral stand outside the chart.

Some creatures also need your trust before they take their last form. A rare elemental stone lets one evolve
before its level.

| Forms | Family | Element | Nature |
| --- | --- | --- | --- |
| <img src="assets/textures/icons/creatures/cindlet.png" width="84" alt="Cindlet"> <img src="assets/textures/icons/creatures/pyremane.png" width="84" alt="Pyremane"> | **Cindlet** becomes **Pyremane** at level 12 | Ember | A kit with a coal-bright mane. It naps in old campfires and wakes hungry. |
| <img src="assets/textures/icons/creatures/mossling.png" width="84" alt="Mossling"> <img src="assets/textures/icons/creatures/mossback.png" width="84" alt="Mossback"> | **Mossling** becomes **Mossback** at level 11 | Verdant | Slow, round and half garden. Birds nest on the older ones. |
| <img src="assets/textures/icons/creatures/sproutfawn.png" width="84" alt="Sproutfawn"> <img src="assets/textures/icons/creatures/thornkin.png" width="84" alt="Thornkin"> <img src="assets/textures/icons/creatures/bramblehart.png" width="84" alt="Bramblehart"> | **Sproutfawn** becomes **Thornkin** at 14, then **Bramblehart** at 28 | Verdant | Freezes when it hears you. It thinks it looks like a bush. It is nearly right. |
| <img src="assets/textures/icons/creatures/rillet.png" width="84" alt="Rillet"> <img src="assets/textures/icons/creatures/torrusk.png" width="84" alt="Torrusk"> | **Rillet** becomes **Torrusk** at level 12 | Tide | Never far from water, and never quite dry. Collects smooth stones. |
| <img src="assets/textures/icons/creatures/zephkin.png" width="84" alt="Zephkin"> <img src="assets/textures/icons/creatures/galecrest.png" width="84" alt="Galecrest"> | **Zephkin** becomes **Galecrest** at level 11 | Gale | Runs before it flies, and argues with the wind. |
| <img src="assets/textures/icons/creatures/pebblit.png" width="84" alt="Pebblit"> <img src="assets/textures/icons/creatures/cragback.png" width="84" alt="Cragback"> | **Pebblit** becomes **Cragback** at level 13 | Terra | Eats gravel for its plates. Rolls downhill for fun. |
| <img src="assets/textures/icons/creatures/frostuft.png" width="84" alt="Frostuft"> <img src="assets/textures/icons/creatures/hoarfen.png" width="84" alt="Hoarfen"> | **Frostuft** becomes **Hoarfen** at level 12 | Frost | Its breath leaves flowers of ice on the ground. |
| <img src="assets/textures/icons/creatures/snowcalf.png" width="84" alt="Snowcalf"> <img src="assets/textures/icons/creatures/drifthorn.png" width="84" alt="Drifthorn"> <img src="assets/textures/icons/creatures/rimehorn.png" width="84" alt="Rimehorn"> | **Snowcalf** becomes **Drifthorn** at 15, then **Rimehorn** at 28 | Frost | Follows its herd in the furrow they leave in the snow. |
| <img src="assets/textures/icons/creatures/gloamwisp.png" width="84" alt="Gloamwisp"> | **Gloamwisp** | Umbral | What the Warden's light left behind. It comes out after dark. |

![The companion screen, with stats, inherited traits and skills](docs/images/companions.jpg)

These 19 forms are in the game now. The plan is 27 families and 102 forms, so more are on the way.

## Wild neighbours

Not everything wants a friend. These live by their own rules, and you can learn them.

| | | |
| --- | --- | --- |
| ![Razor wolves running through snow](docs/images/wolves.jpg)<br>**Razor Wolves** hunt in packs. Two attack while the others circle. | ![A feral boar in dry grass](docs/images/boar.jpg)<br>**Feral Boars** warn you first. Step back and they let you go. | ![A rock golemlet beside a boulder](docs/images/golemlet.jpg)<br>**Rock Golemlets** guard stone, and mind only those who linger. |
| ![A dark, translucent figure in a forest at dawn](docs/images/wraith.jpg)<br>**Void Wraiths** strike from behind at night. Lamplight hurts them. | ![Three ember wasps above the sand](docs/images/wasps.jpg)<br>**Ember Wasps** dart in, sting and dart away. | ![A mire ooze between trees](docs/images/ooze.jpg)<br>**Mire Oozes** foul the ground, and split in two. |
| ![Sporelings under oaks](docs/images/sporelings.jpg)<br>**Sporelings** are harmless until you run at them. | ![Fallow does and a hare in a meadow](docs/images/deer.jpg)<br>**Deer, hares, grouse, crows and turtles** graze, hide and flee, from wolves as well as from you. | |

And at the shrine waits **the Hollow Warden**: "It was set here to guard something. It has forgotten what."

## Play

**[Download Monsterland for Windows](https://github.com/Celestius29/monsterland/releases/latest)** (154 MB, 64-bit)

1. Under **Assets**, choose the file ending in `windows.zip`.
2. Extract it, then open `Monsterland.exe`. There is nothing to install.
3. If Windows says "Windows protected your PC", choose **More info**, then **Run anyway**. It appears
   because the game is not signed with a paid certificate.

The game is made and tested on Windows 11 with an RTX 5070 laptop graphics card. On 30 December 2026 it ran
there at about 95 frames a second on the Balanced setting and 75 to 85 on Sharp, at 1920 x 1200 in a meadow
full of animals. That was before the new people, land and water, and has not been measured since. On a slower
computer, choose **Settings > Graphics > Fast**.

### Run from source

1. Get [Godot 4.8](https://godotengine.org/download/windows/), the standard version.
2. Clone this repository. In Godot, choose **Import** and pick `project.godot`. The first import takes a while.
3. Press **F5** to play, and choose **New world**. The camp, the hamlet, brooks, coal and the newest land are only
   in new worlds. Older worlds still open, and keep the land they had.

To look at every creature up close, open `scenes/tools/CreatureViewer.tscn` and press **F6**.

## Controls

These are the starting keys. Change any of them, except Esc, under **Settings > Controls**, along with mouse
sensitivity. **Settings > Sound** has separate volumes for music, nature and effects.

| Key | Action |
| --- | --- |
| W A S D, Shift, Space | Move, sprint, jump or swim up. Jump at a ledge and keep pushing forward to climb it |
| Alt, Z | Walk slowly, crouch. Animals notice you later |
| Left click | Strike, gather, dig, build. Hold for a heavy blow, or to draw a bow |
| Right click | Guard with a weapon or tool, or eat, feed a creature, throw a bond charm, raise ground, set down a torch |
| Ctrl | Roll out of the way. At the last moment it gives your breath back, and your next blow hits harder |
| 1 to 8 | Choose from the bar |
| E | Talk, or use a hearth, furnace, workbench, chest, nest or the altar |
| Tab, B | Bag and crafting, companions |
| M, J | Map, journal with goals and lessons |
| F, Q, C, G | Call a companion, send it to attack, use its strongest skill, stay or follow |
| R, X | Turn or take down a building piece |
| V, mouse wheel | First or third person, zoom |
| Space twice | Fly, in creative worlds. Space climbs, Z or Ctrl sinks, Shift is faster |
| Esc | Pause, settings, save and leave |

Stuck somewhere? **Esc > Return to safety** takes you back to where you last rested, with everything you carry.

The game saves every two minutes and when you leave. Worlds are kept in
`%APPDATA%\Godot\app_userdata\MONSTERLAND\worlds`.

## Roadmap

| | |
| --- | --- |
| **Done** | A traveller you design · weapons that each fight their own way · fair enemies with real senses · a mentor, a starter creature and lessons · Greenvale Hamlet, with trade and tasks · cooking on seven kinds of station · recorded sound for every climate, surface and animal · brooks, waterfalls, rivers and seas · a new shape for the land · the element chart · coal, charcoal, torches and the furnace · walking and running recorded from real people, ledges to climb, last-moment dodges and finishing blows · branching evolution, loot by rarity, enemies and wildlife with their own habits |
| **Under way** | 83 more creature forms, each family with a body of its own |
| **Next** | Weather · more villages and travelling traders · bosses beyond the Warden · a creature journal |
| **Later** | Alchemy, scents and paint · farming and free building · temples, dungeons, fishing and riding · the story of the Worldroot · co-op for two to four players |

Difficulty and levelling are first guesses and need more play. There is no gamepad support yet, and
buildings do not need support. [FEATURE_CHECKLIST.md](FEATURE_CHECKLIST.md) has the state of every
feature, and [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) says what changed and what was tested.

## How it is built

<details>
<summary>Folders and systems</summary>

| Folder | Contents |
| --- | --- |
| `scripts/core` | `Main` switches between menu and `Game`. `Game` creates every system and connects them through a `GameContext`, so there are no singletons |
| `scripts/world` | Seeded generator, density chunks, Surface Nets mesher, streaming, distant scenery, day and night, chunk saves |
| `scripts/creatures` | Species (`CreatureDefinition`) apart from individuals (`CreatureState`), brains, mobs and wildlife, evolution, loot, procedural animation, spawning, companions, the Warden |
| `scripts/people`, `scripts/places` | Bodies, faces, clothes and movement; villagers and their days, trade and tasks; camps and hamlets |
| `scripts/combat` | Combatants, abilities, the element chart, status effects, projectiles, effects |
| `scripts/inventory`, `scripts/cooking`, `scripts/building` | Bag, crafting, dishes, snapping building pieces, fires and furnaces, settlement comfort |
| `scripts/player`, `scripts/progression`, `scripts/ui`, `scripts/audio` | Player, levels, objectives and lessons, screens, sound |
| `data` | Every item, recipe, piece, creature, element, ability, biome, plant, person and objective as an editable resource |
| `tools` | Python generators for models and textures, and the script that cuts and mixes the recorded sounds |

`scenes/world/Greybox.tscn` is the original movement test area.

</details>

<details>
<summary>Building the download</summary>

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

This runs eight suites without a window, in 23 parallel processes: rules and data, the camera, how the body moves,
fighting, the opening, creative worlds, whether every screen fits, and the full game played through simulated
input. Add a number at the end to run fewer at once, such as 7 on a laptop that runs on its battery. Add
`-- --only=<text>` to a test scene to run single tests.

</details>

The creatures, tools and building models were made for this game. Nature scans are from
[Poly Haven](https://polyhaven.com), people start from [MakeHuman](http://www.makehumancommunity.org) and walk like the people in the
[CMU motion capture database](http://mocap.cs.cmu.edu), and the
sounds and music are free recordings by many people. See [CREDITS.md](CREDITS.md) for the full list.
