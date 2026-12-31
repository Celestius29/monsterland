"""Cuts, cleans, levels and loops every sound of the game from recordings.

Run: python tools/build_sounds.py <folder with the downloads> [part of a name ...]

The recordings are not in the repository. CREDITS.md says who made each and where it is
from. Each folder below holds one unpacked download.

A clip is written as "pack/file 1.2-3.4 p0.9 hp300 clean g-3": the seconds to take, the
pitch, a high-pass (hp) or low-pass (lp) in hertz, whether to take the hiss of the place
out, a gain in decibels, when it starts in a mixture (@0.2), and fades (in0.1, out0.5).
Clips joined by " + " sound together.
"""
import re
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import soundfile
from scipy import signal

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/audio"
PACKS = {
    "nps": "nps", "creature1": "oga/creature1", "creature2": "oga/creature2", "kenney": "oga/kenney_rpg", "loops": "oga/loops", "melee": "oga/melee",
    "rpg": "oga/rpgpack", "sfx": "oga/sfx100", "sfxb": "oga/sfx100b", "steps": "oga/steps", "swish": "oga/swishes", "water": "oga/water",
    "anvil": "cc0/anvil", "bows": "cc0/medieval1", "battle": "cc0/battle", "beach": "cc0/beach", "bear": "cc0/bear", "beasts": "cc0/beasts", "birds": "cc0/birds",
    "boar": "cc0/boar", "breath": "cc0/breath", "cavein": "cc0/cavein", "crickets": "cc0/crickets", "deep": "cc0/deep", "dog": "cc0/dog",
    "dog2": "cc0/dog2", "drip": "cc0/drip", "fantozzi": "cc0/fantozzi", "fields": "cc0/fields", "fish": "cc0/fish", "flap": "cc0/flap",
    "growls": "cc0/growls16", "gull": "cc0/gull", "insect": "cc0/insect", "rabbit": "cc0/rabbit", "river": "cc0/river", "sand": "cc0/sandsteps",
    "smith": "cc0/smith", "snarls": "cc0/snarls", "snow": "cc0/snow", "snow2": "cc0/snow2", "tiny": "cc0/tiny", "waves": "cc0/waves", "wind": "cc0/wind",
    "music": "music"}

# --- What there is ---

