"""Grows the game's trees and paints their foliage cards from photographed twigs and leaves.

Run: python tools/build_trees.py <folder with the Poly Haven downloads> [names...]
Names pick single jobs, such as `oak_card` or `broadleaf_1`. See CREDITS.md for the sources.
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
UP = np.array([0., 1., 0.])


def unit(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v) + 1e-9)


# --- Foliage cards -----------------------------------------------------------

class Card:
    """A 1024 pixel picture of one leafy branch, stem at the bottom centre, with its normals."""
    SIZE = 1024

    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.color = np.zeros((self.SIZE, self.SIZE, 4), np.float32)
        self.normal = np.full((self.SIZE, self.SIZE, 3), (.5, .5, 1), np.float32)

    def stamp(self, sprite, at, angle, scale, tint=(1, 1, 1), lean=(0, 0), pivot=(.5, 1.)):
        """Places a sprite so its pivot sits at `at`; `angle` 0 points up, positive turns right."""
        image = Image.fromarray((np.clip(sprite, 0, 1) * 255).astype(np.uint8), "RGBA")
        w, h = max(3, int(sprite.shape[1] * scale)), max(3, int(sprite.shape[0] * scale))
        image = image.resize((w, h), Image.LANCZOS)
        reach = int(np.hypot(w, h)) + 2
        frame = Image.new("RGBA", (reach * 2, reach * 2))
        frame.paste(image, (int(reach - w * pivot[0]), int(reach - h * pivot[1])))
        part = np.asarray(frame.rotate(-angle, Image.BICUBIC), np.float32) / 255
        x, y = int(at[0]) - reach, int(at[1]) - reach
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + reach * 2, self.SIZE), min(y + reach * 2, self.SIZE)
        if x1 <= x0 or y1 <= y0:
            return
        part = part[y0 - y:y1 - y, x0 - x:x1 - x]
        a = np.clip(part[..., 3:] * 1.3 - .15, 0, 1)
        region = self.color[y0:y1, x0:x1]
        region[..., :3] = region[..., :3] * (1 - a) + part[..., :3] * np.asarray(tint, np.float32) * a
        region[..., 3:] = np.maximum(region[..., 3:], a)
        n = unit([lean[0], lean[1], 1.]) * .5 + .5
        shape = self.normal[y0:y1, x0:x1]
        shape[...] = shape * (1 - a) + n.astype(np.float32) * a

    def line(self, a, b, width, color):
        a, b = np.asarray(a, float), np.asarray(b, float)
        for t in np.linspace(0, 1, int(np.hypot(*(b - a))) + 2):
            x, y = a + (b - a) * t
            r = max(width * (1 - .6 * t), 1.2)
            x0, x1, y0, y1 = int(x - r), int(x + r) + 1, int(y - r), int(y + r) + 1
            if 0 <= x0 and 0 <= y0 and x1 < self.SIZE and y1 < self.SIZE:
                self.color[y0:y1, x0:x1] = (*color, 1)

    def save(self, name, size=512):
        rgb, alpha = self.color[..., :3], self.color[..., 3]
        # Leaf colour is spread into the empty parts so that small mipmaps get no dark fringe.
        nearest = ndi.distance_transform_edt(alpha < .5, return_distances=False, return_indices=True)
        rgb = np.where(alpha[..., None] < .5, rgb[tuple(nearest)], rgb)
        folder = ROOT / "textures/foliage"
        out = Image.fromarray((np.clip(np.dstack([rgb, alpha]), 0, 1) * 255).astype(np.uint8), "RGBA")
        out.resize((size, size), Image.BOX).save(folder / f"{name}.png", optimize=True)
        out = Image.fromarray((np.clip(self.normal, 0, 1) * 255).astype(np.uint8))
        out.resize((size, size), Image.BOX).save(folder / f"{name}_normal.png", optimize=True)
        return f"{name} covers {np.mean(alpha > .4):.0%}"


def sprites(name, boxes, alpha=None):
    """Cuts sprites out of a 2048 pixel scan. Boxes are in the scan's pixels."""
    color = np.asarray(Image.open(SOURCE / "twig" / f"{name}_diff.jpg").convert("RGB"), np.float32) / 255
    mask = Image.open(SOURCE / "twig" / f"{alpha or name}_alpha.png")
    mask = np.asarray(mask, np.float32)
    mask = mask[..., 0] if mask.ndim == 3 else mask
    mask = mask / max(mask.max(), 1)
    result = []
    for x0, y0, x1, y1 in boxes:
        part = mask[y0:y1, x0:x1]
        labels, count = ndi.label(part > .5)
        if count > 1:  # Only the largest shape in the box is the wanted sprite.
            keep = 1 + np.argmax(ndi.sum(part > .5, labels, range(1, count + 1)))
            part = part * (ndi.binary_dilation(labels == keep, iterations=2))
        ys, xs = np.nonzero(part > .3)
        area = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        result.append(np.dstack([color[y0:y1, x0:x1][area], part[area]]))
    return result


