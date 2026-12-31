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
             stone_toss=.5, crystal_spit=.4, quake=.35, warden_slam=.4, faultline=.3, feather_fan=.4, thorn_volley=.4, hail=.35, rime_shard=.3, squall=.2, undertow=.25, sandblast=.3)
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
    "bramble_reach": ("Long Reach", "tide", "strike", 13, 2.0, 3.0, 0, 0.50, .2, {}, "One arm distracts you. There are others."),
    "gust_puff": ("Gust Puff", "gale", "projectile", 11, 2.4, 17, 0, .40, .25, dict(speed=19), "Breathes out, all at once, in your direction."),
    "crystal_spit": ("Crystal Spit", "terra", "projectile", 14, 3.0, 17, 0, .45, .2, dict(speed=23), "A splinter of itself. It grows more."),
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
    ram="ram", rake="claw", bramble_lash="lash", coil_crush="lash", shade_claw="claw", stone_fist="punch", mire_lash="lash", bramble_reach="lash", sting="peck",
    gore="charge", boulder_charge="charge", tidal_rush="charge", cinder_dash="charge", dread_howl="call", spore_burst="call", squall="call",
    quake="stamp", stone_toss="ram", feather_fan="call")
# Seconds of helplessness after it.
RECOVERIES = dict(strike=.45, projectile=.35, volley=.45, burst=.70, mend=.4, ward=.3, zone=.45, cone=.75, dash=.75, stone_fist=.9, warden_slam=.9, gore=1.1, boulder_charge=1.0, lumen_bolt=0)

# Shares of the average form of its stage: health, attack, defence, speed
ROLES = {
    "even": (1, 1, 1, 1), "fast": (.86, 1.08, .82, 1.2), "heavy": (1.2, 1.1, 1.2, .82), "ranged": (.9, 1.16, .86, 1.0),
    "guard": (1.28, .84, 1.35, .84), "support": (1.12, .84, 1.08, 1.0), "control": (1.02, 1.0, 1.0, .94),
}
# A family's youngest, middle and grown form: health, attack, defence, speed. Lines of four and
# five forms take steps in between, so that every grown creature is worth the same.
GROWTH = ((40, 11, 9, 4.9), (86, 20, 15, 5.7), (128, 28, 22, 6.1))
REWARDS = (16, 52, 120)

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