# name: (loudness of the loudest tenth of a second in dB, one clip per variant)
SHOTS = {
    # Work.
    "chop": (-15, ["nps/ChopKindling 3.10-3.55", "nps/ChopKindling 6.35-6.85", "nps/ChopKindling 11.78-12.3", "nps/ChopKindling 17.7-18.2", "nps/ChopKindling 22.85-23.35"]),
    "mine": (-17, ["tiny/metal-hammer-hit-01 0-0.35 p1.3 hp300 out0.25 + sfxb/stones_01 g4", "tiny/metal-hammer-hit-02 0-0.35 p1.4 hp300 out0.25 + sfxb/stones_02 g4", "sfxb/metal_hit_02 g3 + sfxb/stones_03 g4"]),
    "dig": (-19, ["tiny/soil-steps-01 0.05-0.5 g3 + snow/gravel_01 0-0.5 p0.8", "tiny/soil-steps-01 0.65-1.25 g3 + snow/gravel_04 0-0.5 p0.8", "tiny/mud-steps-05 0-0.5 + snow/gravel_10 0-0.6 p0.85 g3"]),
    "rustle": (-24, ["tiny/wood-twigs-break-01 + steps/leaves01 g14", "tiny/wood-twigs-break-02 0-0.5 + steps/leaves02 g16", "fields/Footsteps_In_Forest 7.6-8.2 hp300"]),
    "tree_fall": (-12, ["nps/SplitLogs 2.25-3.4 + tiny/twigs-break-02 @0.5 g2 + fields/Footsteps_In_Forest 58-60 @0.4 g10 hp400 + sfx/slam_03 @1.45 p0.6 g2 + tiny/twigs-break-01 @1.6 p0.8"]),
    "rock_break": (-13, ["cavein/cave_in 0-1.3 out0.9 + sfxb/stones_01 @0.15 g6", "cavein/cave_in 0.4-1.6 out0.8 + sfxb/stones_02 @0.05 g6"]),
    "place": (-17, ["sfxb/wood_hit_01 p0.9 + sfxb/wood_01 @0.05 g-4", "sfxb/wood_hit_02 p0.9 + sfxb/wood_02 @0.06 g-4", "sfxb/wood_hit_03 p0.9 + sfx/wooden_03 @0.04 g-8"]),
    "craft": (-19, ["sfx/tools_01 + sfxb/wood_02 @0.3", "sfx/tools_02 + sfxb/wood_03 @0.3", "sfx/tools_04 + sfxb/wood_01 @0.3"]),
    "anvil": (-20, ["anvil/forger 0-0.42 out0.2", "anvil/forger 0.35-0.62 out0.15", "anvil/forger 0.60-2.2 out1.2"]),
    "saw": (-24, ["tiny/sawing-wood-01 0-2.2 out0.2"]),
    # Things in the hand.
    "pickup": (-22, ["tiny/pouch-shake-01", "tiny/pouch-shake-02", "kenney/handleSmallLeather g10", "kenney/handleSmallLeather2 g10"]),
    "coins": (-22, ["kenney/handleCoins", "tiny/coins-shake-01 0.2-1.2", "rpg/coin2"]),
    "page": (-24, ["tiny/book-page-01 0.1-1.0 out0.3", "tiny/book-page-02", "kenney/bookFlip1"]),
    "chest_open": (-19, ["sfx/wooded_box_open + kenney/creak2 @0.1 g-6"]),
    "chest_close": (-19, ["kenney/doorClose_4 p1.2"]),
    "drink": (-21, ["tiny/bottle-glass-uncork-01 hp200 g-6 + water/bubble_03 @0.45 lp1800 + water/bubble_02 @0.75 p0.8 lp1400 g-4", "tiny/bottle-clay-uncork-01 hp200 g-6 + water/bubble_03 @0.4 p0.9 lp1800 + water/bubble_02 @0.75 p0.7 lp1400 g-4"]),
    "eat": (-21, ["tiny/apple-cut-01 + creature1/eat_01 @0.35", "tiny/apple-cut-02 + creature1/eat_04 @0.4", "tiny/apple-cut-03 + creature1/eat_02 @0.5"]),
    "roll": (-22, ["kenney/cloth1 + snow/gravel_02 0-0.6 @0.1 g2", "kenney/clothBelt + snow/gravel_07 0-0.6 @0.1 g2"]),
    "charm_throw": (-21, ["swish/swish-8 g-4 + tiny/coins-shake-01 0.7-1.1 @0.02 p1.4 g-6"]),
    # Cooking.
    "sizzle": (-23, ["water/loop_rain 0.5-3.0 hp1800 g14 in0.05 out1.2 + nps/MapleFire20160814T12 6-8.4 hp1500 g2 out1", "water/loop_rain 3-5.5 hp2000 g14 in0.05 out1.2 + nps/MapleFire20160814T12 20-22.4 hp1500 g2 out1"]),
    "stir": (-23, ["tiny/wood-bowl-spoon-01", "tiny/wood-bowl-spoon-02", "tiny/wood-bowl-spoon-03", "tiny/wood-bowl-spoon-04"]),
    "cook_done": (-19, ["sfx/dishes_02 + sfx/bell_02 @0.25 p0.75 g-8 hp300"]),
    "cook_burnt": (-20, ["water/loop_rain 0.5-3.0 hp1200 g16 out2 + kenney/metalPot2 @0.1 g-10"]),
    # Fighting.
    "swing_light": (-21, ["swish/swish-1", "swish/swish-2", "swish/swish-5", "swish/swish-6"]),
    "swing": (-20, ["swish/swish-3 p0.72", "swish/swish-4 p0.72", "swish/swish-7 p0.75", "swish/swish-9 p0.75"]),
    "swing_heavy": (-18, ["swish/swish-8 p0.55 + swish/swish-3 p0.42 @0.02", "swish/swish-9 p0.55 + swish/swish-7 p0.42 @0.02", "swish/swish-7 p0.45 + swish/swish-8 p0.55 @0.03"]),
    "impact_blade": (-15, ["kenney/knifeSlice hp200 + sfx/hit_03 p0.9", "kenney/knifeSlice2 hp200 + sfx/hit_04 p0.9", "kenney/knifeSlice p0.85 hp200 + sfxb/hit_01 g-3"]),
    "impact_blunt": (-14, ["sfxb/hit_01 p0.85 + creature2/stomp_01 g-4", "sfx/hit_03 p0.75 + creature2/stomp_01 p1.2 g-4", "sfx/hit_04 p0.75 + sfxb/wood_hit_03 g-4"]),
    "impact": (-14, ["sfx/slam_04 p0.9", "sfx/slam_05 p0.9", "sfxb/hit_01 p0.7"]),
    "slam": (-10, ["sfx/slam_03 p0.6 + creature2/stomp_01 p0.7 + sfxb/stones_02 @0.08 g2", "sfx/slam_02 p0.6 + creature2/stomp_01 p0.6 + sfxb/stones_01 @0.08 g2"]),
    "hit": (-16, ["sfx/hit_01 g3 + sfxb/hit_02", "sfx/hit_02 g3 + sfxb/hit_03", "sfxb/hit_02 p0.85"]),
    "block": (-16, ["tiny/sword-clash-03 0-0.6 out0.3 + sfxb/wood_hit_02", "tiny/sword-clash-05 0-0.6 out0.3 + sfxb/wood_hit_01"]),
    "parry": (-15, ["tiny/sword-clash-01 + tiny/sword-clash-04 0-0.6 out0.3", "tiny/sword-clash-02 + tiny/sword-clash-04 0-0.6 p1.1 out0.3"]),
    "bow_draw": (-24, ["bows/Longbow_Draw=English Longbow Draw 1.4-2.3 hp140 in0.1 out0.15", "bows/Longbow_Draw=English Longbow Draw 2.5-3.5 hp140 in0.1 out0.15"]),
    "bow_shot": (-17, ["bows/Longbow_Shoot=English Longbow Shoot 0.06-0.38 + swish/swish-12 @0.03 p1.2 g-6", "bows/Longbow_Shoot=English Longbow Shoot 0.37-0.68 + swish/swish-11 @0.03 p1.2 g-6", "bows/Longbow_Shoot=English Longbow Shoot 1.17-1.5 + swish/swish-12 @0.03 p1.1 g-6"]),
    "arrow_hit": (-18, ["bows/Recurve_Hit=Scythian Recurve Arrow Approach 0.08-0.42 out0.1", "bows/Recurve_Hit=Scythian Recurve Arrow Approach 1.08-1.42 out0.1", "bows/Recurve_Hit=Scythian Recurve Arrow Approach 0.48-0.85 out0.1"]),
    # Pain and breath of the traveller.
    "hurt": (-19, ["creature2/human_01 p0.95", "creature2/human_05 p0.95", "creature2/human_02 p0.95"]),
    "breath": (-30, ["breath/breathing_tired 0.25-0.85 clean", "breath/breathing_tired 1.55-2.05 clean", "breath/breathing_tired 2.65-3.15 clean"]),
    # What bodies do besides calling.
    "munch": (-26, ["creature1/eat_01 p0.8", "creature1/eat_04 p0.8", "creature1/eat_02 p0.8", "fish/eating 0-0.9 out0.2"]),
    "slumber": (-34, ["creature2/breath_02 p0.7 lp2500", "creature1/breath p0.75 lp2500"]),
    "wing": (-24, ["flap/dragonflap 0-0.45 p1.1 hp60 out0.15", "flap/dragonflap 0-0.45 p1.25 hp60 out0.15"]),
    "stomp": (-16, ["creature2/stomp_01 p0.8 + snow/gravel_02 0-0.5 p0.7 g-3", "creature2/stomp_01 p0.7 + snow/gravel_07 0-0.5 p0.7 g-3"]),
    # Water.
    "splash": (-17, ["water/splash_04", "water/splash_07", "water/splash_08 + water/splash_11 @0.1"]),
    "swim": (-22, ["fish/swim 0.1-0.95 in0.05 out0.2", "fish/swim 1.1-1.85 in0.05 out0.2", "water/splash_13", "water/splash_14"]),
    "surface": (-20, ["water/splash_02", "water/splash_11"]),
    # Small sounds of the interface: wood, paper and cloth.
    "ui_click": (-27, ["rpg/wood-small", "kenney/bookPlace2 p1.5"]),
    "ui_open": (-27, ["kenney/bookOpen g8", "kenney/bookFlip3"]),
    "ui_close": (-27, ["kenney/bookClose p1.15"]),
    # Small events, played on a struck bell and a glass at other pitches.
    "objective": (-20, ["sfx/bell_02 p0.75 hp200 + sfx/bell_02 @0.16 p1.0 hp200 + sfx/glass_04 @0.16 p0.5 g-8"]),
    "level_up": (-18, ["sfx/bell_01 p0.5 hp150 + sfx/bell_01 @0.14 p0.63 hp150 + sfx/bell_01 @0.28 p0.75 hp150 + sfx/bell_01 @0.42 p1.0 hp150 + sfxb/air_02 @0.1 g-14 in0.3"]),
    "bond_success": (-18, ["sfx/bell_01 p0.63 hp150 + sfx/bell_01 @0.18 p0.75 hp150 + sfx/bell_01 @0.36 p0.945 hp150 + creature1/cute_01 @0.55 g-8"]),
    "bond_fail": (-20, ["sfx/bell_02 p0.63 hp150 + sfx/bell_02 @0.2 p0.53 hp150 + tiny/pouch-shake-01 @0.05 g-6"]),
    "evolve": (-15, ["sfxb/air_01 in1 out0.8 g-4 + sfx/gong_01 @1.0 p0.7 g-3 + sfx/bell_01 @1.0 p0.5 hp150 + sfx/bell_01 @1.2 p0.63 hp150 + sfx/bell_01 @1.4 p0.75 hp150 + sfx/bell_01 @1.6 p1.0 hp150"]),
    "waystone": (-18, ["sfx/gong_02 p0.5 + sfxb/stones_01 p0.6 g2 + sfx/bell_01 @0.3 p0.375 hp100 g-4"]),
    # Heard from far off, out in the land.
    "far_songbird": (-24, ["birds/isaiah658 0.3-2.2 hp1500", "birds/isaiah658 9.9-12.6 hp1500", "birds/isaiah658 13.0-14.3 hp1500", "birds/isaiah658 21.4-22.1 hp1500", "birds/isaiah658 25.0-28.0 hp1500"]),
    "far_meadowlark": (-24, ["nps/WEME 2.1-3.7 hp900 clean", "nps/WEME 11.6-13.3 hp900 clean", "nps/WEME 21.1-22.9 hp900 clean"]),
    "far_raven": (-24, ["nps/RavenBlack 3.8-6.0 hp300 clean", "nps/RavenBlack 6.5-8.9 hp300 clean"]),
    "far_grouse": (-24, ["nps/RuffedGrouse 0.7-11.2 lp500 in0.3 out0.5"]),
    "far_squirrel": (-28, ["nps/redsquirrel 2.3-5.2 out0.3", "nps/redsquirrel 7.9-10.2 in0.05 out0.3"]),
    "far_eagle": (-25, ["nps/BAEA20160912 4.1-7.6 hp900 clean", "nps/BAEA20160912 24.6-27.6 hp900 clean", "nps/BAEA20160912 70.8-74.6 hp900 clean"]),
    "far_loon": (-24, ["nps/COLO2016 16.0-27.0 hp450 clean in0.5 out1", "nps/COLO2016 35.4-45.5 hp450 clean in0.5 out1", "nps/COLO2016 110-120 hp450 clean in0.5 out1"]),
    "far_crane": (-24, ["nps/FLBCSACR 2.4-4.5 hp300 clean", "nps/FLBCSACR 8.9-11.2 hp300 clean", "nps/FLBCSACR 13.1-14.7 hp300 clean"]),
    "far_elk": (-24, ["nps/ElkBugle1 2.7-6.2 hp250 clean out0.5", "nps/ElkBugle2 1.8-5.6 hp200 clean out0.6", "nps/ElkBugle2 12.5-16.6 hp200 clean out0.5"]),
    "far_coyote": (-25, ["nps/Coyotes150315 2.5-8.4 hp350 clean out0.6", "nps/Coyotes150315 8.7-14.4 hp350 clean out0.6", "nps/Coyotes150315 50.8-63.5 hp350 clean out0.8"]),
    "far_wolf": (-24, ["nps/WolvesDec 16.3-25.0 hp220 clean in0.3 out0.8", "nps/WolvesDec 35.6-46.6 hp220 clean in0.3 out0.8", "nps/Wolves20160111T20 63.6-72.4 hp220 clean in0.3 out0.8"]),
    "far_gull": (-25, ["gull/Ambient_1 0-3.0 hp500 clean out0.4", "gull/Ambient_2 hp500 clean", "gull/Ambient_3 hp500 clean", "gull/Ambient_5 hp500 clean"]),
    "far_fox": (-25, ["nps/redfox 0.55-3.2 hp400 clean"]),
    "far_twig": (-28, ["tiny/twigs-break-01 lp3000", "tiny/twigs-break-02 lp3000"]),
    "far_dog": (-28, ["dog/Dog_Bark_1=Dog Bark 1 lp2500 + dog/Dog_Bark_2=Dog Bark 2 @0.5 lp2500", "dog/Dog_Bark_3=Dog Bark 3 lp2500 + dog/Dog_Bark_1=Dog Bark 1 @0.35 lp2500 + dog/Dog_Bark_2=Dog Bark 2 @0.9 lp2500"]),
    "far_drip": (-26, ["tiny/water-drop-01", "tiny/water-drop-02", "tiny/water-drop-03"]),
    "far_stones": (-28, ["sfxb/stones_01 p0.7 lp2500", "sfxb/stones_03 p0.7 lp2500"]),
    "far_gust": (-26, ["nps/WindInTrees 63-72 hp120 in2.5 out3.5", "nps/WindInTrees 214-224 hp120 in2.5 out3.5"]),
}

