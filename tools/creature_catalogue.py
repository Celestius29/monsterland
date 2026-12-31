"""Every creature of MONSTERLAND as data: elements, statuses, passives, abilities and the
27 families. tools/build_creature_data.py turns it into the .tres files the game reads,
so change it here and not there.
"""

# id: name, identity, colour, strong against, status
ELEMENTS = {
    "ember": ("Ember", "Fire and heat", (1.0, .45, .14), "burning"),
    "verdant": ("Verdant", "Growth and life", (.55, .78, .28), "entangled"),
    "tide": ("Tide", "Water and flow", (.22, .66, .80), "soaked"),
    "gale": ("Gale", "Wind and sky", (.72, .84, .95), "staggered"),
    "terra": ("Terra", "Earth and stone", (.72, .60, .45), "cracked"),
    "frost": ("Frost", "Ice and stillness", (.60, .88, 1.0), "chilled"),
    "tempest": ("Tempest", "Lightning and storms", (.52, .60, 1.0), "shocked"),
    "umbral": ("Umbral", "Shadow and the unseen", (.62, .38, .95), "dimmed"),
    "astral": ("Astral", "Light and stars", (1.0, .86, .50), "dazzled"),
}
ORDER = ["none"] + list(ELEMENTS)

# The canonical chart. Rows attack, columns defend, both in this order. Umbral and Astral
# are not part of it and must never be given values here.
CHARTED = "ember verdant tide gale terra frost tempest".split()
CHART = {
    "ember": (0, 10, -10, -2, -4, 8, -3),
    "verdant": (-10, 0, 8, -3, 5, -7, -2),
    "tide": (10, -8, 0, 2, 6, -3, -5),
    "gale": (2, 4, -2, 0, 5, -5, -10),
    "terra": (5, -5, -6, -4, 0, 3, 10),
    "frost": (-8, 7, 3, 5, -3, 0, -4),
    "tempest": (3, 2, 7, 10, -10, 4, 0),
}

# How much of an elemental ability is plain force, which no element can shrug off.
FORCE = dict(strike=.45, dash=.45, projectile=0, burst=0, cone=0, volley=0, zone=0, mend=0, ward=0,
             stone_toss=.5, quake=.35, warden_slam=.4, faultline=.3, feather_fan=.4, thorn_volley=.4, hail=.35, rime_shard=.3, squall=.2, undertow=.25, sandblast=.3)
# Abilities that draw on what is around their user: where, and how much is added.
FAVOURS = dict(brine_jet=("water", .2), tidal_rush=("water", .3), undertow=("water", .3), deep_song=("water", .3), coil_crush=("water", .2), charged_ground=("water", .3),
               chain_sparks=("water", .15), whiteout=("snow", .25), frost_breath=("snow", .2), black_ice=("snow", .3), hail=("snow", .15), ice_lunge=("snow", .15),
               thunderclap=("storm", .3), storm_breath=("storm", .25), arc_bolt=("storm", .2), squall=("storm", .2), wildfire=("volcanic", .25), magma_pool=("volcanic", .3), ash_breath=("volcanic", .2))

# id: name, seconds, fields, description
STATUSES = {
    "burning": ("Burning", 4, dict(drain=.018), "Loses health until the fire goes out."),
    "entangled": ("Entangled", 3.5, dict(speed_factor=.35), "Vines hold its legs."),
    "soaked": ("Soaked", 6, dict(attack_factor=.85, speed_factor=.9), "Heavy with water. Hits less hard."),
    "staggered": ("Staggered", 1.2, dict(speed_factor=.5, interrupts=True), "Blown off balance, and out of whatever it was doing."),
    "cracked": ("Cracked", 6, dict(defence_factor=.7), "Its guard is broken."),
    "chilled": ("Chilled", 4.5, dict(speed_factor=.55, attack_factor=.93), "Stiff with cold."),
    "shocked": ("Shocked", .9, dict(speed_factor=.1, interrupts=True), "Every muscle locks for a moment."),
    "dimmed": ("Dimmed", 6, dict(attack_factor=.75), "Cannot see well enough to hit hard."),
    "dazzled": ("Dazzled", 5, dict(attack_factor=.85, defence_factor=.85), "Blinking away the light."),
}

# id: name, fields, description
PASSIVES = {
    "thick_coat": ("Thick Coat", dict(defence_factor=1.12, resistances={"frost": .25}), "Blows sink into its fur, and so does the cold."),
    "stone_plates": ("Stone Plates", dict(defence_factor=1.22, speed_factor=.94, resistances={"ember": .15}), "Hard to hurt or to burn, and not in a hurry."),
    "hot_blood": ("Hot Blood", dict(status_bonus=.15), "Its attacks leave their mark more often."),
    "deep_roots": ("Deep Roots", dict(regeneration=.012), "Its wounds close by themselves."),
    "slick_hide": ("Slick Hide", dict(status_resistance=.5, resistances={"tide": .2}), "Little sticks to it, water least of all."),
    "tailwind": ("Tailwind", dict(speed_factor=1.14), "The air helps it along."),
    "thorned": ("Thorned", dict(thorns=.25), "Whoever strikes it up close is hurt too."),
    "big_heart": ("Big Heart", dict(health_factor=1.15), "There is a lot of it to wear down."),
    "overcharge": ("Overcharge", dict(desperation=1.4), "Hits hardest when it is nearly beaten."),
    "night_hunter": ("Night Hunter", dict(night_factor=1.22), "Stronger after dark."),
    "daybright": ("Daybright", dict(day_factor=1.16), "Stronger under the sun."),
    "lifedrinker": ("Lifedrinker", dict(leech=.18), "Takes back some of what it deals."),
    "keen_strike": ("Keen Strike", dict(attack_factor=1.10), "Knows where it hurts."),
    "still_mind": ("Still Mind", dict(status_resistance=.3, regeneration=.006), "Hard to upset."),
    "glass_edge": ("Glass Edge", dict(attack_factor=1.25, defence_factor=.85), "All blade, no shield."),
    "unmoved": ("Unmoved", dict(health_factor=1.08, defence_factor=1.1, status_resistance=.2), "It was here before you."),
}