def recolor(sprite, luma, tint):
    """Evens out exposure between scans, keeping the detail."""
    solid = sprite[..., 3] > .5
    middle = sprite[..., :3][solid].mean()
    out = sprite.copy()
    out[..., :3] = sprite[..., :3] * luma / middle * np.asarray(tint)
    return out


FIR = [(390, 90, 860, 640), (1330, 70, 1930, 760), (1090, 190, 1215, 470), (620, 810, 1320, 1595), (1290, 920, 1960, 1710), (1000, 515, 1290, 815)]
PINE = [(50, 60, 460, 910), (1350, 630, 1930, 1060)]
ISLAND = [(20, 30, 330, 830), (320, 30, 690, 810), (700, 30, 980, 770), (990, 60, 1330, 740), (1400, 30, 1680, 860),
          (20, 1270, 340, 1980), (420, 1170, 740, 1990)]


def needle_card(name, seed, twigs, luma, tint, scale, count, open_angle):
    """A flat bough: a stem with side shoots that get shorter towards the tip."""
    card = Card(seed)
    r = card.rng
    twigs = [recolor(t, luma, tint) for t in twigs]
    card.line((512, 1023), (512, 160), 9, (.20, .15, .11))
    shoots = []
    for i in range(count):
        t = i / count
        side = -1 if i % 2 else 1
        root = np.array([512., 985 - t * 800])
        length = (430 * (1 - t) ** .7 + 60) * r.uniform(.85, 1.08) * min(1, .55 + t * 3)
        angle = side * r.uniform(*open_angle) * (1 - .35 * t)
        shoots.append((root, angle, length))
    for layer in range(2):
        for root, angle, length in shoots:
            d = np.array([np.sin(np.radians(angle)), -np.cos(np.radians(angle))])
            if layer == 0:
                card.line(root, root + d * length * .8, 5, (.21, .16, .11))
            steps = max(1, int(length / 105))
            for k in range(steps + 1):
                at = root + d * length * (k / (steps + 1)) * .92
                size = scale * r.uniform(.85, 1.15)
                shade = (.62 if layer == 0 else 1) * r.uniform(.85, 1.15)
                card.stamp(twigs[r.integers(len(twigs))], at, angle + r.normal(0, 16) + (r.choice([-34, 34]) if layer == 0 else 0),
                           size, np.array([1, 1, 1]) * shade, r.normal(0, .35, 2))
    for k in range(3):
        card.stamp(twigs[r.integers(len(twigs))], (512, 380 - k * 90), r.normal(0, 8), scale * 1.1, (1, 1, 1), r.normal(0, .3, 2))
    return card.save(name)


def fir_card(_):
    shapes = [s for i, s in enumerate(sprites("fir_tree_01", FIR)) if i not in (2, 5)]
    return needle_card("fir", 5, shapes, .20, (.92, 1.05, .80), .36, 20, (42, 60))


