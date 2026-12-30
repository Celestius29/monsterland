# Development log

Newest first. The state of every feature is in [FEATURE_CHECKLIST.md](FEATURE_CHECKLIST.md).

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
