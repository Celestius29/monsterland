"""Minimal binary glTF writer: static or skinned triangle meshes, no dependencies but numpy."""
import json
import struct

import numpy as np


class Glb:
    def __init__(self):
        self.blob = bytearray()
        self.doc = {"asset": {"version": "2.0", "generator": "monsterland-tools"}, "scene": 0,
                    "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "materials": [],
                    "accessors": [], "bufferViews": [], "buffers": [{}]}

    def accessor(self, array, kind, component, target=None, bounds=False):
        data = array.tobytes()
        while len(self.blob) % 4:
            self.blob.append(0)
        view = {"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(data)}
        if target:
            view["target"] = target
        self.blob += data
        self.doc["bufferViews"].append(view)
        entry = {"bufferView": len(self.doc["bufferViews"]) - 1, "componentType": component,
                 "count": len(array), "type": kind}
        if bounds:
            entry["min"], entry["max"] = array.min(0).tolist(), array.max(0).tolist()
        self.doc["accessors"].append(entry)
        return len(self.doc["accessors"]) - 1

    def material(self, name, **extra):
        self.doc["materials"].append({"name": name, **extra})
        return len(self.doc["materials"]) - 1

    def primitive(self, material, positions, normals, faces, uvs=None, colors=None, joints=None, weights=None, uvs2=None, tangents=None, custom=None):
        f32 = lambda a: np.ascontiguousarray(a, dtype=np.float32)
        attributes = {"POSITION": self.accessor(f32(positions), "VEC3", 5126, 34962, True),
                      "NORMAL": self.accessor(f32(normals), "VEC3", 5126, 34962)}
        if uvs is not None:
            attributes["TEXCOORD_0"] = self.accessor(f32(uvs), "VEC2", 5126, 34962)
        if uvs2 is not None:
            attributes["TEXCOORD_1"] = self.accessor(f32(uvs2), "VEC2", 5126, 34962)
        if tangents is not None:
            attributes["TANGENT"] = self.accessor(f32(tangents), "VEC4", 5126, 34962)
        if custom is not None:  # Godot reads the third and fourth layouts as CUSTOM0.
            custom = f32(custom)
            attributes["TEXCOORD_2"] = self.accessor(f32(custom[:, :2]), "VEC2", 5126, 34962)
            attributes["TEXCOORD_3"] = self.accessor(f32(custom[:, 2:]), "VEC2", 5126, 34962)
        if colors is not None:
            attributes["COLOR_0"] = self.accessor(f32(colors), "VEC4", 5126, 34962)
        if joints is not None:
            attributes["JOINTS_0"] = self.accessor(np.ascontiguousarray(joints, np.uint16), "VEC4", 5123, 34962)
            attributes["WEIGHTS_0"] = self.accessor(f32(weights), "VEC4", 5126, 34962)
        indices = self.accessor(np.ascontiguousarray(faces, np.uint32).reshape(-1), "SCALAR", 5125, 34963)
        return {"attributes": attributes, "indices": indices, "material": material}

    def node(self, root=False, **fields):
        self.doc["nodes"].append(fields)
        index = len(self.doc["nodes"]) - 1
        if root:
            self.doc["scenes"][0]["nodes"].append(index)
        return index

    def mesh(self, name, primitives):
        self.doc["meshes"].append({"name": name, "primitives": primitives})
        return len(self.doc["meshes"]) - 1

    def save(self, path):
        self.doc["buffers"][0]["byteLength"] = len(self.blob)
        text = json.dumps(self.doc, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        blob = bytes(self.blob) + b"\0" * (-len(self.blob) % 4)
        with open(path, "wb") as out:
            out.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)))
            out.write(struct.pack("<I4s", len(text), b"JSON") + text)
            out.write(struct.pack("<I4s", len(blob), b"BIN\0") + blob)