def pine_card(_):
    upright, lying = sprites("pine_tree_01", PINE)
    lying = np.rot90(lying)  # Its stem is on the left; turn it to the bottom.
    return needle_card("pine", 6, [upright, lying], .20, (.95, 1.06, .72), .34, 15, (30, 62))


def leaf_card(name, seed, leaves, luma, tint, scale, twig_count, spread):
    """A spray of single leaves that sit in turn on both sides of thin twigs."""
    card = Card(seed)
    r = card.rng
    leaves = [recolor(s, luma, tint) for s in leaves]
    twigs = [(np.array([512., 1020.]), 0., 900.)]
    for i in range(twig_count):
        t = i / twig_count
        side = -1 if i % 2 else 1
        twigs.append((np.array([512 + r.normal(0, 6), 930 - t * 720]), side * r.uniform(*spread) * (1 - .3 * t),
                      480 * (1 - t) ** .55 * r.uniform(.75, 1.05) + 40))
    places = []
    for root, angle, length in twigs:
        bend, at, step = r.normal(0, 7), root.copy(), 34
        for k in range(int(length / step)):
            angle += bend * .5
            d = np.array([np.sin(np.radians(angle)), -np.cos(np.radians(angle))])
            card.line(at, at + d * step, 3.2 - 1.8 * k * step / length, (.23, .18, .12))
            at = at + d * step
            if length > 800 and k * step < 170:
                continue
            places.append((at.copy(), angle + (1 if k % 2 else -1) * r.uniform(28, 74), k))
            if r.random() < .55:
                places.append((at.copy(), angle + r.normal(0, 50), k))
        places.append((at.copy(), angle, 99))
    r.shuffle(places)
    for i, (at, angle, _) in enumerate(places):
        depth = .58 + .52 * i / len(places)
        warm = 1 + r.normal(0, .06)
        card.stamp(leaves[r.integers(len(leaves))], at, angle, scale * r.uniform(.75, 1.15),
                   np.array([warm, 1, 1 / warm]) * depth * r.uniform(.88, 1.12), r.normal(0, .55, 2))
    return card.save(name)


def oak_card(_):
    leaves = [s[:int(s.shape[0])] for s in sprites("island_leaf", ISLAND, "island_tree_01")]
    return leaf_card("broadleaf", 14, leaves, .24, (.92, 1.05, .62), .155, 17, (38, 68))


def birch_card(_):
    leaves = [s for s in sprites("island_leaf", ISLAND, "island_tree_01")]
    # Shorter, rounder and lighter than oak.
    leaves = [np.asarray(Image.fromarray((np.clip(s, 0, 1) * 255).astype(np.uint8), "RGBA").resize((int(s.shape[1] * 1.15), int(s.shape[0] * .62)), Image.LANCZOS), np.float32) / 255 for s in leaves]
    return leaf_card("birch", 15, leaves, .30, (1.0, 1.08, .55), .125, 19, (30, 60))


def acacia_card(_):
    long, small, wide = sprites("jacaranda_tree", [(200, 40, 1830, 970), (0, 640, 840, 1440), (400, 1190, 2048, 2048)])
    fronds = [np.rot90(long), np.rot90(small), np.rot90(wide, -1)]
    card = Card(16)
    r = card.rng
    fronds = [recolor(f, .26, (1.02, 1.04, .62)) for f in fronds]
    card.line((512, 1023), (512, 300), 8, (.24, .19, .13))
    order = list(range(26))
    r.shuffle(order)
    for n, i in enumerate(order):
        t = i / 26
        side = -1 if i % 2 else 1
        card.stamp(fronds[r.integers(3)], (512, 960 - t * 640), side * r.uniform(28, 82) * (1 - .45 * t), r.uniform(.21, .30),
                   np.ones(3) * (.62 + .45 * n / 26), r.normal(0, .45, 2))
    return card.save("acacia")