# id: name, element, kind, power, cooldown, reach, radius, wind-up, status chance, extra, description
# Kinds: strike projectile burst mend dash cone volley ward zone
ABILITIES = {
    "nip": ("Nip", "none", "strike", 9, 1.3, 1.5, 0, 0.42, 0, {}, "A quick bite."),
    "ram": ("Ram", "none", "strike", 14, 2.0, 2.2, 0, 0.52, 0, {}, "A heavy shove with the head."),
    "rake": ("Rake", "none", "strike", 11, 1.1, 1.9, 0, 0.46, 0, {}, "Claws, twice as fast as you expect."),
    "stomp": ("Stomp", "none", "burst", 14, 3.4, 3, 3.0, 0.62, 0, {}, "One foot, a lot of weight."),
    "spark_spit": ("Spark Spit", "ember", "projectile", 13, 3.2, 16, 0, 0.42, .25, dict(speed=17), "Spits a clot of burning resin."),
    "wildfire": ("Wildfire", "ember", "burst", 24, 7, 4, 4.5, .60, .5, {}, "Bursts into flame, scorching everything near."),
    "cinder_dash": ("Cinder Dash", "ember", "dash", 18, 5, 6, 0, 0.55, .3, dict(speed=14), "Runs straight through, trailing sparks."),
    "ash_breath": ("Ash Breath", "ember", "cone", 20, 6, 6, 0, .55, .45, {}, "Breathes out what it has been smouldering on."),
    "magma_pool": ("Magma Pool", "ember", "zone", 7, 10, 14, 2.8, .70, .2, dict(seconds=5), "Melts the ground under an enemy."),
    "coal_hide": ("Coal Hide", "ember", "ward", 34, 12, 3, 0, .40, 0, dict(seconds=7), "Its skin sets like slag."),
    "sunflare": ("Sunflare", "ember", "volley", 10, 6.5, 20, 0, .55, .2, dict(speed=20, count=5), "Five feathers of fire."),
    "bramble_lash": ("Bramble Lash", "verdant", "strike", 15, 2.8, 3.2, 0, 0.48, .25, {}, "Whips out a thorned vine."),
    "greenmend": ("Greenmend", "verdant", "mend", 26, 10, 8, 8, .60, 0, {}, "Pollen that closes wounds."),
    "root_snare": ("Root Snare", "verdant", "zone", 5, 9, 14, 3.0, .60, .6, dict(seconds=4), "Roots rise and take hold."),
    "thorn_volley": ("Thorn Volley", "verdant", "volley", 8, 5, 17, 0, .40, .1, dict(speed=24, count=4), "A handful of thorns, thrown hard."),
    "bark_ward": ("Bark Ward", "verdant", "ward", 38, 12, 3, 0, .45, 0, dict(seconds=8), "Grows a second skin of bark."),
    "petal_storm": ("Petal Storm", "verdant", "cone", 21, 6.5, 7, 0, .55, .3, {}, "Soft petals, sharp edges."),
    "brine_jet": ("Brine Jet", "tide", "projectile", 12, 2.8, 18, 0, 0.42, .25, dict(speed=22), "A hard jet of salt water."),
    "undertow": ("Undertow", "tide", "burst", 22, 7.5, 4, 5, .60, .5, {}, "A ring of water that crashes inwards."),
    "tidal_rush": ("Tidal Rush", "tide", "dash", 18, 5, 7, 0, 0.55, .35, dict(speed=13), "Rides its own wave."),
    "coil_crush": ("Coil Crush", "tide", "strike", 22, 4, 2.6, 0, .50, .3, {}, "Wraps round, and squeezes."),
    "soft_rain": ("Soft Rain", "tide", "mend", 22, 9, 9, 9, .60, 0, {}, "Rain that washes hurt away."),
    "deep_song": ("Deep Song", "tide", "zone", 7, 10, 18, 3.4, .80, .4, dict(seconds=5), "A note so low that the ground turns to water."),
    "brine_shell": ("Brine Shell", "tide", "ward", 34, 12, 3, 0, .40, 0, dict(seconds=7), "Water, held still."),
    "gust_dart": ("Gust Dart", "gale", "projectile", 11, 2.2, 20, 0, 0.34, .15, dict(speed=28), "A blade of moving air."),
    "squall": ("Squall", "gale", "burst", 21, 7, 4, 5.5, .50, .5, {}, "A sudden storm around the wings."),
    "stoop": ("Stoop", "gale", "dash", 19, 4.6, 8, 0, 0.55, .3, dict(speed=17), "Folds its wings and falls on you."),
    "feather_fan": ("Feather Fan", "gale", "volley", 8, 4.8, 18, 0, .35, .12, dict(speed=27, count=5), "Quills, thrown in a fan."),
    "headwind": ("Headwind", "gale", "cone", 17, 5.5, 8, 0, .45, .6, {}, "One beat of its wings, and you are walking backwards."),
    "stone_toss": ("Stone Toss", "terra", "projectile", 15, 3.6, 15, 0, .45, .2, dict(speed=15), "Flicks a stone with surprising aim."),
    "quake": ("Quake", "terra", "burst", 26, 8, 4, 5, .75, .5, {}, "Stamps hard enough to crack the ground."),
    "boulder_charge": ("Boulder Charge", "terra", "dash", 23, 6, 7, 0, 0.7, .35, dict(speed=11), "Tucks its head in, and does not stop."),
    "stone_ward": ("Stone Ward", "terra", "ward", 46, 13, 3, 0, .50, 0, dict(seconds=9), "Closes its plates."),
    "sandblast": ("Sandblast", "terra", "cone", 17, 5.5, 6.5, 0, .45, .4, {}, "A breath of grit."),
    "faultline": ("Faultline", "terra", "zone", 9, 10, 15, 3.2, .80, .35, dict(seconds=4), "The ground opens and grinds."),
    "rime_shard": ("Rime Shard", "frost", "projectile", 13, 3, 18, 0, 0.42, .3, dict(speed=21), "A splinter of blue ice."),
    "whiteout": ("Whiteout", "frost", "burst", 22, 7.5, 4, 5, .60, .6, {}, "A blast of freezing powder."),
    "ice_lunge": ("Ice Lunge", "frost", "dash", 19, 5, 7, 0, 0.55, .35, dict(speed=13), "Slides in low, claws first."),
    "frost_breath": ("Frost Breath", "frost", "cone", 19, 6, 6.5, 0, .55, .6, {}, "The air itself goes white."),
    "hail": ("Hail", "frost", "volley", 9, 5.6, 18, 0, .45, .15, dict(speed=22, count=5), "A fistful of winter."),
    "snow_ward": ("Snow Ward", "frost", "ward", 36, 12, 3, 0, .45, 0, dict(seconds=8), "Snow packs hard around it."),
    "black_ice": ("Black Ice", "frost", "zone", 5, 9, 15, 3.4, .60, .6, dict(seconds=5), "Nothing to see, and nothing to stand on."),
    "static_snap": ("Static Snap", "tempest", "strike", 13, 1.8, 2.0, 0, 0.42, .18, {}, "A bite with a charge behind it."),
    "arc_bolt": ("Arc Bolt", "tempest", "projectile", 13, 2.8, 20, 0, 0.42, .2, dict(speed=36), "Fast, bright, and gone."),
    "thunderclap": ("Thunderclap", "tempest", "burst", 24, 7.5, 4, 5, .60, .5, {}, "You feel it before you hear it."),
    "flash_step": ("Flash Step", "tempest", "dash", 18, 4.4, 9, 0, 0.45, .25, dict(speed=26), "It is there, and then it is behind you."),
    "chain_sparks": ("Chain Sparks", "tempest", "volley", 8, 5, 18, 0, .40, .12, dict(speed=30, count=5), "Sparks that go looking for someone."),
    "storm_breath": ("Storm Breath", "tempest", "cone", 23, 6.5, 8, 0, .60, .35, {}, "A thunderhead, breathed out."),
    "charged_ground": ("Charged Ground", "tempest", "zone", 7, 10, 16, 3.2, .60, .25, dict(seconds=5), "Lightning that has not left yet."),
    "shade_claw": ("Shade Claw", "umbral", "strike", 14, 1.9, 2.1, 0, 0.46, .2, {}, "Its shadow gets there first."),
    "gloam_bolt": ("Gloam Bolt", "umbral", "projectile", 13, 2.6, 18, 0, .40, .2, dict(speed=14), "A slow, cold light that hurts."),
    "night_rush": ("Night Rush", "umbral", "dash", 19, 4.6, 8, 0, 0.6, .3, dict(speed=20), "Crosses the dark in one step."),
    "dread_howl": ("Dread Howl", "umbral", "burst", 20, 7, 4, 6, .60, .7, {}, "Every lamp nearby burns lower."),
    "dusk_breath": ("Dusk Breath", "umbral", "cone", 21, 6.2, 7, 0, .55, .45, {}, "Breathes out an evening."),
    "void_pool": ("Void Pool", "umbral", "zone", 8, 10, 16, 3.0, .70, .4, dict(seconds=5), "A hole where the ground should be."),
    "veil": ("Veil", "umbral", "ward", 32, 11, 3, 0, .30, 0, dict(seconds=7), "Hard to hit what you cannot quite see."),
    "star_shard": ("Star Shard", "astral", "projectile", 13, 2.7, 20, 0, 0.42, .2, dict(speed=26), "A splinter of last night's sky."),
    "dawn_burst": ("Dawn Burst", "astral", "burst", 22, 7.5, 4, 5.5, .60, .5, {}, "Morning, all at once."),
    "halo_mend": ("Halo Mend", "astral", "mend", 30, 11, 9, 9, .70, 0, {}, "A ring of light that knits what is broken."),
    "comet_dash": ("Comet Dash", "astral", "dash", 18, 4.8, 9, 0, 0.5, .25, dict(speed=22), "Leaves a tail behind it."),
    "starfall": ("Starfall", "astral", "volley", 9, 6, 22, 0, .55, .15, dict(speed=24, count=6), "Six small stars."),
    "aegis": ("Aegis", "astral", "ward", 42, 13, 3, 0, .45, 0, dict(seconds=8), "Light with an edge to stand behind."),
    "sunbeam": ("Sunbeam", "astral", "cone", 20, 6, 9, 0, .60, .5, {}, "Looks at you, and shines."),
    "lumen_bolt": ("Lumen Bolt", "astral", "projectile", 16, .7, 40, 0, .05, .06, dict(speed=34), "Crystal light, focused through the staff."),
    "gore": ("Gore", "none", "dash", 17, 4.6, 8, 0, 0.85, 0, dict(speed=10.5), "Head down, and straight at you."),
    "pounce": ("Pounce", "none", "dash", 13, 4.2, 6, 0, 0.68, 0, dict(speed=11.5), "All four feet leave the ground."),
    "sting": ("Ember Sting", "ember", "strike", 9, 1.6, 1.3, 0, 0.42, .30, {}, "A hot needle."),
    "spore_burst": ("Spore Burst", "verdant", "burst", 9, 5, 3, 3.4, .45, .7, {}, "A cough of spores that take root in anything."),
    "stone_fist": ("Stone Fist", "terra", "strike", 21, 2.4, 2.0, 0, 0.75, .30, {}, "Slow to rise. Do not be there when it falls."),
    "mire_lash": ("Mire Lash", "tide", "strike", 12, 2.2, 2.4, 0, 0.6, .35, {}, "A rope of mud, thrown out and pulled back."),
    "mire_pool": ("Mire Pool", "tide", "zone", 6, 7, 9, 2.4, .60, .5, dict(seconds=5), "Ground you would rather not stand on."),
    "warden_slam": ("Hollow Slam", "terra", "burst", 30, 4.5, 6, 6.5, 1.1, .2, {}, "Both fists, straight down."),
    "warden_volley": ("Gloam Volley", "umbral", "projectile", 15, 5, 34, 0, .70, .1, dict(speed=15), "Five bolts, spread wide."),
}

