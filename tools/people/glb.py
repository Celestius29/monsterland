"""Writes skinned meshes with named shapes, and clips, as .glb files."""
import json
import struct

import numpy as np

FLOAT, SHORT, BYTE, INT = 5126, 5123, 5121, 5125


class Glb:
    def __init__(self, rig):
        self.blob, self.views, self.accessors = bytearray(), [], []
        self.json = {"asset": {"version": "2.0", "generator": "MONSTERLAND tools/build_people.py"}, "scene": 0,
            "nodes": [], "scenes": [{"nodes": [0]}]}
        self.rig = rig
        self.json["nodes"].append({"name": "Person", "children": [1]})
        offset = 1
        for name in rig.names:
            place, turned = rig.local(name)
            self.json["nodes"].append({"name": name, "translation": place.tolist(), "rotation": turned.tolist()})
        for name in rig.names:
            if rig.parents[name] is not None:
                self.json["nodes"][offset + rig.names.index(rig.parents[name])].setdefault("children", []).append(offset + rig.names.index(name))
        binds = []
        for name in rig.names:
            bind = np.eye(4)
            bind[:3, :3] = rig.rest[name].T
            bind[:3, 3] = -rig.rest[name].T @ rig.place[name]
            binds.append(bind.T)
        self.json["skins"] = [{"joints": list(range(offset, offset + len(rig.names))), "skeleton": offset,
            "inverseBindMatrices": self.add(np.array(binds).reshape(-1, 16), FLOAT, "MAT4")}]

    def _view(self, data):
        while len(self.blob) % 4:
            self.blob += b"\0"
        self.views.append({"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(data)})
        self.blob += data
        return len(self.views) - 1

    def add(self, values, kind, shape, normalized=False, bounds=False):
        dtype = {FLOAT: "<f4", SHORT: "<u2", BYTE: "u1", INT: "<u4"}[kind]
        values = np.asarray(values).astype(dtype)
        info = {"bufferView": self._view(values.tobytes()), "componentType": kind, "count": len(values), "type": shape}
        if normalized:
            info["normalized"] = True
        if bounds:
            info["min"], info["max"] = np.atleast_1d(values.min(axis=0)).tolist(), np.atleast_1d(values.max(axis=0)).tolist()
        self.accessors.append(info)
        return len(self.accessors) - 1

    def add_sparse(self, values, threshold):
        """Most shapes move only part of a body, so only the moved points are stored."""
        moved = np.flatnonzero(np.abs(values).max(axis=1) > threshold)
        if not len(moved):
            moved = np.array([0])
        part = values[moved].astype("<f4")
        info = {"componentType": FLOAT, "count": len(values), "type": "VEC3",
            "min": np.minimum(part.min(axis=0), 0).tolist(), "max": np.maximum(part.max(axis=0), 0).tolist(),
            "sparse": {"count": len(moved), "indices": {"bufferView": self._view(moved.astype("<u4").tobytes()), "componentType": INT},
                "values": {"bufferView": self._view(part.tobytes())}}}
        self.accessors.append(info)
        return len(self.accessors) - 1

    def add_mesh(self, name, mesh):
        order = np.argsort(-mesh.weights, axis=1)[:, :4]
        shares = np.take_along_axis(mesh.weights, order, axis=1)
        shares /= shares.sum(axis=1, keepdims=True)
        exact = np.floor(shares * 65535)
        exact[:, 0] += 65535 - exact.sum(axis=1)
        order[exact == 0] = 0
        shared = {"attributes": {"POSITION": self.add(mesh.points, FLOAT, "VEC3", bounds=True), "NORMAL": self.add(mesh.normals, FLOAT, "VEC3"),
                "TEXCOORD_0": self.add(mesh.picture * [1, -1] + [0, 1], FLOAT, "VEC2"), "COLOR_0": self.add(mesh.cover, BYTE, "VEC4", True),
                "JOINTS_0": self.add(order, BYTE, "VEC4"), "WEIGHTS_0": self.add(exact, SHORT, "VEC4", True)},
            }
        if mesh.shapes:
            shared["targets"] = [{"POSITION": self.add_sparse(moved, 2e-5), "NORMAL": self.add_sparse(bent, 2e-3)} for moved, bent in mesh.shapes.values()]
        primitives, materials = [], self.json.setdefault("materials", [])
        for surface, label in enumerate(mesh.surface_names):
            chosen = mesh.triangles[mesh.surfaces == surface]
            if len(chosen):
                materials.append({"name": label})
                primitives.append({**shared, "indices": self.add(chosen.reshape(-1), INT, "SCALAR"), "material": len(materials) - 1})
        self.json["meshes"] = self.json.get("meshes", []) + [{"name": name, "primitives": primitives, "extras": {"targetNames": list(mesh.shapes)},
            "weights": [0.0] * len(mesh.shapes)}]
        self.json["nodes"].append({"name": name, "mesh": len(self.json["meshes"]) - 1, "skin": 0})
        self.json["nodes"][0]["children"].append(len(self.json["nodes"]) - 1)

    def add_clip(self, name, library, clip, scale):
        """Copies a clip. Turns are kept as they are, and the hips are moved to our height."""
        samplers, channels, times = [], [], {}
        for channel in clip["channels"]:
            bone, path = library.nodes[channel["target"]["node"]]["name"], channel["target"]["path"]
            if bone not in self.rig.names or path == "scale" or (path == "translation" and bone != "pelvis"):
                continue
            sampler = clip["samplers"][channel["sampler"]]
            values = library.read(sampler["output"])
            if sampler["input"] not in times:
                times[sampler["input"]] = self.add(library.read(sampler["input"]), FLOAT, "SCALAR", bounds=True)
            start = times[sampler["input"]]
            if np.abs(values - values[0]).max() < 1e-5:
                values, start = values[:1], None
            if start is None:
                start = times.setdefault("start", self.add(np.array([[0.0]]), FLOAT, "SCALAR", bounds=True))
            if path == "translation":
                values = values * scale
            samplers.append({"input": start, "output": self.add(values, FLOAT, "VEC3" if path == "translation" else "VEC4"),
                "interpolation": sampler.get("interpolation", "LINEAR")})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": 1 + self.rig.names.index(bone), "path": path}})
        self.json.setdefault("animations", []).append({"name": name, "samplers": samplers, "channels": channels})

    def save(self, path):
        self.json.update(bufferViews=self.views, accessors=self.accessors, buffers=[{"byteLength": len(self.blob)}])
        text = json.dumps(self.json, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        blob = bytes(self.blob) + b"\0" * (-len(self.blob) % 4)
        with open(path, "wb") as file:
            file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
            file.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


class Mesh:
    """One part of a person, ready to be written."""

    def __init__(self, points, faces, picture, weights, shapes, surfaces=None, names=("skin",), threshold=3e-4):
        """`faces` are lists of (point, picture point), each on one of the named surfaces.
        `shapes` move the same points."""
        corners, index = [], {}
        triangles, sides = [], []
        for number, face in enumerate(faces):
            loop = [index.setdefault(corner, len(index)) for corner in face]
            for step in range(1, len(loop) - 1):
                triangles.append((loop[0], loop[step], loop[step + 1]))
                sides.append(surfaces[number] if surfaces is not None else 0)
        self.surfaces, self.surface_names = np.array(sides), names
        corners = np.array(list(index))
        self.source, self.triangles = corners[:, 0], np.array(triangles)
        self.solid = corners[:, 0][self.triangles]
        self.count = len(points)
        self.points, self.picture, self.weights = points[self.source], picture[corners[:, 1]], weights[self.source]
        normals = shade(points, self.solid)
        self.normals = normals[self.source]
        self.shapes = {}
        for name, moved in shapes.items():
            if np.linalg.norm(moved, axis=1).max() > threshold:
                self.shapes[name] = (moved[self.source], (shade(points + moved, self.solid) - normals)[self.source])
        self.cover = np.zeros((len(self.source), 4), int)

    def hide_under(self, bit, hidden):
        """Marks the points that one garment covers. `hidden` is by solid point."""
        self.cover[hidden[self.source], bit // 8] |= 1 << (bit % 8)


def shade(points, triangles):
    a, b, c = (points[triangles[:, corner]] for corner in range(3))
    flat = np.cross(b - a, c - a)
    normals = np.zeros_like(points)
    for corner in range(3):
        np.add.at(normals, triangles[:, corner], flat)
    return normals / np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-12)