# Each element adds a little of itself to a creature's voice (aura), to its attacks (cast)
# and to where they land (strike).
ELEMENTS = {
    "ember": (["nps/MapleFire20160814T12 6-6.8 hp400 in0.02 out0.4", "nps/MapleFire20160814T12 30-30.8 hp400 in0.02 out0.4"],
              ["sfx/explosion p1.3 g-2 + sfxb/air_02 p0.7 lp3000 in0.02", "sfx/explosion p1.15 g-2 + sfxb/air_01 0.2-1.2 p0.7 lp3000 in0.02 out0.6"], ["sfx/explosion p1.0 + nps/MapleFire20160814T12 6-7 @0.1 hp400 g6 out0.6"]),
    "verdant": (["steps/leaves01 g6", "steps/leaves02 g6"], ["tiny/twigs-break-02 + fields/Footsteps_In_Forest 7.5-8.5 hp400 g6 + swish/swish-8 p0.6 g-6"], ["tiny/twigs-break-01 + sfx/hit_03 p0.9 g-4", "tiny/twigs-break-02 0-0.5 + sfx/hit_04 p0.9 g-4"]),
    "tide": (["water/bubble_01", "water/bubble_02", "water/bubble_03"], ["water/splash_08 + water/bubble_01 @0.05", "water/splash_04 + water/bubble_03"], ["water/splash_06 + sfx/hit_02", "water/splash_10 + water/splash_02"]),
    "gale": (["sfxb/air_03 lp5000 g-6"], ["sfxb/air_02 lp4500 + swish/swish-9 p0.6", "sfxb/air_01 0-1.2 lp4500 out0.7 + swish/swish-7 p0.6"], ["sfxb/air_03 lp5000 + sfx/hit_02 p0.8"]),
    "terra": (["sfxb/stones_01", "sfxb/stones_02", "sfxb/stones_03"], ["cavein/cave_in 0-0.7 out0.4 p0.9 + sfxb/stones_02"], ["sfx/slam_04 p0.7 + sfxb/stones_01 g3", "sfx/slam_05 p0.7 + sfxb/stones_03 g3"]),
    "frost": (["sfx/glass_05 0-0.5 p1.3 out0.3 g-6", "sfxb/glass_01 p1.4 g-6"], ["sfxb/air_02 hp1500 g-4 + sfxb/glass_02 p1.3 @0.1 g-4", "sfxb/air_02 p1.1 hp1500 g-4 + sfxb/glass_03 p1.3 @0.1 g-4"], ["sfxb/glass_02 p1.1 + sfx/hit_02", "sfxb/glass_03 p1.1 + sfx/hit_01"]),
    "tempest": (["tiny/paralyzer-discharge-01 0-0.3 out0.2 g-6"], ["tiny/paralyzer-discharge-02 0-0.6 out0.3 + sfx/explosion p1.5 @0.1 g-4"], ["sfx/explosion p1.4 + tiny/paralyzer-discharge-01 0-0.4 out0.3"]),
    "umbral": (["rpg/shade14 p0.6 lp1800 g-4", "rpg/shade2 p0.6 lp1800 g-4"], ["rpg/shade6 p0.7 lp2500 + sfxb/air_01 0-1.2 p0.6 lp1200 out0.6"], ["rpg/shade5 p0.6 lp2500 + sfx/hit_03 p0.7"]),
    "astral": (["sfx/bell_02 p1.4 hp600 g-8", "sfx/glass_04 p0.9 hp600 g-8"], ["sfx/bell_01 p1.0 hp300 + sfx/bell_01 @0.07 p1.5 hp300 + sfxb/air_02 hp1000 g-10"], ["sfx/bell_02 p0.75 hp300 + sfx/hit_02"]),
    "none": ([], ["sfxb/air_03 lp4000 + swish/swish-8 p0.7"], ["sfx/hit_03", "sfx/hit_04"]),
}

