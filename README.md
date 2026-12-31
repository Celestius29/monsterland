![The traveller walks through a misty meadow between a Cindlet and a grown Pyremane, under the title Monsterland](docs/images/banner.jpg)

# Monsterland

A single-player adventure for Windows, set in an endless wilderness. Gather, dig and build a home.
Win the trust of wild creatures, raise them, and face the Hollow Warden together.

Made with Godot 4.8 and GDScript. Every picture on this page is from the game itself.

> **The game is growing.** The pictures show the version in development; only the moving picture of the
> fight below is older. The Windows download is still 0.6.0, which is much older. To play the new version today, [run it from source](#run-from-source).

**[The full guide](docs/Monsterland_Guide.docx)** (Word, 62 pages) pictures every creature, person, place, building
piece and dish in the game.

**[Play it](#play) · [Controls](#controls) · [Creatures](#creatures) · [Wild neighbours](#wild-neighbours) · [Roadmap](#roadmap) · [How it is built](#how-it-is-built)**

![The traveller and a Pyremane fight the Hollow Warden in a snowy stone circle](docs/images/warden_fight.webp)

## What you can do

| | |
| --- | --- |
| ![Maren's camp at night, with a tent, a fire and a Cindlet](docs/images/camp.jpg) | **Begin at a campfire.** Make your traveller, meet Maren the keeper, and choose Cindlet, Mossling or Rillet. Short lessons show you the rest. You can put them off, skip them, or read them again. |
| ![Young creatures in a clearing](docs/images/creatures.jpg) | **Befriend creatures.** Feed them until they trust you, or wear them down and throw a bond charm. They follow, fight, evolve and raise young that inherit their traits. |
| ![The traveller at a lit hearth outside a timber house](docs/images/night.jpg) | **Make a home.** Snap together floors, walls, roofs and stairs. A comfortable home heals you faster, and its lights keep wisps away. |
| ![The traveller holds up a wall beside a small house](docs/images/building.jpg) | **Shape the land.** Dig into any hillside or raise the ground. The world remembers every change. |
| ![The bag and crafting screen](docs/images/crafting.jpg) | **Craft.** Start with a club and work up to iron tools and a staff that throws light. Dig coal or char wood, make torches, and feed a furnace that goes on working while you are away. |
| | **Or just build.** Switch on **Creative world** when you make a new one: fly, take any item, and nothing can hurt you. |
| | **Cook.** Pick what grows in each climate and watch the pan. A good dish lifts you, or a companion, for a while. You never go hungry. |
| | **Fight with weight.** Blades, daggers, axes, hammers, staffs, bows and fists each move in their own way, and a blow lands where the weapon does. Roll, guard, or parry at the last moment. |
| ![Thatched houses around a green, with a path and a fenced field](docs/images/hamlet.jpg) | **Visit Greenvale Hamlet.** Its people sleep, work, eat and talk by the hour. Trade with them and take on their tasks. |
| ![The Hollow Warden raises its fists as bolts of violet light fly past the traveller](docs/images/warden.jpg) | **Wake the Warden.** Carry five lumen shards to the shrine for a fight in three phases. |

## One world, six climates

Each world grows from a seed, so the same seed always gives the same land.

| | | |
| --- | --- | --- |
| ![Long grass, berry bushes and an oak](docs/images/biome_meadow.jpg)<br>Greenvale Meadow | ![Dense oaks above ferns and fallen branches](docs/images/biome_elderwood.jpg)<br>Elderwood | ![Tall pines and a boulder](docs/images/biome_redpine_highlands.jpg)<br>Redpine Highlands |
| ![Snow around a still lake with firs](docs/images/biome_frostfell.jpg)<br>Frostfell | ![A blue river between high dunes](docs/images/biome_dunes.jpg)<br>Sunscorch Dunes | ![A flat-topped tree above a river in dry grass](docs/images/biome_savanna.jpg)<br>Amber Savanna |

Brooks run down from the hills in new worlds, and where the ground drops away they fall.

![A brook falls into its pool between rock walls](docs/images/waterfall.jpg)

## Creatures

![Scorchfang, Emberlynx and Solflarion on the Amber Savanna](docs/images/evolved.jpg)

| | | |
| --- | --- | --- |
| ![Elderbloom, Briarox and Verdantyr in a dark forest](docs/images/wild_verdant.jpg)<br>Elderbloom, Briarox and Verdantyr | ![Leviathide, Brookfin and Marivex in dry grass](docs/images/wild_tide.jpg)<br>Leviathide, Brookfin and Marivex | ![Glacielle, Frostuft and Rimehorn in snow](docs/images/wild_frost.jpg)<br>Glacielle, Frostuft and Rimehorn |
| ![Skydrake, Whiflet and Tempestrix among tall firs](docs/images/wild_gale.jpg)<br>Skydrake, Whiflet and Tempestrix | ![Bastionmaw, Dustram and Dunecrusher on the sand](docs/images/wild_terra.jpg)<br>Bastionmaw, Dustram and Dunecrusher | ![Stormborn, Voltkit and Thundrake in evening light](docs/images/wild_tempest.jpg)<br>Stormborn, Voltkit and Thundrake |
| ![Vesperax, Murklet and Noctyrr in a dark forest](docs/images/wild_umbral.jpg)<br>Vesperax, Murklet and Noctyrr | ![Aurorion, Cometlet and Astralisk in snow](docs/images/wild_astral.jpg)<br>Aurorion, Cometlet and Astralisk | |

Every family from first form to last: [Ember](docs/roster/ember_roster_sheet.png), [Verdant](docs/roster/verdant_roster_sheet.png), [Tide](docs/roster/tide_roster_sheet.png), [Gale](docs/roster/gale_roster_sheet.png), [Terra](docs/roster/terra_roster_sheet.png), [Frost](docs/roster/frost_roster_sheet.png), [Tempest](docs/roster/tempest_roster_sheet.png), [Umbral](docs/roster/umbral_roster_sheet.png), [Astral](docs/roster/astral_roster_sheet.png).

There are nine elements. Seven of them stand on one chart: Ember, Verdant, Tide, Gale, Terra, Frost and
Tempest. It works in both directions separately, so Ember burns Verdant badly, while Verdant's own power does nothing to Ember.
At its best an attack's elemental damage doubles. At its worst it does nothing, and only the blow itself
counts. Umbral and Astral stand outside the chart.

Evolving changes the body, not only its size. Many last forms also need something besides the level: your trust, a
place, the night or a rare material. A rare elemental stone lets one evolve
before its level.

| Forms | Family | Element | Nature |
| --- | --- | --- | --- |
| <img src="assets/textures/icons/creatures/cindlet.png" width="84" alt="Cindlet"> <img src="assets/textures/icons/creatures/pyremane.png" width="84" alt="Pyremane"> <img src="assets/textures/icons/creatures/solflarion.png" width="84" alt="Solflarion"> | **Cindlet** becomes **Pyremane** at level 12, then **Solflarion** at 27 | Ember | A kit with a coal-bright mane. It naps in old campfires and wakes hungry. |
| <img src="assets/textures/icons/creatures/ashclaw.png" width="72" alt="Ashclaw"> <img src="assets/textures/icons/creatures/scorchfang.png" width="72" alt="Scorchfang"> <img src="assets/textures/icons/creatures/volcaro.png" width="72" alt="Volcaro"> <img src="assets/textures/icons/creatures/magmara.png" width="72" alt="Magmara"> | **Ashclaw** becomes **Scorchfang** at level 11, then **Volcaro** at 20, then **Magmara** at 31 | Ember | Its back is still soft enough to scratch. Give it a year. |
| <img src="assets/textures/icons/creatures/flarekit.png" width="72" alt="Flarekit"> <img src="assets/textures/icons/creatures/emberlynx.png" width="72" alt="Emberlynx"> <img src="assets/textures/icons/creatures/ignivara.png" width="72" alt="Ignivara"> <img src="assets/textures/icons/creatures/pyrosage.png" width="72" alt="Pyrosage"> <img src="assets/textures/icons/creatures/infernox.png" width="72" alt="Infernox"> | **Flarekit** becomes **Emberlynx** at level 9, then **Ignivara** at 16, then **Pyrosage** at 24, then **Infernox** at 34 | Ember | A grub with a lamp in it. The shell it hatched from is still warm a week later. |
| <img src="assets/textures/icons/creatures/mossling.png" width="84" alt="Mossling"> <img src="assets/textures/icons/creatures/mossback.png" width="84" alt="Mossback"> <img src="assets/textures/icons/creatures/elderbloom.png" width="84" alt="Elderbloom"> | **Mossling** becomes **Mossback** at level 11, then **Elderbloom** at 26 | Verdant | Slow, round and half garden. Birds nest on the older ones. |
| <img src="assets/textures/icons/creatures/sproutfawn.png" width="84" alt="Sproutfawn"> <img src="assets/textures/icons/creatures/thornkin.png" width="84" alt="Thornkin"> <img src="assets/textures/icons/creatures/bramblehart.png" width="84" alt="Bramblehart"> | **Sproutfawn** becomes **Thornkin** at level 14, then **Bramblehart** at 28 | Verdant | Freezes when it hears you. It thinks it looks like a bush. It is nearly right. |
| <img src="assets/textures/icons/creatures/vinelet.png" width="72" alt="Vinelet"> <img src="assets/textures/icons/creatures/briarox.png" width="72" alt="Briarox"> <img src="assets/textures/icons/creatures/verdantyr.png" width="72" alt="Verdantyr"> <img src="assets/textures/icons/creatures/grovefather.png" width="72" alt="Grovefather"> | **Vinelet** becomes **Briarox** at level 11, then **Verdantyr** at 20, then **Grovefather** at 31 | Verdant | A runner bean that has decided to go and see for itself. |
| <img src="assets/textures/icons/creatures/rillet.png" width="84" alt="Rillet"> <img src="assets/textures/icons/creatures/torrusk.png" width="84" alt="Torrusk"> <img src="assets/textures/icons/creatures/abyssail.png" width="84" alt="Abyssail"> | **Rillet** becomes **Torrusk** at level 12, then **Abyssail** at 28 | Tide | Never far from water, and never quite dry. Collects smooth stones. |
| <img src="assets/textures/icons/creatures/marivex.png" width="72" alt="Marivex"> <img src="assets/textures/icons/creatures/pelagorn.png" width="72" alt="Pelagorn"> <img src="assets/textures/icons/creatures/thalassor.png" width="72" alt="Thalassor"> <img src="assets/textures/icons/creatures/deepmaw.png" width="72" alt="Deepmaw"> | **Marivex** becomes **Pelagorn** at level 11, then **Thalassor** at 21, then **Deepmaw** at 32 | Tide | Coils round anything that floats, including fishermen. |
| <img src="assets/textures/icons/creatures/droplet.png" width="72" alt="Droplet"> <img src="assets/textures/icons/creatures/brookfin.png" width="72" alt="Brookfin"> <img src="assets/textures/icons/creatures/reefstrider.png" width="72" alt="Reefstrider"> <img src="assets/textures/icons/creatures/leviathide.png" width="72" alt="Leviathide"> | **Droplet** becomes **Brookfin** at level 12, then **Reefstrider** at 21, then **Leviathide** at 32 | Tide | Mostly water. The rest is curiosity. |
| <img src="assets/textures/icons/creatures/zephkin.png" width="84" alt="Zephkin"> <img src="assets/textures/icons/creatures/galecrest.png" width="84" alt="Galecrest"> <img src="assets/textures/icons/creatures/tempestrix.png" width="84" alt="Tempestrix"> | **Zephkin** becomes **Galecrest** at level 11, then **Tempestrix** at 28 | Gale | Runs before it flies, and argues with the wind. |
| <img src="assets/textures/icons/creatures/skyrill.png" width="72" alt="Skyrill"> <img src="assets/textures/icons/creatures/cloudrazor.png" width="72" alt="Cloudrazor"> <img src="assets/textures/icons/creatures/aetherwing.png" width="72" alt="Aetherwing"> <img src="assets/textures/icons/creatures/skydrake.png" width="72" alt="Skydrake"> | **Skyrill** becomes **Cloudrazor** at level 12, then **Aetherwing** at 21, then **Skydrake** at 32 | Gale | All elbows on the ground. In the air it is an answer to a question. |
| <img src="assets/textures/icons/creatures/whiflet.png" width="72" alt="Whiflet"> <img src="assets/textures/icons/creatures/cycloroc.png" width="72" alt="Cycloroc"> <img src="assets/textures/icons/creatures/vayurath.png" width="72" alt="Vayurath"> <img src="assets/textures/icons/creatures/stormsoar.png" width="72" alt="Stormsoar"> <img src="assets/textures/icons/creatures/aetherion.png" width="72" alt="Aetherion"> | **Whiflet** becomes **Cycloroc** at level 9, then **Vayurath** at 17, then **Stormsoar** at 25, then **Aetherion** at 35 | Gale | Breathes in, goes up. Breathes out, goes elsewhere. |
| <img src="assets/textures/icons/creatures/pebblit.png" width="84" alt="Pebblit"> <img src="assets/textures/icons/creatures/cragback.png" width="84" alt="Cragback"> <img src="assets/textures/icons/creatures/terragorn.png" width="84" alt="Terragorn"> | **Pebblit** becomes **Cragback** at level 13, then **Terragorn** at 29 | Terra | Eats gravel for its plates. Rolls downhill for fun. |
| <img src="assets/textures/icons/creatures/dustram.png" width="72" alt="Dustram"> <img src="assets/textures/icons/creatures/sandmaw.png" width="72" alt="Sandmaw"> <img src="assets/textures/icons/creatures/dunecrusher.png" width="72" alt="Dunecrusher"> <img src="assets/textures/icons/creatures/bastionmaw.png" width="72" alt="Bastionmaw"> | **Dustram** becomes **Sandmaw** at level 11, then **Dunecrusher** at 20, then **Bastionmaw** at 31 | Terra | Digs up your garden, then sits in the hole and looks proud. |
| <img src="assets/textures/icons/creatures/shardlet.png" width="72" alt="Shardlet"> <img src="assets/textures/icons/creatures/quartzorn.png" width="72" alt="Quartzorn"> <img src="assets/textures/icons/creatures/geolithar.png" width="72" alt="Geolithar"> <img src="assets/textures/icons/creatures/obsidrake.png" width="72" alt="Obsidrake"> | **Shardlet** becomes **Quartzorn** at level 12, then **Geolithar** at 22, then **Obsidrake** at 33 | Terra | Found inside a geode, asleep. Breakfast is more geode. |
| <img src="assets/textures/icons/creatures/frostuft.png" width="84" alt="Frostuft"> <img src="assets/textures/icons/creatures/hoarfen.png" width="84" alt="Hoarfen"> <img src="assets/textures/icons/creatures/glacielle.png" width="84" alt="Glacielle"> | **Frostuft** becomes **Hoarfen** at level 12, then **Glacielle** at 26 | Frost | Its breath leaves flowers of ice on the ground. |
| <img src="assets/textures/icons/creatures/snowcalf.png" width="84" alt="Snowcalf"> <img src="assets/textures/icons/creatures/drifthorn.png" width="84" alt="Drifthorn"> <img src="assets/textures/icons/creatures/rimehorn.png" width="84" alt="Rimehorn"> | **Snowcalf** becomes **Drifthorn** at level 15, then **Rimehorn** at 28 | Frost | Follows its herd in the furrow they leave in the snow. |
| <img src="assets/textures/icons/creatures/chillbit.png" width="72" alt="Chillbit"> <img src="assets/textures/icons/creatures/cryowolf.png" width="72" alt="Cryowolf"> <img src="assets/textures/icons/creatures/borealisk.png" width="72" alt="Borealisk"> <img src="assets/textures/icons/creatures/winterfang.png" width="72" alt="Winterfang"> <img src="assets/textures/icons/creatures/nullglacier.png" width="72" alt="Nullglacier"> | **Chillbit** becomes **Cryowolf** at level 9, then **Borealisk** at 17, then **Winterfang** at 25, then **Nullglacier** at 35 | Frost | Made of elbows and icicles. |
| <img src="assets/textures/icons/creatures/voltkit.png" width="84" alt="Voltkit"> <img src="assets/textures/icons/creatures/stormlynx.png" width="84" alt="Stormlynx"> <img src="assets/textures/icons/creatures/thundrake.png" width="84" alt="Thundrake"> | **Voltkit** becomes **Stormlynx** at level 13, then **Thundrake** at 28 | Tempest | Rub it one way and it purrs. The other way, your hat comes off. |
| <img src="assets/textures/icons/creatures/sparkit.png" width="72" alt="Sparkit"> <img src="assets/textures/icons/creatures/arcjaw.png" width="72" alt="Arcjaw"> <img src="assets/textures/icons/creatures/voltigris.png" width="72" alt="Voltigris"> <img src="assets/textures/icons/creatures/stormrend.png" width="72" alt="Stormrend"> | **Sparkit** becomes **Arcjaw** at level 11, then **Voltigris** at 20, then **Stormrend** at 31 | Tempest | Tastes metal to see if it is a friend. |
| <img src="assets/textures/icons/creatures/nimbuspry.png" width="72" alt="Nimbuspry"> <img src="assets/textures/icons/creatures/tempestrel.png" width="72" alt="Tempestrel"> <img src="assets/textures/icons/creatures/fulgarion.png" width="72" alt="Fulgarion"> <img src="assets/textures/icons/creatures/squallrend.png" width="72" alt="Squallrend"> <img src="assets/textures/icons/creatures/stormborn.png" width="72" alt="Stormborn"> | **Nimbuspry** becomes **Tempestrel** at level 10, then **Fulgarion** at 17, then **Squallrend** at 26, then **Stormborn** at 36 | Tempest | A cloud the size of a cat. It rains on your boots to say hello. |
| <img src="assets/textures/icons/creatures/gloamwisp.png" width="84" alt="Gloamwisp"> <img src="assets/textures/icons/creatures/umbraclaw.png" width="84" alt="Umbraclaw"> <img src="assets/textures/icons/creatures/noctyrr.png" width="84" alt="Noctyrr"> | **Gloamwisp** becomes **Umbraclaw** at level 16, then **Noctyrr** at 31 | Umbral | What the Warden's light left behind. It comes out after dark. |
| <img src="assets/textures/icons/creatures/murklet.png" width="72" alt="Murklet"> <img src="assets/textures/icons/creatures/dreadmaw.png" width="72" alt="Dreadmaw"> <img src="assets/textures/icons/creatures/vesperax.png" width="72" alt="Vesperax"> <img src="assets/textures/icons/creatures/eclipseon.png" width="72" alt="Eclipseon"> | **Murklet** becomes **Dreadmaw** at level 13, then **Vesperax** at 22, then **Eclipseon** at 33 | Umbral | Two eyes at the end of the garden, and a great deal of mouth. Leave out a berry. |
| <img src="assets/textures/icons/creatures/shadefin.png" width="72" alt="Shadefin"> <img src="assets/textures/icons/creatures/abyssveil.png" width="72" alt="Abyssveil"> <img src="assets/textures/icons/creatures/nullmourn.png" width="72" alt="Nullmourn"> <img src="assets/textures/icons/creatures/voidreaver.png" width="72" alt="Voidreaver"> | **Shadefin** becomes **Abyssveil** at level 14, then **Nullmourn** at 23, then **Voidreaver** at 34 | Umbral | Swims in the shade under things. Any shade will do. |
| <img src="assets/textures/icons/creatures/lumibud.png" width="84" alt="Lumibud"> <img src="assets/textures/icons/creatures/solaryn.png" width="84" alt="Solaryn"> <img src="assets/textures/icons/creatures/aurorion.png" width="84" alt="Aurorion"> | **Lumibud** becomes **Solaryn** at level 14, then **Aurorion** at 29 | Astral | Its brow lights up at night, so that its mother can find it. |
| <img src="assets/textures/icons/creatures/starling.png" width="72" alt="Starling"> <img src="assets/textures/icons/creatures/astralisk.png" width="72" alt="Astralisk"> <img src="assets/textures/icons/creatures/celesthorn.png" width="72" alt="Celesthorn"> <img src="assets/textures/icons/creatures/radiarch.png" width="72" alt="Radiarch"> | **Starling** becomes **Astralisk** at level 13, then **Celesthorn** at 22, then **Radiarch** at 33 | Astral | The spots on its breast are a map of the sky in the week it hatched. |
| <img src="assets/textures/icons/creatures/cometlet.png" width="72" alt="Cometlet"> <img src="assets/textures/icons/creatures/nebulyn.png" width="72" alt="Nebulyn"> <img src="assets/textures/icons/creatures/galaxion.png" width="72" alt="Galaxion"> <img src="assets/textures/icons/creatures/starlance.png" width="72" alt="Starlance"> <img src="assets/textures/icons/creatures/cosmiore.png" width="72" alt="Cosmiore"> | **Cometlet** becomes **Nebulyn** at level 10, then **Galaxion** at 18, then **Starlance** at 27, then **Cosmiore** at 36 | Astral | Fell. Did not mind. Would do it again. |

![The companion screen, with stats, inherited traits and skills](docs/images/companions.jpg)

All 102 forms in 27 families are in the game, three families for each element.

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
| **Done** | A traveller you design · weapons that each fight their own way · fair enemies with real senses · a mentor, a starter creature and lessons · Greenvale Hamlet, with trade and tasks · cooking on seven kinds of station · recorded sound for every climate, surface and animal · brooks, waterfalls, rivers and seas · a new shape for the land · the element chart · coal, charcoal, torches and the furnace · walking and running recorded from real people, ledges to climb, last-moment dodges and finishing blows · evolution that changes the body, loot by rarity, enemies and wildlife with their own habits |
| **Under way** | 0 more creature forms, each family with a body of its own |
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