# How a body carries each ability out. The rest follow from their kind.
MOTIONS = dict(
    strike="bite", projectile="spit", volley="spit", burst="stamp", mend="call", ward="call", zone="call", cone="breathe", dash="pounce",
    ram="ram", rake="claw", bramble_lash="lash", coil_crush="lash", shade_claw="claw", stone_fist="punch", mire_lash="lash", sting="peck",
    gore="charge", boulder_charge="charge", tidal_rush="charge", cinder_dash="charge", dread_howl="call", spore_burst="call", squall="call",
    quake="stamp", stone_toss="ram", feather_fan="call")
# Seconds of helplessness after it.
RECOVERIES = dict(strike=.45, projectile=.35, volley=.45, burst=.70, mend=.4, ward=.3, zone=.45, cone=.75, dash=.75, stone_fist=.9, warden_slam=.9, gore=1.1, boulder_charge=1.0, lumen_bolt=0)

# Shares of the average form of its stage: health, attack, defence, speed
ROLES = {
    "even": (1, 1, 1, 1), "fast": (.86, 1.08, .82, 1.2), "heavy": (1.2, 1.1, 1.2, .82), "ranged": (.9, 1.16, .86, 1.0),
    "guard": (1.28, .84, 1.35, .84), "support": (1.12, .84, 1.08, 1.0), "control": (1.02, 1.0, 1.0, .94),
}
STAGES = {1: (40, 11, 9, 4.9), 2: (86, 20, 15, 5.7), 3: (128, 28, 22, 6.1)}
REWARDS = {1: 16, 2: 52, 3: 120}

# element: common material, uncommon material, stone
MATERIALS = {
    "ember": ("cinder_ash", "heat_gland", "emberstone"), "verdant": ("green_sap", "bloom_pollen", "verdantstone"),
    "tide": ("tide_scale", "river_pearl", "tidalstone"), "gale": ("flight_feather", "wind_sac", "galestone"),
    "terra": ("hard_plate", "geode_chip", "terrastone"), "frost": ("rime_tuft", "frost_gland", "froststone"),
    "tempest": ("static_tuft", "storm_crystal", "tempeststone"), "umbral": ("shadow_shred", "dusk_essence", "umbralstone"),
    "astral": ("star_dust", "halo_fragment", "astralstone"),
}

CALM, SKITTISH, TERRITORIAL, HOSTILE = range(4)
# Levels above the usual for the distance from the start.
DANGER = dict(meadow=0, savanna=1, elderwood=2, dunes=3, redpine_highlands=3, frostfell=5)


def F(id, name, role, size, abilities, passive, text, mood=None, **more):
    """One form. `size` is collision radius and height in metres."""
    return dict(id=id, name=name, role=role, size=size, abilities=abilities.split(), passive=passive, text=text, mood=mood, **more)


def to(into, level, **more):
    return dict(into=into, level=level, **more)


