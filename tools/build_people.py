"""Builds the people of MONSTERLAND: bodies, faces, hair, clothes and movements.

Run: python tools/build_people.py <folder with the downloaded sources> [part ...]

The sources are listed in CREDITS.md with their addresses. All are CC0, and a garment
that does not say so is refused. Needs numpy, scipy, pillow, trimesh and embreex.
"""
import glob
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy import sparse
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from people import paint, tailor
from people.glb import Glb, Mesh, shade
from people.human import Base, Frame, Garment
from people.order import BITS, LAYERS
from people.rig import Library, Rig

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS, DATA = os.path.join(ROOT, "assets/models/people"), os.path.join(ROOT, "data/people")
FRAMES = {"broad": "male", "slight": "female"}

FEATURES = {
    "eyes": "makehuman_system_assets/x/eyes/high-poly", "lashes": "makehuman_system_assets/x/eyelashes/eyelashes02",
    "teeth": "makehuman_system_assets/x/teeth/teeth_base", "tongue": "makehuman_system_assets/x/tongue/tongue01",
    "brow_straight": "makehuman_system_assets/x/eyebrows/eyebrow001", "brow_arched": "makehuman_system_assets/x/eyebrows/eyebrow002",
    "brow_soft": "makehuman_system_assets/x/eyebrows/eyebrow005", "brow_thin": "makehuman_system_assets/x/eyebrows/eyebrow006",
    "brow_heavy": "makehuman_system_assets/x/eyebrows/eyebrow009", "brow_wild": "makehuman_system_assets/x/eyebrows/eyebrow012",
}
HAIR = {
    "hair_cropped": "makehuman_system_assets/x/hair/short01", "hair_tousled": "makehuman_system_assets/x/hair/short02",
    "hair_swept": "makehuman_system_assets/x/hair/short03", "hair_combed": "makehuman_system_assets/x/hair/short04",
    "hair_coils": "makehuman_system_assets/x/hair/afro01", "hair_bob": "makehuman_system_assets/x/hair/bob01",
    "hair_ponytail": "makehuman_system_assets/x/hair/ponytail01", "hair_braid": "makehuman_system_assets/x/hair/braid01",
    "hair_long": "makehuman_system_assets/x/hair/long01", "hair_ragged": "hair01/x/hair/cortu_shaggy_green_hair",
    "hair_fringe": "hair01/x/hair/cortu_straight_bangs", "hair_curls": "hair01/x/hair/cortu_strawberry_cloud_hair",
    "hair_short_bob": "hair01/x/hair/toigo_blunt_bob", "hair_rounded_bob": "hair01/x/hair/toigo_curled_under_bob_with_bangs",
    "beard_long": "bodyparts05/x/clothes/rehmanpolanski_beard_viking",
    "beard_moustache": "bodyparts05/x/clothes/rehmanpolanski_moustache_viking",
}
WEAR = {
    "sweater": "shirts01/x/clothes/toigo_fisherman_sweater", "undershirt": "shirts01/x/clothes/toigo_basic_tucked_t-shirt",
    "wool_trousers": "pants01/x/clothes/toigo_wool_pants", "loose_trousers": "pants01/x/clothes/toigo_harem_pants",
    "ankle_boots": "shoes01/x/clothes/toigo_ankle_boots_male", "traveller_boots": "shoes01/x/clothes/culturalibre_male_boots",
    "cuffed_boots": "shoes01/x/clothes/culturalibre_hero_boots_1",
    "gloves": "gloves01/x/clothes/toigo_gloves_short", "gauntlets": "gloves01/x/clothes/toigo_gloves_medium",
}


