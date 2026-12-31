"""Writes every creature, ability, passive, status and element as .tres files, and puts
each family into its biomes. Forms whose model has not been built yet are left out.

Run: python tools/build_creature_data.py
"""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from creature_catalogue import (ABILITIES, CHART, CHARTED, DANGER, ELEMENTS, FAMILIES, FAVOURS, FORCE, HABITATS, MATERIALS, MOBS, MOTIONS, ORDER, OTHERS, PASSIVES, RECOVERIES, REWARDS, ROLES, STAGES, STATUSES, VOICES, WILDS)

ROOT = Path(__file__).resolve().parent.parent
KINDS = "strike projectile burst mend dash cone volley ward zone".split()
MOVES = "bite claw ram peck punch lash stamp pounce charge spit breathe call".split()
HOURS = ["any", "day", "night"]


def value(v):
    if isinstance(v, bool):
        return str(v).lower()
    if isinstance(v, (int, float)):
        return repr(round(v, 4))
    if isinstance(v, Raw):
        return v
    return json.dumps(v, ensure_ascii=False)


class Raw(str):
    pass


name = lambda text: Raw(f'&"{text}"')


def by_element(type, values):
    return Raw("Dictionary[int, %s]({%s})" % (type, ", ".join(f"{ORDER.index(e)}: {v}" for e, v in values.items())))


class Tres:
    def __init__(self, kind, script):
        self.kind, self.ext, self.subs = kind, [("Script", f"res://scripts/{script}.gd", "1")], []

    def use(self, path, type="Resource"):
        for _, p, i in self.ext:
            if p == path:
                return Raw(f'ExtResource("{i}")')
        self.ext.append((type, path, str(len(self.ext) + 1)))
        return Raw(f'ExtResource("{len(self.ext)}")')

    def sub(self, script, **fields):
        self.subs.append((self.use(f"res://scripts/{script}.gd", "Script"), fields))
        return Raw(f'SubResource("s{len(self.subs)}")')

    def list_of(self, script, entries):
        return Raw(f"Array[{self.use(f'res://scripts/{script}.gd', 'Script')}]([{', '.join(entries)}])")

    def save(self, path, **fields):
        text = f'[gd_resource type="Resource" script_class="{self.kind}" format=3]\n\n'
        text += "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for t, p, i in self.ext) + "\n"
        for i, (script, sub) in enumerate(self.subs, 1):
            text += f'[sub_resource type="Resource" id="s{i}"]\nscript = {script}\n' + "".join(f"{k} = {value(v)}\n" for k, v in sub.items()) + "\n"
        text += '[resource]\nscript = ExtResource("1")\n' + "".join(f"{k} = {value(v)}\n" for k, v in fields.items())
        (ROOT / path).parent.mkdir(parents=True, exist_ok=True)
        (ROOT / path).write_text(text, encoding="utf-8", newline="\n")


