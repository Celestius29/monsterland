# Development log

Newest first. The state of every feature is in [FEATURE_CHECKLIST.md](FEATURE_CHECKLIST.md).

## Milestone 1: realistic look and new terrain (2026-12-30)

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