def palm_card(_):
    """One long frond with pointed, ribbed leaflets."""
    card = Card(17)
    r = card.rng
    card.line((512, 1023), (512, 40), 11, (.36, .33, .16))
    blade = np.zeros((420, 46, 4), np.float32)
    ys, xs = np.mgrid[0:420, 0:46]
    half = 10 * np.clip(ys / 420, 0, 1) ** .75 * (1 - np.clip((ys - 330) / 90, 0, 1) ** 2 * .6) + .8
    blade[..., 3] = (np.abs(xs - 23) < half).astype(np.float32)
    ridge = 1 - .45 * np.exp(-((xs - 23) / 2.) ** 2) + .10 * np.sin(xs * 1.9)
    blade[..., :3] = ridge[..., None] * np.array([.30, .37, .13])
    for i in range(58):
        t = i / 58
        for side in (-1, 1):
            size = (.55 + .75 * np.sin(np.pi * min(t * 1.1 + .12, 1))) * r.uniform(.88, 1.08)
            card.stamp(blade, (512, 940 - t * 890), side * (72 - 42 * t + r.normal(0, 4)), size * .92,
                       np.ones(3) * r.uniform(.72, 1.12), (side * .5, r.normal(0, .2)))
    return card.save("palm")


# --- Trees -------------------------------------------------------------------