# Each family: element, lineage, moods by stage, voice, pitch of the youngest, bond difficulty of
# the youngest, forms. Forms after the first list how they are reached in `via`.
FAMILIES = [
    dict(element="ember", lineage="cinder", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.20, night=False, forms=[
        F("cindlet", "Cindlet", "even", (.24, .62), "nip spark_spit", "hot_blood", "A kit with a coal-bright mane. It naps in old campfires and wakes hungry."),
        F("pyremane", "Pyremane", "even", (.45, 1.4), "nip spark_spit wildfire", "hot_blood", "Its mane burns hotter the longer it runs. Grass grows back greener behind it.", via=to("", 12)),
        F("solmane", "Solmane", "fast", (.55, 1.75), "rake cinder_dash wildfire", "glass_edge", "It ran at the horizon until some of the sun came off on it.", via=to("", 26, hour="day", bond=30, calling="Speed and fire. Hits hard, and is easily hurt.")),
        F("emberward", "Emberward", "guard", (.62, 1.65), "ram coal_hide ash_breath", "thick_coat", "Sleeps across doorways. No house it has chosen has ever gone cold.", via=to("", 26, hour="night", bond=30, calling="A guardian. Slow, thick-coated, and hard to move."))]),
    dict(element="ember", lineage="basalt", moods=(TERRITORIAL, TERRITORIAL, HOSTILE), bond=.34, night=False, forms=[
        F("smoldkit", "Smoldkit", "heavy", (.27, .66), "rake spark_spit", "stone_plates", "Its back is still soft enough to scratch. Give it a year."),
        F("ashclaw", "Ashclaw", "heavy", (.52, 1.35), "rake ash_breath cinder_dash", "stone_plates", "It walks the edges of old lava flows and leaves footprints that smoke.", via=to("", 14)),
        F("calderox", "Calderox", "heavy", (.80, 1.95), "ram magma_pool wildfire", "stone_plates", "A small volcano with opinions.", via=to("", 28, items=dict(heat_gland=2)))]),
    dict(element="ember", lineage="pyre", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.36, night=False, forms=[
        F("flickerling", "Flickerling", "ranged", (.20, .55), "nip spark_spit", "tailwind", "Hatches in ash. The shell is still warm a week later."),
        F("pyrewing", "Pyrewing", "ranged", (.36, 1.2), "rake sunflare stoop", "tailwind", "Rides the hot air over burnt ground, and does not look down.", via=to("", 15)),
        F("volcaro", "Volcaro", "ranged", (.58, 2.1), "rake stoop sunflare wildfire", "keen_strike", "Sailors take it for a second sunset.", via=to("", 30, bond=35))]),

    dict(element="verdant", lineage="grove", moods=(CALM, CALM, TERRITORIAL), bond=.12, night=False, forms=[
        F("mossling", "Mossling", "support", (.28, .55), "nip bramble_lash greenmend", "deep_roots", "Slow, round and half garden. Birds nest on the older ones."),
        F("mossback", "Mossback", "guard", (.60, 1.2), "ram bark_ward greenmend", "deep_roots", "Stands still so long that people have picnicked on it.", via=to("", 11)),
        F("eldermoss", "Eldermoss", "support", (.95, 2.1), "stomp root_snare greenmend", "deep_roots", "The tree on its back is older than the village. So is the village's name for it.", via=to("", 26, hour="day", bond=30, calling="A healer. Keeps its friends standing.")),
        F("fangroot", "Fangroot", "heavy", (.80, 1.7), "bramble_lash thorn_volley root_snare", "thorned", "Something under the forest was tired of being stepped on.", via=to("", 26, hour="night", bond=30, calling="A fighter. Holds enemies down and hurts whoever hits it."))]),
    dict(element="verdant", lineage="thorn", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.26, night=False, forms=[
        F("sproutfawn", "Sproutfawn", "fast", (.22, .80), "nip thorn_volley", "tailwind", "Freezes when it hears you. It thinks it looks like a bush. It is nearly right."),
        F("thornkin", "Thornkin", "fast", (.36, 1.55), "ram thorn_volley bramble_lash", "thorned", "Walks through brambles as if they had parted for it. They have.", via=to("", 14)),
        F("bramblehart", "Bramblehart", "control", (.46, 2.0), "ram root_snare thorn_volley greenmend", "thorned", "Keeper of old woods. Saplings lean towards it as it passes.", via=to("", 28, biome="elderwood"))]),
    dict(element="verdant", lineage="blossom", moods=(CALM, CALM, TERRITORIAL), bond=.30, night=False, forms=[
        F("budkin", "Budkin", "support", (.26, .60), "nip bramble_lash", "big_heart", "The bud on its head opens when it is happy. Nobody has told it."),
        F("petalbrow", "Petalbrow", "support", (.50, 1.3), "ram petal_storm greenmend", "big_heart", "Bees follow it about. It has given up arguing.", via=to("", 15)),
        F("bloomhart", "Bloomhart", "heavy", (.82, 2.5), "stomp petal_storm bark_ward greenmend", "big_heart", "Spring comes first to wherever it slept in winter.", via=to("", 30, bond=35, items=dict(bloom_pollen=2)))]),

    dict(element="tide", lineage="current", moods=(SKITTISH, CALM, TERRITORIAL), bond=.20, night=False, shore=True, forms=[
        F("rillet", "Rillet", "even", (.22, .55), "nip brine_jet", "slick_hide", "Never far from water, and never quite dry. Collects smooth stones."),
        F("torrusk", "Torrusk", "heavy", (.60, 1.25), "ram brine_jet undertow", "slick_hide", "It ploughs river ice with its tusks so that others can drink.", via=to("", 12)),
        F("maelstrusk", "Maelstrusk", "guard", (.95, 1.85), "ram brine_shell undertow", "unmoved", "Rivers have moved to go around it.", via=to("", 26, bond=30, hour="day", calling="A wall of muscle. Takes the blows meant for you.")),
        F("riverlance", "Riverlance", "fast", (.48, 1.35), "rake tidal_rush brine_jet", "slick_hide", "By the time you have seen it, it was upstream.", via=to("", 26, bond=30, hour="night", calling="Quick and slippery. In, bite, and gone."))]),
    dict(element="tide", lineage="serpent", moods=(SKITTISH, TERRITORIAL, HOSTILE), bond=.36, night=False, shore=True, forms=[
        F("brinelet", "Brinelet", "control", (.18, .55), "nip brine_jet", "slick_hide", "Coils round anything that floats, including fishermen."),
        F("marivex", "Marivex", "control", (.40, 1.5), "coil_crush brine_jet undertow", "slick_hide", "Reefs grow where it sheds its skin.", via=to("", 15)),
        F("leviathorn", "Leviathorn", "control", (.62, 2.4), "coil_crush tidal_rush deep_song", "lifedrinker", "Old charts draw it in the margins. The margins were a guess.", via=to("", 30, items=dict(river_pearl=2)))]),
    dict(element="tide", lineage="deep", moods=(CALM, CALM, TERRITORIAL), bond=.40, night=False, shore=True, forms=[
        F("finnip", "Finnip", "support", (.24, .60), "nip brine_jet", "big_heart", "Forgets that it cannot swim through air, and so it can.", hovers=True),
        F("surgefin", "Surgefin", "support", (.50, 1.3), "ram soft_rain brine_jet", "big_heart", "Follows rain clouds inland and sings to them.", via=to("", 16), hovers=True),
        F("abyssail", "Abyssail", "support", (1.0, 2.6), "ram deep_song soft_rain undertow", "big_heart", "Its song has been going on since before there was a shore to hear it from.", via=to("", 32, bond=40), hovers=True)]),

    dict(element="gale", lineage="sky", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.18, night=False, forms=[
        F("zephkin", "Zephkin", "fast", (.18, .62), "nip gust_dart", "tailwind", "Runs before it flies, and argues with the wind."),
        F("galecrest", "Galecrest", "fast", (.42, 1.8), "nip gust_dart squall", "tailwind", "Too heavy to fly far, too fast to need to.", via=to("", 11)),
        F("cirrustal", "Cirrustal", "fast", (.45, 2.0), "rake stoop feather_fan", "glass_edge", "It has never once landed where it meant to, and never once minded.", via=to("", 26, hour="day", bond=30, calling="The fastest thing alive. Strikes and is away.")),
        F("hurricrest", "Hurricrest", "control", (.60, 2.3), "ram headwind squall", "unmoved", "Doors slam three valleys away when it is cross.", via=to("", 26, hour="night", bond=30, calling="Throws the wind about. Keeps enemies off balance."))]),
    dict(element="gale", lineage="talon", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.32, night=False, forms=[
        F("downlet", "Downlet", "even", (.22, .60), "nip gust_dart", "keen_strike", "All eyes and fluff. The talons are already full size."),
        F("skyrill", "Skyrill", "even", (.45, 1.6), "rake stoop gust_dart", "keen_strike", "Picks one crag and glares at everything visible from it.", via=to("", 15)),
        F("stratowing", "Stratowing", "even", (.65, 2.2), "rake stoop headwind", "keen_strike", "Half beast, all sky. It walks only to be polite.", via=to("", 29, biome="redpine_highlands"))]),
    dict(element="gale", lineage="tempestrix", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.38, night=False, forms=[
        F("breezel", "Breezel", "ranged", (.18, .60), "nip feather_fan", "tailwind", "Its tail is longer than it is. It keeps tripping on it."),
        F("squallwing", "Squallwing", "ranged", (.38, 1.4), "rake feather_fan squall", "tailwind", "Dances before a storm, and some say to bring one.", via=to("", 16)),
        F("tempestrix", "Tempestrix", "ranged", (.56, 2.2), "rake stoop feather_fan squall", "tailwind", "Where its tail feathers fall, the wind blows for a year.", via=to("", 31, bond=35))]),

    dict(element="terra", lineage="crag", moods=(CALM, TERRITORIAL, TERRITORIAL), bond=.22, night=False, forms=[
        F("pebblit", "Pebblit", "guard", (.26, .55), "nip stone_toss", "stone_plates", "Eats gravel for its plates. Rolls downhill for fun."),
        F("cragback", "Cragback", "guard", (.70, 1.5), "ram stone_toss quake", "stone_plates", "A walking outcrop. Iron veins show between its oldest plates.", via=to("", 13)),
        F("bouldreign", "Bouldreign", "guard", (1.05, 2.2), "ram stone_ward quake", "unmoved", "Goats live on it. It is glad of the company.", via=to("", 27, hour="day", bond=30, calling="Nothing gets past it. The hardest hide there is.")),
        F("quakejaw", "Quakejaw", "heavy", (.90, 1.9), "ram boulder_charge faultline", "keen_strike", "Bites hills. Has favourites.", via=to("", 27, hour="night", bond=30, calling="Charges first. Splits the ground and its enemies."))]),
    dict(element="terra", lineage="quarry", moods=(TERRITORIAL, TERRITORIAL, HOSTILE), bond=.32, night=False, forms=[
        F("gritpup", "Gritpup", "heavy", (.25, .55), "nip sandblast", "stone_plates", "Digs up your garden, then sits in the hole and looks proud."),
        F("dustram", "Dustram", "heavy", (.60, 1.35), "ram sandblast boulder_charge", "stone_plates", "The dunes move because it walks under them.", via=to("", 14)),
        F("quarrox", "Quarrox", "heavy", (.85, 1.95), "ram boulder_charge sandblast faultline", "stone_plates", "Miners follow its trail. It has better taste than their maps.", via=to("", 28, biome="dunes"))]),
    dict(element="terra", lineage="colossus", moods=(CALM, CALM, TERRITORIAL), bond=.42, night=False, forms=[
        F("claylet", "Claylet", "guard", (.26, .62), "nip stone_toss", "big_heart", "Soft when it rains. Do not let it sit on the rug."),
        F("slatehide", "Slatehide", "guard", (.62, 1.5), "ram stone_ward quake", "unmoved", "Counts its steps. It is saving them.", via=to("", 17)),
        F("terragorn", "Terragorn", "guard", (1.15, 2.7), "stomp faultline stone_ward quake", "unmoved", "The hill got up.", via=to("", 33, items=dict(geode_chip=3)))]),

    dict(element="frost", lineage="hoar", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.22, night=False, forms=[
        F("frostuft", "Frostuft", "even", (.24, .70), "nip rime_shard", "thick_coat", "Its breath leaves flowers of ice on the ground."),
        F("hoarfen", "Hoarfen", "even", (.40, 1.25), "nip rime_shard whiteout", "thick_coat", "You will see its breath, then its eyes, then nothing.", via=to("", 12)),
        F("auroravane", "Auroravane", "support", (.48, 1.6), "nip snow_ward rime_shard whiteout", "still_mind", "On clear nights its tail is still glowing at breakfast.", via=to("", 26, hour="night", bond=30, calling="Calm and shielding. Slows everything around it.")),
        F("winterfang", "Winterfang", "fast", (.55, 1.55), "rake ice_lunge frost_breath", "keen_strike", "The first cold morning of the year is it, passing.", via=to("", 26, hour="day", bond=30, calling="A hunter on the ice. Fast, and it bites."))]),
    dict(element="frost", lineage="glacier", moods=(SKITTISH, TERRITORIAL, HOSTILE), bond=.34, night=False, forms=[
        F("sleetling", "Sleetling", "fast", (.22, .62), "nip rime_shard", "slick_hide", "Made of elbows and icicles."),
        F("glacielle", "Glacielle", "fast", (.42, 1.3), "rake ice_lunge rime_shard", "glass_edge", "You can see the river under its skin.", via=to("", 15)),
        F("permafrax", "Permafrax", "control", (.62, 1.85), "rake ice_lunge hail black_ice", "keen_strike", "It does not melt. It has been asked to.", via=to("", 29, biome="frostfell"))]),
    dict(element="frost", lineage="rime", moods=(CALM, CALM, TERRITORIAL), bond=.36, night=False, forms=[
        F("snowcalf", "Snowcalf", "guard", (.30, .75), "nip rime_shard", "thick_coat", "Follows its herd in the furrow they leave in the snow."),
        F("drifthorn", "Drifthorn", "guard", (.60, 1.45), "ram snow_ward whiteout", "thick_coat", "Carries a snowdrift on its shoulders into June.", via=to("", 15)),
        F("rimehorn", "Rimehorn", "heavy", (.88, 2.1), "ram frost_breath snow_ward whiteout", "unmoved", "Leads the herd through storms by the hum of its horns.", via=to("", 28, bond=25))]),

    dict(element="tempest", lineage="volt", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.24, night=False, forms=[
        F("voltkit", "Voltkit", "fast", (.22, .62), "static_snap arc_bolt", "overcharge", "Rub it one way and it purrs. The other way, your hat comes off."),
        F("voltrace", "Voltrace", "fast", (.40, 1.25), "static_snap flash_step arc_bolt", "overcharge", "Races lightning to the ground. It is level on points.", via=to("", 13)),
        F("fulgurmane", "Fulgurmane", "ranged", (.52, 1.6), "static_snap chain_sparks thunderclap", "overcharge", "Trees near its den have all been struck. It was only stretching.", via=to("", 27, hour="night", bond=30, calling="A walking storm. Strikes many at once.")),
        F("boltstride", "Boltstride", "fast", (.45, 1.6), "static_snap flash_step arc_bolt thunderclap", "tailwind", "The thunder is how you know it has already left.", via=to("", 27, hour="day", bond=30, calling="Pure speed. Never where you aimed."))]),
    dict(element="tempest", lineage="prowl", moods=(TERRITORIAL, TERRITORIAL, HOSTILE), bond=.36, night=False, forms=[
        F("statikit", "Statikit", "even", (.24, .60), "rake static_snap", "keen_strike", "Its fur stands up before the weather changes, and stays up."),
        F("stormlynx", "Stormlynx", "even", (.48, 1.25), "rake flash_step charged_ground", "keen_strike", "It hunts in the seconds between flash and thunder.", via=to("", 15)),
        F("thunderpard", "Thunderpard", "heavy", (.68, 1.7), "rake flash_step charged_ground thunderclap", "overcharge", "Every storm has one at the middle of it, asleep.", via=to("", 29, items=dict(storm_crystal=2)))]),
    dict(element="tempest", lineage="drake", moods=(SKITTISH, TERRITORIAL, HOSTILE), bond=.44, night=False, forms=[
        F("sparkwyrm", "Sparkwyrm", "ranged", (.22, .60), "nip arc_bolt", "slick_hide", "Tastes metal to see if it is a friend."),
        F("squalldrake", "Squalldrake", "ranged", (.48, 1.5), "rake arc_bolt storm_breath", "slick_hide", "Its wings came in crooked. Lightning is not straight either.", via=to("", 17)),
        F("thundrake", "Thundrake", "ranged", (.80, 2.6), "rake storm_breath chain_sparks thunderclap", "overcharge", "It opens its wings and the sky remembers something.", via=to("", 33, bond=40))]),

    dict(element="umbral", lineage="gloam", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.28, night=True, forms=[
        F("gloamling", "Gloamling", "even", (.22, .58), "nip gloam_bolt", "night_hunter", "Two eyes at the end of the garden. Leave out a berry."),
        F("duskprowl", "Duskprowl", "even", (.40, 1.15), "shade_claw night_rush gloam_bolt", "night_hunter", "It is never in the room. The room is just darker.", via=to("", 13)),
        F("nightveil", "Nightveil", "support", (.46, 1.5), "shade_claw veil dread_howl", "still_mind", "Sleepers who feel watched and are not afraid are being watched by this.", via=to("", 27, bond=45, calling="A quiet protector. Hides its friends, and weakens the rest.")),
        F("dreadgloam", "Dreadgloam", "heavy", (.60, 1.65), "shade_claw night_rush dusk_breath", "lifedrinker", "The reason for the saying about whistling after dark.", via=to("", 27, hour="night", calling="A hunter. Feeds on what it hurts."))]),
    dict(element="umbral", lineage="shade", moods=(TERRITORIAL, HOSTILE, HOSTILE), bond=.40, night=True, forms=[
        F("shadekit", "Shadekit", "fast", (.23, .55), "rake shade_claw", "lifedrinker", "Bites its own shadow. Sometimes the shadow starts it."),
        F("umbraclaw", "Umbraclaw", "fast", (.50, 1.3), "shade_claw night_rush dread_howl", "lifedrinker", "Stands where the moonlight stops.", via=to("", 16)),
        F("voidfang", "Voidfang", "fast", (.68, 1.8), "shade_claw night_rush void_pool", "lifedrinker", "Its footprints are deeper than they should be. Do not step in one.", via=to("", 30, items=dict(dusk_essence=2)))]),
    dict(element="umbral", lineage="void", moods=(SKITTISH, TERRITORIAL, HOSTILE), bond=.48, night=True, forms=[
        F("murklet", "Murklet", "control", (.20, .60), "nip gloam_bolt", "still_mind", "Hides in wells. Answers, if you shout down one politely."),
        F("wraithcoil", "Wraithcoil", "control", (.42, 1.6), "shade_claw gloam_bolt dusk_breath", "still_mind", "Moves like smoke that has thought of something.", via=to("", 18)),
        F("noctyrr", "Noctyrr", "control", (.72, 2.7), "shade_claw dusk_breath void_pool dread_howl", "night_hunter", "When the Worldroot dimmed, this is what sat up.", via=to("", 34, hour="night", bond=40))]),

    dict(element="astral", lineage="lumi", moods=(SKITTISH, SKITTISH, CALM), bond=.26, night=False, forms=[
        F("lumibud", "Lumibud", "support", (.22, .52), "nip star_shard", "still_mind", "Its ears light up at night, so that its mother can find it."),
        F("glimmerhare", "Glimmerhare", "support", (.36, 1.1), "nip star_shard halo_mend", "still_mind", "Fields it has crossed glow a little until morning.", via=to("", 13)),
        F("dawnhare", "Dawnhare", "support", (.50, 1.6), "nip halo_mend aegis dawn_burst", "daybright", "Wakes the sun. The cockerel only takes the credit.", via=to("", 27, hour="day", bond=40, calling="A healer. Shields and mends its friends.")),
        F("starleaper", "Starleaper", "fast", (.42, 1.5), "rake comet_dash starfall", "tailwind", "Once jumped over a mountain. Will tell you about it.", via=to("", 27, hour="night", bond=30, calling="A skirmisher. Leaps in with a tail of stars."))]),
    dict(element="astral", lineage="radiant", moods=(SKITTISH, CALM, TERRITORIAL), bond=.36, night=False, forms=[
        F("dapplefawn", "Dapplefawn", "ranged", (.22, .80), "nip star_shard", "daybright", "The spots on its back are a map of the sky in the week it was born."),
        F("solaryn", "Solaryn", "ranged", (.40, 1.8), "ram star_shard sunbeam", "daybright", "Its antlers cast light, and no shadow.", via=to("", 16)),
        F("heliostag", "Heliostag", "ranged", (.56, 2.4), "ram sunbeam starfall dawn_burst", "daybright", "Sundials were invented by someone who watched it stand.", via=to("", 31, hour="day", items=dict(halo_fragment=2)))]),
    dict(element="astral", lineage="halo", moods=(CALM, TERRITORIAL, TERRITORIAL), bond=.50, night=False, forms=[
        F("halokit", "Halokit", "guard", (.26, .70), "nip star_shard", "unmoved", "The ring above its head is always slightly crooked."),
        F("seraphel", "Seraphel", "guard", (.50, 1.6), "rake aegis star_shard", "unmoved", "Its wings are for sheltering things. Flying is a hobby.", via=to("", 18)),
        F("aurorion", "Aurorion", "guard", (.85, 2.7), "rake aegis halo_mend dawn_burst", "unmoved", "It was set here to watch over the Worldroot. It is still watching.", via=to("", 35, bond=50))]),
]

