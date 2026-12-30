"""Writes everything a person can wear or grow as .tres files.

Run: python tools/build_look_data.py
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
from people.order import BITS

SLOTS = ["hair", "beard", "brows", "shirt", "outer", "trousers", "boots", "gloves", "cloak", "belt", "jewellery"]

# slot: [(id, name, extra)]
GROWN = {
    "hair": [("hair_cropped", "Cropped", {}), ("hair_tousled", "Tousled", {}), ("hair_swept", "Swept", {}), ("hair_combed", "Combed back", {}),
        ("hair_coils", "Coils", {"cut": 0.1}), ("hair_ragged", "Ragged", {}), ("hair_fringe", "Fringe", {}), ("hair_bob", "Bob", {}),
        ("hair_short_bob", "Straight bob", {}), ("hair_rounded_bob", "Rounded bob", {}), ("hair_curls", "Loose curls", {}),
        ("hair_ponytail", "Ponytail", {}), ("hair_braid", "Braid", {}), ("hair_long", "Long", {})],
    "beard": [("beard_short", "Short beard", {}), ("beard_long", "Long beard", {}), ("beard_moustache", "Moustache", {})],
    "brows": [("brow_straight", "Straight", {}), ("brow_arched", "Arched", {}), ("brow_soft", "Soft", {}), ("brow_thin", "Thin", {}),
        ("brow_heavy", "Heavy", {}), ("brow_wild", "Wild", {})],
}
# Garments whose own picture is too strong.
FOLDS = {"loose_trousers": 0.22}
EARTH = [(.36, .25, .15), (.20, .13, .085), (.44, .36, .25), (.13, .115, .10), (.26, .28, .17), (.30, .11, .075)]
WOVEN = [(.56, .50, .40), (.30, .35, .22), (.16, .24, .34), (.42, .15, .11), (.50, .36, .14), (.17, .15, .14), (.33, .22, .33), (.62, .60, .55)]
# id: slot, name, fabric, weave scale, roughness, sheen, colour, choices, worn from the start
WORN = [
    ("undershirt", "shirt", "Plain shirt", "linen", 9, .92, 0, (.56, .50, .40), WOVEN, True),
    ("sweater", "shirt", "Fisher's sweater", "wool", 9, .96, .15, (.26, .31, .33), WOVEN, True),
    ("wool_trousers", "trousers", "Wool trousers", "herringbone", 9, .94, .08, (.20, .17, .14), EARTH, True),
    ("loose_trousers", "trousers", "Loose trousers", "linen", 9, .92, 0, (.34, .29, .21), WOVEN, True),
    ("traveller_boots", "boots", "Traveller's boots", "leather", 5, .62, 0, (.20, .125, .075), EARTH, True),
    ("cuffed_boots", "boots", "Cuffed boots", "leather", 5, .58, 0, (.13, .085, .055), EARTH, True),
    ("ankle_boots", "boots", "Ankle boots", "leather", 5, .60, 0, (.26, .16, .09), EARTH, True),
    ("gloves", "gloves", "Short gloves", "leather", 6, .64, 0, (.18, .115, .07), EARTH, True),
    ("gauntlets", "gloves", "Long gloves", "leather", 6, .60, 0, (.14, .09, .06), EARTH, True),
    ("linen_shirt", "shirt", "Laced linen shirt", "linen", 6, .92, 0, (.60, .55, .45), WOVEN, True),
    ("leather_trousers", "trousers", "Patched leathers", "leather", 4, .68, 0, (.22, .15, .10), EARTH, True),
    ("tunic", "outer", "Tunic", "wool", 5, .95, .10, (.19, .26, .20), WOVEN, True),
    ("jerkin", "outer", "Leather jerkin", "leather", 4, .62, 0, (.25, .155, .09), EARTH, True),
    ("long_coat", "outer", "Long coat", "herringbone", 5, .94, .08, (.17, .19, .23), WOVEN, False),
    ("bracers", "gloves", "Bracers", "leather", 5, .60, 0, (.21, .13, .08), EARTH, True),
    ("cloak", "cloak", "Hooded cloak", "wool", 5, .96, .12, (.16, .20, .16), WOVEN, True),
    ("belt_plain", "belt", "Belt", "leather", 5, .55, 0, (.17, .105, .065), EARTH, True),
    ("belt_pouches", "belt", "Belt and pouches", "leather", 5, .58, 0, (.20, .125, .075), EARTH, True),
    ("satchel", "belt", "Satchel", "leather", 5, .60, 0, (.23, .145, .085), EARTH, True),
    ("pendant", "jewellery", "Pendant", "leather", 5, .5, 0, (.10, .28, .32), WOVEN, True),
    ("circlet", "jewellery", "Circlet", "leather", 5, .4, 0, (.10, .28, .32), WOVEN, True),
    ("headband", "jewellery", "Headband", "wool", 7, .95, 0, (.42, .15, .11), WOVEN, True),
    ("earrings", "jewellery", "Earrings", "leather", 5, .4, 0, (.6, .5, .3), WOVEN, True),
]


def color(value):
    return "Color({:.4g}, {:.4g}, {:.4g}, 1)".format(*value)


def write(name, slot, title, order, fields):
    lines = ['[gd_resource type="Resource" script_class="LookPart" format=3]', "",
        '[ext_resource type="Script" path="res://scripts/people/look_part.gd" id="1"]', "", "[resource]", 'script = ExtResource("1")',
        f'id = &"{name}"', f'display_name = "{title}"', f"slot = {SLOTS.index(slot)}", f'model = "{name}"', f"order = {order}"]
    lines += [f"{key} = {value}" for key, value in fields.items()]
    (ROOT / "data/looks" / f"{name}.tres").write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")


for slot, parts in GROWN.items():
    for order, (name, title, extra) in enumerate(parts):
        write(name, slot, title, order, extra)
for order, (name, slot, title, fabric, scale, rough, sheen, tint, dyes, starting) in enumerate(WORN):
    write(name, slot, title, order, {"cover": BITS.index(name) if name in BITS else -1, "is_starting": str(starting).lower(), "fabric": f'&"{fabric}"',
        "weave_scale": f"{scale:.1f}", "roughness": rough, "sheen": f"{sheen:.3g}", "color": color(tint),
        "fold_strength": FOLDS.get(name, 1.0), "dyes": "PackedColorArray(" + ", ".join("{:.4g}, {:.4g}, {:.4g}, 1".format(*dye) for dye in dyes) + ")"})
print(len(list((ROOT / "data/looks").glob("*.tres"))), "looks")