def main():
    built = {p.stem for p in (ROOT / "assets/models/creatures").glob("*.glb")}
    for id, (title, seconds, fields, text) in STATUSES.items():
        Tres("StatusDefinition", "combat/status_definition").save(f"data/statuses/{id}.tres", id=name(id), display_name=title, description=text, seconds=float(seconds), **fields)
    for id, (title, identity, color, status) in ELEMENTS.items():
        t = Tres("ElementDefinition", "combat/element_definition")
        t.save(f"data/elements/{id}.tres", id=ORDER.index(id), display_name=title, identity=identity, color=Raw("Color(%s, %s, %s, 1)" % color),
               effectiveness=by_element("int", dict(zip(CHARTED, CHART.get(id, ())))), status=t.use(f"res://data/statuses/{status}.tres"))
    for id, (title, fields, text) in PASSIVES.items():
        if "resistances" in fields:
            fields = {**fields, "resistances": by_element("float", fields["resistances"])}
        Tres("PassiveDefinition", "creatures/passive_definition").save(f"data/passives/{id}.tres", id=name(id), display_name=title, description=text, **fields)
    for id, (title, element, kind, power, cooldown, reach, radius, wind_up, chance, extra, text) in ABILITIES.items():
        place, bonus = FAVOURS.get(id, ("", 0.0))
        if place:
            extra = {**extra, "favour_bonus": bonus}
        extra = {{"speed": "projectile_speed"}.get(k, k): float(v) if k != "count" else v for k, v in extra.items()}
        Tres("AbilityDefinition", "combat/ability_definition").save(f"data/abilities/{id}.tres", id=name(id), display_name=title, description=text, element=ORDER.index(element),
             kind=KINDS.index(kind), motion=MOVES.index(MOTIONS.get(id, MOTIONS[kind])), recovery=float(RECOVERIES.get(id, RECOVERIES[kind])), power=float(power), cooldown=float(cooldown), reach=float(reach), radius=float(radius or 3.5), wind_up=wind_up, status_chance=float(chance),
             physical_share=1.0 if element == "none" else float(FORCE.get(id, FORCE[kind])), **({"favoured_in": name(place)} if place else {}), **extra)

    written = set()

    def creature(form, element, lineage, stage, mood, night, bond, stats, reward, loot, paths, rarity, regular, profile=None):
        t = Tres("CreatureDefinition", "creatures/creature_definition")
        abilities = [t.use(f"res://data/abilities/{a}.tres") for a in form["abilities"]]
        routes = [t.sub("creatures/evolution_path", **p) for p in paths]
        table = [t.sub("creatures/loot_entry", item=name(i), chance=float(c), least=a, most=b) for i, c, a, b in loot]
        radius, height = form["size"]
        more = {} if profile is None else {"mob": t.sub("creatures/mob_profile", **{k: name(v) if isinstance(v, str) else float(v) if k in ("sight", "patience", "view", "hearing", "pursuit") else v for k, v in profile.items()})}
        t.save(f"data/creatures/{form['id']}.tres", id=name(form["id"]), display_name=form["name"], description=form["text"], element=ORDER.index(element),
               temperament=mood, stage=stage, rarity=rarity, is_regular=regular, lineage=name(lineage), is_nocturnal=night, model=f"res://assets/models/creatures/{form['id']}.glb",
               collision_radius=float(radius), collision_height=float(height), hovers=form.get("hovers", False), voice=name(VOICES[form["id"]][0]), voice_pitch=VOICES[form["id"]][1],
               health=round(stats[0], 0), attack=round(stats[1], 1), defence=round(stats[2], 1), move_speed=round(stats[3], 1),
               evolutions=t.list_of("creatures/evolution_path", routes), bond_difficulty=round(bond, 2),
               abilities=t.list_of("combat/ability_definition", abilities), passive=t.use(f"res://data/passives/{form['passive']}.tres"),
               experience_reward=reward, loot=t.list_of("creatures/loot_entry", table), **more)
        written.add(form["id"])

    for family in FAMILIES:
        forms = family["forms"]
        for i, form in enumerate(forms):
            if form["id"] not in built:
                continue
            stage = min(i, 2) + 1
            later = [f for f in forms if f.get("via") and min(forms.index(f), 2) == stage and f["id"] in built] if stage < 3 else []
            paths = []
            for f in later:
                via = f["via"]
                path = dict(into=name(f["id"]), level=via["level"], bond=via.get("bond", 0), hour=HOURS.index(via.get("hour", "any")))
                if "biome" in via:
                    path["biome"] = name(via["biome"])
                if "items" in via:
                    path["items"] = Raw("Dictionary[StringName, int]({%s})" % ", ".join(f'&"{k}": {v}' for k, v in via["items"].items()))
                if "calling" in via:
                    path["calling"] = via["calling"]
                paths.append(path)
            common, uncommon, stone = MATERIALS[family["element"]]
            loot = [(common, (.5, .7, .85)[stage - 1], 1, stage), (uncommon, (.04, .14, .28)[stage - 1], 1, 1), ("lumen_shard", (.10, .25, .5)[stage - 1], 1, 1)]
            if family["element"] == "tide":
                loot.append(("river_fish", .35, 1, 1))
            if stage > 1:
                loot.append((stone, (.005, .01)[stage - 2], 1, 1))
            stats = [a * b for a, b in zip(STAGES[stage], ROLES[form["role"]])]
            rarity = min(int(family["bond"] / .19) - 1 + (stage == 3), 2) if family["bond"] >= .19 else 0
            creature(form, family["element"], family["lineage"], stage, family["moods"][stage - 1] if form["mood"] is None else form["mood"], family["night"],
                     min(family["bond"] + (0, .26, .42)[stage - 1], .92), stats, REWARDS[stage], loot, paths, max(rarity, 0), True)
    for o in OTHERS:
        o["form"]["hovers"] = o["hovers"]
        creature(o["form"], o["element"], o["lineage"], o["stage"], o["mood"], o["night"], o["bond"], o["stats"], o["reward"], o["loot"], [], 2, False)
    for m in MOBS:
        if m["form"]["id"] in built:
            creature(m["form"], m["element"], "", m["stage"], m["mood"], m["night"], 1.0, m["stats"], m["reward"], m["loot"], [], m["rarity"], False, m["profile"])
    for old in (ROOT / "data/creatures").glob("*.tres"):
        if old.stem not in written:
            print("not in the catalogue:", old.name)
    for biome, (land, shore) in HABITATS.items():
        wilds, banks = WILDS[biome]
        path = ROOT / f"data/biomes/{biome}.tres"
        text = path.read_text(encoding="utf-8")
        table = lambda d: "Dictionary[StringName, float]({\n%s\n})" % ",\n".join(f'&"{k}": {float(v)}' for k, v in d.items() if k in written)
        text = re.sub(r"\ndanger = [\d.]+", "", text)
        text = re.sub(r"\n(shore_)?(creatures|mobs) = Dictionary\[StringName, float\]\(\{.*?\}\)", "", text, flags=re.S).rstrip("\n")
        path.write_text(f"{text}\ndanger = {float(DANGER[biome])}\ncreatures = {table(land)}\nshore_creatures = {table(shore)}\nmobs = {table(wilds)}\nshore_mobs = {table(banks)}\n", encoding="utf-8", newline="\n")
    missing = [f["id"] for fam in FAMILIES for f in fam["forms"] if f["id"] not in built]
    print(len(written), "creatures written,", len(missing), "still need a model:", " ".join(missing))


if __name__ == "__main__":
    main()
