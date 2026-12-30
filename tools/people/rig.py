"""Gives the bodies the animation library's skeleton, so its clips play unchanged.

Each bone keeps the library's axes, turned by the least amount that makes it lie along
our own limb. The clips store how each bone is turned from its parent, so they then
carry over to any body as they are.
"""
import json
import struct

import numpy as np

SIDES = (("_l", ".L"), ("_r", ".R"))
FINGERS = (("thumb", 1), ("index", 2), ("middle", 3), ("ring", 4), ("pinky", 5))
# Extra bones the library does not have. Cloak and long hair hang from chains.
EXTRA = [("jaw", "Head"), ("eye_l", "Head"), ("eye_r", "Head"), ("lid_l", "Head"), ("lid_r", "Head"),
    ("cape_0", "spine_03"), ("cape_1", "cape_0"), ("cape_2", "cape_1"), ("cape_3", "cape_2"),
    ("hair_0", "Head"), ("hair_1", "hair_0"), ("hair_2", "hair_1")]


def turn(a, b):
    """The smallest rotation from direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis, cosine = np.cross(a, b), a @ b
    cross = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + cross + cross @ cross / (1.0 + cosine)


def frame(along, across):
    """Axes from a direction and a rough sideways direction."""
    x = along / np.linalg.norm(along)
    z = np.cross(x, across)
    z /= np.linalg.norm(z)
    return np.stack([x, np.cross(z, x), z], axis=1)


def to_matrix(q):
    x, y, z, w = np.asarray(q) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def to_quaternion(m):
    w = np.sqrt(max(0.0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    x = np.sqrt(max(0.0, 1 + m[0, 0] - m[1, 1] - m[2, 2])) / 2
    y = np.sqrt(max(0.0, 1 - m[0, 0] + m[1, 1] - m[2, 2])) / 2
    z = np.sqrt(max(0.0, 1 - m[0, 0] - m[1, 1] + m[2, 2])) / 2
    q = np.array([np.copysign(x, m[2, 1] - m[1, 2]), np.copysign(y, m[0, 2] - m[2, 0]), np.copysign(z, m[1, 0] - m[0, 1]), w])
    return q / np.linalg.norm(q)


class Library:
    """An animation file: its skeleton at rest and its clips."""

    def __init__(self, path):
        with open(path, "rb") as file:
            data = file.read()
        size = struct.unpack("<I", data[12:16])[0]
        self.json, self.blob = json.loads(data[20:20 + size]), data[28 + size:]
        self.nodes = self.json["nodes"]
        self.parent = {child: index for index, node in enumerate(self.nodes) for child in node.get("children", [])}
        self.index = {node["name"]: index for index, node in enumerate(self.nodes)}
        self.rest, self.place = {}, {}
        for name in self.index:
            self._settle(name)

    def _settle(self, name):
        if name in self.rest:
            return
        index = self.index[name]
        node = self.nodes[index]
        turned = to_matrix(node.get("rotation", [0, 0, 0, 1]))
        moved = np.array(node.get("translation", [0, 0, 0]), float)
        if index in self.parent:
            above = self.nodes[self.parent[index]]["name"]
            self._settle(above)
            self.rest[name] = self.rest[above] @ turned
            self.place[name] = self.place[above] + self.rest[above] @ moved
        else:
            self.rest[name], self.place[name] = turned, moved

    def read(self, accessor):
        info = self.json["accessors"][accessor]
        view = self.json["bufferViews"][info["bufferView"]]
        kind = {5126: "<f4", 5123: "<u2", 5121: "u1", 5122: "<i2"}[info["componentType"]]
        width = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[info["type"]]
        start = view.get("byteOffset", 0) + info.get("byteOffset", 0)
        values = np.frombuffer(self.blob, kind, info["count"] * width, start).reshape(info["count"], width)
        if info.get("normalized"):
            values = values.astype(float) / np.iinfo(values.dtype).max
        return values.astype(float)


class Rig:
    """The bones of one body frame."""

    def __init__(self, frame_, library):
        self.names = [name for name in library.index if name in self._library_bones(library)]
        self.names.sort(key=lambda name: self._depth(library, name))
        self.parents = {name: library.nodes[library.parent[library.index[name]]]["name"] for name in self.names if name != "root"}
        self.parents["root"] = None
        for name, above in EXTRA:
            self.names.append(name)
            self.parents[name] = above
        self.frame = frame_
        self.place = self.measure(frame_.points)
        self.rest = self._orient(library)

    def _library_bones(self, library):
        return {self_name for self_name in (library.nodes[joint]["name"] for joint in library.json["skins"][0]["joints"]) if "leaf" not in self_name}

    def _depth(self, library, name):
        depth, index = 0, library.index[name]
        while index in library.parent:
            index, depth = library.parent[index], depth + 1
        return depth

    def measure(self, points):
        """Where every bone starts in a body of this shape."""
        def at(name, end="head"):
            return self.frame.joint(f"{name}____{end}", points)

        place = {"root": np.zeros(3)}
        hips = (at("upperleg01.L") + at("upperleg01.R")) / 2
        place["pelvis"] = np.array([0.0, hips[1] - 0.025, at("spine05")[2]])
        place["spine_01"], place["spine_02"], place["spine_03"] = at("spine04"), at("spine03"), at("spine02")
        place["neck_01"], place["Head"], place["jaw"] = at("neck01"), at("head"), at("jaw")
        for ours, theirs in SIDES:
            for bone, joint in (("clavicle", "clavicle"), ("upperarm", "upperarm01"), ("lowerarm", "lowerarm01"), ("hand", "wrist"),
                    ("thigh", "upperleg01"), ("calf", "lowerleg01"), ("foot", "foot"), ("eye", "eye"), ("lid", "eye")):
                place[bone + ours] = at(joint + theirs)
            place["ball" + ours] = at("toe2-1" + theirs)
            for finger, number in FINGERS:
                for knuckle in (1, 2, 3):
                    place[f"{finger}_0{knuckle}{ours}"] = at(f"finger{number}-{knuckle}{theirs}")
        # The cloak hangs from between the shoulder blades to the calves, behind the body.
        shoulder, height = place["spine_03"][1] + 0.16, points[:13380, 1].max()
        back = points[:13380][np.abs(points[:13380, 1] - shoulder) < 0.03][:, 2].min()
        for link in range(4):
            place[f"cape_{link}"] = np.array([0.0, shoulder - link * height * 0.17, back - 0.03 - link * 0.012])
        nape = place["Head"] + [0.0, 0.0, -0.075]
        for link in range(3):
            place[f"hair_{link}"] = nape + [0.0, 0.02 - link * 0.13, -0.02]
        return place

    def tip(self, name):
        side = name[-2:]
        number = dict(FINGERS)[name.split("_")[0]]
        return self.frame.joint(f"finger{number}-3{dict(SIDES)[side]}____tail")

    def _orient(self, library):
        rest = {}
        after = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}
        for name in self.names:
            stem, side = name[:-2], name[-2:]
            if name not in library.rest:
                rest[name] = np.eye(3)
                continue
            theirs = library.rest[name]
            if stem in after:
                next_bone = after[stem] + side
                rest[name] = turn(library.place[next_bone] - library.place[name], self.place[next_bone] - self.place[name]) @ theirs
            elif stem == "hand":
                rest[name] = self._hand(self.place, side) @ self._hand(library.place, side).T @ theirs
            elif stem[:-3] in dict(FINGERS):
                if stem.endswith("3"):
                    ours, others = self.tip(name) - self.place[name], library.place[stem[:-3] + "_04_leaf" + side] - library.place[name]
                else:
                    next_bone = f"{stem[:-1]}{int(stem[-1]) + 1}{side}"
                    ours, others = self.place[next_bone] - self.place[name], library.place[next_bone] - library.place[name]
                rest[name] = turn(others, ours) @ theirs
            elif stem == "foot":
                ours, others = self.place["ball" + side] - self.place[name], library.place["ball" + side] - library.place[name]
                rest[name] = turn(others * [1, 0, 1], ours * [1, 0, 1]) @ theirs
            else:
                rest[name] = theirs
        return rest

    def _hand(self, place, side):
        return frame(place["middle_01" + side] - place["hand" + side], place["index_01" + side] - place["pinky_01" + side])

    def local(self, name):
        """How far the bone lies from its parent, and how it is turned from it."""
        above = self.parents[name]
        if above is None:
            return self.place[name], to_quaternion(self.rest[name])
        return self.rest[above].T @ (self.place[name] - self.place[above]), to_quaternion(self.rest[above].T @ self.rest[name])

    def weigh(self):
        """How much each point of the body follows each bone."""
        base = self.frame.base
        weights = np.zeros((len(base.points), len(self.names)))
        for bone, rows in base.rig_weights.items():
            column = self.names.index(self._ours(bone, base.rig_bones))
            for point, share in rows:
                weights[int(point), column] += share
        missing = weights.sum(axis=1) < 1e-6
        if missing.any():
            from scipy.spatial import cKDTree
            known = np.flatnonzero(~missing)
            weights[missing] = weights[known[cKDTree(base.points[known]).query(base.points[missing])[1]]]
        return weights / weights.sum(axis=1, keepdims=True)

    def _ours(self, bone, bones):
        while bone:
            side = {".L": "_l", ".R": "_r"}.get(bone[-2:], "")
            stem = bone[:-2] if side else bone
            if stem.startswith("finger") or stem.startswith("metacarpal"):
                if stem.startswith("metacarpal"):
                    return "hand" + side
                return f"{dict((n, f) for f, n in FINGERS)[int(stem[6])]}_0{stem[8]}{side}"
            if stem.startswith("toe"):
                return "ball" + side
            found = {"eye": "eye", "orbicularis03": "lid", "clavicle": "clavicle", "shoulder01": "clavicle",
                "upperarm01": "upperarm", "upperarm02": "upperarm", "lowerarm01": "lowerarm", "lowerarm02": "lowerarm", "wrist": "hand",
                "upperleg01": "thigh", "upperleg02": "thigh", "lowerleg01": "calf", "lowerleg02": "calf", "foot": "foot"}.get(stem)
            if found:
                return found + side
            found = {"jaw": "jaw", "head": "Head", "neck03": "neck_01", "neck02": "neck_01", "neck01": "neck_01", "spine01": "spine_03",
                "spine02": "spine_03", "breast": "spine_03", "spine03": "spine_02", "spine04": "spine_01", "spine05": "pelvis", "pelvis": "pelvis", "root": "pelvis"}.get(stem)
            if found:
                return found
            bone = bones[bone]["parent"]
        return "root"