FOX = ["nps/redfox 0.62-1.45 hp400 clean", "nps/redfox 2.38-3.1 hp400 clean", "nps/redfox 4.22-4.95 hp400 clean", "nps/redfox 7.58-8.4 hp400 clean"]
WHINE = ["dog/Sad_Dog=Sad Dog 0.85-1.75 hp250 clean", "dog/Sad_Dog=Sad Dog 1.95-2.9 hp250 clean", "dog/Sad_Dog=Sad Dog 3.0-3.75 hp250 clean"]
CALF = ["nps/MJ23ElkCalf 0.2-2.15 hp250 clean", "nps/MJ23ElkCalf 3.5-5.75 hp250 clean", "nps/MJ23ElkCalf 6.85-9.0 hp250 clean"]
BISON = ["nps/Bison=YELLMM8K2005914 1.55-2.95 hp60", "nps/Bison=YELLMM8K2005914 5.45-6.4 hp60", "nps/Bison=YELLMM8K2005914 9.2-10.0 hp60"]
LOW_BISON = ["nps/Bison=YELLMM8K2005918 20.4-22.0 hp50", "nps/Bison=YELLMM8K2005918 23.0-25.0 hp50", "nps/Bison=YELLMM8K2005918 26.1-28.3 hp50"]


def pitched(clips, factor, *more):
    return [f"{clip} p{factor} {' '.join(more)}".strip() for clip in clips]