# Spirits and guardians that are not among the 27 species.
OTHERS = [
    dict(element="umbral", lineage="hollow", stage=1, mood=HOSTILE, night=True, bond=.5, hovers=True, reward=24,
         stats=(42, 14, 8, 4.2), loot=[("lumen_shard", 1, 1, 1), ("shadow_shred", .4, 1, 2)],
         form=F("gloamwisp", "Gloamwisp", "even", (.26, 1.4), "gloam_bolt", "night_hunter", "What the Warden's light left behind. It comes out after dark.")),
    dict(element="terra", lineage="", stage=5, mood=HOSTILE, night=False, bond=1.0, hovers=False, reward=600,
         stats=(900, 30, 26, 3.4), loot=[("warden_core", 1, 1, 1), ("lumen_shard", 1, 8, 8)],
         form=F("hollow_warden", "The Hollow Warden", "even", (1.1, 5.0), "warden_slam warden_volley", "still_mind", "It was set here to guard something. It has forgotten what.")),
]

PASSIVE, DEFENSIVE, TERRITORY, OPPORTUNIST, AGGRESSIVE, APEX = range(6)
GRAZE, CHARGE, PACK, STARTLE, GUARD, AMBUSH, STORM, SWARM, CREEP = range(9)
WILDLIFE, ENEMY, HAZARD, GUARDIAN = range(4)


