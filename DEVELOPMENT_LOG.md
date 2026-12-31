# Development log

Newest first. The state of every feature is in [FEATURE_CHECKLIST.md](FEATURE_CHECKLIST.md).

## Reference sheets, and a new edition of the guide (2026-12-31)

**Nine sheets** in `docs/roster/`, one per element: three families each, with every form pictured, named and numbered by
stage. They are photographs of the models in the game, laid out by a script, not painted concept art.
To make them again, run `scripts/tools/roster_photos.gd` and then `tools/build_roster_sheets.py`.

**`docs/Monsterland_Guide.docx`** is now 62 pages, with all 102 forms and scenes of five more elements. The README links
the sheets and has new pictures.

**The roster brief's checks**
- 27 families with the fixed names, 102 different forms, three families per element, three to five forms each.
- No creature model from before the roster work was changed.
- A new test puts all 102 forms in a world. Each one walks, uses every ability, survives saving and loading, and can be beaten.
- The 48 newest forms and Gale's ten were photographed outdoors.
- **Open:** Thornkin and Bramblehart look nearly the same, and Zephkin and Galecrest are close. All four are older models, which the
  brief says to leave alone, so they were not changed.

**Fixed on the way.** Two tests, sprinting with one press and every kind of attack, depended on how busy the computer was.

**Tests.** 7,347 checks in eight suites, 0 failed. Nobody has listened to the new creatures' voices.

**Next.** The open points of the opening overhaul: dark house interiors, boulders on the hamlet's green, a waterfall
boulder that seems to float, and an old recording of the Warden fight in the README.

## Roster of 102 forms, last part: all 27 families complete (2026-12-31)

48 new forms: the rest of Terra, Frost and Umbral, and all of Tempest and Astral. The game now has all 102 forms in 27
families, three for each element. The existing creatures kept their names, models and looks.

- **Terra:** Terragorn ends the Pebblit line. Dustram to Bastionmaw are burrowing desert arthropods, and Shardlet to
  Obsidrake are living crystal and stone.
- **Frost:** Chillbit to Nullglacier, ice predators with more than four legs.
- **Tempest:** Voltkit's electric cats, Sparkit's quick serpents, and Nimbuspry's floating storms with trailing conductors.
- **Umbral:** Gloamwisp's line goes on with Umbraclaw and Noctyrr. Murklet to Eclipseon are heavy shadow predators, and
  Shadefin to Voidreaver are long creatures of the deep.
- **Astral:** Lumibud's celestial deer, Starling's owls, and Cometlet's many-limbed bodies with things in orbit.
- They are in `tools/forms/`, one file per element. All have data, abilities, homes in the wild, materials and icons.
- Tempest and Astral materials and stones now have a source, so they left the test's list of items that wait for one.

**Fixed on the way**
- Warnings of heavy attacks and tainted ground were flat discs, so on a slope half of each was inside the hill. They are
  now projected onto the ground and floors (`scripts/combat/ground_mark.gd`), and do not colour grass or bodies.
- Two fighting tests were unreliable. One inherited an attack turn from the test before it. The other used a share of
  health that the sturdiest golemlets could survive.

**Frame rate** at 1920x1200, High, standing in a meadow: 71 frames a second with no creatures near, 62 with twelve older
adults, and 51 with twelve of the heaviest new final forms. That crowd is far worse than play gives, but it is below 60.

**Tests.** 6,940 checks in eight suites, 0 failed. The roster test now demands all 102 forms, each one reachable in play.
Every new form was looked at in photographs from the front, and some from the side or behind. Twelve were seen in the
open world. The rest have not been watched there, and nobody has listened to their voices.
When all fighting tests run in one go instead of in parts, the boar's warning was missed once. It passed 24 of 24 alone.

**Next.** The nine reference sheets, then a new edition of the guide, which still shows 44 forms.

## Roster of 102 forms, second part: Gale (2026-12-31)