# Voices by the body that makes them. A kind that is missing falls back on "idle".
VOICES = {
    "fox": {"idle": FOX, "happy": ["creature1/cute_01", "creature1/cute_08", "creature1/cute_02"], "warn": ["dog2/dog-growl p1.5 hp150", "dog2/dog-grumble p1.5 hp150"],
            "attack": ["dog/Dog_Bark_2=Dog Bark 2 p1.4", "dog/Dog_Bark_3=Dog Bark 3 p1.4"], "hurt": pitched(WHINE, 1.35)},
    "wolf": {"idle": ["dog2/dog-grumble p0.9", "dog2/dog-growl p0.85"], "warn": ["dog2/dog-snarl p0.85 + dog2/dog-growl p0.8 @0.5", "dog2/dog-growl p0.8 + dog2/dog-snarl p0.9 @0.45"],
             "attack": ["dog/Dog_Bark_1=Dog Bark 1 p0.9", "dog2/dog-snarl p1.1", "dog/Dog_Bark_3=Dog Bark 3 p0.8"], "hurt": pitched(WHINE, 1.0),
             "howl": ["nps/WolvesDec 2.0-9.6 hp220 clean in0.2 out0.8", "nps/WolvesDec 46.6-54.6 hp220 clean in0.2 out0.8", "nps/Wolves20160111T20 4.2-13.0 hp220 clean in0.2 out0.8"]},
    "stag": {"idle": pitched(CALF, 0.75), "warn": pitched(BISON[1:], 1.6), "attack": pitched(BISON, 1.45), "hurt": ["nps/MJ23ElkCalf 6.85-7.8 hp250 clean p0.85 out0.3"],
             "howl": ["nps/ElkBugle1 2.7-6.2 hp250 clean out0.5", "nps/ElkBugle2 1.8-5.6 hp200 clean out0.6"]},
    "fawn": {"idle": pitched(CALF, 1.2), "happy": pitched(["nps/MJ23ElkCalf 0.2-0.8 hp250 clean out0.2", "nps/MJ23ElkCalf 3.5-4.1 hp250 clean out0.2"], 1.5), "warn": pitched(BISON[1:], 2.2),
             "attack": pitched(BISON[1:], 2.0), "hurt": ["nps/MJ23ElkCalf 6.85-7.6 hp250 clean p1.35 out0.25"]},
    "ox": {"idle": LOW_BISON, "happy": pitched(BISON[1:], 1.25), "warn": BISON, "attack": pitched(BISON, 0.9), "hurt": pitched(BISON[1:], 1.3)},
    "moss": {"idle": ["creature1/cute_05 p0.7 lp3500", "creature1/cute_06 p0.7 lp3500", "creature1/cute_09 p0.7 lp3500"], "happy": ["creature1/cute_10 p0.85 lp4500", "creature1/cute_02 p0.8 lp4500"],
             "warn": ["creature1/grunt_05 p1.1", "creature1/grunt_03 p1.1"], "attack": ["creature2/grunt_06 p1.3", "creature1/grunt_04 p1.2"], "hurt": ["creature1/cute_03 p0.8 g4", "creature1/hurt_05 p1.2"]},
    "stone": {"idle": ["beasts/Growl_1=Growl 1 0.2-1.1 p1.1 out0.3 + sfxb/stones_01 g2", "beasts/Growl_2=Growl 2 0.3-1.2 p1.1 out0.3 + sfxb/stones_03 g2"], "happy": ["sfxb/stones_02 p1.3 + creature1/grunt_02 p1.5 g-6", "sfxb/stones_03 p1.3 + creature1/grunt_02 p1.7 g-6"],
              "warn": ["beasts/Growl=Growl 0.2-1.8 out0.5 + loops/rolling p0.8 g-4 out0.3"], "attack": ["creature1/roar_02 p0.8 + sfxb/stones_02 g2", "creature2/roar_04 p0.8 + sfxb/stones_01 g2"], "hurt": ["sfxb/stones_01 p0.8 g4 + creature1/grunt_01 p0.9", "sfxb/stones_02 p0.8 g4 + creature1/grunt_03 p0.8"]},
    "otter": {"idle": ["creature1/burble_01 p1.2", "creature1/burble_02 p1.2", "creature1/cute_07 p1.2 + water/bubble_02 @0.1 g-6"], "happy": ["creature1/cute_04 p1.3 + water/bubble_01 g-6", "creature1/cute_08 p1.3 + water/bubble_02 g-6"],
              "warn": ["creature2/misc_10 p1.4 + water/bubble_03 g-4"], "attack": ["creature1/spit_02 p1.1", "creature1/misc_05 p1.3"], "hurt": ["creature1/hurt_02 p1.3 lp5000", "creature2/misc_17 p1.2"]},
    "walrus": {"idle": ["creature1/grunt_01 p0.8", "creature1/monster_07 p0.9", "creature2/grunt_08 p0.8"], "happy": ["creature1/burp_01 p1.1 + water/bubble_01 g-8"], "warn": ["creature1/monster_04 p0.9", "beasts/Voice_1=Voice 1 p0.8"],
               "attack": ["creature2/monster_20 0-1.2 p1.0 out0.3", "creature1/roar_02 p0.9"], "hurt": ["creature1/monster_06 p1.0", "creature2/grunt_09 p1.0"]},
    "songbird": {"idle": ["birds/isaiah658 1.0-2.1 hp1500", "birds/isaiah658 9.9-11.0 hp1500", "birds/isaiah658 21.4-22.1 hp1500"], "happy": ["birds/isaiah658 25.0-26.4 hp1500", "birds/isaiah658 6.0-7.2 hp1500"],
                 "warn": ["birds/isaiah658 13.0-14.2 hp1500 p0.85"], "attack": ["creature2/attack_03 p1.3", "creature2/bug_10 p1.4"], "hurt": ["creature2/alien_11 p1.5", "creature2/attack_03 p1.7"]},
    "raptor": {"idle": ["nps/BAEA20160912 4.1-7.6 hp900 clean p0.95"], "happy": ["nps/BAEA20160912 47.4-50.4 hp900 clean p1.1"], "warn": ["nps/BAEA20160912 24.6-27.6 hp900 clean p0.85"], "attack": ["creature2/attack_03 p0.8", "creature2/monster_17 p1.3"], "hurt": ["creature2/monster_14 p1.2 g4", "creature2/alien_10 p1.1"]},
    "crow": {"idle": ["nps/RavenBlack 3.85-4.3 hp300 clean p1.1", "nps/RavenBlack 5.65-6.1 hp300 clean p1.1", "nps/RavenBlack 7.35-7.8 hp300 clean p1.1"], "warn": ["nps/RavenBlack 6.55-8.75 hp300 clean p1.2"], "hurt": ["nps/RavenBlack 8.4-8.9 hp300 clean p1.4"]},
    "grouse": {"idle": ["creature2/misc_20 p1.2 lp3000", "creature2/misc_22 p1.0 lp3000"], "warn": ["flap/dragonflap 0-0.5 p2.2 hp120 + flap/dragonflap 0-0.5 @0.14 p2.2 hp120 + flap/dragonflap 0-0.5 @0.28 p2.2 hp120"], "hurt": ["creature2/alien_11 p1.2"]},
    "hare": {"idle": ["creature1/nose p1.5 g-6"], "warn": ["creature2/stomp_01 p1.7 g-3"], "hurt": ["creature1/cute_04 p1.7 hp500", "creature2/misc_17 p1.7 hp500"]},
    "turtle": {"idle": ["creature1/breath p0.9", "creature2/breath_02 p0.7"], "hurt": ["creature1/breath p0.7 g3"]},
    "boar": {"idle": ["boar/boar_0", "boar/boar_0 p0.9", "creature1/grunt_02 p1.3 hp90 + boar/boar_0 @0.2 p1.1"], "warn": ["boar/boar_0 p0.75 + nps/Bison=YELLMM8K2005914 5.45-6.4 hp60 p1.5 g-3"], "attack": ["creature2/monster_10 p1.2", "creature2/monster_08 p1.1"], "hurt": ["creature1/scream_01 p1.3 0-0.7 out0.3 g-3", "creature1/scream_02 0-0.7 p1.3 out0.3 g-3"]},
    "wasp": {"idle": ["insect/insect0", "insect/insect2"], "warn": ["insect/insect0 p1.2 + insect/insect2 p1.1 @0.4"], "attack": ["insect/insect5 p1.2", "insect/insect4 p1.2"], "hurt": ["creature2/bug_08 p1.2", "creature2/bug_12 p1.2"]},
    "spore": {"idle": ["creature2/slime_04 p1.3", "creature2/weird_06 p1.4 lp3000"], "warn": ["creature1/spit_01 p1.0 + sfx/plop_02"], "attack": ["sfx/plop_02 + sfxb/air_03 lp3500 @0.05"], "hurt": ["creature1/cute_03 p1.3 g4", "creature2/slime_08 p1.4"]},
    "ooze": {"idle": ["creature2/slime_02 p0.7", "creature2/slime_08 p0.7", "water/slime_09 p0.7"], "warn": ["water/slime_15 p0.6 + water/bubble_03 p0.6"], "attack": ["water/slime_16 p0.7", "creature2/slime_07 p0.6"], "hurt": ["water/slime_04 p0.8", "water/slime_10 p0.8"]},
    "wisp": {"idle": ["sfx/glass_04 p0.45 hp200 g-3 + rpg/shade15 p1.3 hp800 g-8", "sfx/glass_05 p0.45 hp200 g-3 + rpg/shade3 p1.3 hp800 g-8"], "happy": ["sfx/bell_02 p0.9 hp300 + sfx/bell_02 @0.12 p1.13 hp300"], "warn": ["rpg/shade8 p1.2 hp500"], "attack": ["rpg/shade4 p1.5 hp500"], "hurt": ["rpg/shade1 p1.7 hp500 + sfx/glass_03"]},
    "wraith": {"idle": ["rpg/shade6 p0.8", "rpg/shade10 p0.8"], "warn": ["rpg/shade8 p0.75", "rpg/shade9 p0.75"], "attack": ["rpg/shade12 p0.9", "rpg/shade13 p0.9"], "hurt": ["rpg/shade3 p0.9", "rpg/shade5 p0.9"]},
    "storm": {"idle": ["tiny/paralyzer-discharge-01 0-0.6 p0.6 out0.3"], "attack": ["sfx/explosion p0.8 + tiny/paralyzer-discharge-02 0-0.8 p0.7 out0.4"], "hurt": ["tiny/paralyzer-discharge-01 0-0.4 p0.8 out0.2"]},
    "warden": {"idle": ["beasts/Growl_1=Growl 1 p0.6 0.2-2.9 out0.6 + sfxb/stones_02 p0.5 g3"], "warn": ["beasts/Growl_2=Growl 2 p0.6 0.2-2.8 out0.6 + cavein/cave_in 0-1.5 p0.6 g-6 out1"],
               "attack": ["creature2/roar_04 p0.55 + sfxb/stones_01 p0.6 g3", "creature2/roar_06 p0.55 + sfxb/stones_02 p0.6 g3"], "hurt": ["creature1/grunt_01 p0.55 + sfxb/stones_03 p0.5 g5"],
               "howl": ["creature2/monster_20 p0.5 + creature2/roar_05 p0.5 @0.3 + cavein/cave_in 0-3.5 p0.7 g-6 out2 + snarls/monster-snarl-5 0.1-1.4 p0.5 @0.2 g-3"]},
}
VOICE_LEVELS = {"idle": -19, "happy": -20, "warn": -16, "attack": -16, "hurt": -17, "howl": -16}