class Tree:
    def __init__(self, seed):
        self.rng = np.random.default_rng(seed)
        self.wood, self.cards = [], []

    def tube(self, points, radii, sides, flare=0.):
        """`flare` spreads the foot of a trunk into buttress roots."""
        points, radii = np.asarray(points, float), np.asarray(radii, float)
        tangents = np.gradient(points, axis=0)
        tangents /= np.linalg.norm(tangents, axis=1, keepdims=True)
        across = np.cross(tangents, [.31, .11, .94])
        across /= np.linalg.norm(across, axis=1, keepdims=True)
        up = np.cross(tangents, across)
        angle = np.linspace(0, 2 * np.pi, sides + 1)
        out = across[:, None] * np.cos(angle)[None, :, None] + up[:, None] * np.sin(angle)[None, :, None]
        reach = np.repeat(radii[:, None], sides + 1, 1)
        if flare:
            lobes, turn = self.rng.integers(4, 7), self.rng.uniform(0, 6)
            foot = np.exp(-np.maximum(points[:, 1], 0) / .42)[:, None]
            ribs = np.maximum(np.cos(angle * lobes + turn), 0)[None] ** 1.5 + .22 * np.cos(angle * 2 + turn)[None]
            reach = reach * (1 + flare * foot * (.35 + ribs))
            reach = reach * (1 + .055 * np.cos(angle * lobes + turn + points[:, 1:2] * .5))
        normals = out
        positions = points[:, None] + out * reach[..., None]
        if flare:
            du = np.gradient(positions, axis=1)
            du[:, 0] = du[:, -1] = positions[:, 1] - positions[:, -2]
            normals = np.cross(np.gradient(positions, axis=0), du)
            normals /= np.linalg.norm(normals, axis=2, keepdims=True) + 1e-9
            normals *= np.sign((normals * out).sum(2, keepdims=True))
        run = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
        around = max(1, round(radii[min(2, len(radii) - 1)] * 4.5))
        uv = np.stack(np.broadcast_arrays(angle[None] / (2 * np.pi) * around, run[:, None] / 1.5), -1)
        rows, cols = len(points), sides + 1
        i = (np.arange(rows - 1)[:, None] * cols + np.arange(sides)[None]).reshape(-1)
        faces = np.concatenate([np.stack([i, i + cols, i + 1], 1), np.stack([i + 1, i + cols, i + cols + 1], 1)])
        self.wood.append((positions.reshape(-1, 3), normals.reshape(-1, 3), uv.reshape(-1, 2), faces))

    def path(self, start, direction, length, steps, wander, lift=0.):
        """A line that wanders a little and turns up (lift > 0) or droops as it grows."""
        points, d = [np.array(start, float)], unit(direction)
        for _ in range(steps):
            d = unit(d + self.rng.normal(0, wander, 3) + UP * lift)
            points.append(points[-1] + d * length / steps)
        return np.array(points)

    def branch(self, start, direction, length, radius, steps=5, wander=.1, lift=.05, tip=.3):
        points = self.path(start, direction, length, steps, wander, lift)
        self.tube(points, np.linspace(radius, radius * tip, steps + 1), 3 if radius < .035 else (5 if radius < .09 else 7))
        return points

    def card(self, base, direction, size, crown, width=1., droop=.0, crossed=True, face=None):
        """A leafy branch: a quad bent in the middle, optionally with a second one across it."""
        d = unit(direction)
        side = unit(np.cross(d, face if face is not None else self.rng.normal(0, 1, 3)))
        for s in ((side, unit(np.cross(d, side))) if crossed else (side,)):
            half = s * size * width / 2
            middle, end = base + d * size * .5, base + d * size - UP * droop * size
            corners = np.array([base - half, base + half, middle - half, middle + half, end - half, end + half])
            flat = unit(np.cross(half, d))
            out = corners - crown
            out /= np.linalg.norm(out, axis=1, keepdims=True) + 1e-6
            flat = flat * np.sign(flat @ (out.mean(0) + UP * .4) + 1e-6)
            normal = out * .62 + flat * .38 + UP * .22
            normal /= np.linalg.norm(normal, axis=1, keepdims=True)
            uv = np.array([[0, 1], [1, 1], [0, .5], [1, .5], [0, 0], [1, 0]], float)
            self.cards.append((corners, normal, uv, np.array([[0, 1, 3], [0, 3, 2], [2, 3, 5], [2, 5, 4]])))

    def save(self, name, bark, leaf):
        out, primitives = Glb(), []
        top = max(p[0][:, 1].max() for p in self.wood + self.cards)
        for material, parts in ((bark, self.wood), (leaf, self.cards)):
            if not parts:
                continue
            offsets = np.cumsum([0] + [len(p[0]) for p in parts[:-1]])
            pos, nor, uv = (np.concatenate([p[k] for p in parts]) for k in range(3))
            sway = np.clip(pos[:, 1] / top, 0, 1) ** 2
            shade, flutter = np.ones(len(pos)), np.zeros(len(pos))
            if material == leaf:
                # The inside of the crown is shaded by the outside.
                middle = pos.mean(0)
                spread = np.linalg.norm((pos - middle) / (pos.std(0) + .01), axis=1)
                shade = np.clip(.40 + .33 * spread, .40, 1) * np.clip(.78 + .28 * (pos[:, 1] - middle[1]) / (pos[:, 1].std() + .1), .62, 1)
                flutter = 1 - uv[:, 1]
            colors = np.stack([shade, sway, flutter, np.ones(len(pos))], 1)
            faces = np.concatenate([p[3] + o for p, o in zip(parts, offsets)])
            primitives.append(out.primitive(out.material(material), pos, nor, faces, uv, colors))
        out.node(True, name="Tree", mesh=out.mesh("Tree", primitives))
        out.save(ROOT / f"models/trees/{name}.glb")
        wood, leaves = (sum(len(p[3]) for p in x) for x in (self.wood, self.cards))
        return f"{name}: {top:.1f} m, wood {wood}, leaves {leaves} triangles"

    def turn(self, around, tilt):
        """A direction leaning `tilt` radians away from straight up."""
        return np.array([np.cos(around) * np.sin(tilt), np.cos(tilt), np.sin(around) * np.sin(tilt)])