Ten new forms, 54 in all. Every form of Ember, Verdant, Tide and Gale is in the game.

- **Tempestrix** ends the Zephkin line, with a train of 17 plumes longer than the bird.
- **Skyrill, Cloudrazor, Aetherwing, Skydrake:** a chick that is nearly all wing, a scythe-winged racer, a long-necked
  glider with ribbons, and a toothed hunter with wings on its arms and its legs. The last three stay in the air.
- **Whiflet, Cycloroc, Vayurath, Stormsoar, Aetherion:** a dandelion seed, a maple seed with two rotors, a breathing
  balloon with veils, a ray made of cloud, and a round piece of sky with a ring of plumes and small clouds about it.
- They are in `tools/forms/gale.py`. `bird()` takes an `extra` step for what one species has of its own.
- `docs/Monsterland_Guide.docx` was made before these ten and does not show them.

**Tests.** 5,483 checks in eight suites, 0 failed. Every form was looked at in photographs, from the front and most from
behind. They have not been watched in the open world yet, and frame rate has not been measured with them.

## A guide to everything in the game (2026-12-31)

Asked for: an up-to-date README, and a document with everything in the game and photographs of it.

**`docs/Monsterland_Guide.docx`**, 47 pages: habitats, people, places and structures, 43 building pieces, 44 companion
forms, 11 enemies (one waits for weather), 7 wild animals, the Hollow Warden, skills and traits, weapons, items, dishes, goals, controls, and
what is not in the game yet. Names and numbers were read from the game's data, and the pictures are of the running
game. It does not update itself: it shows the game of this day.

**README.** New title picture and pictures of every climate, the camp, the hamlet, a waterfall and the new creatures.
The creature table covers all 44 forms.

**Fixed on the way**
- Hesta's headband poked through her hair. She wears earrings.
- `tools/build_folk.py` put two older lesson texts back each time it ran. The newer ones are now in the tool.
- Three elemental stones said "a Ember", "a Umbral" and "a Astral".

**Seen in the pictures, still open.** Boulders lie on the hamlet's green and paths. One sits on the wall beside a waterfall
as if it floated. House interiors are dark.

**Tests.** All 5,233 checks in eight suites passed, 0 failed.

## Roster of 102 forms, first part: Ember, Verdant and Tide (2026-12-31)

Asked for: 27 families and 102 forms with fixed names, each family with a body plan of its own.

- **25 new forms**, 44 in all. Ember, Verdant and Tide have every form, and Glacielle completes the Frostuft line.
- Every line is now straight, with three to five forms. The earlier plan had branches at the end. Evolution can still
  branch in the data, but no family uses it.
- `tools/creature_catalogue.py` holds the plan for all 102 forms. The sculpting is split into `tools/forms/`, one file
  per element, over shared body plans that now include ropes of segments, crests and fans.
- Loose parts such as arms, feelers and long tails swing by themselves (`scripts/creatures/loose_limbs.gd`).
- The existing creatures kept their names, models and looks.
- **Open:** 58 forms: the rest of Gale, Terra, Frost and Umbral, and all of Tempest and Astral. After them come the nine
  reference sheets. Frame rate has not been measured with the new bodies.

## Movement and fighting, second pass (2026-12-31)

Asked for: better human movement and fighting, and a different walk and run.

**Walking and running.** All five paces, from a stroll to a sprint, are now recorded from real people (Carnegie Mellon
University motion capture database, see CREDITS.md). `tools/build_gaits.py` cuts one stride from each recording, carries it over
to our skeleton and writes `gaits.glb`. The sprint is a run at 55 percent and the older drawn sprint at 45, because no
recording is that fast. Run the tool after `build_people.py`.
- Legs go the way the body goes: the hips turn for a sidestep, and past 110 degrees the legs walk backwards.
- Jumps have a take-off. A blade is carried low, axes and hammers over the shoulder, and a staff upright. Before, a
  sword pointed up past the face.