# surface: (loudness, clips). A recording of someone walking ends in "*n": n steps are cut out of it.
STEPS = {
    "grass": (-26, ["fields/Footsteps_In_Forest *7 hp90"]),
    "leaves": (-25, ["fields/Footsteps_In_Forest *6 hp250 p0.93"]),
    "dirt": (-26, [f"fantozzi/Sand{side} lp5000 p0.9" for side in ("L1", "L2", "L3", "R1", "R2", "R3")]),
    "stone": (-24, [f"fantozzi/Stone{side}" for side in ("L1", "L2", "L3", "R1", "R2", "R3")]),
    "gravel": (-25, [f"snow/gravel_and_ice_{n}" for n in ("03", "04", "05", "08", "17", "21")]),
    "wood": (-24, ["sfxb/footstep_wood_01 p0.9", "sfxb/footstep_wood_02 p0.9 g3", "sfxb/footstep_wood_03 p0.9", "sfxb/footstep_wood_04 p0.9", "kenney/footstep05 p0.85", "kenney/footstep07 p0.85"]),
    "sand": (-26, ["sand/sand_footsteps *6 hp80"]),
    "snow": (-24, ["snow2/SnowWalk=SnowWalk 0-0.55", "snow2/SnowWalk2 0-0.5", "snow2/SnowWalk=SnowWalk 0-0.55 p0.9", "snow2/SnowWalk2 0-0.5 p0.9"]),
    "mud": (-25, ["tiny/mud-steps-02 *3", "tiny/mud-steps-04 *2"]),
    "water": (-22, ["water/splash_09", "water/splash_10", "water/splash_06", "water/splash_15 p0.9", "water/splash_03 0-0.6 out0.2"]),
}

# Long sounds that repeat without a seam: (overall loudness, seconds of overlap, clips)
LOOPS = {
    "ambience_meadow": (-30, 4, "wind/wind_background hp140 lp3800 g-4 + nps/WindInTrees 92-134 hp200 g-10"),
    "ambience_forest": (-30, 4, "fields/Autumn_Forest 60-108 hp90"),
    "ambience_leaves": (-28, 5, "nps/WindInTrees 95-160 hp110"),
    "ambience_highland": (-29, 4, "wind/wind_background p0.85 hp90 lp2600"),
    "ambience_cold": (-29, 3, "nps/CabinSoundsWind 2.5-24.5 hp120 + wind/wind_background 0-22 hp200 lp2200 g-14"),
    "ambience_desert": (-29, 4, "wind/wind_background p1.1 hp260 lp5200 + fields/Rainforest_Night 220-262 hp5500 g-16"),
    "ambience_savanna": (-31, 4, "fields/Rainforest_Night 200-250 hp4500 g-4 + wind/wind_background hp180 lp3000 g-10"),
    "ambience_dawn": (-31, 4, "nps/DawnChorus 1-61 hp900"),
    "ambience_birds": (-33, 3, "birds/isaiah658 0-29.5 hp1500"),
    "ambience_crickets": (-32, 4, "fields/Night_River 60-110 hp1300"),
    "ambience_crickets_far": (-34, 1.5, "crickets/crickets_1 hp1500"),
    "ambience_frogs": (-31, 3, "nps/ChorusFrogs 3-38 hp900"),
    "ambience_cave": (-31, 3, "drip/atmosbasement hp60 + deep/deep_rumble 5-25 lp220 g-24"),
    "ambience_underwater": (-26, 3, "deep/underwater_or_space 5-35 lp300 g-10 + water/loop_bubbles_02 lp1400 g2 p0.6 + water/loop_bubbles_02 @11 lp1400 g2 p0.6 + water/loop_bubbles_02 @20 lp1400 g2 p0.6"),
    "water_brook": (-27, 1.2, "water/loop_water_01=loop_water_01 g3 + fields/River_High 20-23.4 hp500 g-8"),
    "water_river": (-26, 4, "fields/River_High 60-100"),
    "water_fall": (-22, 4, "fields/River_High 200-240 p0.8 + fields/River_High 120-160 hp1500 g-4"),
    "water_shore": (-28, 4, "river/VistulaShort 110-165 hp120 lp6000"),
    "water_surf": (-25, 5, "fields/Ocean_Surf 60-120"),
    "fire": (-28, 3, "nps/MapleFire20160814T04 20-55 hp90 lp5000 g-6 + nps/MapleFire20160814T12 10-45 hp300 g6"),
    "buzz": (-26, 0.25, "insect/insect0 + insect/insect0 @0.7 p0.97 + insect/insect0 @1.4 p1.03 + insect/insect0 @2.1 p0.95"),
    "pan": (-27, 1.0, "water/loop_rain 0-6.5 hp1800 g14 + nps/MapleFire20160814T12 6-12.5 hp1500"),
}