def broad_crown(t, trunk, girth, limbs, reach, leaf_size, leafy=True, tilt=(.45, 1.15), first=.34, lift=.07, density=1.):
    """Limbs, side branches and leafy sprays for oaks, birches and dead trees."""
    r, height = t.rng, trunk[-1][1]
    ends, tips = [], []
    for i in range(limbs):
        level = first + (1 - first) * (i / max(limbs - 1, 1)) ** .85
        k = min(int(level * (len(trunk) - 1)), len(trunk) - 1)
        lean = tilt[1] + (tilt[0] - tilt[1]) * level + r.normal(0, .10)
        length = reach * (1.12 - .55 * max(level - .35, 0)) * r.uniform(.82, 1.12)
        thick = girth * (.50 - .26 * level) * r.uniform(.85, 1.1)
        limb = t.branch(trunk[k], t.turn(i * 2.4 + r.normal(0, .25), lean), length, thick, 7, .13, lift)
        for j in range(2, 8):
            for side in (-1, 1):
                if r.random() > (.86 if j > 3 else .55):
                    continue
                along = unit(limb[min(j, 7)] - limb[j - 1])
                out = unit(np.cross(along, UP)) * side
                sub = t.branch(limb[j], along * .55 + out * r.uniform(.55, .95) + UP * r.uniform(-.05, .4),
                               length * r.uniform(.26, .42), thick * .32, 4, .16, .05)
                ends.append((sub, along))
        tips.append(limb)
    if not leafy:
        return
    crown = np.mean([p[0][-1] for p in ends], 0) - UP * height * .06
    for points, _ in ends:
        for k in (1, 2, 3, 4, 4):
            if r.random() > density:
                continue
            along = unit(points[min(k, 4)] - points[k - 1])
            d = along + r.normal(0, .55, 3) + UP * .12
            t.card(points[k] - along * .12, d, leaf_size * r.uniform(.82, 1.18), crown, droop=r.uniform(0, .16))
    for limb in tips:
        for k in (6, 7, 7):
            t.card(limb[k], unit(limb[k] - limb[k - 1]) + r.normal(0, .45, 3), leaf_size * r.uniform(.9, 1.2), crown, droop=.08)


def trunk_line(r, height, lean, steps=12, wander=.05):
    drift, points = np.zeros(3), [np.array([0, -.5, 0]), np.array([0, -.05, 0])]
    slope = r.normal(0, lean, 3) * [1, 0, 1]
    for i in range(1, steps + 1):
        drift += (slope + r.normal(0, wander, 3) * [1, 0, 1]) * height / steps
        points.append(np.array([0, height * i / steps, 0]) + drift)
    return points


def oak(name, seed, height, girth, limbs, reach, size=1.75):
    t = Tree(seed)
    trunk = trunk_line(t.rng, height * .80, .05)
    radii = girth * np.concatenate([[1.05, 1.0], np.linspace(.92, .24, 12)])
    fine = np.interp(np.linspace(0, 1, 27), np.linspace(0, 1, 14), radii)
    line = np.stack([np.interp(np.linspace(0, 1, 27), np.linspace(0, 1, 14), np.array(trunk)[:, k]) for k in range(3)], 1)
    t.tube(line, fine, 14, 1.25)
    broad_crown(t, trunk, girth, limbs, reach, size)
    return t.save(name, "bark_broadleaf", "leaf_broadleaf")


def birch(name, seed):
    t = Tree(seed)
    r = t.rng
    height, girth = r.uniform(10.5, 13), .16
    trunk = trunk_line(r, height, .05, 14, .035)
    t.tube(trunk, girth * np.concatenate([[1.1, 1.05], np.linspace(.95, .16, 14)]), 10, .5)
    broad_crown(t, trunk, girth * .8, 17, 2.7, 1.25, tilt=(.35, .95), first=.30, lift=-.015, density=.85)
    return t.save(name, "bark_birch", "leaf_birch")


def dead(name, seed):
    t = Tree(seed)
    r = t.rng
    height, girth = r.uniform(6.5, 9), r.uniform(.26, .34)
    trunk = trunk_line(r, height, .10, 12, .09)
    t.tube(trunk, girth * np.concatenate([[1.1, 1.05], np.linspace(.95, .13, 12)]), 12, 1.3)
    broad_crown(t, trunk, girth * .9, 7, 2.9, 0, leafy=False, tilt=(.5, 1.2), first=.38, lift=.09)
    return t.save(name, "bark_dead", "none")