# The 27 families and 102 forms, with names that are fixed. Each family: element, lineage, the
# body all its forms are built on, moods by form, bond difficulty of the youngest, forms. Forms
# after the first list how they are reached in `via`. No two families share a body.
FAMILIES = [
    dict(element="ember", lineage="cinder", plan="compact fire mammal", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.20, night=False, forms=[
        F("cindlet", "Cindlet", "even", (.24, .62), "nip spark_spit", "hot_blood", "A kit with a coal-bright mane. It naps in old campfires and wakes hungry."),
        F("pyremane", "Pyremane", "even", (.45, 1.4), "nip spark_spit wildfire", "hot_blood", "Its mane burns hotter the longer it runs. Grass grows back greener behind it.", via=to("", 12)),
        F("solflarion", "Solflarion", "fast", (.60, 1.9), "rake cinder_dash wildfire sunflare", "daybright", "It ran at the horizon until some of the sun came off on it.", via=to("", 27, bond=30))]),
    dict(element="ember", lineage="basalt", plan="armoured volcanic reptile", moods=(SKITTISH, TERRITORIAL, TERRITORIAL, HOSTILE), bond=.34, night=False, forms=[
        F("ashclaw", "Ashclaw", "heavy", (.27, .55), "rake spark_spit", "stone_plates", "Its back is still soft enough to scratch. Give it a year."),
        F("scorchfang", "Scorchfang", "heavy", (.42, .95), "rake ash_breath cinder_dash", "stone_plates", "It walks the edges of old lava flows and leaves footprints that smoke.", via=to("", 11)),
        F("volcaro", "Volcaro", "heavy", (.68, 1.6), "ram ash_breath magma_pool", "stone_plates", "The vents along its back opened one winter, and have not closed since.", via=to("", 20)),
        F("magmara", "Magmara", "heavy", (.95, 2.4), "ram magma_pool coal_hide wildfire", "unmoved", "A small volcano with opinions.", via=to("", 31, items=dict(heat_gland=2)))]),
    dict(element="ember", lineage="pyre", plan="many-winged fire insect", moods=(SKITTISH, SKITTISH, TERRITORIAL, TERRITORIAL, TERRITORIAL), bond=.36, night=False, forms=[
        F("flarekit", "Flarekit", "ranged", (.20, .45), "nip spark_spit", "tailwind", "A grub with a lamp in it. The shell it hatched from is still warm a week later."),
        F("emberlynx", "Emberlynx", "fast", (.26, .85), "rake spark_spit", "tailwind", "It has just found out about its wings, and has not found out about windows.", via=to("", 9), hovers=True),
        F("ignivara", "Ignivara", "ranged", (.36, 1.3), "rake sunflare stoop", "keen_strike", "Four wings, and none of them agree. It flies beautifully.", via=to("", 16), hovers=True),
        F("pyrosage", "Pyrosage", "control", (.46, 1.8), "rake sunflare magma_pool", "still_mind", "Folds its forelegs and thinks. Candles burn lower while it does.", via=to("", 24), hovers=True),
        F("infernox", "Infernox", "ranged", (.70, 2.5), "rake stoop sunflare wildfire", "glass_edge", "Sailors take it for a second sunset.", via=to("", 34, bond=35), hovers=True)]),

    dict(element="verdant", lineage="grove", plan="moss-grown tortoise-like walker", moods=(CALM, CALM, TERRITORIAL), bond=.12, night=False, forms=[
        F("mossling", "Mossling", "support", (.28, .55), "nip bramble_lash greenmend", "deep_roots", "Slow, round and half garden. Birds nest on the older ones."),
        F("mossback", "Mossback", "guard", (.60, 1.2), "ram bark_ward greenmend", "deep_roots", "Stands still so long that people have picnicked on it.", via=to("", 11)),
        F("elderbloom", "Elderbloom", "support", (1.0, 2.5), "stomp root_snare petal_storm greenmend", "deep_roots", "The tree on its back is older than the village. So is the village's name for it.", via=to("", 26, bond=30))]),
    dict(element="verdant", lineage="thorn", plan="antlered woodland runner", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.26, night=False, forms=[
        F("sproutfawn", "Sproutfawn", "fast", (.22, .80), "nip thorn_volley", "tailwind", "Freezes when it hears you. It thinks it looks like a bush. It is nearly right."),
        F("thornkin", "Thornkin", "fast", (.36, 1.55), "ram thorn_volley bramble_lash", "thorned", "Walks through brambles as if they had parted for it. They have.", via=to("", 14)),
        F("bramblehart", "Bramblehart", "control", (.46, 2.0), "ram root_snare thorn_volley greenmend", "thorned", "Keeper of old woods. Saplings lean towards it as it passes.", via=to("", 28, biome="elderwood"))]),
    dict(element="verdant", lineage="vine", plan="legless serpent of plant segments", moods=(SKITTISH, CALM, TERRITORIAL, TERRITORIAL), bond=.32, night=False, forms=[
        F("vinelet", "Vinelet", "control", (.18, .40), "nip bramble_lash", "deep_roots", "A runner bean that has decided to go and see for itself."),
        F("briarox", "Briarox", "control", (.32, .95), "coil_crush thorn_volley root_snare", "thorned", "Hedges have been cut back by people who then heard the hedge object.", via=to("", 11)),
        F("verdantyr", "Verdantyr", "control", (.48, 1.6), "coil_crush petal_storm root_snare", "thorned", "Flowers in the order of the months, from head to tail.", via=to("", 20)),
        F("grovefather", "Grovefather", "guard", (.75, 2.6), "coil_crush root_snare bark_ward greenmend", "big_heart", "Lies in a ring round the oldest trees. Some of the oldest trees are part of it.", via=to("", 31, items=dict(bloom_pollen=2)))]),

    dict(element="tide", lineage="current", plan="amphibious river mammal", moods=(SKITTISH, CALM, TERRITORIAL), bond=.20, night=False, shore=True, forms=[
        F("rillet", "Rillet", "even", (.22, .55), "nip brine_jet", "slick_hide", "Never far from water, and never quite dry. Collects smooth stones."),
        F("torrusk", "Torrusk", "heavy", (.60, 1.25), "ram brine_jet undertow", "slick_hide", "It ploughs river ice with its tusks so that others can drink.", via=to("", 12)),
        F("abyssail", "Abyssail", "heavy", (1.0, 2.2), "ram tidal_rush deep_song undertow", "big_heart", "It raised a sail against the current one day, and the current stopped.", via=to("", 28, bond=30))]),
    dict(element="tide", lineage="serpent", plan="long marine serpent", moods=(SKITTISH, SKITTISH, TERRITORIAL, HOSTILE), bond=.36, night=False, shore=True, forms=[
        F("marivex", "Marivex", "control", (.18, .50), "nip brine_jet", "slick_hide", "Coils round anything that floats, including fishermen."),
        F("pelagorn", "Pelagorn", "control", (.32, 1.1), "coil_crush brine_jet undertow", "slick_hide", "Reefs grow where it sheds its skin.", via=to("", 11)),
        F("thalassor", "Thalassor", "control", (.48, 1.8), "coil_crush tidal_rush undertow", "lifedrinker", "Its fins stand up when the tide turns. The tide has learned to wait for them.", via=to("", 21)),
        F("deepmaw", "Deepmaw", "heavy", (.75, 2.7), "coil_crush tidal_rush deep_song undertow", "lifedrinker", "Old charts draw it in the margins. The margins were a guess.", via=to("", 32, items=dict(river_pearl=2)))]),
    dict(element="tide", lineage="reef", plan="many-armed reef dweller", moods=(CALM, SKITTISH, CALM, TERRITORIAL), bond=.40, night=False, shore=True, forms=[
        F("droplet", "Droplet", "support", (.20, .45), "nip brine_jet", "slick_hide", "Mostly water. The rest is curiosity.", hovers=True),
        F("brookfin", "Brookfin", "support", (.32, .85), "bramble_reach brine_jet", "slick_hide", "Eight arms, and it still drops things.", via=to("", 12)),
        F("reefstrider", "Reefstrider", "guard", (.55, 1.5), "bramble_reach brine_shell soft_rain", "unmoved", "Walks the shallows with a reef on its back. Fish pay it no rent.", via=to("", 21)),
        F("leviathide", "Leviathide", "guard", (.95, 2.4), "bramble_reach brine_shell deep_song undertow", "unmoved", "Its hide has harbours in it. Ships have been known to use them.", via=to("", 32, bond=35))]),

    dict(element="gale", lineage="sky", plan="small feathered flier", moods=(SKITTISH, TERRITORIAL, TERRITORIAL), bond=.18, night=False, forms=[
        F("zephkin", "Zephkin", "fast", (.18, .62), "nip gust_dart", "tailwind", "Runs before it flies, and argues with the wind."),
        F("galecrest", "Galecrest", "fast", (.42, 1.8), "nip gust_dart squall", "tailwind", "Too heavy to fly far, too fast to need to.", via=to("", 11)),
        F("tempestrix", "Tempestrix", "ranged", (.58, 2.4), "rake stoop feather_fan squall", "tailwind", "Where its tail feathers fall, the wind blows for a year.", via=to("", 28, bond=30))]),
    dict(element="gale", lineage="glider", plan="long-winged glider", moods=(SKITTISH, SKITTISH, TERRITORIAL, TERRITORIAL), bond=.32, night=False, forms=[
        F("skyrill", "Skyrill", "even", (.22, .55), "nip gust_dart", "tailwind", "All elbows on the ground. In the air it is an answer to a question."),
        F("cloudrazor", "Cloudrazor", "even", (.36, 1.0), "rake stoop gust_dart", "keen_strike", "Turns so tightly that clouds come apart behind it.", via=to("", 12), hovers=True),
        F("aetherwing", "Aetherwing", "even", (.50, 1.6), "rake stoop headwind", "keen_strike", "Has not landed since spring. It eats, sleeps and quarrels up there.", via=to("", 21), hovers=True),
        F("skydrake", "Skydrake", "even", (.75, 2.3), "rake stoop headwind squall", "keen_strike", "Its shadow crosses a valley before it does.", via=to("", 32, biome="redpine_highlands"), hovers=True)]),
    dict(element="gale", lineage="buoyant", plan="buoyant drifter without limbs", moods=(CALM, CALM, SKITTISH, CALM, TERRITORIAL), bond=.38, night=False, forms=[
        F("whiflet", "Whiflet", "control", (.20, .60), "gust_puff", "tailwind", "Breathes in, goes up. Breathes out, goes elsewhere.", hovers=True),
        F("cycloroc", "Cycloroc", "control", (.32, 1.0), "gust_puff headwind", "tailwind", "Spins to think. Do not ask it anything near a haystack.", via=to("", 9), hovers=True),
        F("vayurath", "Vayurath", "control", (.44, 1.5), "gust_puff headwind squall", "still_mind", "Trails its veils through the treetops to hear what they are saying.", via=to("", 17), hovers=True),
        F("stormsoar", "Stormsoar", "control", (.60, 2.1), "gust_puff headwind squall", "unmoved", "Weather gathers under it, the way ducklings do.", via=to("", 25), hovers=True),
        F("aetherion", "Aetherion", "control", (.85, 2.9), "gust_puff feather_fan headwind squall", "unmoved", "A piece of sky that decided to stay in one place.", via=to("", 35, bond=40), hovers=True)]),

    dict(element="terra", lineage="crag", plan="armoured four-legged boulder", moods=(CALM, TERRITORIAL, TERRITORIAL), bond=.22, night=False, forms=[
        F("pebblit", "Pebblit", "guard", (.26, .55), "nip stone_toss", "stone_plates", "Eats gravel for its plates. Rolls downhill for fun."),
        F("cragback", "Cragback", "guard", (.70, 1.5), "ram stone_toss quake", "stone_plates", "A walking outcrop. Iron veins show between its oldest plates.", via=to("", 13)),
        F("terragorn", "Terragorn", "guard", (1.15, 2.7), "stomp faultline stone_ward quake", "unmoved", "The hill got up.", via=to("", 29, items=dict(geode_chip=3)))]),
    dict(element="terra", lineage="quarry", plan="burrowing desert arthropod", moods=(SKITTISH, TERRITORIAL, HOSTILE, HOSTILE), bond=.32, night=False, forms=[
        F("dustram", "Dustram", "heavy", (.25, .42), "nip sandblast", "stone_plates", "Digs up your garden, then sits in the hole and looks proud."),
        F("sandmaw", "Sandmaw", "heavy", (.42, .75), "rake sandblast boulder_charge", "stone_plates", "The only thing it leaves above the sand is a question.", via=to("", 11)),
        F("dunecrusher", "Dunecrusher", "heavy", (.66, 1.25), "rake sandblast boulder_charge", "stone_plates", "The dunes move because it walks under them.", via=to("", 20)),
        F("bastionmaw", "Bastionmaw", "heavy", (.98, 2.0), "rake boulder_charge sandblast faultline", "unmoved", "Caravans have camped on it, and paid it for the shade.", via=to("", 31, biome="dunes"))]),
    dict(element="terra", lineage="colossus", plan="crystal-bearing living stone", moods=(CALM, CALM, TERRITORIAL, TERRITORIAL), bond=.42, night=False, forms=[
        F("shardlet", "Shardlet", "ranged", (.22, .50), "crystal_spit", "glass_edge", "Found inside a geode, asleep. Breakfast is more geode."),
        F("quartzorn", "Quartzorn", "ranged", (.40, 1.1), "crystal_spit stone_ward", "stone_plates", "Hums when the light is right. It is always the same note.", via=to("", 12)),
        F("geolithar", "Geolithar", "guard", (.70, 1.8), "stomp crystal_spit stone_ward", "unmoved", "Pieces of it move on their own errands, and come back for supper.", via=to("", 22)),
        F("obsidrake", "Obsidrake", "ranged", (.95, 2.6), "rake crystal_spit faultline quake", "glass_edge", "Black glass, folded into a shape that remembers dragons.", via=to("", 33, bond=35))]),

    dict(element="frost", lineage="hoar", plan="arctic furred mammal", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.22, night=False, forms=[
        F("frostuft", "Frostuft", "even", (.24, .70), "nip rime_shard", "thick_coat", "Its breath leaves flowers of ice on the ground."),
        F("hoarfen", "Hoarfen", "even", (.40, 1.25), "nip rime_shard whiteout", "thick_coat", "You will see its breath, then its eyes, then nothing.", via=to("", 12)),
        F("glacielle", "Glacielle", "support", (.55, 1.7), "nip snow_ward rime_shard whiteout", "still_mind", "On clear nights its tail is still glowing at breakfast.", via=to("", 26, hour="night", bond=30))]),
    dict(element="frost", lineage="rime", plan="heavy horned grazer", moods=(CALM, CALM, TERRITORIAL), bond=.36, night=False, forms=[
        F("snowcalf", "Snowcalf", "guard", (.30, .75), "nip rime_shard", "thick_coat", "Follows its herd in the furrow they leave in the snow."),
        F("drifthorn", "Drifthorn", "guard", (.60, 1.45), "ram snow_ward whiteout", "thick_coat", "Carries a snowdrift on its shoulders into June.", via=to("", 15)),
        F("rimehorn", "Rimehorn", "heavy", (.88, 2.1), "ram frost_breath snow_ward whiteout", "unmoved", "Leads the herd through storms by the hum of its horns.", via=to("", 28, bond=25))]),
    dict(element="frost", lineage="glacier", plan="ice predator with six or more legs", moods=(SKITTISH, TERRITORIAL, TERRITORIAL, HOSTILE, HOSTILE), bond=.38, night=False, forms=[
        F("chillbit", "Chillbit", "fast", (.20, .34), "nip rime_shard", "slick_hide", "Made of elbows and icicles."),
        F("cryowolf", "Cryowolf", "fast", (.32, .70), "rake rime_shard", "slick_hide", "Six feet, and never the same one slipping.", via=to("", 9)),
        F("borealisk", "Borealisk", "fast", (.45, 1.05), "rake ice_lunge rime_shard", "glass_edge", "You can see the river under its skin.", via=to("", 17)),
        F("winterfang", "Winterfang", "fast", (.62, 1.5), "rake ice_lunge frost_breath", "keen_strike", "The first cold morning of the year is it, passing.", via=to("", 25)),
        F("nullglacier", "Nullglacier", "control", (.95, 2.2), "rake ice_lunge hail black_ice", "unmoved", "It does not melt. It has been asked to.", via=to("", 35, biome="frostfell"))]),

    dict(element="tempest", lineage="volt", plan="electric cat", moods=(SKITTISH, SKITTISH, TERRITORIAL), bond=.24, night=False, forms=[
        F("voltkit", "Voltkit", "fast", (.22, .55), "static_snap arc_bolt", "overcharge", "Rub it one way and it purrs. The other way, your hat comes off."),
        F("stormlynx", "Stormlynx", "fast", (.44, 1.2), "static_snap flash_step arc_bolt", "overcharge", "It hunts in the seconds between flash and thunder.", via=to("", 13)),
        F("thundrake", "Thundrake", "ranged", (.70, 1.9), "static_snap flash_step chain_sparks thunderclap", "overcharge", "Trees near its den have all been struck. It was only stretching.", via=to("", 28, bond=30))]),
    dict(element="tempest", lineage="eel", plan="fast electric ribbon", moods=(TERRITORIAL, TERRITORIAL, HOSTILE, HOSTILE), bond=.36, night=False, forms=[
        F("sparkit", "Sparkit", "fast", (.18, .40), "static_snap", "slick_hide", "Tastes metal to see if it is a friend."),
        F("arcjaw", "Arcjaw", "fast", (.30, .80), "static_snap flash_step", "slick_hide", "Lightning is not straight either.", via=to("", 11)),
        F("voltigris", "Voltigris", "fast", (.44, 1.3), "static_snap flash_step charged_ground", "keen_strike", "Striped, so that you can count the volts.", via=to("", 20)),
        F("stormrend", "Stormrend", "ranged", (.66, 2.1), "static_snap flash_step storm_breath charged_ground", "keen_strike", "Every storm has one at the middle of it, asleep.", via=to("", 31, items=dict(storm_crystal=2)))]),
    dict(element="tempest", lineage="nimbus", plan="floating storm with conducting limbs", moods=(CALM, SKITTISH, TERRITORIAL, TERRITORIAL, HOSTILE), bond=.44, night=False, forms=[
        F("nimbuspry", "Nimbuspry", "ranged", (.22, .60), "arc_bolt", "overcharge", "A cloud the size of a cat. It rains on your boots to say hello.", hovers=True),
        F("tempestrel", "Tempestrel", "ranged", (.32, 1.0), "arc_bolt chain_sparks", "overcharge", "It has grown feelers, and feels everything, mostly at once.", via=to("", 10), hovers=True),
        F("fulgarion", "Fulgarion", "ranged", (.46, 1.5), "arc_bolt chain_sparks charged_ground", "overcharge", "Rings of copper turn in it. Nobody has found out who made them.", via=to("", 17), hovers=True),
        F("squallrend", "Squallrend", "ranged", (.62, 2.1), "arc_bolt chain_sparks storm_breath", "overcharge", "Rides ahead of the front to choose where it will break.", via=to("", 26), hovers=True),
        F("stormborn", "Stormborn", "ranged", (.90, 3.0), "arc_bolt storm_breath chain_sparks thunderclap", "overcharge", "It opens its arms and the sky remembers something.", via=to("", 36, bond=40), hovers=True)]),

    dict(element="umbral", lineage="hollow", plan="drifting wisp", moods=(HOSTILE, TERRITORIAL, HOSTILE), bond=.50, night=True, forms=[
        F("gloamwisp", "Gloamwisp", "even", (.26, 1.4), "gloam_bolt", "night_hunter", "What the Warden's light left behind. It comes out after dark.", hovers=True,
          stats=(42, 14, 8, 4.2), reward=24, loot=[("lumen_shard", 1, 1, 1), ("shadow_shred", .4, 1, 2)]),
        F("umbraclaw", "Umbraclaw", "fast", (.45, 1.7), "shade_claw night_rush gloam_bolt", "lifedrinker", "The light grew hands. It has been reaching for things ever since.", via=to("", 16, hour="night"), hovers=True),
        F("noctyrr", "Noctyrr", "control", (.75, 2.7), "shade_claw dusk_breath void_pool dread_howl", "night_hunter", "When the Worldroot dimmed, this is what sat up.", via=to("", 31, hour="night", bond=40), hovers=True)]),
    dict(element="umbral", lineage="shade", plan="stocky shadow predator", moods=(SKITTISH, TERRITORIAL, HOSTILE, HOSTILE), bond=.40, night=True, forms=[
        F("murklet", "Murklet", "heavy", (.26, .48), "nip gloam_bolt", "night_hunter", "Two eyes at the end of the garden, and a great deal of mouth. Leave out a berry."),
        F("dreadmaw", "Dreadmaw", "heavy", (.46, .95), "shade_claw night_rush", "lifedrinker", "Mostly jaw. The rest is there to carry it about.", via=to("", 13)),
        F("vesperax", "Vesperax", "heavy", (.68, 1.5), "shade_claw night_rush dread_howl", "lifedrinker", "Evening comes a little sooner on the side of the hill where it lives.", via=to("", 22)),
        F("eclipseon", "Eclipseon", "heavy", (.95, 2.2), "shade_claw night_rush void_pool dread_howl", "unmoved", "Once stood up in front of the moon. People still talk about it.", via=to("", 33, items=dict(dusk_essence=2)))]),
    dict(element="umbral", lineage="void", plan="long abyssal swimmer", moods=(SKITTISH, SKITTISH, TERRITORIAL, HOSTILE), bond=.46, night=True, forms=[
        F("shadefin", "Shadefin", "control", (.18, .55), "nip gloam_bolt", "still_mind", "Swims in the shade under things. Any shade will do.", hovers=True),
        F("abyssveil", "Abyssveil", "control", (.32, 1.0), "nip gloam_bolt veil", "still_mind", "Its fins are the part you can see. There are more.", via=to("", 14), hovers=True),
        F("nullmourn", "Nullmourn", "support", (.50, 1.6), "shade_claw veil dusk_breath", "still_mind", "Sings in wells, after everybody has gone home.", via=to("", 23), hovers=True),
        F("voidreaver", "Voidreaver", "control", (.78, 2.5), "shade_claw dusk_breath void_pool dread_howl", "lifedrinker", "Where it has swum, the dark has a seam in it.", via=to("", 34, hour="night", bond=40), hovers=True)]),

    dict(element="astral", lineage="lumi", plan="small celestial deer", moods=(SKITTISH, CALM, CALM), bond=.26, night=False, forms=[
        F("lumibud", "Lumibud", "support", (.20, .60), "nip star_shard", "still_mind", "Its brow lights up at night, so that its mother can find it."),
        F("solaryn", "Solaryn", "support", (.36, 1.5), "ram star_shard halo_mend", "daybright", "Its antlers cast light, and no shadow.", via=to("", 14)),
        F("aurorion", "Aurorion", "support", (.52, 2.3), "ram halo_mend aegis dawn_burst", "daybright", "It was set here to watch over the Worldroot. It is still watching.", via=to("", 29, hour="day", bond=40))]),
    dict(element="astral", lineage="radiant", plan="owl of light", moods=(SKITTISH, CALM, TERRITORIAL, TERRITORIAL), bond=.38, night=True, forms=[
        F("starling", "Starling", "ranged", (.18, .42), "nip star_shard", "keen_strike", "The spots on its breast are a map of the sky in the week it hatched."),
        F("astralisk", "Astralisk", "ranged", (.32, .95), "rake star_shard", "keen_strike", "Turns its head right round, to see tomorrow.", via=to("", 13)),
        F("celesthorn", "Celesthorn", "ranged", (.48, 1.6), "rake star_shard sunbeam", "night_hunter", "The horns are for reading by.", via=to("", 22), hovers=True),
        F("radiarch", "Radiarch", "guard", (.72, 2.5), "rake aegis sunbeam starfall", "unmoved", "Its wings are for sheltering things. Flying is a hobby.", via=to("", 33, items=dict(halo_fragment=2)), hovers=True)]),
    dict(element="astral", lineage="cosmic", plan="many-limbed body with things in orbit", moods=(CALM, SKITTISH, CALM, TERRITORIAL, TERRITORIAL), bond=.50, night=False, forms=[
        F("cometlet", "Cometlet", "even", (.20, .55), "star_shard", "tailwind", "Fell. Did not mind. Would do it again.", hovers=True),
        F("nebulyn", "Nebulyn", "control", (.30, .95), "star_shard comet_dash", "still_mind", "There are small lights inside it. They are quite far away.", via=to("", 10), hovers=True),
        F("galaxion", "Galaxion", "control", (.44, 1.5), "star_shard comet_dash dawn_burst", "still_mind", "Everything near it begins, very slowly, to go round.", via=to("", 18), hovers=True),
        F("starlance", "Starlance", "fast", (.56, 2.1), "star_shard comet_dash starfall", "glass_edge", "Points at a star until it is there.", via=to("", 27), hovers=True),
        F("cosmiore", "Cosmiore", "control", (.88, 3.0), "star_shard starfall aegis dawn_burst", "unmoved", "Keeps a small sky about it, and is particular about where the planets go.", via=to("", 36, bond=50), hovers=True)]),
]

