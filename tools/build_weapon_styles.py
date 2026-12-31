"""Writes data/styles: how each kind of weapon moves.

Run: python tools/build_weapon_styles.py

Clip times come from following the weapon's tip through each clip, frame by frame: a blow
counts from the moment the tip speeds up until it slows down again.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIELDS = ["clip", "from", "hit_from", "hit_to", "to", "wind_up", "strike", "recovery"]


def move(*values, **more):
    return {**dict(zip(FIELDS, values)), **more}


STYLES = {
    "fists": dict(name="Bare hands", block=.25, parry=0, cost=1.4, length=.10, combo=[
        move("Punch_Jab", .08, .15, .24, .52, .11, .08, .24, is_left_hand=True, push=2.5, stagger=.2, step=.5, swing_pitch=1.5),
        move("Punch_Cross", .10, .16, .27, .60, .13, .09, .28, power=1.2, push=3, stagger=.25, step=.5, swing_pitch=1.4),
        move("Melee_Hook", .08, .18, .32, .47, .18, .12, .34, power=1.6, push=5, stagger=.45, step=.7, swing_pitch=1.2)],
        heavy=move("Melee_Hook", .08, .18, .32, .47, .40, .11, .42, power=2.3, stamina=2, push=7, stagger=.8, step=1.1, swing_pitch=1.0),
        dash=move("Melee_Hook", .06, .18, .32, .47, .20, .12, .40, power=1.7, stamina=1.4, push=6, stagger=.5, step=1.9, swing_pitch=1.1),
        retreat=move("Punch_Jab", .08, .15, .24, .52, .10, .08, .24, is_left_hand=True, push=4, stagger=.25, step=-1.0, swing_pitch=1.5)),
    "blade": dict(name="Sword", block=.72, parry=.20, cost=.75, combo=[
        move("Sword_Regular_A", .02, .20, .32, .43, .20, .12, .26, step=.8),
        move("Sword_Regular_B", .10, .22, .36, .53, .16, .13, .28, step=.7, swing_pitch=1.06),
        move("Sword_Regular_C", .38, .60, .76, 1.35, .24, .15, .46, power=1.45, push=6, stagger=.6, step=1.0, swing_pitch=.94)],
        heavy=move("Sword_Attack", .10, .37, .52, .82, .44, .13, .46, power=2.2, stamina=2, push=8, stagger=1.0, step=1.2, swing_pitch=.82),
        dash=move("Sword_Dash", .12, .27, .42, 1.05, .20, .14, .46, power=1.5, stamina=1.4, push=6, stagger=.6, step=2.4, swing_pitch=1.0),
        retreat=move("Sword_Regular_B", .10, .22, .36, .53, .13, .13, .26, power=.9, push=5, step=-1.3, swing_pitch=1.1)),
    "heavy": dict(name="Heavy weapon", apart=.24, block=.60, parry=0, cost=.7, combo=[
        move("Sword_Heavy_Combo", .18, .38, .56, .74, .30, .16, .36, push=6, stagger=.6, step=.8, swing_pitch=.82),
        move("Sword_Heavy_Combo", .82, 1.11, 1.27, 1.44, .30, .16, .38, power=1.1, push=6, stagger=.6, step=.7, swing_pitch=.8),
        move("Sword_Heavy_Combo", 1.52, 1.74, 1.93, 2.08, .32, .17, .50, power=1.4, push=9, stagger=.9, step=1.0, swing_pitch=.76)],
        heavy=move("Sword_Heavy_Combo", 2.24, 2.53, 2.70, 3.30, .58, .14, .70, power=2.5, stamina=2.2, push=10, stagger=1.5, step=1.0, slam_radius=2.1, swing_pitch=.66),
        dash=move("Sword_Heavy_Combo", 1.52, 1.74, 1.93, 2.08, .28, .17, .52, power=1.6, stamina=1.4, push=9, stagger=.9, step=2.2, swing_pitch=.76),
        retreat=move("Sword_Heavy_Combo", .18, .38, .56, .74, .28, .16, .36, push=8, stagger=.6, step=-1.1, swing_pitch=.82)),
    "axe": dict(name="Tool", apart=.22, block=.45, parry=0, cost=.9, combo=[
        move("TreeChopping", .72, 1.06, 1.18, 1.34, .28, .12, .30, push=4, stagger=.45, step=.7, swing_pitch=.95),
        move("Sword_Regular_B", .06, .22, .36, .53, .22, .14, .34, push=5, stagger=.45, step=.7, swing_pitch=.92)],
        heavy=move("Sword_Attack", .10, .37, .52, .82, .50, .14, .52, power=2.1, stamina=2, push=8, stagger=1.0, step=1.0, swing_pitch=.8),
        dash=move("Sword_Dash", .12, .27, .42, 1.05, .24, .14, .5, power=1.4, stamina=1.4, push=6, stagger=.6, step=2.0, swing_pitch=.95),
        retreat=move("Sword_Regular_B", .06, .22, .36, .53, .2, .14, .32, push=6, step=-1.1, swing_pitch=.95)),
    "dagger": dict(name="Dagger", block=.40, parry=.26, cost=1.1, combo=[
        move("Sword_Regular_A", .10, .20, .32, .43, .10, .09, .13, push=2, stagger=.18, step=.8, swing_pitch=1.35),
        move("Melee_Hook", .12, .20, .33, .47, .09, .09, .15, push=2, stagger=.18, step=.6, swing_pitch=1.45),
        move("Sword_Regular_B", .16, .22, .36, .53, .09, .09, .15, push=2, stagger=.18, step=.6, swing_pitch=1.4),
        move("Zombie_Scratch", .44, .52, .67, .84, .13, .12, .30, power=1.7, push=4, stagger=.4, step=.9, swing_pitch=1.2)],
        heavy=move("OverhandThrow", .14, .31, .47, .72, .30, .12, .34, power=2.6, stamina=2, push=4, stagger=.7, step=1.4, swing_pitch=1.1),
        dash=move("Sword_Dash", .16, .27, .42, .95, .12, .11, .32, power=1.7, stamina=1.3, push=3, stagger=.4, step=2.8, swing_pitch=1.3),
        retreat=move("Sword_Regular_A", .10, .20, .32, .43, .09, .09, .18, push=3, step=-1.9, swing_pitch=1.35)),
    "staff": dict(name="Staff", kind=1, block=.50, parry=0, cost=.9, combo=[
        move("Spell_Simple_Shoot", .0, .06, .20, .48, .20, .10, .34, step=0, swing_pitch=1.1),
        move("Punch_Cross", .10, .17, .27, .55, .20, .10, .34, step=0, swing_pitch=1.0)],
        heavy=move("Sword_Attack", .10, .39, .50, .78, .62, .12, .48, power=2.0, stamina=2.2, push=6, stagger=.8, step=0, swing_pitch=.8),
        dash=move("Sword_Dash", .12, .27, .42, 1.05, .22, .14, .5, power=1.0, stamina=1.2, push=8, stagger=.7, step=1.6, swing_pitch=.9),
        retreat=move("Spell_Simple_Shoot", .0, .06, .20, .48, .16, .10, .32, step=-1.3, swing_pitch=1.1)),
    "bow": dict(name="Bow", kind=2, block=0, parry=0, cost=1, combo=[], heavy=None, dash=None,
        retreat=None),
}


def text(value):
    if isinstance(value, bool):
        return str(value).lower()
    return f'&"{value}"' if isinstance(value, str) else f"{float(value):.4g}"


folder = ROOT / "data/styles"
SWINGS = {"dagger": "swing_light", "fists": "swing_light", "heavy": "swing_heavy", "axe": "swing_heavy"}
folder.mkdir(exist_ok=True)
for key, style in STYLES.items():
    subs, ids = [], {}

    def add(entry):
        subs.append(entry)
        return f'SubResource("{len(subs)}")'

    combo = ", ".join(add(entry) for entry in style["combo"])
    single = {name: add(style[name]) for name in ("heavy", "dash", "retreat") if style[name]}
    lines = ['[gd_resource type="Resource" script_class="WeaponStyle" format=3]', "",
        '[ext_resource type="Script" path="res://scripts/combat/weapon_style.gd" id="1"]', '[ext_resource type="Script" path="res://scripts/combat/attack_move.gd" id="2"]', ""]
    for index, entry in enumerate(subs):
        lines += [f'[sub_resource type="Resource" id="{index + 1}"]', 'script = ExtResource("2")'] + [f"{name} = {text(value)}" for name, value in entry.items()] + [""]
    lines += ["[resource]", 'script = ExtResource("1")', f'id = &"{key}"', f'display_name = "{style["name"]}"', f'kind = {style.get("kind", 0)}',
        f'combo = Array[ExtResource("2")]([{combo}])'] + [f"{name} = {value}" for name, value in single.items()]
    lines += [f"block_share = {style['block']}", f"parry_window = {style['parry']}", f"block_cost = {style['cost']}", f"hands_apart = {style.get('apart', 0.0)}", f"bare_length = {style.get('length', .12)}", f'swing_sound = &"{SWINGS.get(key, "swing")}"']
    (folder / f"{key}.tres").write_text("\n".join(lines) + "\n", encoding="utf8", newline="\n")
print(len(STYLES), "styles")
