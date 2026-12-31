"""Turns recordings of real people walking and running into the clips our people walk and run with.

Run: python tools/build_gaits.py <folder of .bvh files>
The recordings are from the Carnegie Mellon University motion capture database, in the .bvh conversion by
B. Hahne. CREDITS.md has the source. Needs moves.glb, which build_people.py writes, and must run after it.
Prints the pace and stride of each clip, which belong into PersonAnimator.GAITS.
"""
import os
import sys

import numpy as np

from people import walk
from people.glb import FLOAT, Glb, Mesh
from people.rig import Library, to_matrix, to_quaternion

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS = os.path.join(ROOT, "assets", "models", "people")
STEPS = 40
# When in the clip the left foot lands. The same in every gait, so that they blend in step.
LANDING = 0.10
# Clip: recording, first and last frame of a stride, and how to carry it over.
GAITS = {
    "Stride_Walk": ("35_05", 131, 271, dict(swing=1.45)),
    "Stride_Brisk": ("07_12", 26, 130, dict(swing=1.15)),
    "Stride_Jog": ("35_17", 27, 116, dict(straighten=3)),
    "Stride_Run": ("35_26", 23, 109, dict(straighten=2, reach=1.28, swing=1.15)),
    "Stride_Sprint": ("35_26", 23, 109, dict(reach=1.35, swing=1.35)),
}
# This much of the drawn sprint goes into the fastest one. No recording is that fast.
DRAWN_SPRINT = 0.45


class Skeleton:
    """The bones of moves.glb, in the form that Glb writes."""

    def __init__(self, library):
        bones = [n["name"] for n in library.nodes if n["name"] != "Person" and "mesh" not in n]
        self.parents = {name: library.nodes[library.parent[library.index[name]]]["name"] for name in bones}
        self.parents = {name: above if above in bones else None for name, above in self.parents.items()}
        self.names, self.rest, self.place = bones, library.rest, library.place

    def local(self, name):
        above = self.parents[name]
        if above is None:
            return self.place[name], to_quaternion(self.rest[name])
        return self.rest[above].T @ (self.place[name] - self.place[above]), to_quaternion(self.rest[above].T @ self.rest[name])


def read_drawn(library, skeleton, clip_name, steps):
    """How the bones are turned in a clip that is there already, in space, for each step of its loop."""
    clip = next(c for c in library.json["animations"] if c["name"].startswith(clip_name))
    local = {name: np.tile(to_matrix(skeleton.local(name)[1]), (steps, 1, 1)) for name in skeleton.names}
    for channel in clip["channels"]:
        name = library.nodes[channel["target"]["node"]]["name"]
        if channel["target"]["path"] != "rotation":
            continue
        sampler = clip["samplers"][channel["sampler"]]
        times, values = library.read(sampler["input"])[:, 0], library.read(sampler["output"])
        for k in range(1, len(values)):
            if values[k] @ values[k - 1] < 0:
                values[k] *= -1
        length = max(library.read(s["input"]).max() for s in clip["samplers"])
        at = np.arange(steps) / steps * length
        local[name] = np.stack([to_matrix([np.interp(t, times, values[:, k]) for k in range(4)]) for t in at])
    turned = {}
    for name in skeleton.names:
        above = skeleton.parents[name]
        turned[name] = local[name] if above is None else turned[above] @ local[name]
    return turned, local


def land(turned, hips, library):
    """Shifts the loop so that the left foot lands at LANDING."""
    _, ankles, _, _ = walk.settle(turned, hips, library)
    ahead, height = ankles["l"][:, 2], ankles["l"][:, 1]
    furthest = int(ahead.argmax())
    landed = next(k for k in range(furthest, furthest + STEPS) if height[k % STEPS] < height.min() + 0.025)
    shift = int(round(landed - LANDING * STEPS))
    return {name: np.roll(rows, -shift, axis=0) for name, rows in turned.items()}, np.roll(hips, -shift, axis=0)


def add(file, skeleton, name, turned, place, drawn):
    samplers, channels = [], []
    times = file.add((np.arange(STEPS + 1) / STEPS)[:, None], FLOAT, "SCALAR", bounds=True)
    start = file.add(np.array([[0.0]]), FLOAT, "SCALAR", bounds=True)

    def put(bone, path, values):
        samplers.append({"input": times if len(values) > 1 else start, "output": file.add(values, FLOAT, "VEC3" if path == "translation" else "VEC4"), "interpolation": "LINEAR"})
        channels.append({"sampler": len(samplers) - 1, "target": {"node": 1 + skeleton.names.index(bone), "path": path}})

    still = {bone: np.tile(rest, (STEPS, 1, 1)) for bone, rest in skeleton.rest.items()}
    for bone in skeleton.names:
        above = skeleton.parents[bone]
        if bone not in turned:
            # Hands hang as they do in the drawn walk.
            if bone in drawn:
                put(bone, "rotation", to_quaternion(drawn[bone][0])[None])
            continue
        own = turned[bone] if above is None else np.swapaxes(turned.get(above, still[above]), 1, 2) @ turned[bone]
        rows = np.stack([to_quaternion(row) for row in own])
        for k in range(1, len(rows)):
            if rows[k] @ rows[k - 1] < 0:
                rows[k] *= -1
        put(bone, "rotation", np.concatenate([rows, rows[:1] * np.sign(rows[0] @ rows[-1])]))
    root = skeleton.parents["pelvis"]
    local = (place - skeleton.place[root]) @ skeleton.rest[root]
    put("pelvis", "translation", np.concatenate([local, local[:1]]))
    file.json.setdefault("animations", []).append({"name": name + "_Loop", "samplers": samplers, "channels": channels})


def main():
    library = Library(os.path.join(MODELS, "moves.glb"))
    skeleton = Skeleton(library)
    file = Glb(skeleton)
    file.json["asset"]["generator"] = "MONSTERLAND tools/build_gaits.py"
    _, hanging = read_drawn(library, skeleton, "Walk_Loop", STEPS)
    hanging = {name: rows for name, rows in hanging.items() if name.split("_")[0] in ("hand", "thumb", "index", "middle", "ring", "pinky")}
    for name, (recording, first, last, how) in GAITS.items():
        source = walk.Recording(os.path.join(sys.argv[1], recording + ".bvh"))
        stride = walk.Stride(source, first, last, STEPS)
        turned, hips = walk.carry(stride, library, **how)
        turned, hips = land(turned, hips, library)
        if name == "Stride_Sprint":
            drawn, _ = read_drawn(library, skeleton, "Sprint", STEPS)
            turned = {bone: walk._nearest(rows * (1 - DRAWN_SPRINT) + drawn[bone] * DRAWN_SPRINT) for bone, rows in turned.items()}
        place, _, lowest, metres = walk.settle(turned, hips, library)
        about = source.describe(first, last)
        print("%s: recorded at %.2f m/s, stride %.2f m for a leg of %.2f m; ours goes %.2f m, highest %.2f m off the ground" % (name, about["speed"], about["stride"], about["leg"], metres, lowest.max()))
        add(file, skeleton, name, turned, place, hanging)
    # A clip file needs something to move.
    speck = np.array([[0, 1.0, 0], [0.001, 1.0, 0], [0, 1.001, 0]])
    weights = np.zeros((3, len(skeleton.names)))
    weights[:, 0] = 1.0
    file.add_mesh("speck", Mesh(speck, [[(0, 0), (1, 1), (2, 2)]], np.zeros((3, 2)), weights, {}))
    file.save(os.path.join(MODELS, "gaits.glb"))


if __name__ == "__main__":
    main()
