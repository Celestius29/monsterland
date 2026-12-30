"""Models everything that can be eaten: ingredients, the plants they grow on, and dishes.

Run: python tools/build_food.py [names]
Writes assets/models/food/*.glb. Ingredients and dishes are life-size and stand on y = 0.
Plants stand with their foot at the origin. All colour is in the vertices.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_items import V, rot
from glb import Glb

OUT = Path(__file__).resolve().parent.parent / "assets/models/food"
TAU = 2 * np.pi
MADE = {}
rgb = lambda *c: np.array(c, float) ** 2.2
mix = lambda a, b, t: np.asarray(a) * (1 - np.asarray(t)[..., None]) + np.asarray(b) * np.asarray(t)[..., None]
unit = lambda v: np.asarray(v, float) / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)

LEAF, LEAF_PALE, LEAF_DARK = rgb(.27, .42, .14), rgb(.50, .60, .28), rgb(.14, .26, .10)
STEM, WOOD, SOIL = rgb(.40, .50, .22), rgb(.36, .27, .18), rgb(.24, .17, .11)
CLAY, PLATE = rgb(.62, .42, .29), rgb(.52, .37, .23)
CRUST, CRUST_DARK, CREAM = rgb(.80, .56, .28), rgb(.50, .28, .11), rgb(.93, .87, .74)


def food(build):
    MADE[build.__name__.strip("_")] = build
    return build


class Food:
    def __init__(self, name):
        self.name, self.parts, self.rng = name, {}, np.random.default_rng(sum(map(ord, name)) * 7)

    def add(self, material, pos, nor, faces, color):
        color = np.broadcast_to(np.asarray(color, float), np.shape(pos))
        self.parts.setdefault(material, []).append((np.asarray(pos, float), np.asarray(nor, float), np.asarray(faces), color))

    def sheet(self, material, p, color, out=None, closed=False):
        """A grid of points as a surface. `out` marks the point the surface faces away from.
        Without it the surface faces outwards from a profile that runs from the bottom up."""
        rows, cols = p.shape[:2]
        across = np.gradient(p, axis=1)
        if closed:
            across[:, 0] = across[:, -1] = (p[:, 1] - p[:, -2]) / 2
        n = np.cross(across, np.gradient(p, axis=0))
        if out is not None:
            d = p - out
            n = np.where(((n * d).sum(-1) < 0)[..., None], -n, n)
            n = np.where(np.linalg.norm(n, axis=-1, keepdims=True) < 1e-9, d, n)
        else:
            n = -n
        i = (np.arange(rows - 1)[:, None] * cols + np.arange(cols - 1)[None]).reshape(-1)
        f = np.concatenate([np.stack([i, i + 1, i + cols], 1), np.stack([i + 1, i + cols + 1, i + cols], 1)])
        flat, n = p.reshape(-1, 3), unit(n).reshape(-1, 3)
        # Wind every triangle the way its normals point.
        face = np.cross(flat[f[:, 1]] - flat[f[:, 0]], flat[f[:, 2]] - flat[f[:, 0]])
        turned = (face * (n[f[:, 0]] + n[f[:, 1]] + n[f[:, 2]])).sum(-1) < 0
        f[turned] = f[turned][:, ::-1]
        self.add(material, flat, n, f, np.broadcast_to(color, p.shape).reshape(-1, 3))

    def lathe(self, material, profile, color, at=(0, 0, 0), turn=None, sides=30, steps=26, ribs=(0, 0), rough=0.0, squash=(1, 1, 1), smooth=True):
        """Turns a profile of (radius, height) about the Y axis. `color` may be a function of
        the height share, the angle and a noise value."""
        profile = np.array(profile, float)
        t = np.linspace(0, 1, len(profile)); s = np.linspace(0, 1, steps)
        if smooth and len(profile) > 3:
            from scipy.interpolate import PchipInterpolator
            r, y = PchipInterpolator(t, profile[:, 0])(s), PchipInterpolator(t, profile[:, 1])(s)
        else:
            r, y = np.interp(s, t, profile[:, 0]), np.interp(s, t, profile[:, 1])
        a = np.linspace(0, TAU, sides + 1)
        noise = self.noise(steps, sides + 1)
        k = (1 + ribs[1] * (np.abs(np.cos(ribs[0] * a / 2)) - .6))[None] * (1 + rough * noise)
        p = np.stack([r[:, None] * k * np.cos(a), np.broadcast_to(y[:, None], k.shape), r[:, None] * k * np.sin(a)], -1) * V(*squash)
        c = color(s[:, None] * np.ones_like(k), a[None] * np.ones_like(k), noise) if callable(color) else np.asarray(color) * (1 + .10 * noise[..., None])
        turn = np.eye(3) if turn is None else turn
        self.sheet(material, p @ turn.T + V(*at), np.clip(c, 0, 1), None, True)

    def noise(self, rows, cols):
        """Smooth noise from -1 to 1 that meets itself around."""
        out = np.zeros((rows, cols)); y, a = np.linspace(0, 1, rows)[:, None], np.linspace(0, TAU, cols)[None]
        for _ in range(9):
            f, g, u, w = self.rng.integers(1, 7), self.rng.uniform(1, 9), *self.rng.uniform(0, TAU, 2)
            out = out + np.sin(f * a + u) * np.sin(g * y * 3 + w)
        return out / 4.2

    def ball(self, material, at, radius, color, squash=(1, 1, 1), rough=.03, turn=None, rows=12, cols=18):
        h = np.linspace(0, np.pi, rows)
        self.lathe(material, np.stack([np.sin(h) * radius, -np.cos(h) * radius], 1), color, at, turn, cols, rows, rough=rough, squash=squash, smooth=False)

    def tube(self, material, points, radii, color, sides=8, flat=1.0):
        points = np.array(points, float); n = len(points)
        radii = np.broadcast_to(np.asarray(radii, float), n) if np.ndim(radii) == 0 or len(radii) == n else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(radii)), radii)
        along = unit(np.gradient(points, axis=0))
        side = unit(np.cross(along, V(.23, .11, .97))); up = np.cross(side, along)
        a = np.linspace(0, TAU, sides + 1)
        d = np.cos(a)[None, :, None] * side[:, None] + np.sin(a)[None, :, None] * up[:, None] * flat
        p = points[:, None] + d * radii[:, None, None]
        c = np.asarray(color)
        if c.ndim == 2:
            c = np.repeat(np.stack([np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(c)), c[:, k]) for k in range(3)], -1)[:, None], sides + 1, 1)
        i = (np.arange(n - 1)[:, None] * (sides + 1) + np.arange(sides)[None]).reshape(-1); k = sides + 1
        f = np.concatenate([np.stack([i, i + k, i + 1], 1), np.stack([i + 1, i + k, i + k + 1], 1)])
        flatp, nn = p.reshape(-1, 3), unit(d).reshape(-1, 3)
        face = np.cross(flatp[f[:, 1]] - flatp[f[:, 0]], flatp[f[:, 2]] - flatp[f[:, 0]]); turned = (face * nn[f[:, 0]]).sum(-1) < 0
        f[turned] = f[turned][:, ::-1]
        self.add(material, flatp, nn, f, np.broadcast_to(c, p.shape).reshape(-1, 3))

    def leaf(self, at, direction, length, width, color=LEAF, droop=.25, fold=.25, point=1.0, lobes=0, wave=.0, material="leafy", rows=7, pale=None, up=(0, 1, 0)):
        """A single leaf with a sunk middle vein, bending down towards its tip."""
        at, d = V(*at), unit(V(*direction))
        side = np.cross(d, V(*up)); side = unit(side) if np.linalg.norm(side) > 1e-3 else V(1, 0, 0)
        over = np.cross(side, d)
        t = np.linspace(0, 1, rows); s = np.linspace(-1, 1, 5)
        half = width / 2 * np.sin(np.pi * t ** (.62 + .2 * point)) ** (.8) * (1 + (.32 * np.abs(np.sin(t * np.pi * lobes)) - .16 if lobes else 0))
        half[0], half[-1] = width * .03, width * .01
        c = at + d * (t * length)[:, None] - V(0, 1, 0) * (droop * length * t ** 2)[:, None]
        p = c[:, None] + side * (s[None] * half[:, None])[..., None] + over * (np.abs(s)[None] * half[:, None] * fold)[..., None]
        if wave: p = p + over * (np.sin(t * 9 + self.rng.uniform(0, 6))[:, None] * np.abs(s)[None] * wave * width)[..., None]
        shade = self.rng.uniform(.82, 1.16)
        pale = np.asarray(color) * 1.35 if pale is None else pale
        col = mix(np.asarray(color) * shade, pale * shade, (1 - np.abs(s))[None] ** 3 * .8 * np.ones((rows, 1)))
        col = col * (.72 + .36 * t[:, None, None])
        self.sheet(material, p, np.clip(col, 0, 1), c.mean(0) - over * length)

    def save(self):
        out, primitives = Glb(), []
        for material, parts in self.parts.items():
            # Real food is duller than the colours one would pick for it.
            quiet = 1.0 if "glow" in material or material == "ember_soft" else .68
            parts = [(p, n, f, (c * .88 + c.mean(-1, keepdims=True) * .12) * quiet) for p, n, f, c in parts]
            offset = np.cumsum([0] + [len(p[0]) for p in parts[:-1]])
            pos, nor, col = (np.concatenate([p[i] for p in parts]) for i in (0, 1, 3))
            primitives.append(out.primitive(out.material(material), pos, nor, np.concatenate([p[2] + o for p, o in zip(parts, offset)]), pos[:, :2], np.c_[col, np.ones(len(col))]))
        out.node(True, name="Bush", mesh=out.mesh(self.name, primitives))
        OUT.mkdir(parents=True, exist_ok=True)
        out.save(OUT / f"{self.name}.glb")


def flat(name): return Food(name)


def ring(count, r, phase=0.0): return [(np.cos(a) * r, np.sin(a) * r, a) for a in np.arange(count) / count * TAU + phase]


# --- Ingredients -------------------------------------------------------------

def _carrot(f, at, turn, s=1.0):
    orange, dark = rgb(.90, .42, .09), rgb(.62, .24, .05)
    f.lathe("produce", [(.001, 0), (.006, .02), (.013, .08), (.019, .15), (.022, .185), (.015, .198), (.004, .195)], lambda y, a, n: mix(orange, dark, np.clip((np.sin(y * 75 + n * 2) > .86) * .7 + n * .12, 0, 1)), at, turn * s, 18, 60, rough=.03)


@food
def carrot(f):
    for i, (x, tilt, spin) in enumerate(((-.035, 82, 6), (0, 84, -8), (.038, 80, 14))):
        turn = rot("y", spin) @ rot("x", tilt); at = V(x, .022 + (.028 if i == 1 else 0), -.11); _carrot(f, at, turn)
        top = at + turn @ V(0, .195, 0)
        for k in range(6): f.leaf(top, turn @ V(f.rng.uniform(-.35, .35), 1, f.rng.uniform(-.35, .35)), f.rng.uniform(.09, .15), .03, LEAF, .1, lobes=6)


@food
def potato(f):
    for x, z, y, r in ((-.045, .0, .032, .042), (.04, .025, .030, .038), (.005, -.05, .028, .036), (.0, .0, .078, .036)):
        f.ball("rough", (x, y, z), r, lambda h, a, n: mix(rgb(.72, .56, .36), rgb(.44, .30, .17), np.clip(.25 + n * .5 + (np.sin(a * 5 + h * 17) * np.sin(h * 23) > .82) * .6, 0, 1)), (1.25, .82, .95), .09, rot("y", f.rng.uniform(0, 180)), 18, 24)


@food
def onion(f):
    for x, z, y, tilt in ((-.042, .01, 0, 6), (.045, .015, 0, -10), (.0, -.055, 0, 14)):
        f.lathe("sheen", [(.004, 0), (.022, .006), (.041, .030), (.038, .056), (.018, .076), (.006, .090), (.003, .112)], lambda h, a, n: mix(rgb(.80, .50, .22), rgb(.55, .27, .10), np.clip(.4 + .4 * np.sin(a * 17 + n * 2) * (h > .1) + n * .2, 0, 1)), (x, y, z), rot("z", tilt), 40, 26, rough=.02)
        for k in range(8): f.tube("rough", [(x, .004, z), (x + f.rng.uniform(-.012, .012), -.002, z + f.rng.uniform(-.012, .012))], [.001, .0004], rgb(.75, .66, .48), 4)


def _mushroom(f, at, h, r, cap, stem, material="rough", tilt=0, gills=rgb(.72, .60, .48)):
    turn = rot("y", f.rng.uniform(0, 360)) @ rot("z", tilt)
    f.lathe("rough", [(r * .34, 0), (r * .30, h * .2), (r * .24, h * .6), (r * .28, h * .95)], stem, at, turn, 14, 10, rough=.06)
    f.lathe(material, [(r * .22, h * .84), (r * .70, h * .82), (r * .97, h * .80), (r, h * .86), (r * .84, h * 1.06), (r * .45, h * 1.22), (.0005, h * 1.27)], lambda y, a, n: np.where((y < .38)[..., None], gills * (1 + .3 * np.sin(a * 60))[..., None], cap(y, a, n) if callable(cap) else np.asarray(cap) * (1 + .14 * n)[..., None]), at, turn, 26, 24, rough=.04)


@food
def meadow_mushroom(f):
    cap = lambda y, a, n: mix(rgb(.86, .74, .56), rgb(.58, .40, .24), np.clip(y * 1.1 - .4 + n * .25, 0, 1))
    for x, z, h, r, t in ((-.035, 0, .075, .045, 8), (.04, .02, .06, .036, -14), (.01, -.05, .05, .03, 20)): _mushroom(f, V(x, 0, z), h, r, cap, rgb(.90, .85, .74), tilt=t)


def _calyx(f, top, r, color=LEAF, count=5):
    for x, z, a in ring(count, 1, f.rng.uniform(0, 1)): f.leaf(top, (x, .25, z), r, r * .34, color, .35, .2, rows=5)
    f.tube("leafy", [top, V(*top) + (0, r * .5, 0), V(*top) + (r * .2, r * .9, 0)], r * .07, STEM, 6)


@food
def tomato(f):
    for x, z, r in ((-.042, .012, .042), (.044, .022, .038), (.002, -.052, .036)):
        f.lathe("glossy", [(.002, 0), (r * .6, r * .06), (r, r * .75), (r * .82, r * 1.35), (r * .35, r * 1.60), (.002, r * 1.50)], lambda y, a, n: mix(rgb(.80, .12, .05), rgb(.86, .42, .10), np.clip((y - .82) * 3 + n * .12, 0, 1)), (x, 0, z), None, 40, 24, (7, .06))
        _calyx(f, (x, r * 1.52, z), r * .8)


@food
def bean(f):
    for i in range(7):
        a = f.rng.uniform(-.5, .5); y = .010 + .012 * (i % 3); z = (i - 3) * .017; t = np.linspace(-1, 1, 22)
        p = np.stack([t * .075, y + .012 * t ** 2, z + .014 * (1 - t ** 2) * a], 1) @ rot("y", a * 22).T
        r = .0085 * np.sqrt(np.clip(1 - t ** 4, .02, 1)) * (1 + .22 * np.abs(np.sin(t * 9)))
        f.tube("sheen", p, r, np.array([rgb(.34, .52, .16), rgb(.45, .62, .22), rgb(.33, .50, .15)]) * f.rng.uniform(.85, 1.15), 10, .8)


def _cabbage(f, at, r, spread=1.0):
    pale, green = rgb(.74, .82, .50), rgb(.34, .52, .24)
    f.ball("sheen", V(*at) + (0, r * .92, 0), r * .80, lambda h, a, n: mix(pale, green, np.clip(.35 + .4 * np.sin(a * 5 + h * 6 + n * 2), 0, 1)), (1, .92, 1), .05, None, 16, 26)
    for layer, (count, size, lift) in enumerate(((6, .98, .95), (7, 1.12, .62), (8, 1.3, .22))):
        for x, z, a in ring(count, 1, layer * .4):
            n = 9; t, s = np.linspace(0, 1, n), np.linspace(-1, 1, 9)
            up = lift * np.pi / 2; bend = t[:, None] * (1.15 + lift * .75)
            half = np.sin(np.pi * t ** .55 * .80)[:, None] * s[None] * .72
            ripple = .05 * np.sin(s * 14 + layer)[None] * t[:, None] ** 2
            rad = r * size * (np.sin(bend) * (1.0 + (1 - lift) * .5 * spread) + ripple) + r * .1; yy = r * size * (1 - np.cos(bend)) * (.45 + lift * .62) + ripple * r
            ang = a + half
            p = np.stack([np.cos(ang) * rad, yy, np.sin(ang) * rad], -1) + V(*at)
            vein = np.clip(1.2 - np.abs(s) * 5, 0, 1)[None] + .45 * (np.abs(np.sin((s[None] * 5 + t[:, None] * 4))) < .16)
            f.sheet("leafy", p, np.clip(mix(green * (1.1 - .25 * layer), pale, np.clip(vein * np.ones((n, 1)), 0, 1)) * (.7 + .4 * t[:, None, None]), 0, 1), V(*at) + (0, r, 0))


@food
def cabbage(f): _cabbage(f, (0, 0, 0), .085, .4)


def _pumpkin(f, at, r, turn=None):
    f.lathe("sheen", [(.004, r * .12), (r * .55, r * .02), (r, r * .62), (r * .82, r * 1.18), (r * .30, r * 1.34), (.004, r * 1.22)], lambda y, a, n: mix(rgb(.90, .46, .10), rgb(.62, .24, .05), np.clip(.55 - .8 * np.abs(np.cos(a * 5)) + n * .12, 0, 1)), at, turn, 90, 26, (10, .13))
    top = V(*at) + (np.eye(3) if turn is None else turn) @ V(0, r * 1.2, 0)
    f.tube("rough", [top, top + (r * .04, r * .22, 0), top + (r * .20, r * .40, r * .05)], [r * .13, r * .075, r * .085], rgb(.45, .47, .26), 7)


@food
def pumpkin(f): _pumpkin(f, (0, 0, 0), .15)


def _apple(f, at, r, red=rgb(.70, .08, .05), gold=rgb(.86, .64, .20), turn=None, leaf=True):
    turn = np.eye(3) if turn is None else turn
    f.lathe("glossy", [(.002, r * .16), (r * .34, r * .02), (r * .80, r * .36), (r, r * 1.05), (r * .84, r * 1.58), (r * .42, r * 1.82), (.002, r * 1.62)], lambda y, a, n: mix(red, gold, np.clip(.35 + .3 * np.sin(a + 1) + .25 * np.sin(a * 31 + n * 3) * .5 + n * .25 - (y - .5) * .3, 0, 1)), at, turn, 32, 28, (5, .025))
    top = V(*at) + turn @ V(0, r * 1.62, 0)
    f.tube("rough", [top, top + turn @ V(r * .05, r * .3, 0), top + turn @ V(r * .15, r * .6, 0)], r * .05, WOOD, 6)
    if leaf: f.leaf(top + turn @ V(0, r * .25, 0), turn @ V(1, .5, .3), r * 1.1, r * .55, LEAF, .3)


@food
def apple(f):
    for x, z, s in ((-.044, .01, 14), (.044, .024, -8), (.006, -.056, 5)): _apple(f, (x, 0, z), .040, turn=rot("z", s))


def _pear(f, at, r, turn=None):
    turn = np.eye(3) if turn is None else turn
    f.lathe("sheen", [(.002, r * .10), (r * .5, r * .02), (r, r * .75), (r * .86, r * 1.45), (r * .48, r * 2.15), (r * .32, r * 2.55), (.002, r * 2.68)], lambda y, a, n: mix(rgb(.72, .72, .24), rgb(.60, .38, .16), np.clip(n * .35 + (np.sin(a * 41) * np.sin(y * 93) > .8) * .5 + .25 * (np.sin(a) > .4), 0, 1)), at, turn, 28, 30, rough=.02)
    top = V(*at) + turn @ V(0, r * 2.6, 0); f.tube("rough", [top, top + turn @ V(.004, r * .35, 0), top + turn @ V(.014, r * .7, 0)], r * .05, WOOD, 6)


@food
def pear(f):
    for x, z, s in ((-.040, .0, 7), (.042, .012, -9)): _pear(f, (x, 0, z), .037, rot("z", s))
    _pear(f, (.09, .034, -.055), .034, rot("y", 40) @ rot("z", 78))


@food
def peach(f):
    for x, z in ((-.044, .008), (.043, .020), (.002, -.055)):
        r = .040; crease = f.rng.uniform(0, TAU)
        f.lathe("rough", [(.002, r * .08), (r * .55, r * .06), (r, r * .85), (r * .85, r * 1.45), (r * .40, r * 1.74), (.002, r * 1.62)], lambda y, a, n: mix(rgb(.93, .62, .30), rgb(.80, .22, .16), np.clip(.5 + .5 * np.sin(a + crease) + n * .25 + .7 * np.exp(-(np.minimum(np.abs(a - crease), TAU - np.abs(a - crease)) * 9) ** 2), 0, 1)), (x, 0, z), rot("z", f.rng.uniform(-14, 14)), 30, 24)
        f.leaf((x, r * 1.6, z), (np.cos(crease), .5, np.sin(crease)), .05, .017, LEAF, .3)


def _citrus(f, at, r):
    f.lathe("sheen", [(.002, 0), (r * .6, r * .10), (r, r * .95), (r * .62, r * 1.78), (.002, r * 1.88)], lambda y, a, n: mix(rgb(.95, .60, .08), rgb(.86, .42, .04), np.clip(.5 * (np.sin(a * 29) * np.sin(y * 71) > .5) + n * .2, 0, 1)), at, rot("z", f.rng.uniform(-20, 20)), 36, 30, rough=.012)


@food
def citrus(f):
    for x, z in ((-.042, .01), (.042, .02), (.0, -.052)): _citrus(f, (x, 0, z), .038); f.ball("rough", (x, .0725, z), .004, LEAF)
    f.leaf((0, .07, -.05), (.7, .5, -.3), .06, .025, LEAF_DARK, .3); f.leaf((0, .07, -.05), (-.6, .5, -.3), .05, .023, LEAF_DARK, .3)


@food
def melon(f):
    f.lathe("sheen", [(.002, 0), (.055, .006), (.105, .085), (.080, .165), (.002, .188)], lambda y, a, n: mix(rgb(.58, .66, .32), rgb(.20, .36, .13), np.clip(.5 + .9 * np.sin(a * 9 + n * 1.6) * np.sin(np.pi * y), 0, 1)), (0, 0, 0), rot("z", 9), 72, 28)
    f.tube("rough", [(.0, .185, 0), (.01, .205, 0), (.035, .212, .01)], [.007, .005, .005], rgb(.5, .5, .28), 6)


def _grapes(f, at, s=1.0, count=34, color=rgb(.24, .07, .24), fine=9):
    at = V(*at)
    for i in range(count):
        t = i / count; a = i * 2.4; r = .038 * np.sqrt(np.clip(1 - t, 0, 1)) * (.55 + .45 * (i % 2)); y = -.115 * t
        f.ball("bloom", at + V(np.cos(a) * r, y, np.sin(a) * r) * s, .0125 * s * f.rng.uniform(.88, 1.1), color * f.rng.uniform(.7, 1.5) + rgb(.12, .1, .14) * .3, rows=fine - 2, cols=fine + 1, rough=0)


@food
def wild_grapes(f):
    _grapes(f, (0, .125, 0)); f.tube("rough", [(0, .115, 0), (0, .15, 0), (.02, .17, 0)], .003, WOOD, 6)
    f.leaf((0, .145, 0), (1, .1, .3), .075, .075, LEAF, .5, lobes=3); f.leaf((0, .145, 0), (-.8, .1, -.5), .06, .06, LEAF, .5, lobes=3)


def _bunch(f, sprig, count=9, length=.17, twine=True):
    """A handful of stalks lying down, tied near the end."""
    for i in range(count):
        a = f.rng.uniform(-.24, .24); y = .012 + .02 * f.rng.uniform(0, 1)
        base = V(-.085, y, f.rng.uniform(-.012, .012)); d = unit(V(1, f.rng.uniform(0, .28), a))
        points = np.array([base + d * length * t + V(0, .012 * np.sin(t * 3), 0) for t in np.linspace(0, 1, 8)]); sprig(points, d)
    if twine:
        for k in range(3): f.lathe("rough", [(.022, -.002), (.0235, 0), (.022, .002)], rgb(.70, .56, .36), (-.048 + k * .0045, .020, 0), rot("z", 90), 16, 5, smooth=False)


def _herb(f, pairs, size, width, color, stem=STEM, up=.35, **more):
    def sprig(points, d):
        f.tube("leafy", points, [.0022, .0012], stem, 5)
        side = unit(np.cross(d, V(0, 1, 0)))
        for k in range(pairs):
            t = .34 + .66 * k / max(pairs - 1, 1); at = points[0] + (points[-1] - points[0]) * t; q = 1.15 - .5 * t; spin = k * 1.57
            across = side * np.cos(spin) + V(0, 1, 0) * np.sin(spin)
            for s in (1, -1): f.leaf(at, d * up + across * s, size * q, width * q, color, .15, **more)
        f.leaf(points[-1], d, size * .7, width * .7, color, .1, **more)
    return sprig


@food
def mint(f): _bunch(f, _herb(f, 5, .036, .022, rgb(.22, .46, .18), lobes=5), 8)
@food
def rosemary(f): _bunch(f, _herb(f, 17, .021, .0042, rgb(.30, .40, .26), WOOD, .8, rows=3, pale=rgb(.62, .68, .56)), 8, .19)
@food
def thyme(f): _bunch(f, _herb(f, 11, .0105, .0062, rgb(.36, .44, .24), rgb(.46, .30, .20), .3, rows=4), 13, .15)
@food
def basil(f): _bunch(f, _herb(f, 4, .044, .030, rgb(.24, .50, .12), fold=-.35, material="glossy_leaf"), 7, .15)
@food
def sage(f): _bunch(f, _herb(f, 5, .050, .017, rgb(.52, .58, .46), up=.7, pale=rgb(.70, .74, .64)), 8)


def _daisy(f, at, r, petals, disc, count=11, up=(0, 1, 0), material="leafy", cup=.18):
    at, up = V(*at), unit(V(*up)); u = unit(np.cross(up, V(.3, .1, .9))); w = np.cross(up, u)
    for i in range(count):
        a = i / count * TAU + f.rng.uniform(-.06, .06); f.leaf(at, u * np.cos(a) + w * np.sin(a) + up * cup, r, r * .42, petals, .12, .12, rows=5, material=material, up=up, pale=petals)
    f.ball("rough", at + up * r * .06, r * .30, disc, (1, .55, 1), .12, rows=7, cols=12)


@food
def feverleaf(f):
    sprig = _herb(f, 5, .030, .018, rgb(.46, .56, .30), lobes=5)
    def flowering(points, d): sprig(points, d); _daisy(f, points[-1], .014, rgb(.95, .94, .88), rgb(.88, .66, .12), 10, d + V(0, .7, 0))
    _bunch(f, flowering, 8)


def _fish(f, at, length, back, side, belly, turn=None, spots=None, cooked=0.0):
    turn = np.eye(3) if turn is None else turn; t = np.linspace(0, 1, 34); a = np.linspace(0, TAU, 25)
    h = np.interp(t, [0, .06, .2, .42, .7, .88, 1], [.012, .055, .098, .115, .075, .036, .034]) * length; w = np.interp(t, [0, .06, .2, .42, .7, .88, 1], [.010, .038, .056, .058, .034, .013, .006]) * length
    p = np.stack([np.broadcast_to((t * .84 * length)[:, None], (34, 25)), np.sin(a)[None] * h[:, None], np.cos(a)[None] * w[:, None]], -1) - V(length * .45, 0, 0)
    lat = np.sin(a)[None] * np.ones((34, 1)); n = f.noise(34, 25)
    c = mix(mix(side, back, np.clip(lat * 1.6 + .1, 0, 1)), belly, np.clip(-lat * 1.7 - .1, 0, 1)) * (.86 + .22 * (np.sin(t * 160)[:, None] * np.sin(a * 11)[None] > 0))[..., None]
    if spots is not None: c = mix(c, spots, (np.sin(t * 57)[:, None] * np.sin(a * 7 + t[:, None] * 30) > .72) * np.clip(lat + .4, 0, 1) * .8)
    if cooked: c = mix(c, rgb(.24, .12, .05), np.clip((np.sin(t * 38) > .55)[:, None] * cooked + n * .2, 0, 1))
    put = lambda q: q @ turn.T + V(*at)
    f.sheet("wet" if not cooked else "sheen", put(p), np.clip(c, 0, 1), put(V(-length * .05, 0, 0)), True)
    def fin(points, tint):
        g = np.array(points, float) * length; f.sheet("fin", put(g), np.broadcast_to(tint, g.shape) * np.linspace(1.15, .7, g.shape[0])[:, None, None], put(V(0, 0, -length)))
    s = np.linspace(0, 1, 7)
    fin([[(.36, y, 0) for y in np.linspace(-.03, .03, 7)], [(.45, y * 1.9, 0) for y in np.linspace(-.04, .04, 7)], [(.53 - .05 * (1 - abs(y) / .11), y, 0) for y in np.linspace(-.11, .11, 7)]], back)
    fin([[(-.12 + .24 * q, .10 - .03 * q, 0) for q in s], [(-.08 + .24 * q, .19 - .10 * q, 0) for q in s]], back)
    for z in (1, -1): fin([[(-.24 + .03 * q, -.04 - .02 * q, z * .052) for q in s], [(-.13 + .02 * q, -.05 - .06 * q, z * .085) for q in s]], side)
    for z in (1, -1): f.ball("glossy", put(V(-.375, .022, z * .036) * length), .011 * length, rgb(.05, .05, .06) if not cooked else rgb(.85, .82, .75), rows=8, cols=10)


@food
def river_fish(f): _fish(f, (0, .030, 0), .30, rgb(.30, .34, .22), rgb(.66, .66, .54), rgb(.90, .88, .80), rot("y", 12) @ rot("x", 55), rgb(.42, .14, .08))


def _mussel(f, at, s, turn, open=0.0, inside=rgb(.90, .52, .20)):
    n, m = 14, 13; t, q = np.linspace(0, 1, n), np.linspace(-1, 1, m)
    half = np.sin(np.pi * np.clip(t, .015, .985) ** .72) * .30
    for k in (1, -1):
        lift = rot("z", 0) @ rot("x", k * open)
        z = q[None] * half[:, None]; y = k * .17 * np.sqrt(np.clip(1 - q ** 2, 0, 1))[None] * np.sin(np.pi * np.clip(t, .02, .98) ** .7)[:, None]
        p = np.stack([np.broadcast_to(t[:, None] - .5, z.shape), y, z], -1) @ lift.T * s
        c = mix(rgb(.08, .10, .17), rgb(.36, .36, .48), np.clip(.5 + .5 * np.sin(np.hypot(t[:, None] * 1.4, q[None] * .6) * 34), 0, 1) * .16)
        f.sheet("glossy", p @ turn.T + V(*at), c, V(*at))
        if open: f.sheet("glossy", (p * V(.96, .80, .92)) @ turn.T + V(*at), rgb(.62, .62, .72), V(*at) + turn @ V(0, k * s, 0))
    if open: f.ball("wet", V(*at), .20 * s, inside, (1.7, .5, .9), .12, turn, 9, 14)


@food
def mussels(f):
    for x, z, y, a in ((-.04, 0, .014, 20), (.035, .025, .014, 110), (.01, -.045, .014, 60), (.0, .01, .036, 160), (.055, -.03, .014, 10), (-.05, .05, .014, 80)): _mussel(f, (x, y, z), .075, rot("y", a) @ rot("z", f.rng.uniform(-10, 10)))


def _egg(f, at, r, turn=None, shell=rgb(.86, .74, .58), spot=rgb(.46, .30, .18)):
    h = np.linspace(0, np.pi, 18); y = -np.cos(h); rr = np.sin(h) * (1 - .16 * y)
    f.lathe("rough", np.stack([rr * r, (y * 1.28 + 1.28) * r], 1), lambda q, a, n: mix(shell, spot, np.clip((np.sin(a * 13 + q * 31) * np.sin(q * 57 + a * 5) > .78) * .75, 0, 1)), at, turn, 26, 30, smooth=False)


def _straw_nest(f, at, r, count=110):
    for i in range(count):
        a, k = f.rng.uniform(0, TAU), f.rng.uniform(.78, 1.12); span = f.rng.uniform(.5, 1.1); t = np.linspace(0, 1, 5)
        ang = a + span * t; rad = r * (k + f.rng.uniform(-.1, .1) * t); y = r * (f.rng.uniform(.02, .34) + f.rng.uniform(-.06, .14) * t)
        f.tube("rough", np.stack([np.cos(ang) * rad, y, np.sin(ang) * rad], 1) + V(*at), r * .016, rgb(.66, .53, .32) * f.rng.uniform(.6, 1.2), 4)
    f.lathe("rough", [(.001, r * .03), (r * .5, r * .04), (r * .98, r * .20), (r * 1.02, r * .02)], rgb(.34, .26, .16), at, None, 22, 8, rough=.1)


@food
def egg(f):
    _straw_nest(f, (0, 0, 0), .075, 90)
    for x, z, a in ((-.024, .006, 74), (.022, .014, 80), (.003, -.026, 70)): _egg(f, (x, .032, z), .020, rot("y", a * 5) @ rot("z", 70) @ np.eye(3))


def _jug(f, liquid, s=1.0, clay=CLAY, material="liquid"):
    f.lathe("rough", [(.001, .004), (.040, 0), (.058, .045), (.050, .10), (.034, .125), (.040, .150), (.036, .150), (.030, .125), (.001, .122)], lambda y, a, n: clay * (.9 + .18 * n + .10 * np.sin(y * 90))[..., None], sides=30, steps=60, turn=np.eye(3) * s)
    f.lathe(material, [(.0305, .136), (.018, .1362), (.001, .1362)], liquid, sides=24, steps=5, turn=np.eye(3) * s, smooth=False)
    t = np.linspace(0, 1, 14); f.tube("rough", np.stack([.040 + .036 * np.sin(np.pi * t), .138 - .085 * t, 0 * t], 1) * s, .0062 * s, clay * .95, 9)


@food
def milk(f): _jug(f, rgb(.96, .94, .88))


def _jar(f, content, lid=True, level=.075):
    f.lathe(content[0], [(.001, .003), (.036, .003), (.039, .010), (.039, level), (.001, level)], content[1], sides=26, steps=20, smooth=False)
    f.lathe("glass", [(.036, 0), (.042, .008), (.042, .078), (.034, .090), (.034, .098)], (1, 1, 1), sides=26, steps=20)
    if lid:
        f.lathe("rough", [(.039, .088), (.048, .082), (.044, .098), (.036, .104), (.001, .106)], lambda y, a, n: mix(rgb(.72, .60, .42), rgb(.55, .16, .10), (np.sin(a * 8) > 0) * 1.0) * (1 + .2 * np.sin(a * 22) * (y < .4))[..., None], sides=66, steps=14, rough=.03)
        f.lathe("rough", [(.0375, .088), (.0395, .090), (.0375, .092)], rgb(.70, .56, .36), sides=24, steps=5)


@food
def honey(f):
    _jar(f, ("syrup", rgb(.62, .24, .01)))


@food
def flour(f):
    f.lathe("cloth_plain", [(.001, 0), (.062, .002), (.074, .045), (.066, .095), (.046, .118), (.052, .142), (.044, .146), (.036, .128), (.001, .124)], lambda y, a, n: rgb(.82, .74, .60) * (.92 + .14 * n + .07 * np.sin(a * 13) * (y > .55))[..., None], sides=50, steps=34, rough=.05)
    f.lathe("rough", [(.041, .124), (.024, .138), (.001, .143)], rgb(.96, .94, .88), sides=22, steps=10, rough=.05)


@food
def ember_pepper(f):
    for i, (z, a) in enumerate(((-.035, 8), (0, -10), (.036, 14))):
        t = np.linspace(0, 1, 20); p = np.stack([.13 * t - .065, .016 + .018 * np.sin(t * 2.6) * (1 if i != 1 else 1.6), .018 * np.sin(t * 3)], 1) @ rot("y", a).T + V(0, 0, z)
        f.tube("glossy", p, np.interp(t, [0, .1, .4, .8, 1], [.008, .0135, .0125, .006, .0008]), np.array([rgb(.62, .05, .03), rgb(.80, .10, .03), rgb(.98, .36, .05), rgb(1, .72, .18)]), 14); f.ball("ember_soft", p[-3], .0035, rgb(1, .6, .2), rows=6, cols=8)
        _calyx(f, p[0], .013); f.tube("leafy", [p[0], p[0] + (-.012, .008, 0), p[0] + (-.028, .010, 0)], .0024, STEM, 6)


@food
def frostbloom(f):
    f.tube("leafy", [(-.09, .01, 0), (-.03, .014, .004), (.03, .03, 0)], [.0032, .0024], rgb(.40, .52, .48), 7)
    for t, s in ((0, 1), (.3, -1), (.55, 1)): f.leaf((-.08 + t * .1, .012, 0), (.6, .2, s), .055, .016, rgb(.45, .58, .54), .2)
    for k, (count, r, cup) in enumerate(((7, .056, .15), (7, .046, .55), (5, .030, 1.2))): _daisy(f, (.032, .032 + k * .003, 0), r, [rgb(.60, .78, .95), rgb(.74, .88, .99), rgb(.92, .97, 1)][k], rgb(.95, .90, .60), count, (.25, 1, .1), "frost_glow", cup)


@food
def glowcap(f):
    for x, z, h, r, t in ((-.032, 0, .10, .030, 7), (.032, .016, .075, .024, -16), (.008, -.040, .055, .018, 22), (.045, -.03, .045, .014, 12)): _mushroom(f, V(x, 0, z), h, r, lambda y, a, n: mix(rgb(.10, .42, .60), rgb(.45, .92, .95), np.clip((np.sin(a * 6 + y * 18) > .75) * .8 + (y < .5) * .4, 0, 1)), rgb(.62, .74, .80), "glowcap", t, rgb(.40, .86, .92))


@food
def storm_root(f):
    skin = np.array([rgb(.46, .42, .58), rgb(.34, .32, .52), rgb(.62, .60, .30)])
    t = np.linspace(0, 1, 16); f.tube("rough", np.stack([.17 * t - .09, .028 + .008 * np.sin(t * 7), .014 * np.sin(t * 5)], 1), np.interp(t, [0, .12, .5, 1], [.018, .026, .017, .002]), skin, 12)
    for a0, d, l in ((.25, 1, .08), (.4, -1, .075), (.6, 1, .055), (.72, -1, .045)):
        s = np.linspace(0, 1, 12); base = V(.17 * a0 - .09, .028, .014 * np.sin(a0 * 5)); f.tube("rough", base + np.stack([l * .7 * s, .004 * np.sin(s * 9) - .012 * s, d * l * (s + .12 * np.sin(s * 11))], 1), np.interp(s, [0, 1], [.0115, .001]), skin, 9)
    for i in range(9): x = f.rng.uniform(-.08, .05); f.ball("storm_glow", (x, .045, f.rng.uniform(-.012, .012)), .003, rgb(.75, .80, 1), rows=6, cols=8)
    for i in range(5): f.leaf((-.09, .03, 0), (-1, f.rng.uniform(.2, .9), f.rng.uniform(-.7, .7)), .055, .016, rgb(.42, .50, .42), .2)


@food
def tide_kelp(f):
    for i in range(6):
        s = np.linspace(0, 1, 22); q = np.linspace(-1, 1, 6); a = (i - 2.5) * .16; w = .017 * np.sin(np.pi * s ** .6) ** .6 + .002
        ripple = .010 * np.sin(s * 26 + i)[:, None] * q[None]
        x = (.21 * s - .10)[:, None] * np.ones((1, 6)); z = (w[:, None] * q[None]); y = .010 + .010 * i * .6 + ripple + .006 * np.sin(s * 7 + i)[:, None]
        p = np.stack([x, y, z], -1) @ rot("y", np.degrees(a)).T; f.sheet("wet", p, mix(rgb(.10, .26, .20), rgb(.34, .42, .16), np.clip(np.abs(q)[None] * np.ones((22, 1)), 0, 1)), p.mean((0, 1)) - V(0, 1, 0)); f.sheet("wet", p - V(0, .0008, 0), rgb(.09, .20, .15), p.mean((0, 1)) + V(0, 1, 0))
    for i in range(6): f.ball("glossy", (f.rng.uniform(-.07, .08), .05, f.rng.uniform(-.03, .03)), .006, rgb(.42, .46, .20), rows=7, cols=10)


# --- Dishes ------------------------------------------------------------------

def _bowl(f, r=.080, h=.055, color=CLAY):
    f.lathe("sheen", [(.001, .004), (r * .46, 0), (r * .50, .006), (r * .86, h * .55), (r, h), (r * .95, h * 1.02), (r * .80, h * .56), (r * .40, h * .20), (.001, h * .17)], lambda y, a, n: color * (.92 + .10 * n + .06 * np.sin(y * 80))[..., None], sides=40, steps=44)


def _plate(f, r=.115, color=PLATE):
    f.lathe("rough", [(.001, 0), (r * .60, 0), (r * .92, .010), (r, .016), (r * .97, .019), (r * .66, .009), (.001, .008)], lambda y, a, n: color * (.88 + .16 * np.sin(np.cos(a) * y * 40 + n) + .08 * n)[..., None], sides=44, steps=30)


def _broth(f, color, r=.080, h=.055, level=.78, material="broth"):
    rr = r * (.62 + .30 * level); f.lathe(material, [(rr, h * level), (rr * .5, h * level + .0006), (.001, h * level + .0006)], lambda y, a, n: np.asarray(color) * (1 + .22 * n)[..., None], sides=34, steps=12, smooth=False); return h * level


def _bits(f, y, r, kinds, count):
    for i in range(count):
        a, k = i * 2.4 + f.rng.uniform(-.2, .2), r * np.sqrt((i + .5) / count) * .92; at = V(np.cos(a) * k, y + f.rng.uniform(-.001, .004), np.sin(a) * k); kinds[i % len(kinds)](at)


def _chunk(f, color, s=.012, material="sheen", squash=(1, .8, 1)): return lambda at: f.ball(material, at, s * f.rng.uniform(.8, 1.15), np.asarray(color) * f.rng.uniform(.85, 1.12), squash, .16, rot("y", f.rng.uniform(0, 360)) @ rot("x", f.rng.uniform(-40, 40)), 7, 9)
def _coin(f, color, r=.010, core=None): return lambda at: f.lathe("sheen", [(.001, -.002), (r, -.002), (r, .002), (r * .5, .0024), (.001, .0024)], lambda y, a, n: mix(np.asarray(color), np.asarray(color if core is None else core), np.clip((y - .72) * 6, 0, 1)), at, rot("x", f.rng.uniform(-25, 25)) @ rot("z", f.rng.uniform(-25, 25)), 14, 14, smooth=False)
def _sprig(f, color=LEAF): return lambda at: [f.leaf(at, (np.cos(a), .4, np.sin(a)), .012, .006, color, .2, rows=4) for a in f.rng.uniform(0, 6, 3)]


CARROT, POTATO, ONION, MEAT, BEAN = rgb(.90, .44, .10), rgb(.88, .74, .42), rgb(.90, .84, .66), rgb(.40, .20, .10), rgb(.40, .55, .18)


def _soup(name, broth, kinds, count=16, level=.78, garnish=True, bowl=CLAY, material="broth"):
    def build(f):
        _bowl(f, color=bowl); y = _broth(f, broth, level=level, material=material); _bits(f, y, .062, kinds(f), count)
        if garnish: _bits(f, y + .004, .04, [_sprig(f)], 4)
    build.__name__ = name; food(build)


_soup("vegetable_soup", rgb(.72, .46, .16), lambda f: [_coin(f, CARROT, .010, rgb(.95, .60, .2)), _chunk(f, POTATO), _chunk(f, BEAN, .008, squash=(1.8, .7, .7)), _chunk(f, ONION, .008)], 20)
_soup("mushroom_soup", rgb(.74, .62, .44), lambda f: [_coin(f, rgb(.80, .66, .48), .013, rgb(.62, .46, .30)), _chunk(f, rgb(.66, .50, .34), .010)], 13)
_soup("hearty_stew", rgb(.36, .18, .07), lambda f: [_chunk(f, MEAT, .016), _chunk(f, POTATO, .013), _coin(f, CARROT, .010), _chunk(f, MEAT, .013), _chunk(f, ONION, .009)], 19, .82)
_soup("ember_curry", rgb(.66, .24, .04), lambda f: [_chunk(f, MEAT, .014), _chunk(f, ONION, .009), _coin(f, rgb(.90, .16, .05), .007, rgb(1, .6, .2)), _chunk(f, rgb(.86, .56, .16), .010)], 18, .82, material="hot_broth")
_soup("storm_broth", rgb(.46, .42, .60), lambda f: [_coin(f, rgb(.70, .66, .86), .010, rgb(.9, .9, .6)), _chunk(f, ONION, .008)], 11, bowl=rgb(.34, .36, .46), material="storm_broth")
_soup("tide_chowder", rgb(.90, .84, .68), lambda f: [_chunk(f, POTATO, .011), _chunk(f, rgb(.90, .52, .20), .011), _chunk(f, rgb(.16, .34, .24), .008, squash=(1.6, .3, .8))], 16, .82, bowl=rgb(.34, .44, .50))
_soup("glowcap_risotto", rgb(.88, .84, .72), lambda f: [_chunk(f, rgb(.95, .92, .82), .006, "rough", (1.6, .8, .8)), _chunk(f, rgb(.95, .92, .82), .006, "rough", (1.6, .8, .8)), _coin(f, rgb(.30, .80, .90), .010, rgb(.2, .5, .66))], 60, .86, bowl=rgb(.30, .30, .36))


@food
def odd_stew(f):
    _bowl(f, color=CLAY * .6); y = _broth(f, rgb(.30, .30, .14)); _bits(f, y, .055, [_chunk(f, rgb(.24, .20, .12), .013), _chunk(f, rgb(.42, .46, .20), .010)], 9)


@food
def roast_sunberries(f):
    for z, a in ((-.022, 6), (.022, -7)):
        t = rot("y", a); f.tube("rough", [t @ V(-.13, .014, z), t @ V(.12, .014, z)], .0032, WOOD, 6)
        for i in range(7): f.ball("glossy", t @ V(-.066 + i * .026, .015, z), .0135, lambda y, b, n: mix(rgb(.62, .08, .04), rgb(.16, .04, .02), np.clip(.35 + n * .7, 0, 1)), rough=.07, rows=9, cols=12)


@food
def roast_meat(f):
    t = np.linspace(0, 1, 20); f.tube("sheen", np.stack([.15 * t - .085, .038 + .012 * np.sin(t * 3), 0 * t], 1), np.interp(t, [0, .08, .35, .7, 1], [.012, .034, .040, .022, .011]), np.array([rgb(.42, .18, .07), rgb(.56, .26, .10), rgb(.36, .15, .06), rgb(.50, .24, .10)]), 20)
    f.tube("rough", [(.055, .046, 0), (.115, .046, 0)], [.0075, .0070], rgb(.88, .82, .68), 10); f.ball("rough", (.118, .050, .005), .0095, rgb(.88, .82, .68)); f.ball("rough", (.118, .042, -.006), .0095, rgb(.88, .82, .68))
    for i in range(9): f.ball("rough", (-.06 + i * .012, .071 + .004 * np.sin(i), f.rng.uniform(-.014, .014)), .003, rgb(.16, .07, .03), rows=5, cols=7)


@food
def grilled_fish(f):
    _plate(f, .125); _fish(f, (0, .034, 0), .22, rgb(.52, .36, .18), rgb(.70, .50, .26), rgb(.84, .70, .46), rot("y", 20) @ rot("x", 76), cooked=.85)
    for a in (0, .8): f.lathe("sheen", [(.001, 0), (.018, 0), (.018, .004), (.001, .004)], lambda y, b, n: mix(rgb(.98, .86, .40), rgb(.98, .74, .14), (np.abs(np.sin(b * 4)) < .25) * 1.0), (.055 + a * .02, .014, .055 - a * .03), rot("x", 12), 24, 10, smooth=False)


@food
def baked_fish(f):
    grilled_fish(f)
    for i in range(6): _coin(f, rgb(.96, .62, .12), .012, rgb(.98, .78, .30))(V(-.05 + i * .018, .052 - abs(i - 2) * .003, .006 - i * .004))
    for i in range(5): f.leaf((-.09 + .03 * i, .014, -.055 + .01 * i), (1, .3, .3 * (-1) ** i), .035, .010, LEAF, .2)


@food
def boiled_egg(f):
    _plate(f, .085)
    for x, z, half in ((-.026, .01, False), (.024, .022, True), (.012, -.030, True)):
        if half:
            h = np.linspace(np.pi / 2, np.pi, 9); f.lathe("sheen", [(.001, .004), (.012, .002), (.0195, .010), (.0200, .016)], rgb(.96, .94, .89), (x, .008, z), None, 24, 10, squash=(1.2, 1, 1)); f.lathe("sheen", [(.0200, .016), (.0115, .0162), (.001, .0162)], rgb(.96, .94, .89), (x, .008, z), None, 24, 6, squash=(1.2, 1, 1), smooth=False); f.ball("rough", (x, .0235, z), .0098, rgb(.94, .62, .12), (1.05, .35, 1), rows=8, cols=14)
        else: _egg(f, (x, .008, z), .020, None, rgb(.96, .94, .89), rgb(.95, .93, .88))


@food
def baked_potato(f):
    for x, z, a in ((-.040, 0, 10), (.042, .012, -30)):
        f.ball("rough", (x, .031, z), .036, lambda h, b, n: mix(rgb(.52, .34, .17), rgb(.22, .12, .06), np.clip(.35 + n * .7, 0, 1)), (1.3, .85, .95), .08, rot("y", a), 16, 24); f.ball("rough", (x, .056, z), .018, rgb(.95, .84, .52), (1.5, .55, .55), .22, rot("y", a), 10, 14)
        f.box = None; f.ball("syrup", (x + .004, .066, z), .007, rgb(.98, .84, .36), (1, .7, 1), .08); [f.leaf((x + d, .064, z), (d * 40, 1, .3), .012, .004, LEAF, .1, rows=3) for d in (-.012, .010, .016)]


@food
def herb_roast(f):
    _plate(f, .13)
    f.lathe("sheen", [(.001, -.062), (.026, -.060), (.036, -.03), (.037, .02), (.030, .056), (.001, .062)], lambda y, a, n: mix(rgb(.50, .22, .09), rgb(.22, .09, .04), np.clip(.35 + n * .6 + .3 * np.sin(y * 50), 0, 1)), (0, .044, 0), rot("y", 20) @ rot("z", 90), 30, 40, rough=.05)
    for x in (-.038, -.013, .013, .038): f.lathe("rough", [(.0375, -.0012), (.0390, 0), (.0375, .0012)], rgb(.80, .70, .50), rot("y", 20) @ V(x, 0, 0) + V(0, .044, 0), rot("y", 20) @ rot("z", 90), 26, 5, smooth=False)
    for i in range(26): a = f.rng.uniform(.3, 2.8); x = f.rng.uniform(-.05, .05); f.leaf(rot("y", 20) @ V(x, .044 + np.sin(a) * .037, np.cos(a) * .037) - V(0, 0, 0), (f.rng.uniform(-1, 1), .4, np.cos(a)), .020, .0045, rgb(.26, .34, .16), .1, rows=3)
    _bits(f, .018, .001, [], 0)
    for i in range(9): a = i * .7 + .4; (_chunk(f, POTATO, .015, "rough") if i % 2 else _coin(f, CARROT, .012))(V(np.cos(a) * .088, .019, np.sin(a) * .088))


@food
def seafood_platter(f):
    _plate(f, .15); _fish(f, (-.02, .034, -.03), .19, rgb(.50, .38, .24), rgb(.78, .58, .34), rgb(.90, .78, .56), rot("y", 24) @ rot("x", 76), cooked=.5)
    for i, a in enumerate((10, 70, 130, 200, 260)): _mussel(f, (-.05 + .035 * i, .024, .062 - .012 * abs(i - 2)), .058, rot("y", a) @ rot("z", 12), 22)
    for i in range(4): _coin(f, rgb(.96, .62, .12), .015, rgb(.98, .80, .36))(V(.075 + .006 * i, .020, -.06 + .025 * i))
    for i in range(12): a = i * .52; f.leaf((np.cos(a) * .115, .015, np.sin(a) * .115), (np.cos(a), .5, np.sin(a)), .034, .022, LEAF, .3, lobes=3)


def _dish(f, color=rgb(.50, .30, .20), r=.100):
    f.lathe("sheen", [(.001, .002), (r * .84, 0), (r * .90, .008), (r, .046), (r * 1.05, .050), (r * .97, .051), (r * .92, .040)], lambda y, a, n: color * (.92 + .1 * n)[..., None], sides=44, steps=26)


@food
def vegetable_casserole(f):
    _dish(f); f.lathe("broth", [(.092, .038), (.04, .040), (.001, .040)], rgb(.62, .26, .08), sides=34, steps=8, smooth=False)
    colors = [(rgb(.78, .14, .06), rgb(.90, .40, .20)), (rgb(.90, .80, .50), POTATO), (rgb(.30, .44, .14), rgb(.80, .82, .50)), (CARROT, rgb(.95, .6, .2))]
    for r, count in ((.074, 22), (.044, 13), (.016, 5)):
        for i, (x, z, a) in enumerate(ring(count, r)): c, core = colors[i % 4]; f.lathe("sheen", [(.001, -.0018), (.017, -.0018), (.017, .0018), (.012, .0022), (.001, .0022)], lambda y, b, n: mix(c, core, np.clip((y - .58) * 9, 0, 1)), (x, .046, z), rot("y", -np.degrees(a) + 90) @ rot("x", 62), 18, 14, smooth=False)


@food
def stuffed_mushrooms(f):
    _plate(f, .11)
    for x, z in ((-.044, -.012), (.0, .046), (.044, -.012), (.0, -.050), (-.002, -.002)):
        f.lathe("rough", [(.001, 0), (.018, .002), (.027, .014), (.024, .021), (.018, .017), (.001, .014)], lambda y, a, n: mix(rgb(.56, .38, .22), rgb(.34, .20, .11), np.clip(.4 + n * .5, 0, 1)), (x, .009, z), None, 24, 16, rough=.05)
        for i in range(9): f.ball("rough", (x + f.rng.uniform(-.012, .012), .029 + f.rng.uniform(0, .007), z + f.rng.uniform(-.012, .012)), .0062, mix(CRUST, rgb(.92, .74, .36), np.array(f.rng.uniform())) * f.rng.uniform(.8, 1.1), rough=.2, rows=6, cols=8)
        f.leaf((x, .036, z), (1, .4, .4), .018, .007, LEAF, .2, rows=4)


def _crust_rim(f, r, y, color=CRUST):
    for x, z, a in ring(26, r): f.ball("baked", (x, y, z), .0125, color * f.rng.uniform(.78, 1.1), (1, .72, 1), .08, rows=8, cols=10)


@food
def berry_pie(f):
    _dish(f, rgb(.42, .44, .46)); f.lathe("syrup", [(.094, .044), (.05, .050), (.001, .052)], lambda y, a, n: rgb(.55, .05, .05) * (1 + .5 * n)[..., None], sides=34, steps=10, rough=.03, smooth=False)
    _bits(f, .050, .080, [_chunk(f, rgb(.66, .07, .05), .0095, "glossy", (1, 1, 1))], 40)
    for turn in (0, 90):
        for x in np.linspace(-.072, .072, 6):
            half = np.sqrt(max(.094 ** 2 - x ** 2, 1e-4)); s = np.linspace(-1, 1, 24); lift = .060 + .003 * np.sin(s * 11 + (0 if turn else 3.1))
            f.tube("baked", np.stack([np.full(24, x), lift - .006 * s ** 4, s * half], 1) @ rot("y", turn).T, .0068, np.array([CRUST, CRUST * .82, CRUST * 1.08, CRUST_DARK * 1.4, CRUST]), 8, .5)
    _crust_rim(f, .097, .052)


@food
def fruit_tart(f):
    f.lathe("baked", [(.001, 0), (.080, 0), (.094, .024), (.096, .030), (.088, .030), (.082, .020), (.001, .019)], lambda y, a, n: mix(CRUST, CRUST_DARK, np.clip(.25 + .3 * np.abs(np.sin(a * 18)) + n * .3, 0, 1)), sides=108, steps=26, ribs=(36, .03)); f.lathe("syrup", [(.083, .021), (.04, .023), (.001, .023)], rgb(.96, .84, .50), sides=30, steps=6, smooth=False)
    for r, count, c in ((.068, 18, rgb(.94, .62, .28)), (.046, 13, rgb(.66, .72, .26)), (.024, 7, rgb(.94, .66, .10))):
        for x, z, a in ring(count, r): f.ball("glossy", (x, .029, z), .0135, c * f.rng.uniform(.85, 1.1), (1.05, .38, .55), .03, rot("y", -np.degrees(a) + 70) @ rot("z", 24), 9, 14)
    f.ball("glossy", (0, .032, 0), .012, rgb(.66, .07, .05))


@food
def honey_cake(f):
    _plate(f, .12)
    for x, z, y in ((-.034, .012, .009), (.036, .014, .009), (.002, -.038, .009), (.002, .0, .043)):
        f.lathe("baked", [(.001, 0), (.030, 0), (.035, .008), (.035, .024), (.030, .033), (.001, .035)], lambda h, a, n: mix(rgb(.86, .62, .30), rgb(.52, .28, .10), np.clip((h > .62) * .75 + n * .3, 0, 1)), (x, y, z), None, 32, 26, rough=.03); f.lathe("syrup", [(.0315, .0305), (.024, .0355), (.001, .0368)], rgb(.88, .48, .06), (x, y, z), None, 26, 8, ribs=(5, .12), smooth=False)
        for a in f.rng.uniform(0, 6, 3): f.tube("syrup", [(x + np.cos(a) * .031, y + .032, z + np.sin(a) * .031), (x + np.cos(a) * .0365, y + .024, z + np.sin(a) * .0365), (x + np.cos(a) * .0365, y + .012, z + np.sin(a) * .0365)], [.003, .0032, .0042], rgb(.88, .48, .06), 7)


@food
def sweet_bread(f):
    t = np.linspace(0, 1, 90)
    for k in range(3):
        ph = k * TAU / 3; env = np.sin(np.pi * np.clip(t, .03, .97)) ** .45; p = np.stack([.24 * t - .12, .036 * env + .014 * np.sin(2 * (t * TAU * 2.4 + ph)) * env, .030 * np.sin(t * TAU * 2.4 + ph) * env], 1)
        c = mix(rgb(.86, .58, .26), rgb(.48, .24, .08), np.clip(.35 + 14 * (p[:, 1] - .036), 0, 1)); f.tube("glazed", p, .024 * env + .002, c, 14)
    for i in range(44): x = f.rng.uniform(-.095, .095); f.ball("rough", (x, .068 * np.sin(np.pi * (x + .12) / .24) ** .4, f.rng.uniform(-.018, .018)), .0026, CREAM, (1.6, .8, 1), rows=5, cols=6)


@food
def fruit_preserves(f): _jar(f, ("syrup", lambda y, a, n: rgb(.34, .02, .02) * (1 + .6 * n)[..., None]))


def _mug(name, color, clay=CLAY, extra=None, material="broth"):
    def build(f):
        f.lathe("sheen", [(.001, .003), (.032, 0), (.038, .012), (.037, .070), (.040, .082), (.036, .082), (.033, .070), (.032, .02), (.001, .018)], lambda y, a, n: clay * (.92 + .1 * n + .05 * np.sin(y * 90))[..., None], sides=32, steps=44)
        f.lathe(material, [(.0335, .072), (.015, .0725), (.001, .0725)], color, sides=24, steps=6, smooth=False); t = np.linspace(0, 1, 14); f.tube("sheen", np.stack([.036 + .026 * np.sin(np.pi * t), .066 - .048 * t, 0 * t], 1), .0055, clay * .95, 9)
        if extra: extra(f)
    build.__name__ = name; food(build)


_mug("herbal_tea", rgb(.62, .60, .16), rgb(.44, .50, .42), lambda f: [f.leaf((d, .0735, 0), (d * 30, .15, .5), .022, .012, rgb(.26, .5, .2), .0) for d in (-.006, .006)])
_mug("berry_juice", rgb(.60, .05, .07), extra=lambda f: _bits(f, .073, .018, [_chunk(f, rgb(.72, .08, .05), .007, "glossy")], 3))
_mug("fruit_juice", rgb(.94, .60, .14), extra=lambda f: _coin(f, rgb(.96, .62, .12), .017, rgb(.98, .80, .36))(V(.024, .083, 0)))


@food
def restorative(f):
    f.lathe("syrup", [(.001, .004), (.032, .004), (.038, .03), (.030, .056), (.001, .060)], rgb(.42, .66, .24), sides=26, steps=20, smooth=False); f.lathe("glass", [(.030, 0), (.041, .028), (.034, .062), (.014, .084), (.013, .108), (.017, .112)], (1, 1, 1), sides=28, steps=26)
    f.lathe("rough", [(.0125, .100), (.014, .118), (.001, .120)], rgb(.66, .48, .30), sides=14, steps=6); f.leaf((.014, .092, 0), (.8, -.4, .3), .036, .014, LEAF, .3)


@food
def frost_sorbet(f):
    _bowl(f, .066, .050, rgb(.52, .62, .70))
    for x, z, y, c in ((-.020, .008, .050, rgb(.80, .90, .98)), (.021, .010, .050, rgb(.92, .74, .82)), (.0, -.020, .054, rgb(.84, .94, .94))): f.ball("frosty", (x, y, z), .0245, c, (1, .92, 1), .06, rows=16, cols=24)
    _daisy(f, (.004, .076, .004), .022, rgb(.74, .88, .99), rgb(.95, .90, .60), 7, (.1, 1, .2), "frost_glow", .4)


@food
def market_pie(f):
    f.lathe("baked", [(.001, 0), (.078, 0), (.092, .040), (.097, .046), (.086, .052), (.05, .066), (.001, .072)], lambda y, a, n: mix(CRUST, CRUST_DARK, np.clip(.2 + n * .5 + (y > .8) * .15, 0, 1)), sides=60, steps=36, rough=.02); _crust_rim(f, .093, .050)
    for x, z, a in ring(6, .030): f.leaf((x * .3, .073, z * .3), (x, .02, z), .046, .021, CRUST * .86, .25, material="baked", pale=CRUST_DARK)
    f.ball("glossy", (0, .076, 0), .010, rgb(.66, .07, .05))


@food
def festival_platter(f):
    _plate(f, .17); herb = V(-.02, 0, -.02)
    f.lathe("sheen", [(.001, -.07), (.030, -.066), (.044, -.03), (.044, .03), (.032, .064), (.001, .07)], lambda y, a, n: mix(rgb(.54, .25, .10), rgb(.24, .10, .04), np.clip(.35 + n * .6, 0, 1)), (-.01, .055, -.03), rot("y", 24) @ rot("z", 90), 30, 34, rough=.05); _apple(f, (.085, .012, -.055), .028); _apple(f, (.108, .012, .0), .026); _pear(f, (-.105, .012, .045), .026)
    _grapes(f, (.055, .065, .075), .85, 26); [_coin(f, CARROT, .013)(V(-.06 + .02 * i, .021, .085 - .004 * i)) for i in range(5)]
    for i in range(16): a = i * .3927; f.leaf((np.cos(a) * .13, .016, np.sin(a) * .13), (np.cos(a), .5, np.sin(a)), .042, .026, LEAF, .3, lobes=3)


def _biscuits(name, color, dark, top=None, shape=(1, 1, 1)):
    def build(f):
        for i, (x, z, y) in enumerate(((-.034, .008, 0), (.034, .014, 0), (.0, -.032, 0), (.004, .004, .017))):
            f.lathe("baked", [(.001, 0), (.026, .001), (.031, .008), (.026, .015), (.001, .017)], lambda h, a, n: mix(color, dark, np.clip(.25 + n * .6, 0, 1)), (x, y, z), rot("y", i * 40) @ rot("x", 9 if i == 3 else 0), 26, 14, rough=.05, squash=shape)
            if top: top(f, V(x, y + .016, z))
    build.__name__ = name; food(build)


_biscuits("trail_treat", rgb(.72, .50, .28), rgb(.44, .26, .12), lambda f, at: [f.ball("glossy", at + V(f.rng.uniform(-.015, .015), 0, f.rng.uniform(-.015, .015)), .0048, rgb(.68, .08, .05), rows=6, cols=8) for _ in range(4)])
_biscuits("ember_biscuit", rgb(.46, .16, .07), rgb(.14, .05, .03), lambda f, at: [f.ball("ember_soft", at + V(f.rng.uniform(-.016, .016), -.001, f.rng.uniform(-.016, .016)), .0032, rgb(1, .5, .12), rows=6, cols=8) for _ in range(5)])
_biscuits("frost_biscuit", rgb(.86, .90, .94), rgb(.62, .74, .86), lambda f, at: [f.leaf(at, (np.cos(a), .15, np.sin(a)), .020, .008, rgb(.74, .88, .99), .1, material="frost_glow", rows=4) for a in np.arange(6) * 1.047])


@food
def leaf_roll(f):
    for z, y in ((-.028, .018), (.012, .018), (-.008, .050)):
        f.lathe("sheen", [(.001, -.058), (.014, -.057), (.019, -.03), (.019, .03), (.014, .057), (.001, .058)], lambda h, a, n: mix(rgb(.32, .48, .20), rgb(.62, .72, .38), np.clip((np.abs(np.sin(h * 9 + a * 1.5)) < .15) * .7 + n * .2, 0, 1)), (0, y, z), rot("z", 90), 20, 26, rough=.04)
        for x in (-.02, .02): f.lathe("rough", [(.0192, -.0012), (.0205, 0), (.0192, .0012)], rgb(.70, .56, .36), (x, y, z), rot("z", 90), 18, 5, smooth=False)


@food
def fish_cake(f):
    _plate(f, .10)
    for x, z, y in ((-.032, .010, .009), (.034, .014, .009), (.0, -.036, .009), (.002, .002, .029)): f.lathe("baked", [(.001, 0), (.027, .001), (.033, .010), (.027, .020), (.001, .022)], lambda h, a, n: mix(rgb(.84, .58, .26), rgb(.50, .28, .10), np.clip(.35 + n * .8, 0, 1)), (x, y, z), None, 28, 16, rough=.07)
    f.leaf((.0, .052, 0), (1, .3, .2), .030, .011, LEAF, .2)


@food
def recipe_note(f):
    for k, (y, a) in enumerate(((0, -7), (.0016, 5))):
        s, q = np.linspace(-1, 1, 14), np.linspace(-1, 1, 10); p = np.stack([np.broadcast_to(s[:, None] * .055, (14, 10)), y + .010 * np.abs(s)[:, None] ** 4 * np.ones((1, 10)) + .0006, np.broadcast_to(q[None] * .075, (14, 10))], -1) @ rot("y", a).T
        ink = (np.abs(np.sin(q * 16))[None] > .86) * (np.abs(s)[:, None] < .75); f.sheet("cloth_plain", p, mix(rgb(.88, .80, .62), rgb(.30, .20, .12), ink * .75 * k), V(0, -1, 0)); f.sheet("cloth_plain", p - V(0, .0005, 0), rgb(.80, .72, .54), V(0, 1, 0))
    f.ball("glossy", (.030, .006, .052), .010, rgb(.55, .08, .06), (1, .35, 1), .12)


# --- Plants in the ground ------------------------------------------------------

def _bush(f, size, leaves, leaf, width, color, stems=9, spread=.6, lobes=0, fruit=None, **more):
    """Stems from one root with leaves along them. Returns points to hang fruit from."""
    spots = []
    for i in range(stems):
        a = i * 2.4 + f.rng.uniform(-.3, .3); out = spread * f.rng.uniform(.45, 1.05); h = size * f.rng.uniform(.72, 1.08); t = np.linspace(0, 1, 7)
        p = np.stack([np.cos(a) * out * size * t ** 1.2, h * (t - .22 * t ** 3), np.sin(a) * out * size * t ** 1.2], 1); f.tube("leafy", p, [size * .017, size * .006], STEM * f.rng.uniform(.7, 1), 5)
        for k in range(leaves):
            s = .25 + .75 * (k + f.rng.uniform(0, .6)) / leaves; at = np.array([np.interp(s, t, p[:, j]) for j in range(3)]); b = a + f.rng.uniform(-1.7, 1.7) + k * 2.2
            f.leaf(at, (np.cos(b), f.rng.uniform(.1, .7), np.sin(b)), leaf * f.rng.uniform(.75, 1.15), width * f.rng.uniform(.8, 1.1), color * (.75 + .4 * s), .35, lobes=lobes, rows=5, **more)
            if s > .4: spots.append(at)
    return spots


def plant(name):
    def wrap(build): build.__name__ = "plant_" + name; return food(build)
    return wrap


@plant("carrot")
def _(f):
    for x, z in ((0, 0), (.17, .06), (-.10, .14)):
        f.lathe("produce", [(.017, -.04), (.024, .012), (.014, .026), (.001, .024)], rgb(.90, .42, .09), (x, 0, z), None, 14, 8)
        for i in range(9):
            a = i * 2.4; tip = V(x + np.cos(a) * .12, .26 * f.rng.uniform(.75, 1.1), z + np.sin(a) * .12); t = np.linspace(0, 1, 6)[:, None]; p = V(x, .02, z) * (1 - t) + tip * t + V(0, .05, 0) * np.sin(t * 3); f.tube("leafy", p, [.0035, .0015], STEM, 5)
            for k in range(1, 6):
                for s in (1, -1): f.leaf(p[k], unit(tip - V(x, 0, z)) * .5 + V(-np.sin(a) * s, .2, np.cos(a) * s), .058, .020, LEAF, .2, lobes=5, rows=5)


@plant("potato")
def _(f):
    spots = _bush(f, .38, 7, .10, .062, rgb(.24, .38, .15), 9, .75)
    for i in range(3): _daisy(f, spots[i * 7] + V(0, .06, 0), .022, rgb(.86, .82, .92), rgb(.88, .66, .12), 5)
    for x, z in ((.16, .05), (-.12, .13), (.02, -.17)): f.ball("rough", (x, .012, z), .040, rgb(.62, .47, .30), (1.2, .7, 1), .1)


@plant("onion")
def _(f):
    for x, z in ((0, 0), (.14, .05), (-.08, .13), (-.10, -.09)):
        f.lathe("sheen", [(.022, -.03), (.040, .012), (.028, .042), (.012, .062)], lambda h, a, n: mix(rgb(.80, .50, .22), rgb(.60, .30, .12), .5 + .4 * np.sin(a * 13)), (x, 0, z), None, 22, 10)
        for i in range(6): a = i * 2.4; t = np.linspace(0, 1, 9); h = f.rng.uniform(.26, .40); f.tube("leafy", np.stack([x + np.cos(a) * .10 * t ** 1.8, .05 + h * (t - .25 * t ** 4), z + np.sin(a) * .10 * t ** 1.8], 1), [.0075, .0065, .001], np.array([rgb(.70, .76, .50), rgb(.30, .46, .22), rgb(.32, .46, .24)]), 7)


@plant("meadow_mushroom")
def _(f):
    cap = lambda y, a, n: mix(rgb(.90, .80, .64), rgb(.60, .43, .27), np.clip(y * 1.1 - .4 + n * .25, 0, 1))
    for i in range(8): a, r = i * 2.4, .055 * np.sqrt(i); _mushroom(f, V(np.cos(a) * r, -.01, np.sin(a) * r), f.rng.uniform(.06, .13), f.rng.uniform(.035, .070), cap, rgb(.90, .85, .74), tilt=f.rng.uniform(-14, 14))


@plant("glowcap")
def _(f):
    for i in range(10): a, r = i * 2.4, .06 * np.sqrt(i); _mushroom(f, V(np.cos(a) * r, -.01, np.sin(a) * r), f.rng.uniform(.10, .24), f.rng.uniform(.030, .062), lambda y, b, n: mix(rgb(.10, .42, .60), rgb(.45, .92, .95), np.clip((np.sin(b * 6 + y * 18) > .75) * .8 + (y < .5) * .4, 0, 1)), rgb(.62, .74, .80), "glowcap", f.rng.uniform(-14, 14), rgb(.40, .86, .92))


@plant("tomato")
def _(f):
    spots = _bush(f, .62, 8, .13, .085, rgb(.23, .38, .15), 7, .42, 4)
    for i in range(10): r = f.rng.uniform(.028, .040); at = spots[i * 3 % len(spots)] - V(0, .05, 0); ripe = rgb(.80, .12, .05) if i % 4 else rgb(.60, .62, .18); f.lathe("glossy", [(.002, 0), (r * .7, r * .1), (r, r * .8), (r * .6, r * 1.5), (.002, r * 1.55)], ripe, at - V(0, r, 0), None, 16, 10); _calyx(f, at + V(0, r * .55, 0), r * .8)


@plant("bean")
def _(f):
    spots = _bush(f, .70, 9, .11, .080, rgb(.27, .44, .17), 7, .30)
    for i in range(18): at = spots[i * 2 % len(spots)]; t = np.linspace(0, 1, 9); f.tube("sheen", at + np.stack([.012 * np.sin(t * 2 + i), -.12 * t, .010 * t], 1), .0062 * (1 + .2 * np.abs(np.sin(t * 9))) * np.sqrt(np.clip(1 - (2 * t - 1) ** 6, .05, 1)), rgb(.42, .60, .22), 7)


@plant("cabbage")
def _(f): _cabbage(f, (0, -.01, 0), .105, 1.5)


def _vine(f, reach, leaf, color, lobes, arms=5):
    for i in range(arms):
        a = i / arms * TAU + .3; t = np.linspace(0, 1, 14); ang = a + .7 * np.sin(t * 4); p = np.stack([np.cos(ang) * reach * t, .02 + .05 * np.sin(t * 9) ** 2, np.sin(ang) * reach * t], 1); f.tube("leafy", p, [.009, .004], STEM, 6)
        for k in range(2, 14, 2):
            b = ang[k] + (1 if k % 4 else -1) * 1.3; top = p[k] + V(np.cos(b) * .06, .12, np.sin(b) * .06); f.tube("leafy", [p[k], top], .004, STEM, 5); f.leaf(top, (np.cos(b), .15, np.sin(b)), leaf * f.rng.uniform(.8, 1.15), leaf * 1.05, color, .35, lobes=lobes, rows=8)


@plant("pumpkin")
def _(f): _vine(f, .75, .21, rgb(.26, .42, .16), 3); _pumpkin(f, (.24, -.01, .12), .17); _pumpkin(f, (-.30, -.01, -.14), .12)
@plant("melon")
def _(f):
    _vine(f, .70, .17, rgb(.30, .45, .22), 4)
    for x, z, s in ((.22, -.12, 1.0), (-.25, .16, .8)): f.lathe("sheen", [(.002, 0), (.055 * s, .006), (.105 * s, .085 * s), (.080 * s, .165 * s), (.002, .188 * s)], lambda y, a, n: mix(rgb(.58, .66, .32), rgb(.20, .36, .13), np.clip(.5 + .9 * np.sin(a * 9 + n * 1.6) * np.sin(np.pi * y), 0, 1)), (x, -.01, z), rot("z", 12), 60, 20)


def _wild_herb(name, size, leaves, leaf, width, color, stems, spread, flower=None, **more):
    def build(f):
        spots = _bush(f, size, leaves, leaf, width, color, stems, spread, **more)
        if flower:
            for i in range(flower[2]): at = spots[(i * 5 + 3) % len(spots)] + V(0, size * .12, 0); (_daisy(f, at, flower[1], flower[0], rgb(.88, .66, .12), 10) if flower[3] else [f.ball("leafy", at + V(0, k * flower[1], 0), flower[1] * (1.1 - k * .15), flower[0] * f.rng.uniform(.8, 1.15), rough=.2, rows=5, cols=7) for k in range(5)])
    plant(name)(build)


_wild_herb("mint", .36, 9, .068, .042, rgb(.22, .46, .18), 15, .45, (rgb(.72, .60, .82), .010, 10, False), lobes=5)
_wild_herb("rosemary", .58, 34, .042, .0085, rgb(.30, .40, .26), 15, .38, (rgb(.50, .54, .86), .007, 12, False), pale=rgb(.62, .68, .56))
_wild_herb("thyme", .20, 15, .022, .013, rgb(.36, .44, .24), 26, .95, (rgb(.78, .52, .78), .007, 20, False))
_wild_herb("basil", .34, 8, .080, .056, rgb(.24, .50, .12), 11, .42, (rgb(.92, .90, .84), .007, 6, False), fold=-.35, material="glossy_leaf")
_wild_herb("sage", .46, 9, .092, .032, rgb(.50, .56, .44), 14, .55, (rgb(.46, .40, .80), .011, 11, False), pale=rgb(.70, .74, .64))
_wild_herb("feverleaf", .42, 8, .062, .038, rgb(.46, .56, .30), 13, .5, (rgb(.95, .94, .88), .026, 16, True), lobes=5)


@plant("ember_pepper")
def _(f):
    spots = _bush(f, .48, 8, .085, .040, rgb(.20, .32, .13), 8, .5)
    for i in range(13): at = spots[i * 3 % len(spots)]; t = np.linspace(0, 1, 9); a = i * 2.4; f.tube("glossy", at + np.stack([np.cos(a) * .02 * t, -.085 * t + .02 * t ** 3, np.sin(a) * .02 * t], 1), np.interp(t, [0, .15, .6, 1], [.005, .0115, .008, .001]), np.array([rgb(.62, .05, .03), rgb(.86, .16, .03), rgb(1, .62, .12)]), 9); f.ball("ember_soft", at + V(np.cos(a) * .02, -.064, np.sin(a) * .02), .004, rgb(1, .6, .2), rows=5, cols=7)


@plant("frostbloom")
def _(f):
    for i in range(12): a = i * 2.4; f.leaf((0, 0, 0), (np.cos(a), .45, np.sin(a)), f.rng.uniform(.13, .20), .035, rgb(.45, .58, .54), .4, rows=7)
    for x, z, h in ((0, 0, .30), (.08, .05, .22), (-.07, .06, .24), (.01, -.09, .18)):
        f.tube("leafy", [(x * .3, 0, z * .3), (x * .7, h * .6, z * .7), (x, h, z)], [.005, .0035], rgb(.40, .52, .48), 6)
        for k, (count, r, cup) in enumerate(((7, .066, .15), (7, .052, .6), (5, .034, 1.3))): _daisy(f, (x, h + k * .004, z), r, [rgb(.60, .78, .95), rgb(.74, .88, .99), rgb(.92, .97, 1)][k], rgb(.95, .90, .60), count, (x * 2, 1, z * 2), "frost_glow", cup)


@plant("storm_root")
def _(f):
    for i in range(14): a = i * 2.4; f.leaf((0, 0, 0), (np.cos(a), f.rng.uniform(.5, 1.6), np.sin(a)), f.rng.uniform(.20, .32), .060, rgb(.38, .46, .42), .35, lobes=6, rows=9, pale=rgb(.72, .70, .90))
    f.lathe("rough", [(.055, -.06), (.060, .012), (.034, .052), (.001, .058)], rgb(.40, .36, .54), sides=18, steps=10, rough=.09); f.tube("leafy", [(0, .04, 0), (.01, .26, 0), (0, .48, 0)], [.009, .005], rgb(.42, .40, .50), 7)
    for i in range(30): a = i * 2.4; y = .30 + .006 * i; r = .030 * (1 - i / 34) + .006; f.ball("storm_glow", (np.cos(a) * r + .01 * (1 - (y - .26) / .2), y, np.sin(a) * r), .0085, rgb(.66, .70, 1), rows=6, cols=8)


@plant("tide_kelp")
def _(f):
    for i in range(16):
        a = i * 2.4; r0 = .05 * np.sqrt(i); h = f.rng.uniform(.16, .30); s, q = np.linspace(0, 1, 12), np.linspace(-1, 1, 4); w = .030 * np.sin(np.pi * s ** .6) ** .6 + .004; d = V(np.cos(a), 0, np.sin(a)); side = V(-d[2], 0, d[0])
        c = d * r0 + d * (s ** 1.4 * .30)[:, None] + V(0, 1, 0) * (h * np.sin(s * 2.7))[:, None]; p = c[:, None] + side * (w[:, None] * q[None])[..., None] + V(0, 1, 0) * (.014 * np.sin(s * 17 + i)[:, None] * q[None])[..., None]; f.sheet("wet_leaf", p, mix(rgb(.12, .28, .20), rgb(.36, .44, .17), np.abs(q)[None] * np.ones((12, 1))) * f.rng.uniform(.8, 1.2), c.mean(0) - V(0, 1, 0))
    for i in range(12): a = i * 2.4; f.ball("glossy", (np.cos(a) * .05 * np.sqrt(i), .10 + .02 * (i % 4), np.sin(a) * .05 * np.sqrt(i)), .012, rgb(.42, .46, .20), rows=7, cols=9)


@plant("mussels")
def _(f):
    f.ball("rock", (0, .02, 0), .24, lambda h, a, n: mix(rgb(.95, .95, .92), rgb(.60, .66, .58), np.clip(.5 + n, 0, 1)), (1.25, .55, 1), .10, rows=22, cols=32)
    for i in range(46):
        a, u = i * 2.4, 1 - i / 60; r = np.sqrt(max(1 - u * u, 0)); n = V(np.cos(a) * r, u, np.sin(a) * r); at = n * V(.30, .135, .24) + V(0, .02, 0)
        if at[1] > .02: x = unit(np.cross(n, V(.2, .9, .4))); _mussel(f, at, f.rng.uniform(.060, .085), np.stack([n * .8 + x * .6, x * .8 - n * .6, np.cross(n * .8 + x * .6, x * .8 - n * .6)], 1))


@plant("egg")
def _(f):
    _straw_nest(f, (0, 0, 0), .20, 190)
    for x, z, a in ((-.06, .02, 20), (.055, .04, 130), (.0, -.065, 250), (.01, .02, 80)): _egg(f, (x, .035, z), .036, rot("y", a) @ rot("z", 62))


@plant("honey")
def _(f):
    """A wild hive in a hollow stump."""
    bark = lambda y, a, n: mix(rgb(.34, .25, .17), rgb(.16, .11, .07), np.clip(.5 + .6 * np.sin(a * 23 + n * 3) + n * .2, 0, 1))
    f.lathe("rough", [(.32, -.10), (.24, .06), (.20, .30), (.19, .60), (.21, .70), (.16, .70), (.12, .56), (.001, .54)], bark, sides=70, steps=36, ribs=(9, .09), rough=.05)
    for i in range(5):  # Combs hanging side by side, each pitted with cells.
        x = (i - 2) * .046; r = .125 - .018 * abs(i - 2)
        cells = lambda h, a, n: mix(rgb(.92, .66, .24), rgb(.46, .22, .05), np.clip((np.sin(a * 21) * np.sin(h * 48 + (np.floor(a * 3.3) % 2) * 1.6) > .25) * .8 + n * .2, 0, 1))
        f.ball("syrup_wax", (x, .64 + .012 * (i % 2), 0), r, cells, (.15, 1.12, 1), .05, rows=52, cols=66)
    for i in range(7): a = i * .9; f.tube("syrup", [(np.cos(a) * .115, .62, np.sin(a) * .115), (np.cos(a) * .19, .60, np.sin(a) * .19), (np.cos(a) * .215, .46 - .05 * (i % 3), np.sin(a) * .215)], [.010, .009, .013], rgb(.92, .52, .06), 7)


def _sapling(name, hang, bare_color=rgb(.24, .38, .15), count=16):
    """A young fruit tree, once with fruit and once picked bare."""
    def tree(f, with_fruit):
        t = np.linspace(0, 1, 9); trunk = np.stack([.10 * np.sin(t * 3), 1.15 * t, .06 * np.sin(t * 4)], 1); f.tube("rough", trunk, [.075, .055, .045], WOOD, 11); spots = []
        for i in range(11):
            a = i * 2.4; s = .45 + .55 * i / 10; base = np.array([np.interp(s, t, trunk[:, j]) for j in range(3)]); reach = .85 * (1.15 - .5 * s); q = np.linspace(0, 1, 9)
            p = base + np.stack([np.cos(a + q * .5) * reach * q, (.95 * q - .30 * q ** 2) * (.5 + .6 * s), np.sin(a + q * .5) * reach * q], 1); f.tube("rough", p, [.030, .016, .006], WOOD * f.rng.uniform(.85, 1.1), 7)
            for k in range(2, 9):
                for m in range(11): b = f.rng.uniform(0, TAU); d = V(np.cos(b), f.rng.uniform(-.35, .9), np.sin(b)); at = p[k] + d * f.rng.uniform(.0, .13); f.leaf(at, d, f.rng.uniform(.10, .165), f.rng.uniform(.05, .075), bare_color * f.rng.uniform(.75, 1.25), .45, rows=4)
                if k > 3: spots.append(p[k])
        if with_fruit:
            order = f.rng.permutation(len(spots))[:count]
            for i in order: at = spots[i] + V(f.rng.uniform(-.06, .06), -.09, f.rng.uniform(-.06, .06)); f.tube("rough", [at + V(0, .10, 0), at], .003, WOOD, 5); hang(f, at)
    plant(name)(lambda f: tree(f, True)); plant(name + "_bare")(lambda f: tree(f, False))


_sapling("apple", lambda f, at: _apple(f, at - V(0, .085, 0), .052, leaf=False)); _sapling("pear", lambda f, at: _pear(f, at - V(0, .115, 0), .044), rgb(.27, .42, .15))
_sapling("peach", lambda f, at: f.ball("rough", at - V(0, .045, 0), .050, lambda y, a, n: mix(rgb(.93, .62, .30), rgb(.80, .22, .16), np.clip(.5 + .5 * np.sin(a) + n * .25, 0, 1)), rows=12, cols=18), rgb(.30, .44, .16))
_sapling("citrus", lambda f, at: _citrus(f, at - V(0, .085, 0), .046), rgb(.15, .30, .10)); _sapling("wild_grapes", lambda f, at: _grapes(f, at, 1.6, 18, fine=7), rgb(.33, .46, .18), 14)


def run(name):
    f = Food(name); f.rng = np.random.default_rng(sum((i + 3) * ord(c) for i, c in enumerate(name.replace("_bare", "")))); MADE[name](f); f.save()
    return name, sum(len(p[2]) for parts in f.parts.values() for p in parts)


if __name__ == "__main__":
    names = sys.argv[1:] or list(MADE)
    for name, triangles in map(run, names): print(name, triangles, end="; ")
    print(len(names), "models")