# title: (overall loudness, clip). Songs are played through, loops never end.
MUSIC = {
    "music_menu": (-22, "music/orch/a out4"), "music_day_1": (-23, "music/explore/a out4"), "music_day_2": (-23, "music/harp/a out4"), "music_day_3": (-23, "music/harvest/a out4"),
    "music_night_1": (-24, "music/moon/a out4"), "music_night_2": (-24, "music/dreams/a out4"), "music_village_1": (-23, "music/inn/a out3"), "music_village_2": (-23, "music/market/a out3"),
    "music_battle": (-21, "music/pursuit/a"), "music_boss": (-20, "music/boss/a"),
}

# --- How it is made ---

_root = Path()


def find(name):
    """"pack/part of a file name", or "pack/anything=exact stem"."""
    pack, part = name.split("/", 1)
    exact = part.split("=")[1] if "=" in part else None
    folder = _root / PACKS[pack]
    if pack == "music":
        return next(path for path in sorted((folder / part.split("/")[0]).iterdir()) if path.stem == part.split("/")[1])
    files = [path for path in sorted(folder.rglob("*")) if path.suffix.lower() in (".wav", ".ogg", ".mp3", ".flac") and "__MACOSX" not in path.parts and "Raw" not in path.parts]
    wanted = exact or part
    hits = [path for path in files if path.stem == wanted] or [path for path in files if path.stem.endswith(wanted)] or [path for path in files if wanted in path.stem]
    if exact and not any(path.stem == exact for path in files):
        hits = [path for path in files if exact in path.stem]
    # "hit_01" means "sfx100v2_hit_01" and not "sfx100v2_wood_hit_01".
    if hits and all(path.stem.endswith(wanted) for path in hits):
        shortest = min(len(path.stem) for path in hits)
        hits = [path for path in hits if len(path.stem) == shortest]
    stems = {path.stem for path in hits}
    if len(stems) != 1:
        raise SystemExit(f"{name}: {len(stems)} files fit {sorted(stems)[:5]}")
    return hits[0]


def read(path, start=0.0, end=None):
    with soundfile.SoundFile(path) as file:
        file.seek(int(start * file.samplerate))
        count = -1 if end is None else int((end - start) * file.samplerate)
        sound = file.read(count, always_2d=True, dtype="float32")
        rate = file.samplerate
    sound = sound[:, :2]
    if rate != RATE:
        ratio = np.gcd(rate, RATE)
        sound = signal.resample_poly(sound, RATE // ratio, rate // ratio, axis=0)
    return sound


def repitch(sound, factor):
    if abs(factor - 1.0) < 1e-3:
        return sound
    length = max(int(len(sound) / factor), 16)
    if factor > 1.0:
        sound = band(sound, None, RATE * 0.48 / factor)
    at = np.linspace(0, len(sound) - 1, length)
    return np.stack([np.interp(at, np.arange(len(sound)), channel) for channel in sound.T], 1).astype("float32")


def band(sound, low, high):
    for edge, kind in ((low, "highpass"), (high, "lowpass")):
        if edge and edge < RATE * 0.49:
            sound = signal.sosfilt(signal.butter(3, edge, kind, fs=RATE, output="sos"), sound, axis=0)
    return sound


def clean(sound, path, start, end):
    """Lowers whatever is always there, as it sounds in the quietest moments of the recording."""
    around = read(path, max(start - 3.0, 0.0), end + 3.0)
    result = []
    for channel in range(sound.shape[1]):
        _, _, room = signal.stft(around[:, channel], RATE, nperseg=2048)
        _, _, picture = signal.stft(sound[:, channel], RATE, nperseg=2048)
        floor = np.percentile(np.abs(room), 25, axis=1, keepdims=True) * 2.6
        power = np.abs(picture) ** 2
        mask = np.clip(1.0 - (floor ** 2) / (power + 1e-12), 0.0, 1.0)
        mask = signal.convolve2d(mask, np.ones((3, 5)) / 15.0, mode="same")
        _, back = signal.istft(picture * (0.03 + 0.97 * mask), RATE, nperseg=2048)
        result.append(back[:len(sound)])
    return np.stack(result, 1).astype("float32")


def fade(sound, seconds_in, seconds_out):
    sound = sound.copy()
    for seconds, is_end in ((seconds_in, False), (seconds_out, True)):
        count = min(int(seconds * RATE), len(sound))
        if count > 1:
            ramp = (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, count)))[:, None].astype("float32")
            if is_end:
                sound[-count:] *= ramp[::-1]
            else:
                sound[:count] *= ramp
    return sound


def parse(text):
    words = text.split()
    # File names can hold blanks after an "=".
    name = words.pop(0)
    while words and not re.fullmatch(r"[\d.]+-[\d.]+|p[\d.]+|hp\d+|lp\d+|clean|g-?[\d.]+|@[\d.]+|in[\d.]+|out[\d.]+|\*\d+", words[0]):
        name += " " + words.pop(0)
    clip = {"name": name, "start": 0.0, "end": None, "p": 1.0, "hp": None, "lp": None, "clean": False, "g": 0.0, "at": 0.0, "in": 0.002, "out": 0.02, "cut": 0}
    for word in words:
        if word == "clean":
            clip["clean"] = True
        elif word[0].isdigit():
            clip["start"], clip["end"] = map(float, word.split("-"))
        elif word[0] == "*":
            clip["cut"] = int(word[1:])
        elif word[0] == "@":
            clip["at"] = float(word[1:])
        else:
            key = re.match(r"[a-z]+", word)[0]
            value = float(word[len(key):])
            clip[key] = clip[key] * value if key == "p" else value
    return clip


def render(clip, trims=True):
    path = find(clip["name"])
    end = clip["end"] or soundfile.info(path).duration
    sound = read(path, clip["start"], clip["end"])
    if clip["clean"]:
        sound = clean(sound, path, clip["start"], end)
    sound = band(sound, clip["hp"], clip["lp"])
    if trims:
        sound = trim(sound)
    sound = repitch(sound, clip["p"])
    return fade(sound, clip["in"], clip["out"]) * 10 ** (clip["g"] / 20)


def trim(sound):
    level = np.abs(sound).max(1)
    loud = np.nonzero(level > max(level.max() * 0.012, 1e-5))[0]
    if len(loud) == 0:
        return sound
    return sound[max(loud[0] - int(0.004 * RATE), 0):loud[-1] + int(0.02 * RATE)]


def loudest(sound):
    window = min(int(0.1 * RATE), len(sound))
    power = np.convolve((sound ** 2).mean(1), np.ones(window) / window, "valid" if len(sound) > window else "same")
    return 10 * np.log10(power.max() + 1e-12)