**Work.** Digging, mining, chopping, picking and forging are strokes with both hands on the tool (`WorkStroke`). They
say where the tool goes, and arms, back and knees follow. Things break when the tool lands. A bare hand reaches for
the plant itself.

**First person.** The player sees their own arms, sleeves and gloves, on the handle, in place of a floating tool.

**Ledges.** Jump at a ledge and keep pushing forward to climb it, up to about 2.8 m. That is also a way out of a pit.
Walls that are too high, too thin, too steep on top or under a low roof are refused.

**Fighting**
- Heavy weapons take both hands. The body rocks when it is hit, and a fast edge leaves a faint blur.
- A dodge within the first quarter of a second under a blow gives its breath back, and makes the next blow critical.
- A foe that is off balance with a third of its health or less can be finished with one heavy blow.

**Fixed.** Menus asked for the keyboard after they had closed, which wrote an error to the log.

**Tests.** New `tests/test_movement.gd`, 100 checks: feet that do not slide at ten speeds, hips and chest, step rhythm,
how each kind of item is carried, both hands on the tool, first-person hands, and which ledges can be climbed. Three
new fighting tests. In all 4,434 checks in eight suites and 23 parallel processes, 0 failed. Swings, climbing, work and
all paces were looked at in photographs of the running game.

**Frame rate.** In the camp at 1920 by 1200, with people, fires and up to 18 creatures: 69 to 77 on Balanced and 64 to
72 on Sharp. The slowest single frame took 26 ms. On Balanced the processor sets the limit, not the graphics card.

**Open.** At a full sprint a foot still slides by a quarter of its short contact, about 7 cm. Once, in a run of all
suites, wolves at night did not bite someone within ten seconds; 24 repeats passed. Objects are not carried in the arms.

## Windows that fit the screen (2026-12-31)

Reported from play: while choosing a starter, the window ran off the screen.
- **Cause.** Screens emptied themselves with `queue_free`, which leaves the old parts in place until the end of the
  frame. Filled twice in one frame, the starter screen made room for six tabs, 2104 units wide on a screen of 1920, and
  windows never shrink by themselves. The New world page had the other form of it: a wrapping label without a width
  asks for one letter per line, so the page became 1812 high.
- **Fix.** `UiTheme.clear()` empties a container at once and `UiTheme.make_text()` always has a width. Every screen
  uses both. `GameUi` fits a window again whenever its contents change size.
- **Slow weapons at low frame rates.** Below about 12 frames a second, clubs and hammers could pass through a foe
  between two looks. They now land at 7.
- **Tests.** New `tests/test_screens.gd`, 79 checks: every screen, all three starters back and forth, every companion,
  every trader and all menu pages stay inside a 1920 by 1080 view. It fails with either old fault put back.
- `tools/run_tests.sh` takes how many parts run at once. On battery this laptop runs at half speed, and 21 at once then
  fail tests that are fine; 7 at once pass.

## Creative worlds (2026-12-31)

A switch on the New world page, saved with the world as `is_creative`. Older saves read it as off.
- Jump twice to fly. Jump climbs, crouch or dodge sinks, sprint is faster, and touching the ground ends it.
- The player is never hurt or out of breath. Animals do not notice them (`Senses`), so nothing hunts or flees.
- Using an item does not use it up (`Inventory.is_endless`). The bag has a page with every item and a search. A stack
  dropped there is gone.
- Gathering is eight times faster, and the lessons are skipped. The goals, people and creatures are the same.

**Tests.** New `tests/test_creative.gd`, 30 checks, and one that ordinary worlds have no flying.

**Open.** The Hollow Warden still fights, but cannot do harm. Flying uses the falling pose.

## Fuel, torches, element chart and new land (2026-12-31)

