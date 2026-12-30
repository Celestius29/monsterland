"""Turns downloaded CC0 scans into game-ready terrain layers, bark, bushes and crystals.

Run: python tools/build_nature_assets.py <folder with the Poly Haven downloads>
See CREDITS.md for the source assets.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, str(Path(__file__).resolve().parent))
from glb import Glb

ROOT = Path(__file__).resolve().parent.parent / "assets"
SOURCE = Path(sys.argv[1]) if len(sys.argv) > 1 else None

# Order matters: it is the layer order used by TerrainMaterials and the terrain shader.
TERRAIN = {"grass": "leafy_grass", "forest": "forest_leaves_03", "dirt": "dirt_floor", "rock": "rock_face_03",
           "sand": "coast_sand_01", "snow": "snow_02", "savanna": "withered_grass", "gravel": "river_small_rocks"}
OTHER = {"building/timber": "weathered_brown_planks", "building/stone": "old_stone_wall",
         "building/thatch": "thatch_roof_angled", "building/linen": "rough_linen",
         "building/leather": "brown_leather", "bark/pine": "pine_bark", "bark/brown": "bark_brown_02",
         "bark/broadleaf": "jolcham_oak_bark_01"}


# How much of its colour a scan keeps. The red rock and earth would tint whole landscapes.
SATURATION = {"rock_face_03": .38, "dirt_floor": .62, "withered_grass": .7, "forest_leaves_03": .85}


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255


def save(array, path, **options):
    Image.fromarray((np.clip(array, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, **options)


def material(job):
    """Albedo with baked occlusion, plus one map holding normal XY and roughness."""
    out, name, target_luma = job
    keep = SATURATION.get(name, 1)
    albedo, normal, arm = (load(SOURCE / "tex" / f"{name}_{kind}.jpg") for kind in ("diff", "nor", "arm"))
    albedo = albedo * (0.45 + 0.55 * arm[..., :1])
    albedo = albedo * keep + albedo.mean(-1, keepdims=True) * (1 - keep)
    if target_luma:  # Evens out exposure so that layers blend without a visible step.
        albedo = albedo * (target_luma / albedo.mean())
    save(albedo, ROOT / "textures" / f"{out}_albedo.jpg", quality=92, subsampling=0)
    save(np.dstack([normal[..., :2], arm[..., 1]]), ROOT / "textures" / f"{out}_surface.jpg", quality=94, subsampling=0)


# --- Cacti, bushes and crystals (trees are in build_trees.py) ---

class TreeMesh:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.wood, self.cards = [], []

    def tube(self, points, radii, sides):
        points = np.asarray(points, float)
        tangents = np.gradient(points, axis=0)
        tangents /= np.linalg.norm(tangents, axis=1, keepdims=True)
        across = np.cross(tangents, [0.31, 0.11, 0.94])
        across /= np.linalg.norm(across, axis=1, keepdims=True)
        up = np.cross(tangents, across)
        angle = np.linspace(0, 2 * np.pi, sides + 1)
        normals = across[:, None] * np.cos(angle)[None, :, None] + up[:, None] * np.sin(angle)[None, :, None]
        positions = points[:, None] + normals * np.asarray(radii)[:, None, None]
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
        repeat = max(1, round(radii[0] * 5))
        uv = np.stack(np.broadcast_arrays(angle[None] / (2 * np.pi) * repeat, run[:, None] / 1.6), -1)
        rows, cols = len(points), sides + 1
        i = (np.arange(rows - 1)[:, None] * cols + np.arange(sides)[None]).reshape(-1)
        faces = np.concatenate([np.stack([i, i + cols, i + 1], 1), np.stack([i + 1, i + cols, i + cols + 1], 1)])
        # Sway grows with height; stored in vertex colour for the wind shader.
        self.wood.append((positions.reshape(-1, 3), normals.reshape(-1, 3), uv.reshape(-1, 2), faces))

    def branch(self, start, direction, length, radius, bend, steps=6):
        points, d = [np.array(start, float)], np.array(direction, float)
        for _ in range(steps):
            d = d + self.rng.normal(0, bend, 3) + np.array([0, 0.05, 0])
            d /= np.linalg.norm(d)
            points.append(points[-1] + d * length / steps)
        self.tube(points, np.linspace(radius, radius * .35, steps + 1), 5 if radius < .09 else 8)
        return np.array(points)

    def card(self, base, direction, size, center):
        """Two crossed quads. Normals point away from the crown so it shades as a volume."""
        d = np.array(direction, float)
        d /= np.linalg.norm(d)
        side = np.cross(d, self.rng.normal(0, 1, 3))
        side /= np.linalg.norm(side)
        for s in (side, np.cross(d, side)):
            corners = np.array([base - s * size / 2, base + s * size / 2, base + s * size / 2 + d * size, base - s * size / 2 + d * size])
            normal = corners - center
            normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-6
            normal = normal * .8 + np.array([0, .35, 0])
            normal /= np.linalg.norm(normal, axis=1, keepdims=True)
            self.cards.append((corners, normal, np.array([[0, 1], [1, 1], [1, 0], [0, 0]], float), np.array([[0, 1, 2], [0, 2, 3]])))

    def save(self, path, bark, leaf):
        out, primitives, top = Glb(), [], 1.0
        for name, parts in ((bark, self.wood), (leaf, self.cards)):
            if not parts:
                continue
            offsets = np.cumsum([0] + [len(p[0]) for p in parts[:-1]])
            pos, nor, uv = (np.concatenate([p[k] for p in parts]) for k in range(3))
            top = max(top, pos[:, 1].max())
            sway = np.clip(pos[:, 1] / top, 0, 1) ** 2
            shade = np.ones(len(pos))
            if name == leaf:  # Darken the inside of the crown.
                middle = pos.mean(0)
                spread = np.linalg.norm((pos - middle) / (pos.std(0) + .01), axis=1)
                shade = np.clip(.45 + .3 * spread, .45, 1)
            colors = np.stack([shade, sway, self.rng.random(len(pos)) * 0 + shade, np.ones(len(pos))], 1)
            faces = np.concatenate([p[3] + o for p, o in zip(parts, offsets)])
            primitives.append(out.primitive(out.material(name), pos, nor, faces, uv, colors))
        out.node(True, name="Tree", mesh=out.mesh("Tree", primitives))
        out.save(path)
        return sum(len(p[3]) for p in self.wood + self.cards)


def cactus(seed):
    t, name = TreeMesh(seed), f"cactus_{seed % 10}"
    r = t.rng

    def limb(points, radius):
        n = len(points)
        taper = np.ones(n) * radius
        taper[-3:] *= [.92, .7, .08]
        t.tube(points, taper, 24)
    h = r.uniform(2.2, 3.6)
    limb([np.array([0, y, 0]) for y in np.r_[np.linspace(-.3, h - .2, 7), h - .08, h]], .24)
    for i in range(r.integers(1, 4)):
        a, y, reach, up = r.uniform(0, 6.28), h * r.uniform(.35, .6), r.uniform(.45, .7), r.uniform(.6, 1.2)
        d = np.array([np.cos(a), 0, np.sin(a)])
        limb([np.array([0, y, 0]), d * reach * .6 + [0, y, 0], d * reach * .92 + [0, y + .1, 0], d * reach + [0, y + .3, 0],
              d * reach + [0, y + up * .7, 0], d * reach + [0, y + up - .1, 0], d * reach + [0, y + up, 0]], .15)
    # Ribs: push alternating columns outwards.
    for p, n, uv, f in t.wood:
        p += n * (0.028 * np.cos(uv[:, :1] / max(uv[:, 0].max(), 1) * 2 * np.pi * 12))
    return name, t.save(ROOT / f"models/trees/{name}.glb", "cactus", "leaf_none")


def berry_bush(seed):
    t, name = TreeMesh(seed), f"berry_bush_{seed % 10}"
    r = t.rng
    center = np.array([0, .35, 0])
    for i in range(16):
        a, rise = i * 2.4, r.uniform(.25, 1.3)
        d = np.array([np.cos(a), rise, np.sin(a)]) / np.hypot(1, rise)
        t.card(d * .08, d, r.uniform(.7, .95), center)
    out, bush = Glb(), t.cards
    offsets = np.cumsum([0] + [4] * (len(bush) - 1))
    pos, nor, uv = (np.concatenate([p[k] for p in bush]) for k in range(3))
    colors = np.stack([np.clip(.5 + pos[:, 1] * .7, .5, 1), np.clip(pos[:, 1], 0, 1) * .15, 0 * pos[:, 1], 0 * pos[:, 1] + 1], 1)
    parts = [out.primitive(out.material("leaf_broadleaf"), pos, nor, np.concatenate([p[3] + o for p, o in zip(bush, offsets)]), uv, colors)]
    phi, theta = np.meshgrid(np.linspace(0, np.pi, 6), np.linspace(0, 2 * np.pi, 9), indexing="ij")
    unit = np.stack([np.sin(phi) * np.cos(theta), np.cos(phi), np.sin(phi) * np.sin(theta)], -1).reshape(-1, 3)
    i = (np.arange(5)[:, None] * 9 + np.arange(8)[None]).reshape(-1)
    quad = np.concatenate([np.stack([i, i + 1, i + 9], 1), np.stack([i + 1, i + 10, i + 9], 1)])
    spots = []
    for _ in range(24):
        d = r.normal(0, 1, 3) * [1, .5, 1] + [0, .55, 0]
        spots.append(d / np.linalg.norm(d) * r.uniform(.5, .74) + [0, .12, 0])
    spots = [s for s in spots if s[1] > .12]
    parts.append(out.primitive(out.material("berry"), np.concatenate([unit * .042 + s for s in spots]), np.tile(unit, (len(spots), 1)),
                               np.concatenate([quad + k * len(unit) for k in range(len(spots))])))
    out.node(True, name="Bush", mesh=out.mesh("Bush", parts))
    out.save(ROOT / f"models/trees/{name}.glb")
    return name, len(spots)


def crystals(seed):
    """A cluster of leaning hexagonal crystals, flat shaded."""
    r, name = np.random.default_rng(seed), f"lumen_{seed % 10}"
    pos, nor = [], []
    for i in range(8):
        length, radius = (r.uniform(.9, 1.3), .15) if i < 2 else (r.uniform(.3, .8), r.uniform(.06, .11))
        lean = r.normal(0, .18 if i < 2 else .5, 2)
        axis = np.array([lean[0], 1, lean[1]]) / np.linalg.norm([lean[0], 1, lean[1]])
        u = np.cross(axis, [0, 0, 1.]); u /= np.linalg.norm(u); v = np.cross(u, axis)
        base = np.array([lean[0], 0, lean[1]]) * .45 - axis * .15
        a = np.arange(6) / 6 * 2 * np.pi
        ring = (np.cos(a)[:, None] * u + np.sin(a)[:, None] * v) * radius
        low, high, tip = base + ring * 1.05, base + ring * .9 + axis * length * .78, base + axis * length + ring[1] * .3
        for k in range(6):
            n = (k + 1) % 6
            for tri in ((low[k], high[n], low[n]), (low[k], high[k], high[n]), (high[k], tip, high[n])):
                normal = np.cross(tri[1] - tri[0], tri[2] - tri[0]); normal /= np.linalg.norm(normal)
                if normal @ (sum(tri) / 3 - base - axis * length / 2) < 0:
                    tri, normal = tri[::-1], -normal
                pos += tri; nor += [normal] * 3
    out = Glb()
    out.node(True, name="Crystals", mesh=out.mesh("Crystals", [out.primitive(out.material("lumen"), np.array(pos), np.array(nor), np.arange(len(pos)))]))
    out.save(ROOT / f"models/trees/{name}.glb")
    return name, len(pos) // 3


def birch_bark(_):
    """White bark with dark, ragged cross marks, painted over the grain of a smooth scan."""
    rng = np.random.default_rng(3)
    grain = load(SOURCE / "tex/sakura_bark_diff.jpg").mean(-1)
    grain = (grain - ndi.gaussian_filter(grain, 60, mode="wrap")) * 1.6
    size = grain.shape[0]
    marks = np.zeros((size, size), np.float32)
    ys, xs = np.mgrid[0:size, 0:size]
    for _ in range(150):
        x, y = rng.integers(0, size, 2)
        wide, tall = rng.uniform(16, 90) * (2.2 if rng.random() < .08 else 1), rng.uniform(1.5, 5)
        if rng.random() < .07:
            tall *= 6
        dx = (xs - x + size / 2) % size - size / 2
        dy = (ys - y + size / 2) % size - size / 2 + 5 * np.sin(dx * .05 + y)
        marks = np.maximum(marks, np.clip(1.4 - (dx / wide) ** 2 - (dy / tall) ** 2, 0, 1))
    marks = np.clip(marks * (1 + grain * 2), 0, 1)
    stain = ndi.gaussian_filter(rng.random((size, size)), 50, mode="wrap")
    stain = (stain - stain.min()) / np.ptp(stain)
    pale = np.array([.80, .77, .71]) * (1 + grain[..., None] * .9) * (.80 + .25 * stain[..., None])
    save(pale * (1 - marks[..., None]) + np.array([.10, .085, .075]) * marks[..., None], ROOT / "textures/bark/birch_albedo.jpg", quality=92)
    height = grain * .6 - marks * .5
    gy, gx = np.gradient(ndi.gaussian_filter(height, 1.2, mode="wrap"))
    save(np.dstack([.5 - gx * 5, .5 + gy * 5, .55 + .35 * marks]), ROOT / "textures/bark/birch_surface.jpg", quality=94)


def run(job):
    return job[0](job[1])


if __name__ == "__main__":
    lumas = {"grass": .27, "forest": .21, "dirt": .27, "rock": .36, "sand": .55, "snow": .82, "savanna": .36, "gravel": .36}
    jobs = [(material, (f"terrain/{k}", v, lumas[k])) for k, v in TERRAIN.items()]
    jobs += [(material, (k, v, None)) for k, v in OTHER.items()]
    jobs += [(berry_bush, s) for s in (51, 52)] + [(crystals, s) for s in (61, 62)]
    jobs += [(cactus, s) for s in (41, 42)] + [(birch_bark, 0)]
    with ProcessPoolExecutor(8) as pool:
        for result in pool.map(run, jobs):
            if result:
                print(*result, "triangles")
