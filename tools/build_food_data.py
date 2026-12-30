"""Writes ingredients, dishes, recipes, recipe notes, the wild plants food grows on, where
they grow, and the furniture a player can build. Run: python tools/build_food_data.py
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_creature_data import ORDER, Raw, Tres, name

ROOT = Path(__file__).resolve().parent.parent
RESOURCE, TOOL, WEAPON, FOOD, CHARM, PIECE, EVOLUTION, NOTE = range(8)
KNOWN, TRIED, TAUGHT = range(3)
BOOSTS = ["", "mending", "vigour", "warding", "swiftness", "gathering", "resistance", "kindness", "persuasion"]
table = lambda kind, e: Raw(f"Dictionary[StringName, {kind}]({{%s}})" % ", ".join(f'&"{k}": {v}' for k, v in e.items()))
names = lambda e: Raw("Array[StringName]([%s])" % ", ".join(f'&"{t}"' for t in e))

# id: name, tags, health and stamina when eaten raw (0: must be cooked), trust, rarity, value, element, description
INGREDIENTS = {
    "carrot": ("Carrots", "vegetable root", 7, 6, 18, 0, 2, "", "Pulled by the ears. Wild ones are crooked and taste better for it."),
    "potato": ("Potatoes", "vegetable root", 0, 0, 14, 0, 2, "", "Bury it in embers and be patient."),
    "onion": ("Onions", "vegetable root", 0, 0, 6, 0, 2, "", "Nobody thanks it, and nothing works without it."),
    "tomato": ("Tomatoes", "vegetable", 8, 8, 16, 0, 2, "", "Warm from the sun, or not at all."),
    "bean": ("Beans", "vegetable", 0, 0, 12, 0, 2, "", "Climbs anything that stands still."),
    "cabbage": ("Cabbage", "vegetable", 5, 6, 18, 0, 3, "", "All leaf, right to the middle."),
    "pumpkin": ("Pumpkin", "vegetable", 0, 0, 18, 0, 5, "", "Heavier every time you put it down."),
    "meadow_mushroom": ("Meadow Mushrooms", "mushroom", 4, 4, 14, 0, 3, "", "Brown, plain, and safe. The three best things in a mushroom."),
    "apple": ("Apples", "fruit", 10, 10, 20, 0, 3, "", "One a day. More if you are running from boars."),
    "pear": ("Pears", "fruit", 10, 9, 20, 0, 3, "", "Ripe for about an hour."),
    "peach": ("Peaches", "fruit", 11, 10, 22, 0, 4, "", "Eat it leaning forward."),
    "citrus": ("Sunfruit", "fruit", 8, 14, 16, 0, 4, "", "Sharp enough to wake a stone. Good with fish."),
    "wild_grapes": ("Wild Grapes", "fruit", 9, 10, 22, 0, 4, "", "Small, dark and very pleased with themselves."),
    "melon": ("Dune Melon", "fruit", 14, 18, 20, 0, 5, "", "A drink with a rind."),
    "mint": ("Mint", "herb", 3, 8, 12, 0, 2, "", "Grows near water, and then everywhere."),
    "rosemary": ("Rosemary", "herb", 0, 0, 10, 0, 2, "", "Likes poor soil and good company, such as a roast."),
    "thyme": ("Thyme", "herb", 0, 0, 10, 0, 2, "", "Step on it and the whole hill smells of supper."),
    "basil": ("Basil", "herb", 3, 5, 12, 0, 2, "", "Bruises if you look at it."),
    "sage": ("Sage", "herb", 0, 0, 10, 0, 2, "", "Soft as an ear."),
    "feverleaf": ("Feverleaf", "herb flower", 6, 2, 12, 0, 5, "", "Bitter. That is how you know it is working."),
    "river_fish": ("River Fish", "fish", 0, 0, 24, 0, 5, "", "Was looking at something shiny."),
    "mussels": ("Mussels", "fish", 0, 0, 20, 0, 3, "", "They hold on. So do the people who like them."),
    "egg": ("Eggs", "egg", 0, 0, 20, 0, 3, "", "From a ground nest. One is always left behind, so there will be more."),
    "milk": ("Milk", "dairy", 9, 10, 20, 0, 5, "", "From Lise's goat, who has opinions."),
    "honey": ("Honey", "sweet flower", 12, 20, 28, 0, 9, "", "Taken politely, with smoke."),
    "flour": ("Flour", "grain", 0, 0, 6, 0, 3, "", "The beginning of most good things."),
    "ember_pepper": ("Ember Peppers", "vegetable spice", 0, 0, 18, 1, 6, "ember", "The tip is the hot part. The rest is also the hot part."),
    "frostbloom": ("Frostbloom", "flower", 4, 6, 18, 1, 8, "frost", "Opens at night, and closes if you breathe on it."),
    "glowcap": ("Glowcaps", "mushroom", 0, 0, 18, 1, 7, "umbral", "Cook it until it stops lighting the pan."),
    "storm_root": ("Storm Root", "root", 0, 0, 18, 1, 8, "tempest", "Hum near it, and it hums back."),
    "tide_kelp": ("Tide Kelp", "sea herb", 4, 4, 16, 0, 3, "tide", "Salt and slip. Better than it sounds."),
}

# id: name, health, stamina, boost, strength, seconds, trust, rarity, drink, resists, element, description
DISHES = {
    "roast_sunberries": ("Roast Sunberries", 20, 20, "vigour", .15, 120, 30, 0, 0, "", "", "Sweeter for the fire. Eat them off the stick."),
    "roast_meat": ("Roast Meat", 38, 15, "warding", .10, 180, 30, 0, 0, "", "", "Black outside, honest inside."),
    "grilled_fish": ("Grilled Fish", 34, 20, "swiftness", .05, 180, 32, 0, 0, "", "", "Mind the bones."),
    "baked_potato": ("Baked Potatoes", 30, 30, "vigour", .20, 180, 20, 0, 0, "", "", "Doubles as a hand warmer."),
    "vegetable_soup": ("Vegetable Soup", 36, 20, "mending", .6, 180, 22, 0, 0, "", "", "Whatever the garden had too much of."),
    "mushroom_soup": ("Mushroom Soup", 40, 20, "gathering", .15, 240, 24, 0, 0, "", "", "Tastes of the floor of a forest, in a good way."),
    "boiled_egg": ("Boiled Eggs", 24, 25, "warding", .08, 150, 26, 0, 0, "", "", "Four minutes. People have fallen out over it."),
    "hearty_stew": ("Hearty Stew", 65, 30, "mending", 1.0, 300, 34, 0, 0, "", "", "The spoon should stand up by itself."),
    "herb_roast": ("Herb Roast", 70, 30, "warding", .18, 300, 36, 1, 0, "", "", "Tied up with string so that it can think about what it has become."),
    "vegetable_casserole": ("Vegetable Casserole", 60, 35, "gathering", .25, 360, 28, 1, 0, "", "", "Arranged by someone patient."),
    "stuffed_mushrooms": ("Stuffed Mushrooms", 48, 30, "gathering", .20, 300, 28, 0, 0, "", "", "A small thing inside another small thing."),
    "baked_fish": ("Baked Fish", 58, 30, "swiftness", .09, 300, 36, 1, 0, "", "", "Sunfruit on top, so it does not dry out."),
    "berry_pie": ("Berry Pie", 60, 50, "kindness", .25, 360, 44, 1, 0, "", "", "Hesta's mother's. There were no measurements, only looks."),
    "fruit_tart": ("Fruit Tart", 55, 50, "kindness", .30, 420, 42, 1, 0, "", "", "Too pretty to cut. Cut it."),
    "honey_cake": ("Honey Cakes", 50, 60, "vigour", .45, 420, 42, 1, 0, "", "", "Travels well, if it gets the chance."),
    "sweet_bread": ("Sweet Bread", 45, 50, "vigour", .35, 360, 34, 0, 0, "", "", "Plaited, because it is a feast day somewhere."),
    "fruit_preserves": ("Fruit Preserves", 35, 30, "kindness", .15, 300, 34, 0, 0, "", "", "Summer, with a lid on."),
    "herbal_tea": ("Herbal Tea", 12, 35, "mending", .5, 240, 10, 0, 1, "", "", "Sit down for this one."),
    "berry_juice": ("Berry Juice", 12, 45, "vigour", .25, 240, 22, 0, 1, "", "", "Stains everything it does not improve."),
    "fruit_juice": ("Fruit Juice", 14, 50, "swiftness", .06, 240, 20, 0, 1, "", "", "Gone before you have thought about it."),
    "restorative": ("Restorative Draught", 55, 60, "mending", 2.0, 90, 12, 1, 1, "", "", "Tastes like a telling-off. Works like one."),
    "ember_curry": ("Ember Curry", 56, 35, "resistance", .30, 420, 38, 1, 0, "frost", "ember", "Snow is somebody else's problem."),
    "frost_sorbet": ("Frost Sorbet", 34, 55, "resistance", .30, 420, 36, 1, 0, "ember", "frost", "Stays cold in the hand, and for some time after."),
    "storm_broth": ("Storm Broth", 48, 40, "resistance", .30, 420, 34, 1, 0, "tempest", "tempest", "Lifts the hairs on your arms and puts them back tidier."),
    "glowcap_risotto": ("Glowcap Risotto", 56, 35, "resistance", .30, 420, 36, 1, 0, "umbral", "umbral", "You can find it in the dark."),
    "tide_chowder": ("Tide Chowder", 60, 35, "resistance", .30, 420, 38, 1, 0, "tide", "tide", "Thick enough to hold back the sea."),
    "seafood_platter": ("Seafood Platter", 80, 45, "swiftness", .12, 420, 44, 1, 0, "", "tide", "For two, or for one who has had a day."),
    "market_pie": ("Greenvale Market Pie", 75, 45, "warding", .20, 420, 38, 1, 0, "", "", "Made for eating standing up while arguing about prices."),
    "festival_platter": ("Festival Platter", 100, 80, "persuasion", .08, 600, 50, 2, 0, "", "", "Everyone brings something. Then nobody can leave."),
    "trail_treat": ("Trail Treats", 10, 10, "", 0, 0, 40, 0, 0, "", "", "Maren's recipe. She denies eating them herself."),
    "ember_biscuit": ("Ember Biscuits", 8, 8, "", 0, 0, 44, 1, 0, "", "ember", "Crackles. Ember creatures come when they hear the tin."),
    "leaf_roll": ("Leaf Rolls", 14, 12, "", 0, 0, 44, 0, 0, "", "verdant", "A salad that holds itself together."),
    "fish_cake": ("Fish Cakes", 22, 14, "", 0, 0, 44, 0, 0, "", "tide", "Crisp, golden, and gone if there is a Rillet about."),
    "frost_biscuit": ("Frost Biscuits", 8, 14, "", 0, 0, 44, 1, 0, "", "frost", "Snaps like thin ice, which is the point."),
    "odd_stew": ("Odd Stew", 15, 10, "", 0, 0, 8, 0, 0, "", "", "It is food. Nobody can prove otherwise."),
}

# id: method, seconds, ingredients, discovery, hint
RECIPES = {
    "roast_sunberries": ("fire", 6, {"sunberry": 3}, KNOWN, ""),
    "roast_meat": ("fire", 8, {"raw_meat": 1}, KNOWN, ""),
    "grilled_fish": ("fire", 8, {"river_fish": 1}, KNOWN, ""),
    "baked_potato": ("fire", 9, {"potato": 1}, KNOWN, ""),
    "vegetable_soup": ("pot", 9, {"any:vegetable": 3}, KNOWN, ""),
    "herbal_tea": ("pot", 6, {"any:herb": 2}, KNOWN, ""),
    "mushroom_soup": ("pot", 9, {"any:mushroom": 2, "any:herb": 1}, TRIED, "Something brown from the forest floor, and something green."),
    "boiled_egg": ("pot", 7, {"egg": 2}, TRIED, "One thing, whole, in hot water."),
    "hearty_stew": ("pot", 11, {"raw_meat": 2, "potato": 1, "onion": 1}, TRIED, "Meat, and two things that grow in the dark."),
    "berry_juice": ("pot", 6, {"sunberry": 4}, TRIED, "The first thing you ever picked, squeezed."),
    "fruit_juice": ("pot", 6, {"any:fruit": 3}, TRIED, "Anything that hangs on a tree."),
    "fruit_preserves": ("pot", 9, {"any:fruit": 3, "honey": 1}, TRIED, "Fruit, and what bees make."),
    "ember_curry": ("pot", 11, {"raw_meat": 1, "ember_pepper": 2, "onion": 1}, TRIED, "Meat, onion, and the hottest thing in the dunes."),
    "frost_sorbet": ("pot", 8, {"frostbloom": 1, "milk": 1, "any:fruit": 1}, TRIED, "A flower from the ice, milk, and fruit."),
    "storm_broth": ("pot", 10, {"storm_root": 1, "onion": 1}, TRIED, "The root that hums, and an onion to calm it."),
    "tide_chowder": ("pot", 11, {"mussels": 2, "potato": 1, "milk": 1}, TRIED, "What clings to the rocks, with milk and potato."),
    "glowcap_risotto": ("stove", 11, {"glowcap": 2, "any:grain": 1}, TRIED, "Mushrooms you can read by, with grain. It wants a real stove."),
    "leaf_roll": ("fire", 6, {"cabbage": 1, "any:herb": 1}, TRIED, "Big leaves wrapped round small ones."),
    "fish_cake": ("fire", 8, {"river_fish": 1, "potato": 1}, TRIED, "Fish and potato, flattened."),
    "herb_roast": ("oven", 12, {"raw_meat": 2, "any:herb": 2}, TRIED, "Meat with whatever smells best, in an oven."),
    "vegetable_casserole": ("oven", 11, {"tomato": 2, "any:vegetable": 2}, TRIED, "Tomatoes, and others like them, in an oven."),
    "stuffed_mushrooms": ("oven", 9, {"meadow_mushroom": 3, "onion": 1}, TRIED, "Mushrooms with something in them that makes you cry."),
    "baked_fish": ("oven", 10, {"river_fish": 1, "citrus": 1}, TRIED, "Fish, with something sour on top."),
    "sweet_bread": ("oven", 10, {"flour": 2, "egg": 1, "honey": 1}, TRIED, "Flour, an egg, and something sweet from a hollow stump."),
    "ember_biscuit": ("oven", 7, {"flour": 1, "ember_pepper": 1}, TRIED, "Flour with a bite to it."),
    "frost_biscuit": ("oven", 7, {"flour": 1, "frostbloom": 1}, TRIED, "Flour, and a flower that hates breath."),
    "trail_treat": ("fire", 6, {"sunberry": 2, "any:vegetable": 1}, TAUGHT, ""),
    "berry_pie": ("oven", 11, {"sunberry": 5, "flour": 1, "egg": 1}, TAUGHT, ""),
    "fruit_tart": ("oven", 10, {"any:fruit": 3, "flour": 1, "milk": 1}, TAUGHT, ""),
    "honey_cake": ("oven", 10, {"honey": 1, "flour": 1, "egg": 2}, TAUGHT, ""),
    "market_pie": ("oven", 12, {"flour": 2, "raw_meat": 1, "onion": 1}, TAUGHT, ""),
    "seafood_platter": ("grill", 12, {"river_fish": 1, "mussels": 3, "citrus": 1}, TAUGHT, ""),
    "restorative": ("pot", 10, {"feverleaf": 2, "mint": 1, "honey": 1}, TAUGHT, ""),
    "festival_platter": ("range", 14, {"raw_meat": 2, "any:fruit": 2, "wild_grapes": 1, "any:vegetable": 2}, TAUGHT, ""),
}
# What a note costs. The rest of the taught recipes come from people.
NOTES = {"fruit_tart": 40, "honey_cake": 45, "market_pie": 50, "seafood_platter": 60, "restorative": 55, "festival_platter": 140}

# prop: name, item, amount, model, seconds, radius, height, density per square metre of its patches, scale, tilt, picked form
PLANTS = {
    "wild_carrot": ("Wild Carrots", "carrot", 2, "carrot", .8, .22, .30, .035, (.9, 1.25), True),
    "wild_potato": ("Potato Plant", "potato", 3, "potato", 1.0, .28, .40, .03, (.9, 1.25), True),
    "wild_onion": ("Wild Onions", "onion", 2, "onion", .8, .20, .35, .035, (.9, 1.2), True),
    "tomato_vine": ("Tomato Vine", "tomato", 3, "tomato", .7, .25, .60, .025, (.9, 1.3), False),
    "bean_vine": ("Bean Vine", "bean", 3, "bean", .7, .25, .60, .025, (.9, 1.3), False),
    "wild_cabbage": ("Wild Cabbage", "cabbage", 1, "cabbage", .8, .22, .28, .03, (1.0, 1.5), True),
    "pumpkin_vine": ("Pumpkin Vine", "pumpkin", 1, "pumpkin", 1.0, .35, .35, .015, (.9, 1.4), True),
    "melon_vine": ("Melon Vine", "melon", 1, "melon", 1.0, .35, .35, .015, (1.0, 1.4), True),
    "mushroom_ring": ("Meadow Mushrooms", "meadow_mushroom", 3, "meadow_mushroom", .6, .20, .20, .04, (.8, 1.4), True),
    "glowcap_cluster": ("Glowcaps", "glowcap", 2, "glowcap", .6, .20, .28, .035, (.8, 1.5), True),
    "mint_patch": ("Mint", "mint", 3, "mint", .6, .22, .35, .05, (.8, 1.2), True),
    "rosemary_bush": ("Rosemary", "rosemary", 3, "rosemary", .6, .25, .50, .03, (.8, 1.3), True),
    "thyme_patch": ("Thyme", "thyme", 3, "thyme", .6, .20, .20, .05, (1.0, 1.7), True),
    "basil_patch": ("Basil", "basil", 3, "basil", .6, .20, .32, .04, (.8, 1.2), True),
    "sage_bush": ("Sage", "sage", 3, "sage", .6, .25, .42, .03, (.8, 1.3), True),
    "feverleaf_patch": ("Feverleaf", "feverleaf", 2, "feverleaf", .6, .22, .40, .03, (.8, 1.2), True),
    "pepper_bush": ("Ember Pepper", "ember_pepper", 2, "ember_pepper", .7, .22, .45, .03, (.9, 1.3), False),
    "frostbloom_tuft": ("Frostbloom", "frostbloom", 1, "frostbloom", .7, .20, .32, .03, (.9, 1.4), True),
    "storm_root_plant": ("Storm Root", "storm_root", 1, "storm_root", 1.2, .24, .45, .015, (.9, 1.4), True),
    "kelp_drift": ("Tide Kelp", "tide_kelp", 3, "tide_kelp", .6, .25, .25, .04, (.9, 1.5), True),
    "mussel_rock": ("Mussels", "mussels", 4, "mussels", .9, .30, .20, .02, (.9, 1.5), True),
    "ground_nest": ("Ground Nest", "egg", 2, "egg", .5, .20, .12, .006, (.9, 1.2), True),
    "honey_stump": ("Honey Stump", "honey", 1, "honey", 1.6, .30, .85, .004, (.9, 1.2), False),
    "apple_tree": ("Apple Tree", "apple", 4, "apple", .9, .20, 1.6, .012, (1.0, 1.5), False),
    "pear_tree": ("Pear Tree", "pear", 4, "pear", .9, .20, 1.6, .012, (1.0, 1.5), False),
    "peach_tree": ("Peach Tree", "peach", 4, "peach", .9, .20, 1.6, .012, (1.0, 1.4), False),
    "citrus_tree": ("Sunfruit Tree", "citrus", 4, "citrus", .9, .20, 1.6, .012, (1.0, 1.4), False),
    "grape_bush": ("Wild Grapes", "wild_grapes", 3, "wild_grapes", .9, .20, 1.5, .014, (.8, 1.2), False),
}
TREES = ["apple_tree", "pear_tree", "peach_tree", "citrus_tree", "grape_bush"]
# Which share of the ground's patches, each about 11 metres across, holds what.
CROPS = {
    "meadow": dict(wild_carrot=.022, wild_onion=.018, tomato_vine=.012, wild_cabbage=.012, mint_patch=.014, thyme_patch=.018, mushroom_ring=.012, apple_tree=.030, ground_nest=.030, feverleaf_patch=.012, bean_vine=.010),
    "elderwood": dict(mushroom_ring=.035, glowcap_cluster=.020, honey_stump=.040, basil_patch=.016, pear_tree=.022, grape_bush=.022, sage_bush=.014, bean_vine=.012, feverleaf_patch=.012),
    "redpine_highlands": dict(mushroom_ring=.024, rosemary_bush=.020, wild_potato=.026, wild_onion=.016, honey_stump=.026, ground_nest=.030, storm_root_plant=.018, thyme_patch=.018),
    "frostfell": dict(frostbloom_tuft=.030, wild_potato=.018, wild_cabbage=.020, ground_nest=.018),
    "dunes": dict(pepper_bush=.026, melon_vine=.024, citrus_tree=.022, rosemary_bush=.014),
    "savanna": dict(peach_tree=.024, pumpkin_vine=.024, sage_bush=.020, tomato_vine=.016, melon_vine=.010, storm_root_plant=.012, ground_nest=.022, citrus_tree=.010),
}
SHORE = {b: dict(kelp_drift=.16, mussel_rock=.16) for b in CROPS}
SHORE["frostfell"] = dict(mussel_rock=.16)
SHORE["meadow"]["mint_patch"] = .10

# piece: rarity, value, ingredients, station, description
FURNITURE = {
    "campfire": (0, 10, {"wood": 4, "stone": 5}, "", "A ring of stones and something to sit round. Cooks simple things."),
    "grill": (0, 30, {"stone": 6, "iron_ingot": 2}, "workbench", "Flat iron over a good fire."),
    "cooking_pot": (0, 40, {"iron_ingot": 3, "wood": 3}, "workbench", "Soups, stews, teas, and anything else that floats."),
    "oven": (0, 45, {"stone": 18, "earth": 8}, "workbench", "Bread, pies and roasts. Warms the cat."),
    "stove": (1, 80, {"stone": 12, "iron_ingot": 4}, "workbench", "Does what a fire and a pot do, and a few things neither can."),
    "master_kitchen": (2, 220, {"stone": 20, "iron_ingot": 8, "wood": 10, "lumen_shard": 3}, "workbench", "Every fire a cook could want, in one place."),
    "storage_chest": (0, 18, {"wood": 8, "resin": 1}, "workbench", "Holds what your bag won't."),
    "table": (0, 10, {"wood": 5}, "workbench", "For putting things on, and elbows."),
    "chair": (0, 7, {"wood": 3}, "workbench", "Four legs, one job."),
    "bench": (0, 8, {"wood": 4}, "workbench", "Room for two, or one and a creature."),
    "bed": (0, 26, {"wood": 8, "fibre": 10}, "workbench", "Sleep in it, and you wake here from then on."),
    "shelf": (0, 10, {"wood": 5}, "workbench", "Jars, books, a skull you found."),
    "rug": (0, 20, {"fibre": 12, "beast_hide": 1}, "workbench", "Kinder to bare feet than a floor."),
    "barrel": (0, 12, {"wood": 6, "iron_ingot": 1}, "workbench", "Empty, but it looks as if it might not be."),
    "crates": (0, 14, {"wood": 8}, "workbench", "Someone is moving in."),
    "camp_tent": (0, 34, {"wood": 4, "fibre": 12, "beast_hide": 2}, "", "Keeps the rain where it belongs."),
    "signpost": (0, 6, {"wood": 3}, "", "Points somewhere, with confidence."),
}


def item(id, **fields):
    Tres("ItemDefinition", "inventory/item_definition").save(f"data/items/{id}.tres", id=name(id), **fields)


def element(e):
    return {"element": ORDER.index(e)} if e else {}


def value_of(id):
    if id in INGREDIENTS:
        return INGREDIENTS[id][6]
    return int(re.search(r"^value = (\d+)", (ROOT / f"data/items/{id}.tres").read_text(encoding="utf8"), re.M)[1])


def write_items():
    tags = {k: v[1].split() for k, v in INGREDIENTS.items()} | {"sunberry": ["fruit", "berry"], "raw_meat": ["meat"]}
    for id, (title, t, health, stamina, trust, rarity, worth, e, text) in INGREDIENTS.items():
        item(id, display_name=title, description=text, category=FOOD, model=f"res://assets/models/food/{id}.glb", max_stack=99, rarity=rarity, value=worth, tags=names(t.split()),
             health_restored=float(health), stamina_restored=float(stamina), trust=float(trust), **element(e))
    for id, (title, health, stamina, boost, strength, seconds, trust, rarity, drink, resists, e, text) in DISHES.items():
        kinds, cost = {"dish"}, 4.0
        for part, amount in RECIPES[id][2].items() if id in RECIPES else ():
            tag = part.removeprefix("any:")
            kinds |= {tag} if part.startswith("any:") else set(tags[part])
            cost += amount * (3 if part.startswith("any:") else value_of(part))
        item(id, display_name=title, description=text, category=FOOD, model=f"res://assets/models/food/{id}.glb", max_stack=20, rarity=rarity, value=1 if id == "odd_stew" else max(round(cost * 0.95), 2), tags=names(sorted(kinds)),
             health_restored=float(health), stamina_restored=float(stamina), trust=float(trust), boost=BOOSTS.index(boost), boost_strength=float(strength), boost_seconds=float(seconds), is_drink=bool(drink),
             **({"resists": ORDER.index(resists)} if resists else {}), **element(e))
    for id, worth in NOTES.items():
        item(f"note_{id}", display_name=f"Recipe: {DISHES[id][0]}", description="Somebody's handwriting, and a thumbprint in butter.", category=NOTE, model="res://assets/models/food/recipe_note.glb", max_stack=9, rarity=DISHES[id][7], value=worth, teaches=name(id))
    for id, (rarity, worth, needs, station, text) in FURNITURE.items():
        piece = (ROOT / f"data/pieces/{id}.tres").read_text(encoding="utf8")
        tint = re.search(r"^tint = (.*)$", piece, re.M)
        item(id, display_name=re.search(r'^display_name = "(.*)"', piece, re.M)[1], description=text, category=PIECE, model=re.search(r'^model = "(.*)"', piece, re.M)[1], max_stack=50, rarity=rarity, value=worth, piece=name(id),
             ingredients=table("int", needs), **({"station": name(station)} if station else {}), **({"tint": Raw(tint[1])} if tint else {}))
    # Older food learns what it is made of.
    for id, t in (("sunberry", ["fruit", "berry"]), ("raw_meat", ["meat"]), ("sunberry_tonic", ["dish", "fruit"])):
        path = ROOT / f"data/items/{id}.tres"
        lines = [l for l in path.read_text(encoding="utf8").rstrip().split("\n") if not l.startswith(("tags =", "is_drink ="))]
        if id == "raw_meat":
            lines = [l for l in lines if not l.startswith(("trust =", "category ="))] + [f"category = {FOOD}", "trust = 22.0"]
        path.write_text("\n".join(lines + [f"tags = {names(t)}"] + (["is_drink = true"] if id == "sunberry_tonic" else [])) + "\n", encoding="utf8", newline="\n")


def write_recipes():
    for old in (ROOT / "data/recipes").glob("*.tres"):
        old.unlink()
    (ROOT / "data/recipes").mkdir(exist_ok=True)
    for id, (method, seconds, needs, discovery, hint) in RECIPES.items():
        Tres("RecipeDefinition", "cooking/recipe_definition").save(f"data/recipes/{id}.tres", id=name(id), method=name(method), seconds=float(seconds), ingredients=table("int", needs), discovery=discovery, hint=hint)


def write_plants():
    for id, (title, gives, amount, model, seconds, radius, height, density, size, tilt) in PLANTS.items():
        more = {"picked_form": name(id + "_bare")} if id in TREES else {}
        common = dict(scale_range=Raw("Vector2(%s, %s)" % size), sink=.02, tilt_with_ground=tilt, visible_distance=120.0 if id in TREES else 65.0, casts_shadow=True, collision_radius=radius, collision_height=height, is_walkable=height < .6)
        Tres("PropDefinition", "world/prop_definition").save(f"data/props/{id}.tres", id=name(id), display_name=title, models=Raw(f'Array[String](["res://assets/models/food/plant_{model}.glb"])'), hardness=seconds,
             drops=table("int", {gives: amount}), patch_density=density, regrows_after=3 if id in TREES else 2, **common, **more)
        if id in TREES:
            Tres("PropDefinition", "world/prop_definition").save(f"data/props/{id}_bare.tres", id=name(id + "_bare"), display_name=title, models=Raw(f'Array[String](["res://assets/models/food/plant_{model}_bare.glb"])'), is_picked=True, **common)
    path = ROOT / "data/props/sunberry_bush.tres"
    lines = [l for l in path.read_text(encoding="utf8").rstrip().split("\n") if not l.startswith("regrows_after")]
    path.write_text("\n".join(lines + ["regrows_after = 2"]) + "\n", encoding="utf8", newline="\n")
    for biome, crops in CROPS.items():
        path = ROOT / f"data/biomes/{biome}.tres"
        lines = [l for l in path.read_text(encoding="utf8").rstrip().split("\n") if not l.startswith(("crops =", "shore_crops ="))]
        path.write_text("\n".join(lines + [f"crops = {table('float', crops)}", f"shore_crops = {table('float', SHORE[biome])}"]) + "\n", encoding="utf8", newline="\n")


if __name__ == "__main__":
    write_items(); write_recipes(); write_plants()
    print(len(INGREDIENTS), "ingredients,", len(DISHES), "dishes,", len(RECIPES), "recipes,", len(PLANTS), "plants,", len(FURNITURE), "furniture")