def M(form, element, stats, loot, reward=0, stage=1, mood=CALM, night=False, rarity=0, **profile):
    """An animal or enemy that can never be befriended. The rest describes its MobProfile."""
    return dict(form=form, element=element, stats=stats, loot=loot, reward=reward, stage=stage, mood=mood, night=night, rarity=rarity, profile=profile)


# Loot: item, chance, least, most.
MOBS = [
    M(F("feral_boar", "Feral Boar", "even", (.36, 1.0), "ram gore", "thick_coat", "Roots about in peace until someone stands too close. Its first charge is a warning. So is its second."),
      "none", (56, 9, 11, 5.4), [("raw_meat", .8, 1, 2), ("beast_hide", .55, 1, 1), ("boar_tusk", .22, 1, 1)], 26,
      kind=ENEMY, tactic=CHARGE, aggression=TERRITORY, most=2, sight=13, patience=5.5, pursuit=20, retreat_share=.22),
    M(F("razor_wolf", "Razor Wolf", "fast", (.28, 1.05), "nip pounce rake", "keen_strike", "Follows, and waits for a mistake. It would rather eat something that limps."),
      "none", (38, 6.5, 7, 5.9), [("sharp_fang", .45, 1, 2), ("beast_hide", .40, 1, 1), ("raw_meat", .25, 1, 1)], 24, mood=HOSTILE,
      kind=ENEMY, tactic=PACK, aggression=OPPORTUNIST, fewest=2, most=4, sight=18, patience=11, view=75, hearing=1.1, pursuit=27, retreat_share=.35),
    M(F("alpha_wolf", "Alpha Wolf", "heavy", (.38, 1.35), "nip pounce rake", "big_heart", "Every scar is a wolf that wanted its place. You hear it long before you see it, and that is on purpose."),
      "none", (118, 12, 13, 6.2), [("sharp_fang", 1, 2, 3), ("beast_hide", .9, 1, 2), ("raw_meat", .5, 1, 2)], 90, stage=2, mood=HOSTILE, rarity=1,
      kind=ENEMY, tactic=PACK, aggression=APEX, fewest=3, most=4, sight=22, patience=14, view=75, hearing=1.2, pursuit=34, least_level=8, company="razor_wolf", retreat_share=.12),
    M(F("frost_wolf", "Frost Wolf", "even", (.31, 1.1), "nip ice_lunge frost_breath", "unmoved", "Sleeps under the snow. Look for the breath holes."),
      "frost", (56, 10, 12, 5.9), [("sharp_fang", .5, 1, 2), ("frost_gland", .30, 1, 1), ("beast_hide", .45, 1, 1)], 42, stage=2, mood=HOSTILE,
      kind=ENEMY, tactic=PACK, aggression=AGGRESSIVE, fewest=2, most=3, sight=20, patience=12, view=75, hearing=1.2, pursuit=30, least_level=6, retreat_share=.25),
    M(F("umbral_wolf", "Umbral Wolf", "fast", (.29, 1.3), "shade_claw night_rush dread_howl", "night_hunter", "It hunts beside you for a while first, on the far side of the trees."),
      "umbral", (74, 14, 11, 6.4), [("sharp_fang", .5, 1, 2), ("shadow_shred", .55, 1, 2), ("dusk_essence", .18, 1, 1)], 78, stage=2, mood=HOSTILE, night=True, rarity=1,
      kind=ENEMY, tactic=PACK, aggression=AGGRESSIVE, fewest=1, most=2, sight=22, patience=13, view=80, hearing=1.3, pursuit=34, least_level=12, fears_light=True, retreat_share=.2),
    M(F("sporeling", "Sporeling", "even", (.20, .62), "nip spore_burst", "deep_roots", "Means no harm, and would like to be left where it is damp."),
      "verdant", (26, 7, 7, 3.2), [("spore_cap", .75, 1, 2), ("green_sap", .20, 1, 1)], 12,
      kind=ENEMY, tactic=STARTLE, aggression=DEFENSIVE, fewest=2, most=4, sight=7, patience=1.0, retreat_share=.5),
    M(F("rock_golemlet", "Rock Golemlet", "heavy", (.38, 1.35), "stone_fist stone_toss stone_ward", "stone_plates", "A small mountain with opinions about who takes its ore."),
      "terra", (74, 9, 17, 3.2), [("stone", .9, 2, 4), ("iron_ore", .45, 1, 2), ("geode_chip", .20, 1, 1), ("hard_plate", .30, 1, 2)], 48, stage=2, rarity=1,
      kind=ENEMY, tactic=GUARD, aggression=TERRITORY, sight=11, patience=4.5, pursuit=14, least_level=4, needs_rock=True),
    M(F("void_wraith", "Void Wraith", "even", (.30, 1.9), "shade_claw gloam_bolt night_rush", "night_hunter", "It is where you are not looking. Lamplight hurts it more than steel does.", hovers=True),
      "umbral", (50, 11, 8, 5.6), [("shadow_shred", .65, 1, 2), ("dusk_essence", .20, 1, 1), ("umbralstone", .006, 1, 1)], 54, stage=2, mood=HOSTILE, night=True, rarity=1,
      kind=ENEMY, tactic=AMBUSH, aggression=AGGRESSIVE, sight=17, patience=17, view=180, pursuit=30, least_level=4, fears_light=True),
    M(F("storm_elemental", "Storm Elemental", "ranged", (.55, 2.4), "arc_bolt chain_sparks charged_ground thunderclap", "overcharge", "A piece of thunderhead that came down to see what it was shouting at.", hovers=True),
      "tempest", (170, 17, 15, 4.6), [("static_tuft", .9, 1, 3), ("storm_crystal", .55, 1, 2), ("lumen_shard", .5, 1, 1), ("tempeststone", .01, 1, 1)], 140, stage=3, mood=HOSTILE, rarity=2,
      kind=ENEMY, tactic=STORM, aggression=APEX, sight=26, patience=22, view=180, pursuit=40, least_level=8),
    M(F("ember_wasp", "Ember Wasp", "fast", (.20, .85), "sting", "glass_edge", "One is a nuisance. There is never one.", hovers=True),
      "ember", (15, 9, 4, 6.4), [("cinder_ash", .35, 1, 1), ("heat_gland", .06, 1, 1)], 9, mood=TERRITORIAL,
      kind=HAZARD, tactic=SWARM, aggression=TERRITORY, fewest=2, most=4, sight=11, patience=6, view=180, pursuit=18),
    M(F("mire_ooze", "Mire Ooze", "control", (.48, .85), "mire_lash mire_pool", "slick_hide", "Everything it has ever rolled over is still in there somewhere."),
      "tide", (72, 11, 10, 1.9), [("green_sap", .5, 1, 2), ("resin", .35, 1, 2), ("tide_scale", .15, 1, 1)], 30, mood=TERRITORIAL,
      kind=HAZARD, tactic=CREEP, aggression=TERRITORY, sight=9, patience=5, view=180, pursuit=14),
    M(F("red_deer", "Red Deer", "even", (.30, 1.75), "ram", "tailwind", "Lifts its head long before you see it."),
      "none", (48, 9, 8, 7.4), [("raw_meat", .8, 1, 3), ("beast_hide", .6, 1, 1)], 8, mood=SKITTISH, kind=WILDLIFE, tactic=GRAZE, view=130, most=2, sight=20, patience=9),
    M(F("fallow_doe", "Fallow Doe", "even", (.25, 1.3), "nip", "tailwind", "Rarely alone, and never quite at ease."),
      "none", (34, 6, 6, 7.2), [("raw_meat", .8, 1, 2), ("beast_hide", .45, 1, 1)], 6, mood=SKITTISH, kind=WILDLIFE, tactic=GRAZE, view=130, fewest=2, most=4, sight=18, patience=8),
    M(F("brown_hare", "Brown Hare", "fast", (.12, .34), "nip", "tailwind", "Sits still until the last moment, then is somewhere else."),
      "none", (12, 3, 3, 7.6), [("raw_meat", .6, 1, 1)], 3, mood=SKITTISH, kind=WILDLIFE, tactic=GRAZE, view=130, most=3, sight=11, patience=5),
    M(F("snow_hare", "Snow Hare", "fast", (.12, .34), "nip", "tailwind", "Two dark eyes and a set of tracks."),
      "none", (12, 3, 3, 7.6), [("raw_meat", .6, 1, 1)], 3, mood=SKITTISH, kind=WILDLIFE, tactic=GRAZE, view=130, most=3, sight=11, patience=5),
    M(F("pond_turtle", "Pond Turtle", "guard", (.16, .26), "nip", "stone_plates", "Older than the bridge. Unimpressed by the bridge."),
      "none", (30, 3, 40, .8), [], 2, kind=WILDLIFE, tactic=GRAZE, view=130, most=2, sight=5, patience=1.5),
    M(F("crow", "Crow", "fast", (.12, .36), "nip", "tailwind", "Remembers faces."),
      "none", (9, 3, 2, 6.5), [("flight_feather", .5, 1, 1)], 2, mood=SKITTISH, kind=WILDLIFE, tactic=GRAZE, view=130, fewest=2, most=5, sight=13, patience=6, can_fly=True),
    M(F("heath_grouse", "Heath Grouse", "even", (.13, .34), "nip", "tailwind", "Explodes out of the heather, mostly under your feet."),
      "none", (11, 3, 3, 5.8), [("flight_feather", .5, 1, 1), ("raw_meat", .5, 1, 1)], 3, mood=SKITTISH, kind=WILDLIFE, tactic=GRAZE, view=130, fewest=2, most=4, sight=8, patience=3.5, can_fly=True),
]