**Coal, charcoal, torches and the furnace**
- Coal shows as black bands in rock, in all six climates. It needs a pickaxe. Two wood make one charcoal at a
  campfire or hearth. A furnace makes one from every wood.
- A furnace has places for what is heated, the fuel and the result. It works by itself, also while you are away or
  asleep, and is saved. Coal burns 80 seconds, charcoal 45 and wood 12. One iron ore gives one ingot in it. A hearth
  still needs two and a wood.
- One wood, one fibre and any coal make two torches. A torch lights the way in the hand or set down, goes out while you
  swim, and keeps Void Wraiths 6 m off.
- Recipes can ask for any item of a kind, and larger fires stand in for a campfire.
- Fires are a shaped flame with sparks. The old ones were stacked puffs that burned out to white at night.

**The element chart.** The seven-element chart is the only source for matchups, read from the attacker's side: Ember,
Verdant, Tide, Gale, Terra, Frost, Tempest. Umbral and Astral have no values in it. Attacks carry physical and
elemental damage separately, and the chart changes only the elemental part, once. A -10 also stops the status effect.
Passives, armour and dishes change resistance without touching the chart. Some abilities gain from where they are used.
The screen says how well a blow worked, and looking at a creature shows the exact multiplier.
- Added beyond the brief: a blow on a staggered enemy counts as critical, for 1.5 times the damage. The game had no
  critical hits before.
- Bonuses for storms and volcanic ground are waiting for weather and for such ground.

**Terrain version 4.** `Landforms` lays out wide plains, uplands and ranges, rivers of a steady width in their own
valleys, and single tall cliffs in place of stacked steps. Caves run level and open only on slopes, so flat ground
has no pits. Worlds made before keep their own version.

**Fixed**
- Rocks blocked the way up to a metre and more beyond what is seen. Nothing solid now reaches past its own shape.
- At a low frame rate a blow could skip past its target, and a heavy blow could be lost.
- Packs of wolves went to sleep at night, when they should hunt.
- The hamlet's waystone did not work, and villagers could cause an animation error.

**Tests.** 4,205 checks, 0 failed, in five suites and eighteen parallel processes. New: all 49 pairs of the chart in both
directions, every tier's edges, immunity, armour and critical hits, surroundings, fuel, furnace, torches, coal in every
climate, fingerprints of terrain versions 2 and 3, level ground without pits, blows at a low frame rate. Version 1 and
2 were also compared with the last committed generator: 150 chunks, no difference.

**Open.** Frame rate has not been measured with the new people, land, water and fires. Coal, torches and the furnace are
not in the pictures on the GitHub page. Next: better movement and fighting, then the 102 forms.

## Opening overhaul, part 7: sound and water (2026-12-31)

**Sound.** 554 recordings replace every synthesised sound. All are public domain or CC0 and listed in CREDITS.md.
`tools/build_sounds.py` cuts, cleans, levels and loops them.
- Each climate has its own layers by hour, with single calls from far away. Forests, caves, villages, shores, brooks
  and falls are heard by how near they are. Caves echo.
- Footsteps follow the feet of the animation and the ground: grass, leaves, dirt, stone, gravel, wood, sand, snow, mud,
  water. Every kind of creature has its own voice for idling, joy, warning, attack and pain.
- Music for the menu, day, night, the hamlet, battle and the Warden.

**Water.** Rivers, lakes and seas have their own colours, waves and foam. Brooks run downhill from springs to open water,
some over falls with spray. Wading, swimming and falling in leave rings and splashes. Underwater has its own light, mist
and sound.

**Also.** **Return to safety** in the pause menu takes a stuck player to where they last rested.

**Open.** Nobody has judged the mix by ear yet. Rain and thunder come with weather. People do not speak aloud.

## Opening overhaul, parts 5, 6 and 8: starter, lessons, hamlet, cooking (2026-12-31)