# Spirits and guardians that are not among the 27 species.
OTHERS = [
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
    "meadow": (dict(mossling=3, zephkin=2, cindlet=1.6, lumibud=1.4, vinelet=1.0, whiflet=.9, voltkit=.9, nimbuspry=.4, starling=.5, gloamwisp=1.2, murklet=.8), dict(rillet=3, droplet=.8, shadefin=.3)),
    "elderwood": (dict(mossling=2.4, sproutfawn=2.6, vinelet=1.8, lumibud=.8, starling=1.2, flarekit=.4, murklet=2.0, gloamwisp=1.6, shadefin=.6), dict(rillet=2, marivex=1, shadefin=.8)),
    "redpine_highlands": (dict(skyrill=2.4, frostuft=1.4, pebblit=1.6, shardlet=1.1, sparkit=1.2, whiflet=.9, nimbuspry=.7, snowcalf=.6, cometlet=.35, starling=.8, murklet=1.0, gloamwisp=1.2), dict(rillet=1.4, marivex=1, droplet=.6)),
    "frostfell": (dict(frostuft=2.6, chillbit=2.2, snowcalf=2.2, skyrill=.5, cometlet=.45, shadefin=.8, gloamwisp=1.4), dict(droplet=.8, marivex=.8)),
    "dunes": (dict(dustram=3, ashclaw=2, flarekit=1.2, cindlet=1.2, pebblit=1, shardlet=.9, sparkit=.7, cometlet=.4, murklet=1.0, gloamwisp=1.2), dict(marivex=1.5, droplet=.5)),
    "savanna": (dict(voltkit=2.2, cindlet=2, sparkit=1.2, skyrill=1.2, zephkin=1.2, ashclaw=.7, flarekit=.8, nimbuspry=.7, lumibud=.8, murklet=1.4, gloamwisp=1), dict(rillet=2, marivex=.8, droplet=.6)),
}