# The storm elemental waits for weather, so no biome has it yet.
# Which of them live in each biome, on dry land and beside water.
WILDS = {
    "meadow": (dict(feral_boar=1.0, razor_wolf=.5, alpha_wolf=.15, sporeling=.4, rock_golemlet=.3, void_wraith=.6, mire_ooze=.15, fallow_doe=2, brown_hare=2.6, crow=1.6, heath_grouse=.6), dict(mire_ooze=1, pond_turtle=2)),
    "elderwood": (dict(feral_boar=1.4, razor_wolf=1, alpha_wolf=.25, umbral_wolf=.8, sporeling=1.8, void_wraith=1.2, mire_ooze=.4, red_deer=1.8, fallow_doe=1.4, brown_hare=.8, crow=1.4), dict(mire_ooze=1.6, pond_turtle=1.6)),
    "redpine_highlands": (dict(feral_boar=.8, razor_wolf=1.4, alpha_wolf=.5, frost_wolf=.3, sporeling=.5, rock_golemlet=1.4, void_wraith=.9, red_deer=2.2, brown_hare=.8, crow=1.2, heath_grouse=1.6), dict(pond_turtle=.6, mire_ooze=.4)),
    "frostfell": (dict(frost_wolf=2.0, rock_golemlet=1.0, void_wraith=1.1, snow_hare=2.6, red_deer=.8, crow=.6), dict()),
    "dunes": (dict(ember_wasp=1.8, rock_golemlet=1.2, void_wraith=.9, brown_hare=.7, crow=.8), dict(pond_turtle=1.4, ember_wasp=.6)),
    "savanna": (dict(feral_boar=1.6, razor_wolf=.7, alpha_wolf=.2, ember_wasp=1.0, rock_golemlet=.5, void_wraith=.7, fallow_doe=2, brown_hare=1.2, crow=.8, heath_grouse=1.4), dict(mire_ooze=.8, pond_turtle=1.2)),
}