- **Starter.** New worlds open at a camp. Maren Oakhollow, the keeper, lets you meet Cindlet, Mossling and Rillet and
  choose one, once per world. The first capture has a safeguard, and common creatures are easier to win.
- **Lessons.** Short steps from looking around to setting out. They notice what you have already done, and can be
  put off, skipped or read again in the journal.
- **Greenvale Hamlet.** Six named people with homes, work and hours of their own. They walk between places, talk, trade and
  give six tasks. Prices leave no way to earn by buying and selling the same thing.
- **Cooking.** Food grows in every climate and grows back. 34 dishes on seven kinds of station, cooked by watching the
  pan. Dishes help the traveller or a companion for a while, with limits. Creatures have tastes by element.

**Tests.** `tests/test_opening.gd` plays the opening. The rules cover recipes, prices, tastes and skipping lessons.

## Opening overhaul, parts 1 to 4: the traveller, fighting, fair enemies (2026-12-30)

This brief comes before villages. Its parts are at the top of FEATURE_CHECKLIST.md.

**What the audit found**
- The traveller was one fixed figure. Every weapon used the same swing, and damage landed at a set time wherever
  the weapon was. There was no dodge, guard, crouch or slow walk.
- A level 2 Razor Wolf ran at 7.7 m/s, faster than the player's sprint of 7.5, and noticed anyone within 22 m in any
  direction. Bites took up to 19 of 100 health, and two wolves could strike at once.
- Other first-day blows: Golemlet 27, Boar 24, Wraith 26.
- A bond charm on a healthy common creature worked 12 to 19 times in 100.
- There was no starter, no person to meet, and every sound was synthesised.

**The traveller**
- `scripts/people/`: a real body with fingers, a face built from shapes, hair, brows, beards and clothes in ten slots.
  `Appearance` holds stable ids and colours, and is saved with the player.
- A creation screen with a turning figure, zoom, seven pages, chance, undo and a name. It is also in the pause menu.
- `PersonAnimator` blends walking, jogging, sprinting, crouching, falling, landing, swimming and turning by speed and
  direction. Feet are placed on the ground.

**Fighting**
- `WeaponStyle` data gives blade, dagger, axe, hammer, staff, bow and fists their own light combinations, heavy blow,
  running blow and backstep. Bow, daggers and hammers are new.
- A blow hits what the weapon on screen passes through. `PlayerFighting` sweeps its edge every tick.
- Dodge roll, guard, parry, stagger, knockback, a short stop on contact, sparks and a camera kick.
- Creatures wind up, strike and recover in one of twelve ways (`StrikePose`): bite, claw, ram, peck, punch, lash,
  stamp, pounce, charge, spit, breathe, call. They commit to a direction before the blow lands, so stepping aside
  works. Four-legged creatures have real mouths with teeth and a tongue.

**Fair enemies**
- `Senses`: sight ahead, blocked by hills, halved by crouching; hearing that depends on how fast you move;
  scent close by; noticing that builds up and fades.
- `MobProfile.aggression`: passive, defensive, territorial, opportunistic, aggressive, apex. Hunts end at a set
  distance from home. An animal that loses you looks where you were, then goes home and leaves you be.
- Common wolves only attack the hurt, the fleeing, those who come close, and those out after dark. Everyone else
  they follow for a while. They growl first and are slower than a sprint.
- Enemies take turns against the player. The pause between turns shrinks from 1.35 s at level 1 to 0.35 s at 30.
- Levels rise with distance and by climate. Alpha, Frost and Umbral wolves, Golemlets and Wraiths have a least level.

**Measured** in `test_wolves_leave_time_to_act`: three level 2 wolves against a level 1 player who never moves. After ten
seconds 35 to 55 of 100 health were left. The worst bite was 15.

**Tests.** `tests/world_suite.gd` holds what world tests share. New `tests/test_fighting.gd`: weapons, defence,
senses, hunts, wolves by day and night, levels by distance, the creation screen and its save.

