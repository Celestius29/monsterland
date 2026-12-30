"""Turns downloaded CC0 scans into game-ready terrain layers, foliage cards and trees.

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
TERRAIN = {"grass": "leafy_grass", "forest": "forest_ground_04", "dirt": "dirt_floor", "rock": "rock_face_03",
           "sand": "coast_sand_01", "snow": "snow_02", "savanna": "withered_grass", "gravel": "river_small_rocks"}
OTHER = {"building/timber": "weathered_brown_planks", "building/stone": "old_stone_wall",
         "building/thatch": "thatch_roof_angled", "building/linen": "rough_linen",
         "building/leather": "brown_leather", "bark/pine": "pine_bark", "bark/broadleaf": "bark_brown_02"}


def load(path):
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255


def save(array, path, **options):
    Image.fromarray((np.clip(array, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, **options)


def material(job):
    """Albedo with baked occlusion, plus one map holding normal XY and roughness."""
    out, name, target_luma = job
    albedo, normal, arm = (load(SOURCE / "tex" / f"{name}_{kind}.jpg") for kind in ("diff", "nor", "arm"))
    albedo = albedo * (0.45 + 0.55 * arm[..., :1])
    if target_luma:  # Evens out exposure so that layers blend without a visible step.
        albedo = albedo * (target_luma / albedo.mean())
    save(albedo, ROOT / "textures" / f"{out}_albedo.jpg", quality=92, subsampling=0)
    save(np.dstack([normal[..., :2], arm[..., 1]]), ROOT / "textures" / f"{out}_surface.jpg", quality=94, subsampling=0)


def cut_out(image, low=0.10, high=0.18, smallest=600):
    """Finds separate sprites on the black background of a scan atlas."""
    luma = image.max(-1)
    mask = ndi.binary_opening(luma > low, iterations=1)
    labels, _ = ndi.label(mask)
    sprites = []
    for index, area in enumerate(ndi.find_objects(labels), 1):
        inside = labels[area] == index
        if inside.sum() >= smallest:
            sprites.append((image[area], inside * np.clip((luma[area] - low) / (high - low), 0, 1)))
    return sprites


def bleed(rgb, alpha):
    """Spreads leaf colour into transparent pixels so mipmaps get no dark fringe."""
    nearest = ndi.distance_transform_edt(alpha < 0.5, return_distances=False, return_indices=True)
    return np.where(alpha[..., None] < 0.5, rgb[tuple(nearest)], rgb)


def stamp(canvas, sprite, alpha, center, angle, scale, shade):
    size = int(max(sprite.shape[:2]) * scale * 1.5)
    image = Image.fromarray((np.dstack([sprite, alpha]) * 255).astype(np.uint8), "RGBA")
    image = image.resize((max(2, int(sprite.shape[1] * scale)), max(2, int(sprite.shape[0] * scale))), Image.LANCZOS)
    frame = Image.new("RGBA", (size, size))
    frame.paste(image, ((size - image.width) // 2, (size - image.height) // 2))
    image = np.asarray(frame.rotate(angle, Image.BICUBIC), dtype=np.float32) / 255
    x, y = int(center[0] - size / 2), int(center[1] - size / 2)
    h, w = canvas.shape[:2]
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + size, w), min(y + size, h)
    if x1 <= x0 or y1 <= y0:
        return
    part = image[y0 - y:y1 - y, x0 - x:x1 - x]
    a = part[..., 3:]
    region = canvas[y0:y1, x0:x1]
    region[..., :3] = region[..., :3] * (1 - a) + part[..., :3] * shade * a
    region[..., 3:] = np.maximum(region[..., 3:], a)


def line(canvas, a, b, width, color):
    steps = int(np.hypot(*(b - a)) * 1.5) + 2
    for t in np.linspace(0, 1, steps):
        x, y = a + (b - a) * t
        r = max(width * (1 - 0.6 * t), 0.8)
        x0, x1, y0, y1 = int(x - r), int(x + r) + 1, int(y - r), int(y + r) + 1
        if 0 <= x0 and 0 <= y0 and x1 < canvas.shape[1] and y1 < canvas.shape[0]:
            canvas[y0:y1, x0:x1] = (*color, 1)


def broadleaf_card(_):
    """A leafy spray, stem at the bottom centre, made of scanned leaves."""
    rng = np.random.default_rng(4)
    atlas = load(SOURCE / "mod/tree_small_02/textures/tree_small_02_leaves_diff_1k.jpg")[:900, :430]
    leaves = [s for s in cut_out(atlas, smallest=2500) if 0.35 < s[0].shape[0] / s[0].shape[1] < 1.6][:12]
    canvas = np.zeros((1024, 1024, 4), np.float32)
    twigs = []
    for i in range(15):
        root = np.array([512 + rng.normal(0, 12), 1000 - i * 48.0])
        side = -1 if i % 2 else 1
        length = 420 * (1 - (i / 17) ** 2) * rng.uniform(0.75, 1.05)
        angle = np.radians(90 - side * rng.uniform(38, 66))
        tip = root + np.array([np.cos(angle), -np.sin(angle)]) * length
        twigs.append((root, tip))
    line(canvas, np.array([512., 1020.]), np.array([512., 180.]), 6, (.20, .15, .10))
    for root, tip in twigs:
        line(canvas, root, tip, 3.5, (.22, .17, .11))
    spots = [(r + (t - r) * k + rng.normal(0, 26, 2)) for r, t in twigs for k in np.linspace(.08, 1.04, 26)]
    spots += [np.array([512 + rng.normal(0, 60), rng.uniform(90, 420)]) for _ in range(90)]
    rng.shuffle(spots)
    for i, spot in enumerate(spots):
        s, a = leaves[rng.integers(len(leaves))]
        depth = 0.55 + 0.6 * i / len(spots)
        # The scanned leaves are bluish; warm them towards sunlit foliage.
        tint = np.array([1.12, 1.04, 0.62]) * depth * rng.uniform(0.85, 1.12)
        stamp(canvas, s, a, spot, rng.uniform(0, 360), rng.uniform(.36, .56), tint)
    finish_card(canvas, "broadleaf")


def pine_card(_):
    rng = np.random.default_rng(9)
    canvas = np.zeros((1024, 1024, 4), np.float32)
    twigs = [(np.array([512., 1015.]), np.array([512., 60.]))]
    for i in range(24):
        root = np.array([512., 990. - i * 38])
        side = -1 if i % 2 else 1
        length = 430 * (1 - (i / 26) ** 1.5) * rng.uniform(.8, 1)
        angle = np.radians(90 - side * rng.uniform(42, 58))
        twigs.append((root, root + np.array([np.cos(angle), -np.sin(angle)]) * length))
    colors = np.array([[.05, .10, .055], [.09, .17, .08], [.14, .25, .11], [.22, .34, .15]])
    for layer in range(3):
        for root, tip in twigs:
            axis = tip - root
            length = np.hypot(*axis)
            along = axis / max(length, 1)
            if layer == 0:
                line(canvas, root, tip, 5, (.19, .13, .08))
            for t in np.arange(0.02, 1, 5.0 / max(length, 5)):
                for side in (-1, 1):
                    a = np.radians(rng.uniform(28, 62)) * side
                    d = np.array([along[0] * np.cos(a) - along[1] * np.sin(a), along[0] * np.sin(a) + along[1] * np.cos(a)])
                    p = root + axis * t
                    c = colors[min(layer + rng.integers(0, 2), 3)] * rng.uniform(.8, 1.2)
                    line(canvas, p, p + d * rng.uniform(26, 46), 1.6, c)
    finish_card(canvas, "pine")


def finish_card(canvas, name):
    rgb, alpha = canvas[..., :3], canvas[..., 3]
    small = Image.fromarray((np.clip(np.dstack([bleed(rgb, alpha), alpha]), 0, 1) * 255).astype(np.uint8), "RGBA")
    small.resize((512, 512), Image.BOX).save(ROOT / f"textures/foliage/{name}.png", optimize=True)


def grass_card(_):
    """Four scanned tufts side by side: green ones that the shader tints per biome."""
    atlas = load(SOURCE / "mod/grass_medium_01/textures/grass_medium_01_diff_1k.jpg")
    tufts = [s for s in cut_out(atlas[745:1012], low=.075, high=.16, smallest=3500) if s[0].shape[1] < 330]
    tufts.sort(key=lambda s: -s[0].shape[1])
    canvas = np.zeros((256, 1024, 4), np.float32)
    for i in range(4):
        s, a = tufts[i % len(tufts)]
        image = Image.fromarray((np.dstack([s, a]) * 255).astype(np.uint8), "RGBA").resize((250, 236), Image.LANCZOS)
        canvas[18:254, i * 256 + 3:i * 256 + 253] = np.asarray(image, np.float32) / 255
    rgb, alpha = canvas[..., :3], np.clip(canvas[..., 3] * 1.35, 0, 1)
    rgb = bleed(rgb, alpha)
    luma = rgb.mean(-1, keepdims=True)
    save(np.dstack([(luma * .65 + rgb * .35) / max(luma.mean(), .01) * .5, alpha]), ROOT / "textures/foliage/grass.png", optimize=True)


# --- Trees ---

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


def broadleaf(job):
    seed, flat = job
    t, name = TreeMesh(seed), ("savanna" if flat else "broadleaf") + f"_{seed % 10}"
    r = t.rng
    height = r.uniform(3.6, 4.6) if flat else r.uniform(5.5, 7.5)
    trunk = [np.zeros(3) - [0, .4, 0]]
    lean = r.normal(0, .12 if flat else .05, 3) * [1, 0, 1]
    for i in range(1, 9):
        trunk.append(np.array([0, height * i / 8, 0]) + lean * i + r.normal(0, .05, 3) * [1, 0, 1])
    radius = .24 if flat else .30
    t.tube(trunk, radius * np.array([1.75, 1.12, 1, .92, .85, .76, .66, .55, .4]), 10)
    count = 9 if flat else 13
    tips = []
    for i in range(count):
        level = r.uniform(.72, 1) if flat else r.uniform(.42, 1)
        start = trunk[int(level * 8)]
        a = i * 2.4 + r.normal(0, .3)
        rise = r.uniform(.25, .55) if flat else r.uniform(.35, .95) + (level - .5)
        length = r.uniform(2.1, 3.1) if flat else r.uniform(2.2, 3.4) * (1.25 - .5 * level)
        points = t.branch(start, [np.cos(a), rise, np.sin(a)], length, .105, .12)
        tips += [points[3], points[4], points[5], points[6]]
        for k in (2, 4):
            b = a + r.choice([-1, 1]) * r.uniform(.5, 1.1)
            twig = t.branch(points[k], [np.cos(b), rise * .8, np.sin(b)], length * .55, .05, .15, 4)
            tips += [twig[2], twig[4]]
    if not flat:
        tips += [trunk[8] + r.normal(0, .5, 3) for _ in range(6)]
    tips = np.array(tips)
    center = tips.mean(0) - [0, .6, 0]
    for tip in tips:
        out = tip - center
        out = out / (np.linalg.norm(out) + .01) + r.normal(0, .45, 3) + (np.array([0, .1, 0]) if flat else 0)
        t.card(tip - out * .3, out, r.uniform(1.25, 1.8), center)
    return name, t.save(ROOT / f"models/trees/{name}.glb", "bark_broadleaf", "leaf_broadleaf")


def pine(seed):
    t, name = TreeMesh(seed), f"pine_{seed % 10}"
    r = t.rng
    height = r.uniform(9.5, 14)
    trunk = [np.array([r.normal(0, .02) * i, -.4 + (height + .4) * i / 9, r.normal(0, .02) * i]) for i in range(10)]
    t.tube(trunk, np.linspace(.27, .03, 10) * np.array([1.5] + [1] * 9), 9)
    y, a = height * r.uniform(.12, .2), 0.0
    while y < height * .98:
        k = 1 - y / height
        for _ in range(5 if k > .3 else 4):
            a += 2 * np.pi / 4.6 + r.normal(0, .2)
            length = (0.35 + 2.7 * k ** .8) * r.uniform(.8, 1.1)
            d = np.array([np.cos(a), -.22 + .55 * (1 - k), np.sin(a)])
            start = np.array([0, y + r.normal(0, .08), 0])
            if k > .25:
                t.branch(start, d, length * .8, .035, .02, 3)
            t.card(start + d * length * .08, d, length * 1.05, np.array([0, y - 1.0, 0]))
        y += .30 + .32 * k
    t.card(np.array([0, height - .9, 0]), [0, 1, 0], 1.3, np.array([0, height - 2, 0]))
    return name, t.save(ROOT / f"models/trees/{name}.glb", "bark_pine", "leaf_pine")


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


def run(job):
    return job[0](job[1])


if __name__ == "__main__":
    lumas = {"grass": .27, "forest": .22, "dirt": .27, "rock": .36, "sand": .55, "snow": .82, "savanna": .36, "gravel": .36}
    jobs = [(material, (f"terrain/{k}", v, lumas[k])) for k, v in TERRAIN.items()]
    jobs += [(material, (k, v, None)) for k, v in OTHER.items()]
    jobs += [(f, 0) for f in (broadleaf_card, pine_card, grass_card)]
    jobs += [(broadleaf, (s, False)) for s in (11, 12, 13)] + [(broadleaf, (s, True)) for s in (21, 22)]
    jobs += [(berry_bush, s) for s in (51, 52)] + [(crystals, s) for s in (61, 62)]
    jobs += [(pine, s) for s in (31, 32, 33)] + [(cactus, s) for s in (41, 42)]
    with ProcessPoolExecutor(8) as pool:
        for result in pool.map(run, jobs):
            if result:
                print(*result, "triangles")