class Workshop:
    """One body frame and everything made to fit it."""

    def __init__(self, source, base, library, name):
        self.source, self.name = os.path.join(source, "mhp"), name
        self.frame = Frame(base, name, FRAMES[name])
        self.rig = Rig(self.frame, library)
        self.weights = self.rig.weigh()
        self.meshes, self.solids = {}, {}
        self.beard_zone = None
        # Shapes that change the figure. The rest only change the face, and clothes ignore them.
        places = self.rig.measure(self.frame.points)
        self.figure_shapes = {key for key, moved in self.frame.shapes.items() if np.abs(moved[:13380][self.frame.points[:13380, 1] < places["neck_01"][1] - 0.02]).max() > 3e-4}

    def make_body(self):
        self.keep("body", self.frame.points, self.frame.base.groups["body"], self.frame.base.picture, self.weights, self.frame.shapes)

    def make_fitted(self, name, folder):
        garment = Garment(os.path.join(self.source, folder))
        assert garment.is_free, f"{folder} does not say it is CC0"
        points = garment.fit(self.frame.points)
        shapes = {key: garment.fit(self.frame.points + moved) - points for key, moved in self.frame.shapes.items()}
        if name.endswith("boots") and self.name != "broad":
            points = self.remould(garment, points)
        weights = garment.weigh(self.weights)
        if name.startswith("hair"):
            weights = self.hang_hair(points, weights)
        faces = garment.faces
        if name == "eyes":
            # The clear front of the eye is drawn by the shader instead.
            faces = [face for face in faces if min(garment.picture[corner[1]][0] - garment.picture[corner[1]][1] for corner in face) < 0.7]
        self.keep(name, points, faces, garment.picture, weights, shapes)
        if name.startswith("hair"):
            # Cards shade as one rounded head of hair instead of as flat strips.
            mesh = self.meshes[name]
            outward = mesh.points - (self.rig.place["Head"] + [0.0, 0.07, 0.0])
            outward /= np.linalg.norm(outward, axis=1, keepdims=True)
            mesh.normals = mesh.normals * np.sign((mesh.normals * outward).sum(axis=1, keepdims=True) + 1e-9) * 0.5 + outward * 0.5
            mesh.normals /= np.linalg.norm(mesh.normals, axis=1, keepdims=True)

    def remould(self, garment, points):
        """Boots made for the broad foot show the toes of another. Keep their form, and move it as one."""
        broad = garment.fit(Frame(self.frame.base, "broad", FRAMES["broad"]).points)
        change, faces = points - broad, garment.faces
        links = np.array([(a[0], b[0]) for face in faces for a, b in zip(face, face[1:] + face[:1])])
        links = np.concatenate([links, links[:, ::-1]])
        near = sparse.csr_matrix((np.ones(len(links)), (links[:, 0], links[:, 1])), shape=(len(points),) * 2)
        near = sparse.diags(1.0 / np.maximum(np.asarray(near.sum(axis=1)).ravel(), 1)) @ near
        for _ in range(60):
            change = near @ change
        return broad + change

    def hang_hair(self, points, weights):
        """Hair follows the head, and what falls behind the neck swings from a chain."""
        names, place = self.rig.names, self.rig.place
        weights = np.zeros_like(weights)
        low = place["hair_0"][1]
        behind = np.clip((place["Head"][2] + 0.01 - points[:, 2]) / 0.05, 0, 1)
        fall = np.clip((low - points[:, 1]) / 0.13, 0, 3) * behind
        for link in range(3):
            weights[:, names.index(f"hair_{link}")] = np.clip(1 - np.abs(fall - (link + 1)), 0, 1)
        weights[:, names.index("hair_2")] += np.clip(fall - 3, 0, 1)
        weights[:, names.index("Head")] = 1 - np.clip(weights.sum(axis=1), 0, 1)
        return weights

    def keep(self, name, points, faces, picture, weights, shapes, surfaces=None, names=("skin",)):
        self.meshes[name] = Mesh(points, faces, np.asarray(picture), weights, shapes, surfaces, names)
        self.solids[name] = points

    def hide_covered(self):
        """Finds what each garment covers, so skin and shirts never poke through."""
        import trimesh
        for depth, layer in enumerate(LAYERS):
            for cover in (name for name in layer if name in self.meshes):
                over = self.meshes[cover]
                shell = trimesh.Trimesh(self.solids[cover], over.solid, process=False)
                rays = trimesh.ray.ray_pyembree.RayMeshIntersector(shell) if hasattr(trimesh.ray, "ray_pyembree") else shell.ray
                for name, mesh in self.meshes.items():
                    if name in FEATURES or name in HAIR or any(name in upper for upper in LAYERS[depth:]):
                        continue
                    points = self.solids[name]
                    normals = shade(points, mesh.solid)
                    used = np.unique(mesh.solid)
                    reach = 0.09 if cover in ("cloak", "tunic", "long_coat") else 0.05
                    hidden = np.zeros(len(points), bool)
                    spots, which, _ = rays.intersects_location(points[used] - normals[used] * 0.004, normals[used], multiple_hits=False)
                    near = np.linalg.norm(spots - points[used][which], axis=1) < reach
                    hidden[used[which[near]]] = True
                    if cover != "cloak":
                        hidden[used] |= self.lies_under(points[used], normals[used], self.solids[cover], over.solid)
                    if cover.endswith("boots") and name == "body":
                        # Toes never show through leather, whatever the foot's shape.
                        top = np.quantile(self.solids[cover][:, 1], 0.98) - 0.05
                        hidden |= (points[:, 1] < top) & (self.weights[:, [self.rig.names.index(bone) for bone in ("calf_l", "calf_r", "foot_l", "foot_r", "ball_l", "ball_r")]].sum(axis=1) > 0.6)
                    # Keep a margin along every hem.
                    for _ in range(2):
                        open_ = ~hidden[mesh.solid].all(axis=1)
                        hidden[np.unique(mesh.solid[open_])] = False
                    mesh.hide_under(BITS.index(cover), hidden)

    @staticmethod
    def lies_under(points, normals, cloth, triangles):
        """Whether the nearest cloth is straight outside each point, or just inside it."""
        worn = cloth[np.unique(triangles)]
        away, nearest = cKDTree(worn).query(points)
        along = ((worn[nearest] - points) * normals).sum(axis=1) / np.maximum(away, 1e-6)
        return ((along > 0.55) & (away < 0.045)) | ((along < -0.6) & (away < 0.03))

    def save(self):
        for name, mesh in self.meshes.items():
            file = Glb(self.rig)
            file.add_mesh(name, mesh)
            file.save(os.path.join(MODELS, self.name, name + ".glb"))
        self.save_frame()

    def save_frame(self):
        """Writes where each bone moves when the body changes shape."""
        def vectors(rows):
            return "PackedVector3Array(" + ", ".join(f"{value:.5g}" for value in np.asarray(rows).reshape(-1)) + ")"

        names = self.rig.names
        place = np.array([self.rig.place[name] for name in names])
        moved = {}
        for key, shape in self.frame.shapes.items():
            there = self.rig.measure(self.frame.points + shape)
            change = np.array([there[name] for name in names]) - place
            if np.abs(change).max() > 1e-4:
                moved[key] = change
        with open(os.path.join(DATA, self.name + ".tres"), "w", encoding="utf8", newline="\n") as file:
            file.write('[gd_resource type="Resource" script_class="BodyFrame" format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/people/body_frame.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n')
            file.write(f'id = &"{self.name}"\n')
            file.write("bones = PackedStringArray(" + ", ".join(f'"{name}"' for name in names) + ")\n")
            file.write(f"places = {vectors(place)}\n")
            file.write("shifts = {\n" + ",\n".join(f'&"{key}": {vectors(change)}' for key, change in moved.items()) + "\n}\n")


