# Development log

Newest first. The state of every feature is in [FEATURE_CHECKLIST.md](FEATURE_CHECKLIST.md).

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