def level(sound, target, measure=loudest):
    sound = sound * 10 ** ((target - measure(sound)) / 20)
    # Peaks are rounded off rather than clipped.
    peak = np.abs(sound).max()
    if peak > 0.89:
        over = np.abs(sound) > 0.6
        sound[over] = np.sign(sound[over]) * (0.6 + 0.29 * np.tanh((np.abs(sound[over]) - 0.6) / 0.29))
    return sound


def average(sound):
    return 10 * np.log10((sound ** 2).mean() + 1e-12)


def mix(text, trims=True):
    clips = [parse(part) for part in text.split(" + ")]
    sounds = [(int(clip["at"] * RATE), render(clip, trims)) for clip in clips]
    channels = max(sound.shape[1] for _, sound in sounds)
    total = np.zeros((max(at + len(sound) for at, sound in sounds), channels), "float32")
    for at, sound in sounds:
        total[at:at + len(sound)] += sound
    return total


def loop(text, overlap):
    """The end is laid over the beginning, so that it can go round for ever."""
    parts = [parse(part) for part in text.split(" + ")]
    sounds = [(int(part["at"] * RATE), render(part, False)) for part in parts]
    # Everything that starts at once is cut to the shortest that is long enough.
    length = max(at + len(sound) for at, sound in sounds if at > 0) if any(at for at, _ in sounds) else 0
    length = max(length, min(len(sound) for at, sound in sounds if at == 0))
    total = np.zeros((length, 2), "float32")
    for at, sound in sounds:
        piece = sound[:length - at]
        total[at:at + len(piece)] += piece if piece.shape[1] == 2 else np.repeat(piece, 2, 1)
    count = min(int(overlap * RATE), length // 3)
    ramp = np.sqrt(np.linspace(0, 1, count, dtype="float32"))[:, None]
    head = total[:count] * ramp + total[-count:] * ramp[::-1]
    return np.concatenate([head, total[count:-count]])


def cut_steps(clip):
    """The clearest single steps out of a recording of someone walking."""
    count = clip.pop("cut")
    clip = {**clip, "cut": 0}
    whole = render(clip, False)
    mono = np.abs(band(whole, 400, None)).max(1)
    envelope = signal.sosfiltfilt(signal.butter(2, 25, fs=RATE, output="sos"), mono)
    peaks, facts = signal.find_peaks(envelope, distance=int(0.33 * RATE), height=np.percentile(envelope, 70))
    middle = np.median(facts["peak_heights"])
    # Neither the loudest, which are stumbles, nor the faintest.
    order = sorted(range(len(peaks)), key=lambda i: abs(np.log(facts["peak_heights"][i] / middle)))[:count]
    steps = []
    for index in sorted(order):
        start = max(peaks[index] - int(0.09 * RATE), 0)
        steps.append(fade(trim(whole[start:start + int(0.36 * RATE)]), 0.008, 0.10))
    return steps


def write(name, sound, is_long=False):
    OUT.mkdir(parents=True, exist_ok=True)
    if is_long or len(sound) > 1.6 * RATE:
        # Long calls are kept compressed as well.
        sound = sound if is_long else sound.mean(1, keepdims=True)
        path = OUT / f"{name}.ogg"
        # The encoder overflows its stack when it is given minutes at once.
        with soundfile.SoundFile(path, "w", RATE, sound.shape[1], format="OGG", subtype="VORBIS", compression_level=0.62) as file:
            for at in range(0, len(sound), RATE):
                file.write(sound[at:at + RATE])
    else:
        soundfile.write(OUT / f"{name}.wav", sound.mean(1), RATE, subtype="PCM_16")


def make_shot(name, target, clips):
    for index, text in enumerate(clips):
        seed = fade(level(mix(text), target), 0.001, 0.015)
        write(f"{name}_{index + 1}", seed)


def make_steps(surface, target, clips):
    steps = []
    for text in clips:
        clip = parse(text)
        steps += cut_steps(clip) if clip["cut"] else [trim(render(clip))[:int(0.6 * RATE)]]
    random = np.random.default_rng(zlib.crc32(surface.encode()))
    thump = trim(render(parse("creature2/stomp_01 lp170")))
    for index, step in enumerate(steps):
        step = step.mean(1, keepdims=True)
        write(f"step_{surface}_{index + 1}", fade(level(step, target), 0.003, 0.05))
        # A running foot comes down harder and leaves sooner, with weight behind it.
        run = fade(repitch(step, random.uniform(0.92, 0.99))[:int(0.30 * RATE)], 0.001, 0.11)
        run = level(run, target)
        weight = level(fade(thump.mean(1, keepdims=True)[:int(0.16 * RATE)], 0.002, 0.12), target - (6 if surface not in ("water", "snow") else 10))
        both = np.zeros((max(len(run), len(weight)), 1), "float32")
        both[:len(run)] += run
        both[:len(weight)] += weight
        write(f"run_{surface}_{index + 1}", fade(level(both, target + 3), 0.001, 0.05))


def job(task):
    global _root
    kind, root, name, data = task
    _root = Path(root)
    if kind == "shot":
        make_shot(name, *data)
    elif kind == "steps":
        make_steps(name, *data)
    elif kind == "loop":
        write(name, level(loop(data[2], data[1]), data[0], average), True)
    else:
        sound = render(parse(data[1]))
        write(name, level(sound if sound.shape[1] == 2 else np.repeat(sound, 2, 1), data[0], average), True)
    return name


def main():
    root, wanted = sys.argv[1], sys.argv[2:]
    tasks = [("shot", root, name, data) for name, data in SHOTS.items()]
    for element, groups in ELEMENTS.items():
        for kind, target, clips in zip(("aura", "cast", "strike"), (-26, -18, -16), groups):
            if clips:
                tasks.append(("shot", root, f"{kind}_{element}", (target, clips)))
    for voice, kinds in VOICES.items():
        tasks += [("shot", root, f"voice_{voice}_{kind}", (VOICE_LEVELS[kind], clips)) for kind, clips in kinds.items()]
    tasks += [("steps", root, surface, data) for surface, data in STEPS.items()]
    tasks += [("loop", root, name, data) for name, data in LOOPS.items()]
    tasks += [("music", root, name, data) for name, data in MUSIC.items()]
    tasks = [task for task in tasks if not wanted or any(part in task[2] for part in wanted)]
    with ProcessPoolExecutor(10) as pool:
        done = list(pool.map(job, tasks))
    print(f"{len(done)} sounds, {sum(path.stat().st_size for path in OUT.iterdir() if path.suffix != '.import') / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