# Whose voice each form has (a set in tools/build_sounds.py), and its pitch.
VOICES = {
    "cindlet": ("fox", 1.25), "pyremane": ("fox", .9), "solflarion": ("fox", .72),
    "ashclaw": ("stone", 1.6), "scorchfang": ("stone", 1.25), "volcaro": ("ox", 1.0), "magmara": ("ox", .72),
    "flarekit": ("wasp", 1.5), "emberlynx": ("wasp", 1.25), "ignivara": ("wasp", 1.0), "pyrosage": ("wasp", .82), "infernox": ("wasp", .64),
    "mossling": ("moss", 1.25), "mossback": ("moss", .95), "elderbloom": ("moss", .70),
    "sproutfawn": ("fawn", 1.1), "thornkin": ("fawn", .9), "bramblehart": ("stag", 1.0),
    "vinelet": ("spore", 1.4), "briarox": ("spore", 1.1), "verdantyr": ("spore", .85), "grovefather": ("spore", .62),
    "rillet": ("otter", 1.15), "torrusk": ("walrus", 1.15), "abyssail": ("walrus", .78),
    "marivex": ("otter", 1.4), "pelagorn": ("walrus", 1.45), "thalassor": ("walrus", .95), "deepmaw": ("walrus", .62),
    "droplet": ("ooze", 1.7), "brookfin": ("ooze", 1.4), "reefstrider": ("ooze", 1.05), "leviathide": ("ooze", .70),
    "zephkin": ("songbird", 1.1), "galecrest": ("raptor", 1.1), "tempestrix": ("raptor", .78),
    "skyrill": ("raptor", 1.45), "cloudrazor": ("raptor", 1.25), "aetherwing": ("raptor", .95), "skydrake": ("raptor", .62),
    "whiflet": ("wisp", 1.7), "cycloroc": ("wisp", 1.45), "vayurath": ("wisp", 1.25), "stormsoar": ("storm", 1.35), "aetherion": ("storm", 1.1),
    "pebblit": ("stone", 1.4), "cragback": ("stone", 1.0), "terragorn": ("stone", .65),
    "dustram": ("boar", 1.5), "sandmaw": ("boar", 1.2), "dunecrusher": ("boar", .85), "bastionmaw": ("boar", .6),
    "shardlet": ("turtle", 1.5), "quartzorn": ("turtle", 1.15), "geolithar": ("turtle", .85), "obsidrake": ("turtle", .6),
    "frostuft": ("fox", 1.35), "hoarfen": ("fox", 1.0), "glacielle": ("fox", .82),
    "snowcalf": ("fawn", .85), "drifthorn": ("stag", .95), "rimehorn": ("stag", .8),
    "chillbit": ("hare", 1.3), "cryowolf": ("hare", 1.0), "borealisk": ("wolf", 1.3), "winterfang": ("wolf", 1.02), "nullglacier": ("wolf", .7),
    "voltkit": ("fox", 1.5), "stormlynx": ("wolf", 1.18), "thundrake": ("wolf", .78),
    "sparkit": ("grouse", 1.5), "arcjaw": ("grouse", 1.2), "voltigris": ("grouse", .85), "stormrend": ("grouse", .6),
    "nimbuspry": ("storm", 1.8), "tempestrel": ("storm", 1.55), "fulgarion": ("storm", 1.25), "squallrend": ("storm", .9), "stormborn": ("storm", .7),
    "gloamwisp": ("wisp", 1.0), "umbraclaw": ("wraith", 1.2), "noctyrr": ("wraith", .75),
    "murklet": ("boar", 1.35), "dreadmaw": ("wolf", 1.1), "vesperax": ("wolf", .88), "eclipseon": ("wolf", .66),
    "shadefin": ("wraith", 1.5), "abyssveil": ("wraith", 1.3), "nullmourn": ("wraith", .95), "voidreaver": ("wraith", .62),
    "lumibud": ("fawn", 1.35), "solaryn": ("stag", 1.15), "aurorion": ("stag", .88),
    "starling": ("songbird", 1.35), "astralisk": ("songbird", .95), "celesthorn": ("crow", .85), "radiarch": ("crow", .62),
    "cometlet": ("wisp", 1.55), "nebulyn": ("wisp", 1.3), "galaxion": ("wisp", 1.1), "starlance": ("wisp", .85), "cosmiore": ("wisp", .65),
    "hollow_warden": ("warden", 1.0),
    "feral_boar": ("boar", 1.0), "razor_wolf": ("wolf", 1.0), "alpha_wolf": ("wolf", .8), "frost_wolf": ("wolf", .92), "umbral_wolf": ("wolf", .85),
    "sporeling": ("spore", 1.0), "rock_golemlet": ("stone", .8), "void_wraith": ("wraith", 1.0), "storm_elemental": ("storm", 1.0),
    "ember_wasp": ("wasp", 1.0), "mire_ooze": ("ooze", 1.0), "red_deer": ("stag", 1.0), "fallow_doe": ("fawn", .85),
    "brown_hare": ("hare", 1.0), "snow_hare": ("hare", 1.05), "pond_turtle": ("turtle", 1.0), "crow": ("crow", 1.0), "heath_grouse": ("grouse", 1.0),
}