# Where each family lives, by its youngest form. `shore` is used beside water.
HABITATS = {
    "meadow": (dict(mossling=3, zephkin=2, cindlet=1.6, budkin=1.4, lumibud=1.4, voltkit=.9, dapplefawn=.5, gloamling=1.2, gloamwisp=1.2), dict(rillet=3, finnip=.5)),
    "elderwood": (dict(mossling=2.4, sproutfawn=2.6, budkin=1.6, dapplefawn=.7, lumibud=.8, gloamling=2.4, shadekit=1.4, murklet=.6, gloamwisp=1.6), dict(rillet=2, brinelet=1)),
    "redpine_highlands": (dict(downlet=2.4, statikit=1.6, frostuft=1.4, pebblit=1.6, claylet=1.1, breezel=.9, snowcalf=.6, sparkwyrm=.4, shadekit=1.0, gloamwisp=1.2), dict(rillet=1.4, brinelet=1, finnip=.6)),
    "frostfell": (dict(frostuft=2.6, sleetling=2.2, snowcalf=2.2, downlet=.5, halokit=.35, murklet=.8, gloamwisp=1.4), dict(finnip=1, brinelet=.8)),
    "dunes": (dict(gritpup=3, smoldkit=2, flickerling=1.2, cindlet=1.2, pebblit=1, sparkwyrm=.7, halokit=.3, shadekit=1.0, gloamwisp=1.2), dict(brinelet=1.5)),
    "savanna": (dict(voltkit=2.2, cindlet=2, breezel=1.6, dapplefawn=1.4, claylet=1.2, statikit=1.2, zephkin=1.2, smoldkit=.7, flickerling=.5, gloamling=1.4, gloamwisp=1), dict(rillet=2, brinelet=.8, finnip=.4)),
}

# Whose voice each form has (a set in tools/build_sounds.py), and its pitch.
VOICES = {
    "cindlet": ("fox", 1.25), "pyremane": ("fox", .9), "solmane": ("fox", .8), "emberward": ("fox", .75),
    "smoldkit": ("stone", 1.5), "ashclaw": ("stone", 1.1), "calderox": ("ox", .85),
    "flickerling": ("songbird", 1.0), "pyrewing": ("raptor", 1.0), "volcaro": ("raptor", .8),
    "mossling": ("moss", 1.25), "mossback": ("moss", .95), "eldermoss": ("moss", .75), "fangroot": ("moss", .7),
    "sproutfawn": ("fawn", 1.1), "thornkin": ("fawn", .9), "bramblehart": ("stag", 1.0),
    "budkin": ("moss", 1.4), "petalbrow": ("moss", 1.1), "bloomhart": ("moss", .9),
    "rillet": ("otter", 1.15), "torrusk": ("walrus", 1.15), "maelstrusk": ("walrus", .85), "riverlance": ("otter", .8),
    "brinelet": ("otter", 1.3), "marivex": ("walrus", 1.2), "leviathorn": ("walrus", .75),
    "finnip": ("otter", 1.4), "surgefin": ("walrus", 1.3), "abyssail": ("walrus", .7),
    "zephkin": ("songbird", 1.1), "galecrest": ("raptor", 1.1), "cirrustal": ("raptor", .9), "hurricrest": ("raptor", .85),
    "downlet": ("songbird", .95), "skyrill": ("raptor", 1.05), "stratowing": ("raptor", .8),
    "breezel": ("songbird", 1.2), "squallwing": ("raptor", 1.15), "tempestrix": ("raptor", .78),
    "pebblit": ("stone", 1.4), "cragback": ("stone", 1.0), "bouldreign": ("stone", .8), "quakejaw": ("stone", .75),
    "gritpup": ("stone", 1.3), "dustram": ("ox", 1.0), "quarrox": ("ox", .8),
    "claylet": ("stone", 1.2), "slatehide": ("stone", .85), "terragorn": ("stone", .65),
    "frostuft": ("fox", 1.35), "hoarfen": ("fox", 1.0), "auroravane": ("fox", .85), "winterfang": ("wolf", 1.0),
    "sleetling": ("fox", 1.15), "glacielle": ("fox", .95), "permafrax": ("wolf", .8),
    "snowcalf": ("fawn", .85), "drifthorn": ("stag", .95), "rimehorn": ("stag", .8),
    "voltkit": ("fox", 1.45), "voltrace": ("fox", 1.1), "fulgurmane": ("wolf", 1.1), "boltstride": ("fox", .8),
    "statikit": ("wolf", 1.4), "stormlynx": ("wolf", 1.15), "thunderpard": ("wolf", .9),
    "sparkwyrm": ("raptor", 1.3), "squalldrake": ("raptor", .85), "thundrake": ("raptor", .65),
    "gloamling": ("fox", 1.2), "duskprowl": ("wolf", 1.2), "nightveil": ("wolf", 1.0), "dreadgloam": ("wolf", .85),
    "shadekit": ("wolf", 1.35), "umbraclaw": ("wolf", 1.05), "voidfang": ("wolf", .85),
    "murklet": ("wraith", 1.4), "wraithcoil": ("wraith", 1.0), "noctyrr": ("wraith", .75),
    "lumibud": ("moss", 1.6), "glimmerhare": ("moss", 1.4), "dawnhare": ("moss", 1.2), "starleaper": ("moss", 1.1),
    "dapplefawn": ("fawn", 1.15), "solaryn": ("stag", 1.1), "heliostag": ("stag", .9),
    "halokit": ("fox", 1.3), "seraphel": ("raptor", 1.0), "aurorion": ("raptor", .8),
    "gloamwisp": ("wisp", 1.0), "hollow_warden": ("warden", 1.0),
    "feral_boar": ("boar", 1.0), "razor_wolf": ("wolf", 1.0), "alpha_wolf": ("wolf", .8), "frost_wolf": ("wolf", .92), "umbral_wolf": ("wolf", .85),
    "sporeling": ("spore", 1.0), "rock_golemlet": ("stone", .8), "void_wraith": ("wraith", 1.0), "storm_elemental": ("storm", 1.0),
    "ember_wasp": ("wasp", 1.0), "mire_ooze": ("ooze", 1.0), "red_deer": ("stag", 1.0), "fallow_doe": ("fawn", .85),
    "brown_hare": ("hare", 1.0), "snow_hare": ("hare", 1.05), "pond_turtle": ("turtle", 1.0), "crow": ("crow", 1.0), "heath_grouse": ("grouse", 1.0),
}
