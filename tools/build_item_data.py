"""Writes the crafting materials that creatures leave behind, and the evolution stones, as
.tres files. Run: python tools/build_item_data.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_creature_data import Raw, Tres, name
from creature_catalogue import ELEMENTS, MATERIALS, ORDER

# id: name, model, tint, rarity, value, description
ITEMS = {
    "cinder_ash": ("Cinder Ash", "mat_heap", (.16, .13, .12), 0, 3, "Fine, dark, and never quite cold."),
    "heat_gland": ("Heat Gland", "mat_gland", (.62, .16, .05), 1, 14, "Keeps a pocket warm for a month."),
    "green_sap": ("Green Sap", "mat_vial", (.28, .55, .12), 0, 3, "Runs uphill if you let it."),
    "bloom_pollen": ("Bloom Pollen", "mat_heap", (.85, .62, .16), 1, 14, "One pinch and a dead branch thinks again."),
    "tide_scale": ("Tide Scale", "mat_scale", (.14, .38, .46), 0, 3, "Wet to the touch, however long you dry it."),
    "river_pearl": ("River Pearl", "mat_pearl", (.72, .84, .86), 1, 16, "Rolls towards the nearest water."),
    "flight_feather": ("Flight Feather", "mat_feather", (.70, .74, .78), 0, 3, "Drop it, and it takes its time."),
    "wind_sac": ("Wind Sac", "mat_gland", (.62, .72, .80), 1, 14, "Still breathing, faintly."),
    "hard_plate": ("Hard Plate", "mat_plate", (.42, .36, .29), 0, 4, "Grown, not quarried."),
    "geode_chip": ("Geode Chip", "mat_crystal", (.86, .52, .16), 1, 16, "Plain outside. That is the trick of it."),
    "rime_tuft": ("Rime Tuft", "mat_tuft", (.78, .88, .94), 0, 3, "Hair with frost all the way through."),
    "frost_gland": ("Frost Gland", "mat_gland", (.42, .70, .86), 1, 14, "Hold it in a mitten."),
    "static_tuft": ("Static Tuft", "mat_tuft", (.80, .66, .28), 0, 3, "Clings to whoever is least pleased about it."),
    "storm_crystal": ("Storm Crystal", "mat_crystal", (.42, .50, 1.0), 1, 16, "Ticks when it is about to rain."),
    "shadow_shred": ("Shadow Shred", "mat_shred", (.07, .05, .10), 0, 4, "Has no other side."),
    "dusk_essence": ("Dusk Essence", "mat_vial", (.40, .16, .72), 1, 16, "A small amount of evening."),
    "star_dust": ("Star Dust", "mat_heap", (.92, .84, .62), 0, 4, "Gets into everything, and looks well there."),
    "halo_fragment": ("Halo Fragment", "mat_arc", (1.0, .80, .36), 1, 18, "Part of a circle. It would like the rest."),
    "beast_hide": ("Beast Hide", "mat_hide", (.32, .21, .13), 0, 6, "Thick, and it still smells of the hill."),
    "boar_tusk": ("Boar Tusk", "mat_tusk", (.80, .74, .60), 1, 12, "Worn smooth on one side by digging."),
    "sharp_fang": ("Sharp Fang", "mat_tusk", (.88, .85, .78), 0, 6, "Mind your fingers."),
    "raw_meat": ("Raw Meat", "mat_meat", (.52, .13, .10), 0, 4, "Better cooked. Most creatures disagree."),
    "spore_cap": ("Spore Cap", "mat_cap", (.46, .30, .52), 0, 5, "Do not sneeze."),
    "ancient_fragment": ("Ancient Fragment", "mat_plate", (.30, .42, .42), 2, 60, "Carved by someone who expected it to last."),
    "blight_sap": ("Blighted Sap", "mat_vial", (.36, .06, .30), 2, 60, "What ailed the wood, in a bottle."),
    "abyss_scale": ("Abyss Scale", "mat_scale", (.04, .09, .20), 2, 70, "Water beads on it and will not say where it has been."),
}


# id: name, style, rarity, value, damage, stamina, ingredients, station, description
WEAPONS = {
    "flint_dagger": ("Flint Dagger", "dagger", 0, 8, 9, 4, {"wood": 1, "stone": 2, "fibre": 1}, "", "Quick, and gone before they turn round."),
    "iron_dagger": ("Iron Dagger", "dagger", 1, 40, 18, 5, {"wood": 1, "iron_ingot": 2, "fibre": 1}, "workbench", "Small enough to forget about, until you need it."),
    "stone_hammer": ("Stone Hammer", "heavy", 0, 16, 21, 12, {"wood": 3, "stone": 6, "fibre": 3}, "workbench", "Slow. Nothing it meets asks for a second."),
    "iron_hammer": ("Iron Hammer", "heavy", 1, 70, 38, 13, {"wood": 2, "iron_ingot": 6, "fibre": 2}, "workbench", "Made for posts. Works on golems."),
    "hunting_bow": ("Hunting Bow", "bow", 0, 24, 26, 9, {"wood": 4, "fibre": 6}, "workbench", "Draw, breathe out, let go."),
}


# Things that burn, and what burning makes. id: fields
FUEL = {
    "coal": dict(display_name="Coal", description="Black, brittle, and older than the trees. Burns long and hot.", rarity=0, value=5, tags=["coal"], burn_seconds=80.0),
    "charcoal": dict(display_name="Charcoal", description="Wood that was kept from burning properly. Marks everything it touches.", rarity=0, value=3, tags=["coal"], burn_seconds=45.0, ingredients={"wood": 2}, station="campfire"),
    "torch": dict(display_name="Torch", description="Light for caves and long evenings. What lives in the dark keeps its distance.", category=1, rarity=0, value=4, max_stack=20, tool="torch", style="fists", damage=8.0,
        stamina_cost=6.0, piece="torch", light_energy=2.6, ingredients={"wood": 1, "any:coal": 1, "fibre": 1}, crafted_amount=2),
    "furnace": dict(display_name="Furnace", description="Melts ore into metal and chars wood, for as long as it is fed. One lump of ore makes one ingot.", category=5, rarity=0, value=40, piece="furnace",
        ingredients={"stone": 16, "earth": 6}, station="workbench"),
}
# Older items that burn or melt: what is written at the end of their files.
HEATED = {
    "wood": dict(burn_seconds=12.0, smelts_into="charcoal", smelt_seconds=9.0),
    "iron_ore": dict(smelts_into="iron_ingot", smelt_seconds=14.0),
}


def write_fuel():
    named = lambda facts: {k: name(v) if k in ("station", "piece", "tool", "style", "smelts_into") else v for k, v in facts.items()}
    for id, facts in FUEL.items():
        facts = named(facts)
        if "tags" in facts: facts["tags"] = Raw("Array[StringName]([%s])" % ", ".join(f'&"{t}"' for t in facts["tags"]))
        if "ingredients" in facts: facts["ingredients"] = recipe_table(facts["ingredients"])
        folder = "village" if id == "furnace" else "items"
        Tres("ItemDefinition", "inventory/item_definition").save(f"data/items/{id}.tres", id=name(id), model=f"res://assets/models/{folder}/{id}.glb", **facts)
    for id, facts in HEATED.items():
        path = Path(__file__).resolve().parent.parent / f"data/items/{id}.tres"
        kept = [line for line in path.read_text(encoding="utf8").splitlines() if line.split(" = ")[0] not in facts]
        kept += [f"{k} = " + (f'&"{v}"' if isinstance(v, str) else "%g" % v) for k, v in facts.items()]
        path.write_text("\n".join(kept) + "\n", encoding="utf8", newline="\n")
    Tres("BuildPieceDefinition", "building/build_piece_definition").save("data/pieces/torch.tres", id=name("torch"), display_name="Torch", model="res://assets/models/items/torch_stand.glb", snap=2,
         box_centers=Raw("PackedVector3Array(0, 0.7, 0)"), box_sizes=Raw("PackedVector3Array(0.1, 1.4, 0.1)"), box_tilts=Raw("PackedFloat32Array(0)"), comfort=1, flames=0.34, light_energy=2.4,
         flames_offset=Raw("Vector3(0, 1.43, 0)"), light_offset=Raw("Vector3(0, 1.55, 0)"), light_color=Raw("Color(1, 0.62, 0.28, 1)"))
    Tres("PropDefinition", "world/prop_definition").save("data/props/coal_seam.tres", id=name("coal_seam"), display_name="Coal Seam", models=Raw('Array[String](["res://assets/models/nature/moon_rock_02/moon_rock_02.gltf"])'),
         scale_range=Raw("Vector2(4.4, 6.4)"), sink=0.035, tilt_with_ground=True, collision_radius=0.5, collision_height=0.8, hardness=4.5, preferred_tool=name("pickaxe"), required_tier=1,
         drops=recipe_table({"coal": 3, "stone": 1}), tint=Raw("Color(0.62, 0.58, 0.54, 1)"), vein=Raw("Color(0.022, 0.022, 0.026, 1)"))


def write_weapons():
    for id, (title, style, rarity, worth, damage, stamina, recipe, station, text) in WEAPONS.items():
        extra = {"station": name(station)} if station else {}
        Tres("ItemDefinition", "inventory/item_definition").save(f"data/items/{id}.tres", id=name(id), display_name=title, description=text, category=2, model=f"res://assets/models/items/{id}.glb",
             max_stack=1, rarity=rarity, value=worth, style=name(style), damage=float(damage), stamina_cost=float(stamina), ingredients=recipe_table(recipe), **extra)
    Tres("ItemDefinition", "inventory/item_definition").save("data/items/arrow.tres", id=name("arrow"), display_name="Arrow", description="Straight enough.", category=0, model="res://assets/models/items/arrow.glb",
         max_stack=99, value=1, ingredients=recipe_table({"wood": 1, "stone": 1, "fibre": 1}), crafted_amount=8)


def recipe_table(recipe):
    return Raw("Dictionary[StringName, int]({%s})" % ", ".join(f'&"{k}": {v}' for k, v in recipe.items()))


def main():
    write_weapons()
    write_fuel()
    def write(id, title, model, tint, rarity, worth, text, **more):
        Tres("ItemDefinition", "inventory/item_definition").save(f"data/items/{id}.tres", id=name(id), display_name=title, description=text, category=more.pop("category", 0),
             model=f"res://assets/models/items/{model}.glb", max_stack=more.pop("max_stack", 99), rarity=rarity, tint=Raw("Color(%s, %s, %s, 1)" % tint), value=worth, **more)
    for id, entry in ITEMS.items():
        title, model, tint, rarity, worth, text = entry
        write(id, title, model, tint, rarity, worth, text)
    for element, (title, identity, color, _) in ELEMENTS.items():
        stone = MATERIALS[element][2]
        write(stone, stone.capitalize(), "evolution_stone", color, 3, 400, f"{identity}, set hard. It lets {'an' if title[0] in 'AEIOU' else 'a'} {title} creature change before its time.", category=6, max_stack=9, element=ORDER.index(element))
    print(len(ITEMS) + len(ELEMENTS), "items written")


if __name__ == "__main__":
    main()