**Open.** Frame rate has not been measured since the new bodies. Cloaks do not move by themselves. The new blows use
sound names that have no recording yet; part 7 adds them.

## Milestone 3, part 1: elements, evolution, mobs and wildlife (2026-12-30)

**Elements and combat.** Nine elements replace seven. `Stone` is now `Terra`. The advantage table, status effects, passives
and abilities are data. New ability kinds: dash, cone, volley, ward, lingering zone.

**Evolution and loot.** `EvolutionPath` holds a form's level, bond, stone, place and hour. Stones skip the
level only. `LootEntry` tables roll by rarity. Hunting one kind in one place lowers what it yields until
the land recovers.

**Creatures.** `tools/creature_catalogue.py` is the single source for all 90 planned forms. 18 are in the
game. New: Mossback, Sproutfawn, Thornkin, Hoarfen, Snowcalf, Drifthorn. Bramblehart now follows
Thornkin, and Rimehorn follows Drifthorn, to match the plan of the families.

**Mobs and wildlife.** `MobProfile` (data) and `MobBrain` give seven enemies and seven kinds of animals their
habits: warnings, packs, ambushes, guarding, swarms, trails, herds. They can never be bonded.

**Saves.** `SaveMigration` brings older worlds up to date in numbered steps.

**Fixed**
- Creatures ran into cave shafts and stayed there. They now look ahead, appear only on firm ground, and give
  up on what they cannot reach.
- Boulders hung in the air on steep ground (terrain version 2 only; version 1 is unchanged).
- Dying to an attacker that had already gone left the player stuck.

**Measured** on an RTX 5070 laptop, 1920 x 1200, meadow. A shadow map of 6144 took a third of the frame rate
and looked the same as 4096, so Sharp now uses 4096: 45 to about 80 FPS. Distant bodies are posed
less often: with 21 to 23 creatures, Balanced went from 84 to about 94 FPS.

**Tests.** 1,499 checks, 0 failed. New: elements, statuses, evolution, loot, migration, each mob's habits, boulders,
spawning clear of pits.

**Open.** Weather, and with it the Storm Elemental. Nine items have no source yet: Abyss Scale, Ancient
Fragment, Blight Sap, Star Dust, Halo Fragment, Astralstone, Static Tuft, Storm Crystal, Tempeststone.
Nobody has played this version by hand.

**Next.** People: definitions, modular bodies, professions, schedules and talk, then Greenvale Hamlet.

## Milestone 2, part 1: creatures rebuilt (2026-12-30)

**Changed.** All 14 creatures, the traveller and the Warden have new bodies.
- `tools/creature_sculpt.py` (new) is the engine: finer detail on faces and paws, a direction the hair
  lies in, cards of hair, feathers and plants grown from the skin, plates of stone or bark raised out of
  it, crystals, fins, cupped ears, eyeballs that turn and lids that close.
- `tools/build_creatures.py` holds two body plans (four legs, bird) and each species' design.
- `tools/build_creature_textures.py` (new) draws fur strands, hair, feathers, scales and plants.
- One material per kind of surface: fur, hair, feathers, wet scales, fins, hide, stone, bark, ice, eyes.
- `BodyAnimator`: walk and run gaits, blinking, eyes leading the head, jaws, folding wings with a fan of
  quills, sitting, lying, sleeping, eating, playing, celebrating, calling, shaking, leaning into turns.
- Feet are fitted to the ground near the camera. Manes and tails trail and swing.
- Wild creatures graze, sit, play and sleep at night by personality, and wake when approached. Companions
  settle down when idle. Feeding, bonding and evolving show on the creature.
- `scenes/tools/CreatureViewer.tscn` shows every creature up close.

**Measured.** Eight furred creatures within 5 m add 2.5 ms of GPU time in an empty scene. Five in the
meadow add 0.7 ms.

**Tests.** All suites pass, with new checks for sleeping, waking and foot placement.