def fir(name, seed):
    """A dense cone. Boughs come in rings and sag more the lower they are."""
    t = Tree(seed)
    r = t.rng
    height = r.uniform(13, 18)
    trunk = trunk_line(r, height, .008, 12, .01)
    t.tube(trunk, np.concatenate([[.30, .28], np.linspace(.26, .02, 12)]), 10, .7)
    y, around = height * r.uniform(.06, .12), 0.
    while y < height * .97:
        k = 1 - y / height
        length = (.35 + 3.1 * k ** .82) * r.uniform(.9, 1.06)
        count = 7 if k > .55 else (6 if k > .25 else 4)
        for _ in range(count):
            around += 2 * np.pi / count + r.normal(0, .16)
            d = unit([np.cos(around), .34 - .62 * k + r.normal(0, .06), np.sin(around)])
            base, own = np.array([trunk[-1][0] * (1 - k), y + r.normal(0, .10), trunk[-1][2] * (1 - k)]), length * r.uniform(.84, 1.1)
            if k > .2:
                t.branch(base, d, own * .7, .02 + .02 * k, 2, .02, -.02)
            t.card(base + d * own * .06, d, own, np.array([0, y - 1.2, 0]), .86, -.06 + .16 * k, False, UP + r.normal(0, .22, 3))
            if k > .3:
                t.card(base + d * own * .30, unit(d - UP * .12), own * .66, np.array([0, y - 1.2, 0]), .9, .14, False, UP + r.normal(0, .5, 3))
        y += .24 + .34 * k
        around += .5
    for a in (0, 1.57):
        t.card(np.array([trunk[-1][0], height - .9, trunk[-1][2]]), UP, 1.15, np.array([0, height - 2, 0]), .5, 0, False, np.array([np.cos(a), 0, np.sin(a)]))
    return t.save(name, "bark_pine", "leaf_fir")


def scots_pine(name, seed):
    """A tall bare trunk with clouds of needles near the top."""
    t = Tree(seed)
    r = t.rng
    height = r.uniform(14, 18)
    trunk = trunk_line(r, height, .035, 14, .025)
    t.tube(trunk, np.concatenate([[.31, .29], np.linspace(.27, .06, 14)]), 11, .8)
    for i in range(3):  # Broken stubs of lost branches.
        y = height * r.uniform(.2, .45)
        t.branch(np.array([0, y, 0]) + np.array(trunk[2 + int(y / height * 14)]) * [1, 0, 1], t.turn(r.uniform(0, 6), 1.4), r.uniform(.3, .8), .035, 2, .1, 0)
    for i in range(17):
        level = .50 + .50 * i / 16
        k = min(2 + int(level * 13.99), 15)
        length = (3.3 - 2.1 * (level - .5) * 2) * r.uniform(.8, 1.12)
        limb = t.branch(trunk[k], t.turn(i * 2.4 + r.normal(0, .3), 1.35 - .75 * (level - .5) * 2), length, .085 - .05 * level, 5, .12, .10)
        crown = limb[3] - UP * .9
        for j in (2, 3, 3, 4, 4, 5, 5, 5):
            d = unit(limb[j] - limb[j - 1]) * .7 + r.normal(0, .55, 3) + UP * .35
            t.card(limb[j], d, r.uniform(1.15, 1.6), crown, .95, .04)
    return t.save(name, "bark_redpine", "leaf_pine")


