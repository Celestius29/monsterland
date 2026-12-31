"""Models houses, furniture and everything else that stands in a settlement.

Run: python tools/build_village.py [names]
Writes assets/models/village/*.glb and data/pieces/*.tres. Fronts face +Z. Buildings
reach below ground, so that uneven land never shows under them.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_items
from build_items import Model, V, rot
from build_creature_data import Raw, Tres, name

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/models/village"
PIECES = {}


class Piece(Model):
    """A model that also collects its collision boxes."""

    def __init__(self, id, title, **facts):
        super().__init__(id)
        self.solid, self.title, self.facts = [], title, facts
        PIECES[id] = self

    def wall_off(self, size, at, tilt=0.0):
        self.solid.append((V(*at), V(*size), float(tilt)))

    def beam(self, size, at, turn=None, shade=None):
        self.box("timber", size, at, turn, .018, self.rng.uniform(.50, .66) if shade is None else shade)

    def plank(self, size, at, turn=None, shade=None):
        self.box("timber", size, at, turn, .008, self.rng.uniform(.78, 1.05) if shade is None else shade)

    def prism(self, material, outline, thick, at, turn=None, shade=1.0):
        """A flat convex outline in the XY plane, given some thickness."""
        o = np.array(outline, float); turn = np.eye(3) if turn is None else turn
        if np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]) < 0:
            o = o[::-1]
        n = len(o)
        place = lambda p: np.asarray(p) @ turn.T + np.array(at, float)
        for s in (1, -1):
            p = np.c_[o, np.full(n, s * thick / 2)]
            f = np.array([[0, i, i + 1] for i in range(1, n - 1)])
            self.add(material, place(p), np.tile(turn @ V(0, 0, s), (n, 1)), o, f if s > 0 else f[:, ::-1], shade)
        for i in range(n):
            a, b = o[i], o[(i + 1) % n]
            side = V(b[1] - a[1], a[0] - b[0], 0); length = np.linalg.norm(side)
            q = [[*a, thick / 2], [*a, -thick / 2], [*b, -thick / 2], [*b, thick / 2]]
            self.add(material, place(q), np.tile(turn @ (side / length), (4, 1)), [[0, 0], [0, thick], [length, thick], [length, 0]], [[0, 1, 2], [0, 2, 3]], shade)

    def finish(self):
        self.save()
        facts = dict(self.facts)
        tint = facts.pop("tint", None)
        light = facts.pop("light", None)
        extra = {}
        if tint:
            extra["tint"] = Raw("Color(%s, %s, %s, 1)" % tint)
        if light:
            extra.update(light_energy=float(light[0]), light_offset=Raw("Vector3(%s, %s, %s)" % light[1]), light_color=Raw("Color(%s, %s, %s, 1)" % light[2]))
        station = facts.pop("station", None)
        if station:
            extra["station"] = name(station)
        points = lambda rows: Raw("PackedVector3Array(%s)" % ", ".join("%g" % round(float(v), 3) for row in rows for v in row))
        Tres("BuildPieceDefinition", "building/build_piece_definition").save(f"data/pieces/{self.name}.tres", id=name(self.name), display_name=self.title,
             model=f"res://assets/models/village/{self.name}.glb", snap=facts.pop("snap", 2), box_centers=points([s[0] for s in self.solid]), box_sizes=points([s[1] for s in self.solid]),
             box_tilts=Raw("PackedFloat32Array(%s)" % ", ".join("%g" % s[2] for s in self.solid)), **extra, **facts)


# --- Buildings ---

FOOT, WALL, THICK = .55, 2.55, .22


def wall(m, start, yaw, length, openings=(), rail=True):
    """A framed wall from `start` along its own x. Openings: (from, to, sill, head)."""
    t = rot("y", yaw); start = V(*start)
    at = lambda x, y, z=0: start + t @ V(x, y, z)
    is_door = lambda o: o[2] <= FOOT
    doors = [o for o in openings if is_door(o)]
    runs, x = [], 0.0
    for a, b, _, _ in sorted(doors):
        runs.append((x, a)); x = b
    runs.append((x, length))
    for a, b in runs:
        m.box("masonry", (b - a, FOOT + 1.3, THICK + .10), at((a + b) / 2, (FOOT - 1.3) / 2), t, .03, m.rng.uniform(.82, .95), 0)
        m.beam((b - a, .14, THICK + .04), at((a + b) / 2, FOOT + .07), t)
        size = np.abs(t @ V(b - a, 0, THICK + .06)); m.wall_off((size[0], WALL + .3, size[2]), at((a + b) / 2, (WALL - .3) / 2))
    for a, b, _, head in doors:
        size = np.abs(t @ V(b - a, 0, THICK)); m.wall_off((size[0], WALL - head, size[2]), at((a + b) / 2, (WALL + head) / 2))
    m.beam((length + .1, .20, THICK + .06), at(length / 2, WALL - .10), t)
    marks = sorted({round(v, 3) for a, b, _, _ in openings for v in (a - .07, b + .07)})
    posts = [.09] + marks + [length - .09]
    full = [.09]
    for a, b in zip(posts, posts[1:]):  # Extra posts where a panel would be too wide.
        gap = any(o[0] - .08 <= a and o[1] + .08 >= b for o in openings)
        n = 1 if gap else max(int(np.ceil((b - a) / 1.35)), 1)
        full += [a + (b - a) * i / n for i in range(1, n + 1)]
    for x in full:
        m.beam((.15, WALL - FOOT, THICK + .03), at(x, (WALL + FOOT) / 2), t)
    for a, b in zip(full, full[1:]):
        hole = next((o for o in openings if o[0] - .08 <= a and o[1] + .08 >= b), None)
        low, high = FOOT + .1, WALL - .15
        spans = [(low, high)] if not hole else [(low, hole[2]), (hole[3], high)]
        for lo, hi in spans:
            if hi - lo > .05:
                m.box("plaster", (b - a - .10, hi - lo, THICK - .06), at((a + b) / 2, (lo + hi) / 2), t, .004, m.rng.uniform(.93, 1.05), 0)
        if hole:
            for y in ([hole[3]] if is_door(hole) else [hole[2], hole[3]]):
                m.beam((b - a, .12, THICK + .05), at((a + b) / 2, y), t)
        elif rail and b - a > .7:
            if m.rng.random() < .55:
                tilt = 34 if m.rng.random() < .5 else -34
                m.beam((.10, min((high - low) * 1.05, (b - a) / .56), THICK - .01), at((a + b) / 2, (low + high) / 2), t @ rot("z", tilt))
            else:
                m.beam((b - a, .10, THICK - .01), at((a + b) / 2, low + (high - low) * .48), t)
    for o in openings:
        if not is_door(o):
            window(m, at((o[0] + o[1]) / 2, (o[2] + o[3]) / 2), t, o[1] - o[0], o[3] - o[2])


def window(m, at, t, w, h):
    p = lambda x, y, z: at + t @ V(x, y, z)
    m.box("window", (w - .02, h - .1, .012), p(0, 0, .02), t, .001, 1.0)
    for x in np.linspace(-w / 2, w / 2, 4)[1:-1]:
        m.beam((.022, h, .03), p(x, 0, .03), t, .5)
    for y in (-h / 6, h / 6):
        m.beam((w, .022, .03), p(0, y, .03), t, .5)
    m.beam((w + .3, .06, .22), p(0, -h / 2 - .02, .16), t)
    for s in (1, -1):  # Shutters, folded back.
        turn = t @ rot("y", s * 9)
        c = s * (w / 2 + .10 + w * .25)
        for i in range(3):
            m.box("paint", (w * .165, h + .02, .028), p(c + (i - 1) * w * .168, 0, .155), turn, .006, m.rng.uniform(.8, 1.05))
        for y in (-h * .3, h * .3):
            m.beam((w * .48, .07, .022), p(c, y, .18), turn)


def door(m, at, t, w=1.06, h=1.98, swing=104):
    """A plank door standing open into the room. `at` is the hinge."""
    turn = t @ rot("y", swing)
    p = lambda x, y, z=0: at + turn @ V(x, y, z)
    for i in range(5):
        m.plank((w / 5 - .006, h, .05), p((i + .5) * w / 5, h / 2 + .08), turn, m.rng.uniform(.55, .72))
    for y in (.35, h - .3):
        m.box("iron", (w * .82, .055, .012), p(w * .42, y + .06, .032), turn, .003, .5)
    m.rod("iron", p(w - .12, h * .52, .03), p(w - .12, h * .52, .09), .022, .022, 8, .5)


def thatch(m, width, depth, base, slope=47, eave=.50, verge=.38, thick=.27):
    """A thatched gable roof with its ridge along x, laid in courses."""
    half = depth / 2
    rise = half * np.tan(np.radians(slope))
    for s in (1, -1):
        t = rot("y", 0 if s > 0 else 180) @ rot("x", slope)
        down = t @ V(0, 0, 1); out = t @ V(0, 1, 0)
        top = V(0, base + rise, 0)
        length = half / np.cos(np.radians(slope)) + eave
        rows = 6
        for r in range(rows):
            step = length / rows
            columns = int(width / 1.15) + 1
            edges = np.linspace(-width / 2 - verge, width / 2 + verge, columns + 1)
            edges[1:-1] += m.rng.uniform(-.38, .38, columns - 1)  # So that the seams do not line up.
            for c in range(columns):
                mid = top + down * (step * (r + .5) + .05) + out * (thick * .5 + .02 + m.rng.uniform(-.012, .018))
                turn = t @ rot("x", 4.5) @ rot("y", m.rng.uniform(-.8, .8))
                m.box("thatch", (edges[c + 1] - edges[c] + .03, thick, step + .17), mid + V((edges[c] + edges[c + 1]) / 2, 0, 0), turn, .05, m.rng.uniform(.86, 1.08), 2)
        for x in np.linspace(-width / 2 + .1, width / 2 - .1, max(int(width / 1.1), 3)):
            m.beam((.09, .13, length), top + down * (length / 2) + V(x, 0, 0) - out * .07, t)
        for y in (.35, .75):
            m.beam((width + .5, .07, .07), top + down * (length * y) - out * .0, t)
        mid = top + down * (length / 2) + out * .13
        m.wall_off((width + verge * 2, .30, length), mid, slope * s)
    for c in range(int(width / .9) + 1):
        x = -width / 2 - verge + .45 + c * .9
        if x < width / 2 + verge:
            m.lump("thatch", (x, base + rise + .20, 0), .5, (1.05, .42, .62), .05, m.rng.uniform(.85, 1.0), 9, 13)
    for s in (1, -1):
        m.rod("bark", (-width / 2 - verge, base + rise + .15, s * .34), (width / 2 + verge, base + rise + .15, s * .34), .022, .022, 6)
    return rise


def gable(m, x, depth, base, slope, side):
    rise = (depth / 2) * np.tan(np.radians(slope))
    t = rot("y", 90 * side)
    m.prism("plaster", [(-depth / 2, 0), (depth / 2, 0), (0, rise)], THICK - .06, (x, base - .02, 0), t, m.rng.uniform(.93, 1.02))
    m.beam((.14, rise - .1, THICK + .03), (x, base + rise / 2 - .1, 0))
    for s in (1, -1):
        m.beam((THICK + .04, .15, (depth / 2) / np.cos(np.radians(slope))), (x, base + rise / 2 - .08, s * depth / 4), rot("x", slope * s))
    m.beam((THICK + .03, .12, depth * .52), (x, base + rise * .46, 0))
    m.wall_off((THICK, rise * .55, depth * .55), (x, base + rise * .28, 0))


def chimney(m, x, z, top, side):
    """Stands outside the gable, with an open hearth on the inside."""
    m.box("masonry", (.75, top * .52 + 1.2, 1.5), (x + side * .30, (top * .52 - 1.2) / 2, z), None, .04, .82, 1)
    m.box("masonry", (.62, .25, 1.15), (x + side * .32, top * .52 + .08, z), rot("z", side * -8), .06, .8, 1)
    m.box("masonry", (.60, top * .5, .78), (x + side * .34, top * .74, z), None, .04, .86, 1)
    m.box("stone", (.74, .10, .92), (x + side * .34, top * .985, z), None, .02, .8)
    for i in (-1, 1): m.rod("rust", (x + side * .34, top, z + i * .17), (x + side * .34, top + .34, z + i * .17), .12, .10, 10)
    inner = x - side * .16
    for s in (1, -1): m.box("masonry", (.55, 1.15, .30), (inner, .60, z + s * .62), None, .03, .8, 1)
    m.beam((.62, .20, 1.75), (inner - side * .02, 1.22, z)); m.box("masonry", (.50, 1.35, 1.35), (inner + side * .03, 1.95, z), None, .05, .85, 1)
    m.box("char", (.04, 1.05, .95), (inner + side * .24, .6, z)); m.box("stone", (.95, .10, 1.55), (inner - side * .18, .07, z), None, .03, .7)
    for k in range(3): m.rod("char", (inner - side * .10, .17 + k * .05, z - .28 + k * .06), (inner + side * .08, .19 + k * .05, z + .26 - k * .05), .055, .05, 8)
    m.lump("ember", (inner, .15, z), .22, (.9, .35, 1.3), .15, rows=6, cols=12)
    m.wall_off((.9, top, 1.5), (x + side * .25, top / 2, z)); m.wall_off((.5, 1.3, 1.5), (inner, .65, z))


def house(id, title, w, d, front, back=(), left=(), right=(), hearth=-1, slope=47, tint=(.22, .33, .30)):
    m = Piece(id, title, tint=tint, light=(1.7, (hearth * (w / 2 - .9), 1.0, 0), (1.0, .55, .24)))
    doors = [o for o in front if o[2] <= FOOT]
    wall(m, (-w / 2, 0, d / 2 - THICK / 2), 0, w, front)
    wall(m, (w / 2, 0, -d / 2 + THICK / 2), 180, w, back)
    wall(m, (-w / 2 + THICK / 2, 0, -d / 2 + THICK), -90, d - THICK * 2, left)
    wall(m, (w / 2 - THICK / 2, 0, d / 2 - THICK), 90, d - THICK * 2, right)
    for x in (-1, 1):
        for z in (-1, 1): m.beam((.24, WALL - FOOT, .24), (x * (w / 2 - .11), (WALL + FOOT) / 2, z * (d / 2 - .11)))
    n = int(d / .30)
    for i in range(n): m.plank((w - .3, .05, (d - .3) / n - .008), (0, .055 + m.rng.uniform(-.003, .003), -d / 2 + .15 + (i + .5) * (d - .3) / n), None, m.rng.uniform(.55, .8))
    m.wall_off((w - .2, .6, d - .2), (0, -.22, 0))
    rise = thatch(m, w, d, WALL, slope)
    for s in (1, -1): gable(m, s * (w / 2 - THICK / 2), d, WALL, slope, s)
    for x in np.linspace(-w / 2, w / 2, 4)[1:-1]: m.beam((.16, .20, d - .2), (x, WALL - .02, 0))
    if hearth: chimney(m, hearth * (w / 2), 0, WALL + rise + .75, hearth)
    for a, b, _, head in doors:
        x = -w / 2 + a
        door(m, V(x + .05, 0, d / 2 - THICK), np.eye(3))
        m.box("stone", (b - a + .5, .30, .75), (x + (b - a) / 2, -.07, d / 2 + .30), None, .05, .8); m.wall_off((b - a + .5, .30, .75), (x + (b - a) / 2, -.08, d / 2 + .30))
        for s in (0, 1): m.beam((.10, .10, .62), (x + s * (b - a), head + .22, d / 2 + .24), rot("x", 30))  # A little roof over the step.
        m.box("thatch", (b - a + .7, .16, .80), (x + (b - a) / 2, head + .42, d / 2 + .30), rot("x", 24), .04, .95, 2)
        lamp(m, V(x + b - a + .32, 1.95, d / 2 + .02))
    m.finish()


def lamp(m, at):
    m.beam((.05, .05, .24), at + V(0, .18, .10)); m.rod("iron", at + V(0, .17, .18), at + V(0, .10, .18), .006, .006, 6)
    for y in (-.13, .09): m.box("iron", (.14, .02, .14), at + V(0, y, .18), None, .004, .6)
    m.box("lamp", (.09, .19, .09), at + V(0, -.02, .18), None, .01, 1.0)
    for x in (-.058, .058):
        for z in (-.058, .058): m.box("iron", (.012, .20, .012), at + V(x, -.02, .18 + z), None, .002, .6)


def buildings():
    house("cottage", "Cottage", 6.4, 5.2, [(.9, 1.9, .85, 1.95), (3.2, 4.3, 0, 2.08), ], [(2.4, 3.5, .95, 1.95)], [], [(1.6, 2.7, .95, 1.95)], -1)
    house("herbalist_cottage", "Herbalist's Cottage", 5.6, 5.0, [(.7, 1.8, 0, 2.08), (3.0, 4.2, .85, 1.95)], [(1.8, 2.9, .95, 1.95)], [(1.5, 2.6, .95, 1.95)], [], 1, 50, (.32, .20, .28))
    house("farmhouse", "Farmhouse", 7.4, 5.4, [(1.0, 2.1, .85, 1.95), (3.4, 4.5, 0, 2.08), (5.3, 6.4, .85, 1.95)], [(1.4, 2.5, .95, 1.95), (4.6, 5.7, .95, 1.95)], [], [], -1, 46, (.30, .19, .12))
    house("hall", "Greenvale Hall", 10.4, 7.0, [(1.0, 2.3, .85, 2.0), (2.9, 4.2, .85, 2.0), (5.2, 6.4, 0, 2.12), (7.2, 8.6, .85, 2.0)], [(1.5, 2.8, .95, 2.0), (6.8, 8.1, .95, 2.0)], [], [(2.4, 3.8, .95, 2.0)], -1, 45, (.18, .28, .38))
    m = Piece("smithy", "Smithy", light=(2.2, (-1.4, 1.2, -.9), (1.0, .48, .18)))
    for x in (-2.6, 2.6):
        for z in (-1.9, 1.9):
            m.beam((.22, 3.4, .22), (x, .85, z)); m.wall_off((.24, 2.6, .24), (x, 1.3, z))
            m.box("stone", (.42, .7, .42), (x, -.12, z), None, .05, .8)
            for s in ((1, 0),): m.beam((.09, .95, .09), (x - np.sign(x) * .34, 2.18, z), rot("z", np.sign(x) * 45))
    for z in (-1.9, 1.9): m.beam((5.7, .20, .20), (0, 2.5, z))
    for x in (-2.6, 0, 2.6): m.beam((.18, .20, 4.1), (x, 2.42, 0))
    wall(m, (2.6, 0, -1.9), 180, 5.2, [], True)
    thatch(m, 5.4, 4.2, 2.6, 36, .45, .3)
    for s in (1, -1): gable(m, s * 2.62, 4.0, 2.58, 36, s)
    m.box("masonry", (1.7, 1.5, 1.3), (-1.5, .25, -1.05), None, .05, .85, 0); m.box("masonry", (1.3, 3.6, .8), (-1.5, 3.0, -1.35), None, .06, .82, 1); m.lump("char", (-1.5, 1.0, -.85), .42, (1.2, .28, .9), .1); m.lump("ember", (-1.5, 1.03, -.75), .26, (1.2, .35, .9), .16, rows=6, cols=12)
    m.wall_off((1.7, 1.4, 1.3), (-1.5, .5, -1.05)); m.wall_off((1.3, 3, .8), (-1.5, 2.5, -1.35))
    for i in range(4): m.box("leather", (.62, .09, .46), (-.30, .62 + i * .10, -1.0), rot("z", 4 - i * 3), .03, .8)  # Bellows.
    m.beam((.72, .05, .52), (-.30, 1.02, -1.0), rot("z", -7)); m.beam((.10, .6, .10), (-.30, .28, -1.0))
    m.rod("timber", (1.0, -.2, .1), (1.0, .56, .1), .27, .25, 14, .7)  # Anvil on its stump.
    m.box("iron", (.26, .10, .18), (1.0, .61, .1), None, .02, .55); m.box("iron", (.14, .12, .12), (1.0, .71, .1), None, .02, .55); m.box("iron", (.42, .12, .16), (1.02, .82, .1), None, .015, .75); m.rod("iron", (1.23, .83, .1), (1.46, .85, .1), .058, .012, 10, .75)
    m.wall_off((.55, .9, .5), (1.0, .43, .1)); m.beam((.03, .30, .03), (.92, .90, .06), rot("z", 78), .9); m.box("iron", (.12, .055, .055), (.78, .905, .07), None, .008, .6)
    m.beam((1.9, .06, .42), (1.5, 1.0, -1.55)); m.wall_off((1.9, 1.0, .42), (1.5, .5, -1.55))
    for i, (x, l) in enumerate(((.8, .55), (1.05, .48), (1.4, .62), (1.7, .5), (2.05, .58))): m.rod("iron" if i % 2 else "timber", (x, 1.95, -1.73), (x, 1.95 - l, -1.72), .013, .013, 7, .7); m.box("iron", (.12, .05, .03), (x, 1.93, -1.70), None, .006, .6)
    m.beam((1.7, .07, .05), (1.4, 1.98, -1.76)); m.finish()


# --- Furniture and yard ---

def barrel(m, at, r=.29, h=.82, material="timber"):
    at = V(*at); rows = 7
    ys = np.linspace(0, h, rows); rs = r * (1 - .16 * (2 * ys / h - 1) ** 2)
    for i in range(rows - 1): m.rod(material, at + V(0, ys[i], 0), at + V(0, ys[i + 1], 0), rs[i], rs[i + 1], 14, .8, caps=False)
    for y in (.12, .30, .70, .88): m.rod("iron", at + V(0, h * y - .018, 0), at + V(0, h * y + .018, 0), r * (1 - .16 * (2 * y - 1) ** 2) + .006, None, 14, .5, caps=False)
    m.rod(material, at + V(0, h - .05, 0), at + V(0, h - .04, 0), rs[-1] - .005, None, 14, .65); m.rod(material, at, at + V(0, .02, 0), rs[0], None, 14, .6)


def crate(m, at, s=.55, turn=None, fill=None):
    at = V(*at); t = np.eye(3) if turn is None else turn
    for k in range(3):
        y = s * (.17 + k * .33)
        for z in (-1, 1): m.plank((s, s * .29, .025), at + t @ V(0, y, z * s * .5), t)
        for x in (-1, 1): m.plank((.025, s * .29, s), at + t @ V(x * s * .5, y, 0), t)
    for x in (-1, 1):
        for z in (-1, 1): m.beam((.05, s, .05), at + t @ V(x * s * .44, s / 2, z * s * .44), t)
    m.plank((s * .95, .03, s * .95), at + V(0, .06, 0), t)
    if fill:
        for i in range(16):
            p = m.rng.uniform(-.38, .38, 2) * s
            m.lump(fill[0], at + t @ V(p[0], s * .86 + m.rng.uniform(-.02, .05), p[1]), fill[1], fill[2] if len(fill) > 2 else (1, .9, 1), .06, m.rng.uniform(.75, 1.1), 6, 9)


def sack(m, at, h=.5, lean=0):
    at = V(*at); t = rot("z", lean)
    for a, b, ra, rb in ((0, .10, .17, .22), (.10, .30, .22, .21), (.30, .40, .21, .10), (.40, .44, .10, .055), (.44, .52, .055, .10)): m.rod("sacking", at + t @ V(0, a * h * 2, 0), at + t @ V(0, b * h * 2, 0), ra * h * 2, rb * h * 2, 12, .95, caps=False)
    m.rod("bark", at + t @ V(0, .425 * h * 2, 0), at + t @ V(0, .445 * h * 2, 0), .06 * h * 2, None, 10)


def pot(m, at, r, material="iron", shade=.35):
    at = V(*at); ys = np.linspace(-.9, .55, 8); rs = np.sqrt(np.clip(1 - ys ** 2 * .92, .05, 1)) * r
    for i in range(7): m.rod(material, at + V(0, ys[i] * r, 0), at + V(0, ys[i + 1] * r, 0), rs[i], rs[i + 1], 16, shade, caps=i == 0)
    m.rod(material, at + V(0, .55 * r, 0), at + V(0, .62 * r, 0), rs[-1] * 1.08, rs[-1] * 1.08, 16, shade, caps=False)


def logs(m, at, r=.4, ember=True):
    at = V(*at)
    for i in range(6):
        a = i / 6 * 6.283 + .3; m.rod("char", at + V(np.cos(a) * r * .95, .05, np.sin(a) * r * .95), at + V(np.cos(a) * .06, .24, np.sin(a) * .06), .05, .035, 8)
    if ember: m.lump("ember", at + V(0, .04, 0), r * .75, (1, .22, 1), .15, rows=6, cols=14)


def furniture():
    m = Piece("bed", "Bed", comfort=3, tint=(.36, .16, .13), station="bed")
    for z, h in ((-.98, 1.0), (.98, .62)):
        for x in (-.47, .47): m.beam((.09, h, .09), (x, h / 2, z)); m.lump("timber", (x, h + .02, z), .06, (1, .8, 1), .02, .6)
        m.plank((.90, h * .45, .04), (0, h * .70, z), None, .7)
    for x in (-.47, .47): m.beam((.06, .16, 1.9), (x, .33, 0))
    m.box("linen", (.88, .16, 1.88), (0, .44, 0), None, .06, .95); m.box("cloth", (.96, .10, 1.28), (0, .50, .32), rot("x", 0), .045, .95); m.box("cloth", (.98, .06, .26), (0, .545, -.24), None, .03, 1.15)
    m.box("linen", (.62, .13, .34), (0, .56, -.74), rot("x", -9), .06, 1.1); m.wall_off((1.0, .58, 2.04), (0, .29, 0)); m.finish()
    m = Piece("table", "Table", comfort=2)
    for i in range(4): m.plank((1.9, .055, .215), (0, .755, -.33 + i * .22))
    for x in (-.74, .74):
        for z in (-.30, .30): m.beam((.09, .74, .09), (x, .37, z))
        m.beam((.06, .10, .56), (x, .22, 0))
    m.beam((1.45, .09, .06), (0, .22, 0)); m.rod("clay", (.35, .785, .05), (.35, .80, .05), .13, .15, 14, .9); m.rod("timber", (-.4, .785, -.1), (-.4, .89, -.1), .045, .042, 12, .8)
    m.rod("clay", (-.05, .785, .12), (-.05, .93, .12), .07, .085, 12, .7); m.rod("clay", (-.05, .93, .12), (-.05, 1.02, .12), .085, .05, 12, .7); m.wall_off((1.9, .80, .9), (0, .40, 0)); m.finish()
    m = Piece("bench", "Bench", comfort=1, station="seat")
    m.plank((1.7, .06, .32), (0, .43, 0))
    for x in (-.62, .62): m.beam((.08, .42, .28), (x, .21, 0), rot("z", np.sign(x) * 5))
    m.beam((1.2, .07, .05), (0, .24, 0)); m.wall_off((1.7, .46, .32), (0, .23, 0)); m.finish()
    m = Piece("chair", "Chair", comfort=1, station="seat")
    m.plank((.44, .045, .42), (0, .44, 0))
    for x in (-.18, .18): m.beam((.05, .44, .05), (x, .22, .17)); m.beam((.05, 1.0, .05), (x, .5, -.19), rot("x", -4))
    for y in (.62, .78, .93): m.plank((.40, .07, .025), (0, y, -.215), rot("x", -4))
    m.wall_off((.46, .9, .44), (0, .45, 0)); m.finish()
    m = Piece("rug", "Rug", comfort=2, tint=(.40, .13, .10)); m.box("cloth", (1.9, .02, 1.3), (0, .012, 0), None, .006, .9); m.box("linen", (1.7, .024, 1.1), (0, .012, 0), None, .006, .7); m.box("cloth", (1.54, .028, .94), (0, .012, 0), None, .006, 1.0)
    for x in np.linspace(-.6, .6, 5): m.box("linen", (.14, .031, .14), (x, .012, 0), rot("y", 45), .004, .8)
    for s in (1, -1):
        for z in np.linspace(-.62, .62, 26): m.rod("linen", (s * .95, .012, z), (s * 1.02, .006, z + m.rng.uniform(-.01, .01)), .005, .004, 5, .8, caps=False)
    m.wall_off((1.9, .02, 1.3), (0, .01, 0)); m.finish()
    m = Piece("shelf", "Shelf", comfort=2)
    for x in (-.72, .72): m.beam((.06, 1.9, .32), (x, .95, 0))
    for k, y in enumerate((.12, .60, 1.08, 1.56)):
        m.plank((1.42, .045, .32), (0, y, 0)); x = -.6
        while x < .58:
            r = m.rng.uniform(.045, .085); h = m.rng.uniform(.10, .24); c = x + r; pick = m.rng.integers(0, 4); x += r * 2 + m.rng.uniform(.03, .12)
            if pick < 2: m.rod("clay", (c, y + .02, 0), (c, y + .02 + h, 0), r, r * .82, 11, m.rng.uniform(.55, 1.1)); m.rod("linen", (c, y + .02 + h, 0), (c, y + .045 + h, 0), r * .9, r * .8, 11)
            elif pick == 2: m.rod("glass", (c, y + .02, 0), (c, y + .02 + h, 0), r * .8, r * .8, 11); m.rod("timber", (c, y + .02 + h, 0), (c, y + .05 + h, 0), r * .5, None, 9)
            else: m.box("leather", (r * 1.1, h + .06, .20), (c, y + .05 + h / 2, 0), rot("z", m.rng.uniform(-6, 6)), .01, m.rng.uniform(.6, 1.1))
    m.wall_off((1.5, 1.9, .34), (0, .95, 0)); m.finish()
    m = Piece("barrel", "Barrel", comfort=1); barrel(m, (0, 0, 0)); m.wall_off((.55, .82, .55), (0, .41, 0)); m.finish()
    m = Piece("crates", "Crates", comfort=1); crate(m, (0, 0, 0), .62, None, ("leaf", .085)); crate(m, (.68, 0, .08), .55, rot("y", 14), ("berry", .05)); sack(m, (.30, 0, .58), .5, 6); sack(m, (-.24, 0, .56), .44, -8)
    m.wall_off((1.3, .6, .65), (.33, .3, 0)); m.finish()
    m = Piece("training_post", "Training Post", comfort=1, station="target")
    m.rod("timber", (0, -.7, 0), (0, 1.86, 0), .075, .065, 12, .7); m.rod("timber", (-.55, 1.36, 0), (.55, 1.36, 0), .042, .042, 10, .75)
    for a, b, ra, rb in ((.62, .80, .15, .22), (.80, 1.20, .22, .25), (1.20, 1.50, .25, .16)): m.rod("sacking", (0, a, 0), (0, b, 0), ra, rb, 16, .95, caps=False)
    m.lump("sacking", (0, 1.76, 0), .15, (.95, 1.12, .95), .03, .95, 11, 16)
    for y in (.72, 1.0, 1.28, 1.52): m.rod("bark", (0, y, 0), (0, y + .022, 0), .245 if .8 < y < 1.4 else .19, None, 16, .9, caps=False)
    for i in range(34):
        a = m.rng.uniform(0, 6.283); y = m.rng.choice([.60, 1.60, 1.36]); r = .13
        d = V(np.cos(a) * .10, m.rng.uniform(-.10, .06), np.sin(a) * .10); p = V(np.cos(a) * r, y, np.sin(a) * r) if y != 1.36 else V(np.sign(np.cos(a)) * .55, 1.36, 0)
        m.rod("straw", p, p + d, .006, .003, 4, 1.0, caps=False)
    m.rod("timber", (.50, 1.14, .10), (.50, 1.14, .13), .30, .30, 20, .8); m.rod("iron", (.50, 1.14, .13), (.50, 1.14, .16), .085, .05, 12, .6); m.wall_off((.5, 1.95, .5), (0, .97, 0)); m.finish()
    m = Piece("notice_board", "Notice Board", station="notices")
    for x in (-.72, .72): m.beam((.12, 2.6, .12), (x, .8, 0))
    for i in range(4): m.plank((1.42, .26, .035), (0, .98 + i * .265, 0))
    m.box("thatch", (1.9, .14, .52), (0, 2.16, .20), rot("x", 28), .04, .95, 2); m.box("thatch", (1.9, .14, .52), (0, 2.16, -.20), rot("x", -28), .04, .9, 2)
    for x, y, a in ((-.42, 1.55, 3), (.02, 1.38, -5), (.40, 1.60, 4), (-.30, 1.14, -3), (.34, 1.12, 6)): m.box("linen", (.26, .34, .006), (x, y, .024), rot("z", a), .002, 1.15); m.rod("iron", (x, y + .14, .02), (x, y + .14, .04), .010, .010, 6)
    m.wall_off((1.6, 2.1, .16), (0, 1.05, 0)); m.finish()
    m = Piece("signpost", "Signpost")
    m.beam((.12, 3.0, .12), (0, .9, 0)); m.lump("timber", (0, 2.42, 0), .09, (1, .8, 1), .03, .6)
    for y, a, s in ((2.12, 8, 1), (1.82, 160, 1)): t = rot("y", a); m.prism("timber", [(-.30, -.12), (.62, -.12), (.78, 0), (.62, .12), (-.30, .12)], .04, (0, y, 0), t, .95); m.box("char", (.50, .018, .046), V(0, y + .03, 0) + t @ V(.18, 0, 0), t, .002, 1.0); m.box("char", (.34, .018, .046), V(0, y - .03, 0) + t @ V(.12, 0, 0), t, .002, 1.0)
    m.wall_off((.16, 2.4, .16), (0, 1.2, 0)); m.finish()
    m = Piece("well", "Well", comfort=3)
    for r in range(4):
        for i in range(12):
            a = (i + r * .5) / 12 * 6.283; m.box("stone", (.46, .23, .26), (np.cos(a) * .82, .02 + r * .225, np.sin(a) * .82), rot("y", 90 - np.degrees(a)), .04, m.rng.uniform(.7, 1.0))
    m.rod("water_dark", (0, .30, 0), (0, .32, 0), .72, .72, 20)
    for x in (-.86, .86): m.beam((.13, 2.4, .13), (x, 1.2, 0))
    m.rod("timber", (-.98, 1.72, 0), (.98, 1.72, 0), .075, .075, 12, .75); m.rod("bark", (-.2, 1.72, 0), (.2, 1.72, 0), .10, .10, 12); m.rod("bark", (.05, 1.68, .09), (.05, 1.12, .09), .012, .012, 6); m.rod("iron", (.98, 1.72, 0), (1.14, 1.72, 0), .02, .02, 7); m.rod("iron", (1.14, 1.72, 0), (1.14, 1.45, .06), .02, .02, 7)
    m.rod("timber", (.05, .86, .09), (.05, 1.10, .09), .11, .135, 12, .75); m.rod("iron", (.05, .93, .09), (.05, .955, .09), .122, .124, 12, .5, caps=False)
    for s in (1, -1): m.box("thatch", (2.3, .15, .92), (0, 2.52, s * .32), rot("x", 38 * s), .05, .95, 2)
    m.wall_off((1.9, .95, 1.9), (0, .45, 0)); m.finish()
    m = Piece("market_stall", "Market Stall", station="stall", tint=(.45, .15, .11))
    for x in (-1.25, 1.25):
        for z, h in ((-.75, 2.55), (.75, 2.15)): m.beam((.09, h + .4, .09), (x, h / 2 - .2, z))
    for i in range(3): m.plank((2.6, .05, .26), (0, .90, .20 + i * .265))
    m.plank((2.5, .72, .035), (0, .50, .80)); m.beam((2.6, .08, .08), (0, .84, .78))
    for i in range(9): m.box("cloth" if i % 2 else "linen", (.33, .02, 2.05), (-1.32 + i * .33, 2.40 - .03 * abs(i % 2 - .5), 0), rot("x", 13.5), .006, m.rng.uniform(.9, 1.05)); m.box("cloth" if i % 2 else "linen", (.33, .20, .018), (-1.32 + i * .33, 2.07, 1.0), None, .006, .92)
    for i, fill in enumerate((("berry", .045), ("leaf", .07), ("clay", .06), ("berry", .06))): crate(m, (-.98 + i * .62, .92, .42), .30, rot("y", m.rng.uniform(-8, 8)), fill)
    sack(m, (-.8, 0, -.4), .5); sack(m, (-.35, 0, -.55), .42, 7); barrel(m, (.95, 0, -.45), .25, .7); m.wall_off((2.6, .95, .85), (0, .47, .47)); m.finish()
    m = Piece("cooking_pot", "Cooking Pot", station="pot", comfort=2, light=(1.6, (0, .5, 0), (1, .55, .24)), flames=.7)
    for i in range(11): a = i / 11 * 6.283; m.lump("stone", (np.cos(a) * .52, .08, np.sin(a) * .52), .14, (1, .8, 1), .16, m.rng.uniform(.6, 1))
    logs(m, (0, 0, 0), .36)
    for i in range(3): a = i / 3 * 6.283 + .4; m.rod("timber", (np.cos(a) * .72, -.1, np.sin(a) * .72), (np.cos(a) * .03, 1.55, np.sin(a) * .03), .032, .025, 8, .6)
    m.rod("iron", (0, 1.50, 0), (0, .98, 0), .009, .009, 6, .4); pot(m, (0, .66, 0), .29); m.rod("stew", (0, .79, 0), (0, .80, 0), .245, .245, 16); m.rod("timber", (.05, .74, .05), (.24, 1.12, .16), .013, .011, 7)
    for k in range(9): m.rod("iron", (.27 * np.cos(k / 8 * 3.14159), .80 + .20 * np.sin(k / 8 * 3.14159), 0), (.27 * np.cos((k + 1) / 8 * 3.14159), .80 + .20 * np.sin((k + 1) / 8 * 3.14159), 0), .008, .008, 5, .4) if k < 8 else None
    m.wall_off((1.2, .95, 1.2), (0, .47, 0)); m.finish()
    m = Piece("furnace", "Furnace", station="furnace", comfort=1, is_stone=True, light=(2.6, (0, .55, .95), (1, .50, .20)), flames=.55, flames_offset=Raw("Vector3(0, 0.34, 0.40)"))
    m.rod("masonry", (0, -.35, 0), (0, .10, 0), .78, .74, 12, .8); m.rod("masonry", (0, .10, 0), (0, 1.05, 0), .62, .50, 12, .88); m.rod("masonry", (0, 1.05, 0), (0, 1.32, 0), .50, .30, 12, .84); m.rod("masonry", (0, 1.32, 0), (0, 2.02, 0), .29, .24, 12, .78)
    for y, r in ((.13, .70), (1.02, .53), (2.00, .27)):  # Rough courses where the shape turns.
        n = int(r * 26)
        for i in range(n):
            a = i / n * 6.283 + y
            if y < .5 and abs(np.arctan2(np.sin(a - 1.571), np.cos(a - 1.571))) < .62: continue  # Leaves the mouth free.
            m.lump("stone", (np.cos(a) * r, y + m.rng.uniform(-.015, .015), np.sin(a) * r), .105 if y < 1.5 else .07, (1.15, .72, 1.0), .16, m.rng.uniform(.55, .95), 6, 9)
    for s in (1, -1): m.box("masonry", (.15, .62, .42), (s * .275, .36, .53), None, .03, .82, 1)
    m.box("stone", (.80, .17, .46), (0, .745, .54), None, .04, .8); m.box("stone", (.78, .10, .62), (0, .07, .58), None, .03, .72)
    m.box("char", (.42, .58, .05), (0, .38, .46)); m.box("char", (.40, .04, .34), (0, .135, .62))
    for i in range(9): m.shard("coal" if i % 3 else "char", V(m.rng.uniform(-.15, .15), .175, m.rng.uniform(.50, .70)), m.rng.uniform(.040, .060), (1.1, .8, 1))
    for x in (-.14, -.05, .05, .14): m.rod("iron", (x, .15, .745), (x, .30, .745), .009, .009, 6, .5)
    m.rod("iron", (-.20, .29, .745), (.20, .29, .745), .010, .010, 6, .5)
    m.rod("rust", (0, 1.99, 0), (0, 2.06, 0), .25, .25, 14, .7, caps=False)
    m.box("leather", (.34, .09, .30), (.72, .22, -.05), rot("z", 10), .03, .7); m.box("leather", (.36, .08, .32), (.72, .30, -.05), rot("z", 4), .03, .8); m.beam((.42, .04, .36), (.72, .36, -.05), rot("z", 0)); m.rod("iron", (.60, .24, -.05), (.42, .26, -.03), .035, .022, 8, .6)
    m.wall_off((1.10, 1.1, 1.10), (0, .55, 0)); m.wall_off((.56, 1.0, .56), (0, 1.55, 0)); m.wall_off((.80, .85, .46), (0, .42, .55)); m.wall_off((.44, .42, .40), (.72, .21, -.05)); m.finish()
    m = Piece("campfire", "Campfire", station="campfire", comfort=2, light=(2.4, (0, .6, 0), (1, .55, .24)), flames=1.0)
    for i in range(10): a = i / 10 * 6.283; m.lump("stone", (np.cos(a) * .48, .07, np.sin(a) * .48), .13, (1, .8, 1), .18, m.rng.uniform(.55, 1))
    logs(m, (0, 0, 0), .38)
    for x in (-.62, .62): m.rod("timber", (x, -.1, 0), (x * .98, .74, 0), .022, .018, 7, .6); m.rod("timber", (x * .98, .72, 0), (x * 1.08, .84, .0), .014, .010, 6, .6); m.rod("timber", (x * .98, .72, 0), (x * .88, .84, .0), .014, .010, 6, .6)
    m.rod("timber", (-.72, .765, 0), (.72, .765, 0), .014, .012, 7, .7); m.wall_off((1.1, .30, 1.1), (0, .15, 0)); m.finish()
    m = Piece("grill", "Grill", station="grill", comfort=2, light=(1.2, (0, .7, 0), (1, .5, .2)))
    for z in (-.36, .36): m.box("masonry", (1.3, .72, .24), (0, .30, z), None, .03, .85, 0)
    m.box("masonry", (.24, .72, .60), (-.53, .30, 0), None, .03, .82, 0); m.box("char", (.84, .12, .50), (.08, .40, 0)); m.lump("ember", (.08, .47, 0), .24, (1.6, .20, 1), .15, rows=6, cols=14)
    for i in range(13): m.rod("iron", (-.42 + i * .075, .70, -.42), (-.42 + i * .075, .70, .42), .009, .009, 6, .4)
    for z in (-.40, .40): m.rod("iron", (-.45, .69, z), (.62, .69, z), .013, .013, 6, .4)
    m.wall_off((1.3, .72, .96), (0, .36, 0)); m.finish()
    m = Piece("stove", "Kitchen Stove", station="stove", comfort=4, light=(.9, (0, .5, .5), (1, .5, .2)))
    m.box("masonry", (1.5, .84, .80), (0, .42, 0), None, .03, .9, 0); m.box("iron", (1.42, .04, .74), (0, .86, 0), None, .01, .35); m.box("masonry", (1.5, 1.7, .22), (0, 1.55, -.32), None, .03, .92, 0); m.box("masonry", (.42, 2.6, .36), (-.42, 2.1, -.24), None, .03, .85, 1)
    for x in (-.36, .36): m.rod("iron", (x, .875, .02), (x, .89, .02), .19, .19, 18, .28)
    m.box("char", (.52, .34, .04), (.30, .42, .39)); m.box("ember", (.40, .10, .03), (.30, .30, .40), None, .01, 1.0); m.box("iron", (.48, .30, .03), (.62, .42, .62), rot("y", 68), .008, .4); pot(m, (.36, 1.03, .02), .17); m.rod("iron", (-.36, .895, .02), (-.36, .935, .02), .16, .185, 18, .3); m.rod("iron", (-.20, .92, .10), (.04, .95, .24), .013, .013, 6, .3)
    m.wall_off((1.5, 1.2, .8), (0, .6, 0)); m.finish()
    m = Piece("oven", "Bread Oven", station="oven", comfort=4, light=(1.1, (0, .9, .8), (1, .5, .2)))
    m.box("masonry", (1.5, .92, 1.4), (0, .32, 0), None, .04, .88, 0); m.lump("clay", (0, .78, -.05), .70, (1.0, .98, .95), .012, 1.0, 17, 25); m.box("masonry", (.86, .56, .30), (0, 1.02, .55), None, .05, .9, 0); m.box("char", (.50, .36, .06), (0, .98, .69)); m.box("ember", (.38, .07, .05), (0, .84, .70), None, .01, 1); m.rod("clay", (0, 1.35, -.2), (0, 1.75, -.2), .13, .11, 12, .9)
    m.box("stone", (.95, .07, .38), (0, .79, .78), None, .02, .8); m.rod("timber", (.62, .0, .78), (.56, 1.55, .62), .018, .018, 7); m.box("timber", (.24, .34, .02), (.555, 1.68, .60), rot("x", -7), .01, .9); m.wall_off((1.5, 1.4, 1.5), (0, .7, 0)); m.finish()
    m = Piece("master_kitchen", "Master's Range", station="range", comfort=6, light=(1.3, (0, .6, .6), (1, .5, .2)))
    m.box("masonry", (2.5, .86, .86), (0, .43, 0), None, .03, .92, 0); m.box("bronze", (2.42, .045, .80), (0, .88, 0), None, .012, .6); m.box("masonry", (2.5, 1.5, .24), (0, 1.55, -.33), None, .03, .95, 0); m.box("bronze", (2.3, .06, .55), (0, 1.95, -.08), rot("x", 14), .01, .7)
    m.prism("bronze", [(-1.05, 0), (1.05, 0), (.34, .75), (-.34, .75)], .55, (0, 1.98, -.10), None, .62); m.box("masonry", (.62, 1.2, .5), (0, 3.2, -.16), None, .03, .9, 1)
    for x in (-.80, -.25, .30): m.rod("iron", (x, .90, .04), (x, .915, .04), .18, .18, 18, .28)
    for x in (-.65, .20): m.box("char", (.55, .36, .04), (x, .42, .42)); m.box("ember", (.44, .09, .03), (x, .30, .43), None, .01, 1); m.box("bronze", (.60, .05, .03), (x, .66, .44), None, .01, .8)
    m.box("iron", (.55, .50, .05), (.88, .45, .42), None, .02, .35); m.rod("bronze", (.68, .60, .47), (1.08, .60, .47), .014, .014, 8); pot(m, (-.80, 1.08, .04), .20, "bronze", .8); pot(m, (.30, 1.04, .04), .15); m.rod("bronze", (-.25, .92, .04), (-.25, .97, .04), .16, .19, 18, .8)
    for i in range(6): m.rod("bronze", (-1.0 + i * .22, 1.80, .02), (-1.0 + i * .22, 1.55, .02), .008, .008, 6, .7); m.lump("bronze", (-1.0 + i * .22, 1.50, .02), .045, (1, .55, 1), .02, .8, 7, 10)
    m.wall_off((2.5, 1.3, .86), (0, .65, 0)); m.finish()
    m = Piece("camp_tent", "Tent", comfort=2, tint=(.34, .40, .30))
    L, W, H = 2.9, 1.35, 2.05
    for z in (-L / 2, L / 2):
        for s in (1, -1): m.rod("timber", (s * W, -.15, z), (-s * .10, H + .18, z), .035, .028, 8, .7)
    m.rod("timber", (0, H, -L / 2 - .2), (0, H, L / 2 + .25), .034, .034, 8, .7)
    for s in (1, -1):
        for i in range(8):
            for k in range(5):  # Cloth sags between its ridge and its pegs.
                sag = lambda u, v: V(s * (W + .12) * v, H * (1 - v) + .02 - .10 * np.sin(v * np.pi) * (1 + .4 * np.sin(u * np.pi)), -L / 2 + L * u)
                u0, u1, v0, v1 = i / 8, (i + 1) / 8, k / 5, (k + 1) / 5
                q = np.array([sag(u0, v0), sag(u1, v0), sag(u1, v1), sag(u0, v1)]); n = np.cross(q[1] - q[0], q[3] - q[0]); n /= np.linalg.norm(n); n = n if n[0] * s > 0 else -n
                uv = [[u0 * L, v0 * 2.4], [u1 * L, v0 * 2.4], [u1 * L, v1 * 2.4], [u0 * L, v1 * 2.4]]
                for side in (1, -1):
                    f = np.array([[0, 1, 2], [0, 2, 3]]); front = np.cross(q[1] - q[0], q[2] - q[0]) @ n * side > 0
                    m.add("canvas", q + n * side * .006, np.tile(n * side, (4, 1)), uv, f if front else f[:, ::-1], .95 if side > 0 else .75)
    m.prism("canvas", [(-W - .05, .02), (W + .05, .02), (0, H - .02)], .02, (0, 0, -L / 2 + .02), None, .9)
    for s in (1, -1): m.prism("canvas", [(0, H - .02), (s * (W + .04), .02), (s * (W - .22), .02)], .02, (0, 0, L / 2 - .02), None, .9)
    m.box("linen", (.85, .10, 1.9), (-.45, .06, -.2), None, .04, .9); m.box("cloth", (.88, .08, 1.2), (-.45, .13, .15), None, .035, .9); m.box("linen", (.5, .11, .28), (-.45, .15, -.95), None, .05, 1.05)
    m.wall_off((2.4, .16, 2.9), (0, .02, 0)); m.wall_off((.14, 1.3, 2.9), (-1.1, .6, 0)); m.wall_off((.14, 1.3, 2.9), (1.1, .6, 0)); m.wall_off((2.2, 1.6, .12), (0, .8, -1.43)); m.finish()
    m = Piece("storage_chest", "Chest", station="chest", comfort=1)
    for i in range(3): m.plank((.95, .135, .035), (0, .10 + i * .14, .24)); m.plank((.95, .135, .035), (0, .10 + i * .14, -.24))
    for x in (-.46, .46):
        for i in range(3): m.plank((.035, .135, .46), (x, .10 + i * .14, 0))
    m.plank((.9, .03, .46), (0, .04, 0))
    for i in range(6): a = (i + .5) / 6 * 3.14159; m.plank((.98, .035, .135), (0, .45 + np.sin(a) * .14, np.cos(a) * .24), rot("x", 90 - np.degrees(a)), .9)
    for x in (-.34, .34):
        m.box("iron", (.05, .44, .012), (x, .23, .262), None, .003, .5); m.box("iron", (.05, .44, .012), (x, .23, -.262), None, .003, .5)
        for i in range(6): a = (i + .5) / 6 * 3.14159; m.box("iron", (.05, .012, .14), (x, .45 + np.sin(a) * .162, np.cos(a) * .262), rot("x", 90 - np.degrees(a)), .003, .5)
    m.box("bronze", (.12, .14, .02), (0, .41, .268), None, .01, .8); m.wall_off((.98, .60, .54), (0, .30, 0)); m.finish()
    m = Piece("waystone", "Waystone", station="waystone", light=(1.0, (0, 1.4, .5), (.45, .85, 1.0)))
    outline = [(-.42, -.8), (.44, -.8), (.40, 1.0), (.30, 1.9), (.06, 2.35), (-.22, 2.15), (-.38, 1.3)]
    m.prism("rock", outline, .42, (0, 0, 0), None, .85); m.prism("rock", [(x * .86, y * .96 + .02) for x, y in outline], .54, (0, 0, 0), None, .82)
    ring = lambda r, y0: [(np.cos(a) * r, y0 + np.sin(a) * r) for a in np.linspace(0, 2 * np.pi, 19)]
    for r, y in ((.20, 1.45),):
        p = ring(r, y)
        for a, b in zip(p, p[1:]): m.rod("lumen", (a[0], a[1], .272), (b[0], b[1], .272), .014, .014, 5)
    for a in range(6): t = a / 6 * 6.283; m.rod("lumen", (np.cos(t) * .06, 1.45 + np.sin(t) * .06, .272), (np.cos(t) * .15, 1.45 + np.sin(t) * .15, .272), .010, .010, 5)
    m.rod("lumen", (0, 1.20, .272), (0, .72, .272), .013, .013, 5)
    for y in (1.05, .90): m.rod("lumen", (0, y, .272), (.10, y + .08, .272), .011, .011, 5); m.rod("lumen", (0, y, .272), (-.10, y + .08, .272), .011, .011, 5)
    for i in range(9): a = i / 9 * 6.283; m.lump("stone", (np.cos(a) * .72, .02, np.sin(a) * .62), .17, (1, .7, 1), .2, m.rng.uniform(.6, .9))
    m.wall_off((.9, 2.2, .6), (0, 1.0, 0)); m.finish()
    m = Piece("hay_cart", "Cart")
    for i in range(5): m.plank((.24, .05, 2.0), (-.5 + i * .25, .72, 0))
    for x in (-.64, .64): m.plank((.04, .42, 2.0), (x, .92, 0), rot("z", -np.sign(x) * 8)); m.beam((.07, .08, 3.4), (x * .8, .66, .7))
    m.rod("timber", (-.86, .50, -.1), (.86, .50, -.1), .045, .045, 9, .6)
    for x in (-.82, .82):
        for i in range(20): a, b = i / 20 * 6.283, (i + 1) / 20 * 6.283; m.rod("timber", (x, .50 + np.sin(a) * .48, -.1 + np.cos(a) * .48), (x, .50 + np.sin(b) * .48, -.1 + np.cos(b) * .48), .042, .042, 7, .6, caps=False)
        for i in range(8): a = i / 8 * 6.283; m.rod("timber", (x, .5, -.1), (x, .50 + np.sin(a) * .46, -.1 + np.cos(a) * .46), .022, .020, 6, .7, caps=False)
        m.rod("iron", (x - .05, .5, -.1), (x + .05, .5, -.1), .085, .085, 12, .5)
    for i in range(14): m.lump("straw", (m.rng.uniform(-.4, .4), 1.0 + m.rng.uniform(0, .28), m.rng.uniform(-.75, .75)), .32, (1, .75, 1), .12, m.rng.uniform(.75, 1.1), 7, 10)
    m.wall_off((1.7, 1.2, 2.1), (0, .6, 0)); m.finish()


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    build_items.OUT = OUT
    buildings(); furniture()
    print(len(PIECES), "pieces")
