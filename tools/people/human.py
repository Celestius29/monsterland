"""Reads the CC0 MakeHuman base body and shapes it into the game's two frames.

Only the data is used: the body, its shape targets, its rig weights and garments.
All of them were released as CC0. See CREDITS.md.
"""
import glob
import json
import os

import numpy as np

METRES = 0.1  # The base body is measured in decimetres.
AGE = "young"
RACES = ("african", "asian", "caucasian")


def read_obj(path):
    """Points, picture points, and faces as lists of (point, picture point), by group."""
    points, picture, groups, name = [], [], {}, "all"
    with open(path, encoding="utf8", errors="ignore") as lines:
        for line in lines:
            part = line.split()
            if not part:
                continue
            if part[0] == "v":
                points.append([float(value) for value in part[1:4]])
            elif part[0] == "vt":
                picture.append([float(value) for value in part[1:3]])
            elif part[0] == "g":
                name = part[1] if len(part) > 1 else "all"
            elif part[0] == "f":
                corners = []
                for corner in part[1:]:
                    index = corner.split("/")
                    corners.append((int(index[0]) - 1, int(index[1]) - 1 if len(index) > 1 and index[1] else 0))
                groups.setdefault(name, []).append(corners)
    return np.array(points), np.array(picture if picture else [[0.0, 0.0]]), groups


class Base:
    """The unshaped body with its targets, joints and rig weights."""

    def __init__(self, source):
        self.data = os.path.join(source, "mh/src/makehuman/data")
        self.points, self.picture, self.groups = read_obj(os.path.join(self.data, "3dobjs/base.obj"))
        with open(os.path.join(self.data, "rigs/default.mhskel"), encoding="utf8") as file:
            rig = json.load(file)
        with open(os.path.join(self.data, "rigs/default_weights.mhw"), encoding="utf8") as file:
            weights = json.load(file)
        assert rig["license"] == "CC0" and weights["license"] == "CC0"
        self.joints, self.rig_bones, self.rig_weights = rig["joints"], rig["bones"], weights["weights"]

    def target(self, name):
        moved = np.zeros_like(self.points)
        with open(os.path.join(self.data, "targets", name + ".target"), encoding="utf8", errors="ignore") as lines:
            for line in lines:
                part = line.split()
                if len(part) == 4 and part[0].isdigit():
                    moved[int(part[0])] = [float(value) for value in part[1:]]
        return moved

    def both(self, name):
        """A target that exists once for each side of the body."""
        folder, leaf = name.split("/")
        return self.target(f"{folder}/l-{leaf}") + self.target(f"{folder}/r-{leaf}")

    def between(self, less, more, sided=False):
        """One shape running from -1 (less) to 1 (more)."""
        read = self.both if sided else self.target
        return (read(more) - read(less)) * 0.5