def acacia(name, seed):
    """Forks low and spreads into flat tiers."""
    t = Tree(seed)
    r = t.rng
    fork = r.uniform(1.6, 2.5)
    base = [np.array([0, -.5, 0]), np.zeros(3), np.array([r.normal(0, .06), fork * .5, r.normal(0, .06)]), np.array([r.normal(0, .15), fork, r.normal(0, .15)])]
    t.tube(base, [.33, .30, .25, .22], 11, .8)
    top, cards = r.uniform(5.6, 7.2), []
    for i in range(7):
        limb = t.branch(base[-1], t.turn(i * 2.4 + r.normal(0, .25), r.uniform(.45, 1.12)), (top - fork) * 1.42, .15, 7, .12, .03, .35)
        for j in range(3, 8):
            for side in (-1, 1):
                along = unit(limb[min(j, 7)] - limb[j - 1])
                flat = along * [1, .15, 1] + np.cross(along, UP) * side * r.uniform(.5, 1.1)
                sub = t.branch(limb[j], flat, r.uniform(1.0, 1.9), .045, 4, .12, .02)
                cards += [sub[1], sub[2], sub[3], sub[4], sub[4]]
    cards = np.array(cards)
    for p in cards:
        out = unit((p - cards.mean(0)) * [1, 0, 1]) * .8 + r.normal(0, .55, 3) * [1, .25, 1] + UP * .14
        t.card(p, out, r.uniform(1.15, 1.6), cards.mean(0) - UP * 1.6, 1., .06, False, UP + r.normal(0, .35, 3))
    return t.save(name, "bark_acacia", "leaf_acacia")


def palm(name, seed):
    t = Tree(seed)
    r = t.rng
    height, lean = r.uniform(6.5, 9), r.uniform(.6, 1.9)
    a = r.uniform(0, 6.28)
    s = np.linspace(0, 1, 22)
    line = np.stack([np.cos(a) * lean * s ** 1.8, height * s - .4 * (1 - s) ** 6, np.sin(a) * lean * s ** 1.8], 1)
    t.tube(line, (.17 - .05 * s + .13 * np.exp(-s * 16)) * (1 + .07 * (np.arange(22) % 2)), 10)
    head = line[-1]
    for i in range(22):
        tilt = .45 + 1.15 * (i / 21) + r.normal(0, .07)
        d = t.turn(i * 2.4 + r.normal(0, .15), tilt)
        size = r.uniform(2.7, 3.3)
        t.card(head, d, size, head - UP * 1.5, .42, .22 + .30 * i / 21, False, UP)
    return t.save(name, "bark_palm", "leaf_palm")


JOBS = {
    "oak_card": (oak_card, None), "birch_card": (birch_card, None), "fir_card": (fir_card, None),
    "pine_card": (pine_card, None), "acacia_card": (acacia_card, None), "palm_card": (palm_card, None),
    "broadleaf_1": (oak, "broadleaf_1", 11, 11.5, .36, 14, 5.2), "broadleaf_2": (oak, "broadleaf_2", 12, 13.0, .42, 16, 5.8),
    "broadleaf_3": (oak, "broadleaf_3", 13, 10, .33, 13, 4.9), "ancient_1": (oak, "ancient_1", 14, 21, 1.15, 19, 8.4, 2.5),
    "birch_1": (birch, "birch_1", 71), "birch_2": (birch, "birch_2", 72),
    "fir_1": (fir, "fir_1", 31), "fir_2": (fir, "fir_2", 32), "fir_3": (fir, "fir_3", 33),
    "pine_1": (scots_pine, "pine_1", 34), "pine_2": (scots_pine, "pine_2", 35), "pine_3": (scots_pine, "pine_3", 36),
    "savanna_1": (acacia, "savanna_1", 21), "savanna_2": (acacia, "savanna_2", 22),
    "palm_1": (palm, "palm_1", 41), "palm_2": (palm, "palm_2", 42), "dead_1": (dead, "dead_1", 81), "dead_2": (dead, "dead_2", 82)}


def run(name):
    job = JOBS[name]
    return job[0](*job[1:])


if __name__ == "__main__":
    with ProcessPoolExecutor(10) as pool:
        for line in pool.map(run, sys.argv[2:] or JOBS):
            print(line)