def build(source, name, wanted):
    base = Base(source)
    libraries = [Library(path) for path in sorted(glob.glob(os.path.join(source, "ual/UAL*_Standard.glb")))]
    os.makedirs(os.path.join(MODELS, name), exist_ok=True)
    shop = Workshop(source, base, libraries[0], name)
    shop.make_body()
    if not wanted or "meshes" in wanted:
        for part, folder in {**FEATURES, **HAIR, **WEAR}.items():
            shop.make_fitted(part, folder)
        tailor.make(shop)
        shop.hide_covered()
        shop.save()
        print(name, {key: len(mesh.points) for key, mesh in shop.meshes.items()})
    if name == "broad" and (not wanted or "moves" in wanted):
        save_moves(shop, libraries)
    if not wanted or set(wanted) & {"paint", "skins", "zones", "wear", "fabrics"}:
        paint.make(shop, source, ROOT, wanted)


def save_moves(shop, libraries):
    moves = Glb(shop.rig)
    scale = shop.rig.place["pelvis"][1] / libraries[0].place["pelvis"][1]
    for library in libraries:
        for clip in library.json["animations"]:
            if clip["name"] != "A_TPose":
                moves.add_clip(clip["name"], library, clip, scale)
    # A clip file needs something to move, so it carries the smallest part.
    shop.make_fitted("tongue", FEATURES["tongue"])
    moves.add_mesh("tongue", shop.meshes["tongue"])
    moves.save(os.path.join(MODELS, "moves.glb"))


def main():
    os.makedirs(DATA, exist_ok=True)
    with ProcessPoolExecutor(2) as pool:
        for job in [pool.submit(build, sys.argv[1], name, sys.argv[2:]) for name in FRAMES]:
            job.result()


if __name__ == "__main__":
    main()