class Frame:
    """One of the two bodies, with every shape a face or figure can take."""

    def __init__(self, base, name, gender):
        self.base, self.name = base, name
        average = f"{gender}-{AGE}-averagemuscle-averageweight"
        kinds = {race: base.target(f"macrodetails/{race}-{gender}-{AGE}") for race in RACES}
        shared = sum(kinds.values()) / 3.0
        figure = base.target(f"macrodetails/universal-{average}")
        self.points = base.points + shared + figure
        self.points += 0.55 * base.target(f"macrodetails/proportions/{average}-idealproportions")

        def macro(muscle, weight, age=AGE):
            return base.target(f"macrodetails/universal-{gender}-{age}-{muscle}muscle-{weight}weight")

        old = sum(base.target(f"macrodetails/{race}-{gender}-old") for race in RACES) / 3.0
        b = base.between
        self.shapes = {
            # The figure.
            "muscle": macro("max", "average") - figure,
            "heavy": macro("average", "max") - figure,
            "slim": macro("average", "min") - figure,
            "old": old + macro("average", "average", "old") - shared - figure,
            # Where a family comes from.
            "kin_a": kinds["african"] - shared,
            "kin_b": kinds["asian"] - shared,
            # The face.
            "jaw_width": b("chin/chin-width-decr", "chin/chin-width-incr") + b("chin/chin-bones-decr", "chin/chin-bones-incr"),
            "chin_length": b("chin/chin-height-decr", "chin/chin-height-incr"),
            "chin_forward": b("chin/chin-prominent-decr", "chin/chin-prominent-incr"),
            "face_square": b("head/head-oval", "head/head-square"),
            "face_round": b("head/head-triangular", "head/head-round"),
            "face_full": b("head/head-fat-decr", "head/head-fat-incr"),
            "cheekbones": b("cheek/cheek-bones-decr", "cheek/cheek-bones-incr", True),
            "nose_width": b("nose/nose-scale-horiz-decr", "nose/nose-scale-horiz-incr"),
            "nose_length": b("nose/nose-scale-vert-decr", "nose/nose-scale-vert-incr"),
            "nose_depth": b("nose/nose-scale-depth-decr", "nose/nose-scale-depth-incr"),
            "nose_bridge": b("nose/nose-hump-decr", "nose/nose-hump-incr"),
            "nose_tip": b("nose/nose-point-down", "nose/nose-point-up"),
            "eye_size": b("eyes/eye-scale-decr", "eyes/eye-scale-incr", True),
            "eye_open": b("eyes/eye-height2-decr", "eyes/eye-height2-incr", True),
            "eye_tilt": b("eyes/eye-corner1-down", "eyes/eye-corner1-up", True),
            "eye_fold": b("eyes/eye-epicanthus-out", "eyes/eye-epicanthus-in", True),
            "eye_spacing": b("eyes/eye-trans-in", "eyes/eye-trans-out", True),
            "brow_height": b("eyebrows/eyebrows-trans-down", "eyebrows/eyebrows-trans-up"),
            "brow_angle": b("eyebrows/eyebrows-angle-down", "eyebrows/eyebrows-angle-up"),
            "mouth_width": b("mouth/mouth-scale-horiz-decr", "mouth/mouth-scale-horiz-incr"),
            "lips": b("mouth/mouth-lowerlip-volume-decr", "mouth/mouth-lowerlip-volume-incr")
                + b("mouth/mouth-upperlip-volume-decr", "mouth/mouth-upperlip-volume-incr"),
            "smile": b("mouth/mouth-angles-down", "mouth/mouth-angles-up"),
            "ear_size": b("ears/ear-scale-decr", "ears/ear-scale-incr", True),
            "ear_point": base.both("ears/ear-shape-pointed"),
        }
        # Every shape keeps the soles on the ground, so no one floats or sinks.
        for shape in self.shapes.values():
            shape -= [0.0, self._sole(self.points + shape) - self._sole(self.points), 0.0]
        self.points -= [0.0, self._sole(self.points), 0.0]
        self.points *= METRES
        for key in self.shapes:
            self.shapes[key] = self.shapes[key] * METRES

    def _sole(self, points):
        return points[:13380, 1].min()

    def joint(self, name, points=None):
        """A joint sits in the middle of the points that surround it."""
        points = self.points if points is None else points
        return points[self.base.joints[name]].mean(axis=0)


class Garment:
    """Something worn, made to fit any body: every point hangs from three of the body's."""

    def __init__(self, folder):
        path = next(os.path.join(folder, name) for name in sorted(os.listdir(folder)) if name.endswith(".mhclo"))
        self.folder, self.scales, self.is_free = folder, {}, self._is_listed_free(folder)
        rows, reading = [], False
        with open(path, encoding="utf8", errors="ignore") as lines:
            for line in lines:
                part = line.split()
                if line.startswith("#") and any(word in line.lower() for word in ("gpl", "cc-by", "cc by", "cc_by")):
                    self.is_free = False
                if not part:
                    continue
                if part[0] == "obj_file":
                    mesh = " ".join(part[1:])
                elif part[0] in ("x_scale", "y_scale", "z_scale"):
                    self.scales["xyz".index(part[0][0])] = (int(part[1]), int(part[2]), float(part[3]))
                elif part[0] == "verts":
                    reading = True
                elif reading and part[0] == "material":
                    continue
                elif reading and part[0].lstrip("-").isdigit():
                    if len(part) == 1:
                        rows.append([int(part[0])] * 3 + [1.0, 0.0, 0.0, 0.0, 0.0, 0.0])
                    elif len(part) >= 6:
                        rows.append([int(value) for value in part[:3]] + [float(value) for value in (part[3:] + ["0"] * 3)[:6]])
                elif reading:
                    reading = False
        rows = np.array(rows)
        self.anchors, self.shares, self.offsets = rows[:, :3].astype(int), rows[:, 3:6], rows[:, 6:9]
        points, self.picture, groups = read_obj(os.path.join(folder, mesh))
        self.faces = [face for group in groups.values() for face in group]
        assert len(points) == len(rows), folder

    def _is_listed_free(self, folder):
        """The pack lists each item's licence. The item itself must not say otherwise."""
        pack = os.path.dirname(os.path.dirname(folder))
        for path in glob.glob(os.path.join(pack, "packs/*.json")):
            with open(path, encoding="utf8") as file:
                entry = json.load(file).get(os.path.basename(folder))
            if isinstance(entry, dict) and entry.get("license") == "CC0":
                return True
        return "makehuman_system_assets" in pack

    def fit(self, points):
        scale = np.ones(3)
        for axis, (first, second, size) in self.scales.items():
            scale[axis] = abs(points[first, axis] - points[second, axis]) / size
        return (points[self.anchors] * self.shares[:, :, None]).sum(axis=1) + self.offsets * scale

    def weigh(self, weights):
        return (weights[self.anchors] * self.shares[:, :, None]).sum(axis=1)