**Next.** Nine elements, then the 27 families on this pipeline.

## Audit for the enlarged plan (2026-12-30)

The plan grew: nine elements, 27 species with 3 to 5 forms, villages, trade and several crafts. Baseline:
904 checks, 0 failed.

| System | Current state | Problems | Planned improvements |
|---|---|---|---|
| World generation | Works: seeded, streamed, versioned | No structures but the shrine | Villages, temples, ruins, landmarks |
| Terrain | Works: smooth, can be dug, saved | Water only at sea level | Raised lakes, waterfalls |
| Biomes | Six, each with own plants and light | Same sound everywhere, few landmarks | Sound, resources, places |
| Creatures | 6 families of 2 forms, one spirit, one boss | Looked like plush toys | New anatomy, surfaces, 27 families |
| Combat | Works: real time, 7 elements, 4 ability kinds | One advantage each, no status effects | Nine elements, table in data, statuses |
| Evolution | Works by level | One path, one condition | Conditions as data, branches, stones |
| NPCs | None | | People with schedules and decisions |
| Villages | None | | One kind per climate |
| Building | 13 snapping pieces, comfort | No furniture, paint or free placement | See milestone 7 |
| Crafting | By hand, at a bench, at a hearth | Few recipes | Cooking, alchemy, scents, paint |
| Economy | None | | Currency and merchants |
| UI | Complete for present features | No map, journal or bestiary | New screens |
| Save system | Backup, recovery, terrain version | No numbered migration | Save version with steps |
| Audio | Effects, music, one nature mix | No voices per species, no climates | See milestone 9 |

`GameContext`, `Definitions` and the `CreatureDefinition`/`CreatureState` split carry the larger game as
they are. Missing: numbered saves, loot tables, evolution conditions, item value and rarity, a registry
of generated structures, and simulated people.

## Milestone 1 of the earlier plan: realistic look and new terrain (2026-12-30)

**Direction.** The game is now aimed at high-fidelity realism. This replaces the voxel wording of
the expansion plan. The Surface Nets terrain stays: it is already smooth, can be dug, and saves.

**Changed**
- Trees: a new generator (`tools/build_trees.py`) grows oak, elder oak, birch, fir, Scots pine,
  acacia, palm and dead trees at natural size, with sprays cut from photographed twigs and leaves.
- Grass is made of single blades instead of flat cards, with a lighter version further out.
- Ground, bark, leaf, water, sky and crystal shaders. Water mirrors its surroundings.
- Light: separate moods for sunrise, day, sunset and night, morning mist, shafts of light.
- Terrain version 2: bent landforms, lakes, dune ridges, terraces with cliffs, higher mountains,
  rough rock faces, frayed borders between climates.
- Several kinds of tree per climate, in groves. New logs, roots, boulders, flowers and shrubs.
- Every 3D texture now has mipmaps and graphics card compression (`tools/set_texture_imports.py`).

**Decisions**
- Terrain has versions. Saves hold differences from generated ground, so worlds from 0.6.0 keep
  version 1, checked against fingerprints. They still get the new trees, plants and light.
- Tints for living ground are blended between chunk corners. One colour per chunk showed as squares.
- Bounced light (SDFGI) was tried and left out: 72 to 39 FPS in Elderwood, flatter contrast, and
  duller water. Shaded areas use a mix of sky and fixed ambient light instead.
- Two scanned cliffs were left out because they are open at the back.

**Measured** at 1920 x 1111, Sharp quality, RTX 5070 laptop: the same meadow view went from 61 to
93 FPS, and Elderwood from 44 to about 80. Other views ran at 71 to 104 FPS.

**Tests.** All suites pass, with new checks for old terrain, terrain versions and known plants.

## Known problems

- Only measured on one computer.
- Difficulty and levelling have not been balanced by hand.
- Mountain lakes and waterfalls need water above sea level, which the terrain cannot hold yet.
