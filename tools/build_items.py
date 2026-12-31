"""Models tools, resources and building pieces, and writes their collision data.

Run: python tools/build_items.py
Handles run along +Y with the grip at the origin. Building pieces stand on y = 0.
Texture coordinates are in metres, so every piece shares the same material scale.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from glb import Glb

OUT = Path(__file__).resolve().parent.parent / "assets/models/items"
V = lambda *a: np.array(a, float)


class Model:
    def __init__(self, name):
        self.name, self.parts, self.rng = name, {}, np.random.default_rng(abs(hash(name)) % 1000 if False else sum(map(ord, name)))

    def add(self, material, pos, nor, uv, faces, shade=1.0):
        self.parts.setdefault(material, []).append((np.asarray(pos, float), np.asarray(nor, float), np.asarray(uv, float), np.asarray(faces), shade))

    def box(self, material, size, at, turn=None, bevel=.012, shade=None, along=None):
        """A box with chamfered edges, so it catches light like worked wood or stone."""
        size, at = np.array(size, float), np.array(at, float)
        half, bevel = size / 2, min(bevel, *(np.array(size) / 3))
        turn = np.eye(3) if turn is None else turn
        shade = self.rng.uniform(.82, 1.1) if shade is None else shade
        jitter = self.rng.uniform(0, 4, 2)
        long = int(np.argmax(size)) if along is None else along
        polygons = []
        for axis in range(3):
            u, v = (axis + 1) % 3, (axis + 2) % 3
            for s in (1, -1):
                q = np.zeros((4, 3))
                q[:, axis] = s * half[axis]
                q[:, u] = np.array([-1, 1, 1, -1]) * (half[u] - bevel)
                q[:, v] = np.array([-1, -1, 1, 1]) * (half[v] - bevel)
                polygons.append((q if s > 0 else q[::-1], np.eye(3)[axis] * s, axis))
            for su in (1, -1):  # Chamfers along this axis.
                for sv in (1, -1):
                    q = np.zeros((4, 3))
                    q[:, axis] = np.array([-1, 1, 1, -1]) * (half[axis] - bevel)
                    q[:, u] = su * np.array([half[u]] * 2 + [half[u] - bevel] * 2)
                    q[:, v] = sv * np.array([half[v] - bevel] * 2 + [half[v]] * 2)
                    n = np.zeros(3); n[u], n[v] = su * .7071, sv * .7071
                    if np.cross(q[1] - q[0], q[2] - q[0]) @ n < 0:
                        q = q[::-1]
                    polygons.append((q, n, u))
        for s in np.array(np.meshgrid((1, -1), (1, -1), (1, -1))).reshape(3, -1).T:  # Corners.
            q = np.array([s * (half - bevel * (1 - np.eye(3)[a])) for a in range(3)])
            f = [[0, 1, 2]] if np.cross(q[1] - q[0], q[2] - q[0]) @ s > 0 else [[0, 2, 1]]
            self.add(material, q @ turn.T + at, np.tile(turn @ (s * .57735), (3, 1)), q[:, :2] + jitter, f, shade)
        for q, n, axis in polygons:
            others = [a for a in range(3) if a != axis]
            a = long if long in others else others[0]
            b = [o for o in others if o != a][0]
            uv = np.stack([q[:, a], q[:, b]], 1) + jitter
            self.add(material, q @ turn.T + at, np.tile(n @ turn.T, (4, 1)), uv, [[0, 1, 2], [0, 2, 3]], shade)

    def rod(self, material, a, b, ra, rb=None, sides=10, shade=1.0, flat=1.0, caps=True):
        a, b, rb = np.array(a, float), np.array(b, float), ra if rb is None else rb
        d = (b - a) / np.linalg.norm(b - a)
        u = np.cross(d, V(.31, .13, .94)); u /= np.linalg.norm(u)
        w = np.cross(d, u)
        t = np.linspace(0, 2 * np.pi, sides + 1)
        n = np.cos(t)[:, None] * u + np.sin(t)[:, None] * w * flat
        pos = np.concatenate([a + n * ra, b + n * rb])
        length = np.linalg.norm(b - a)
        uv = np.concatenate([np.stack([t * 0, t * ra], 1), np.stack([t * 0 + length, t * ra], 1)])
        nn = n / np.linalg.norm(n, axis=1, keepdims=True)
        i, k = np.arange(sides), sides + 1
        self.add(material, pos, np.concatenate([nn, nn]), uv, np.concatenate([np.stack([i, i + 1, i + k], 1), np.stack([i + 1, i + k + 1, i + k], 1)]), shade)
        if caps:
            for c, r, s in ((a, ra, -1), (b, rb, 1)):
                if r > .002:
                    p = np.concatenate([[c], c + n * r])
                    f = np.stack([i * 0, i + 1, i + 2], 1)
                    self.add(material, p, np.tile(d * s, (len(p), 1)), np.concatenate([[[0, 0]], np.stack([np.cos(t), np.sin(t)], 1) * r]), f if s > 0 else f[:, ::-1], shade)

    def lump(self, material, at, radius, squash=(1, 1, 1), rough=.18, shade=1.0, rows=7, cols=11):
        phi, th = np.meshgrid(np.linspace(0, np.pi, rows), np.linspace(0, 2 * np.pi, cols), indexing="ij")
        d = np.stack([np.sin(phi) * np.cos(th), np.cos(phi), np.sin(phi) * np.sin(th)], -1)
        k = 1 + self.rng.uniform(-rough, rough, phi.shape); k[:, -1] = k[:, 0]; k[0], k[-1] = k[0, 0], k[-1, 0]
        p = (d * k[..., None] * radius * np.array(squash) + at)
        n = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0))
        n = np.where(((n * d).sum(-1) < 0)[..., None], -n, n)
        n = np.where(np.linalg.norm(n, axis=-1, keepdims=True) < 1e-7, d, n); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        i = (np.arange(rows - 1)[:, None] * cols + np.arange(cols - 1)[None]).reshape(-1)
        self.add(material, p.reshape(-1, 3), n.reshape(-1, 3), np.stack([th, phi], -1).reshape(-1, 2) * radius,
                 np.concatenate([np.stack([i, i + 1, i + cols], 1), np.stack([i + 1, i + cols + 1, i + cols], 1)]), shade)

    def shard(self, material, at, radius, squash=(1, 1, 1), shade=1.0, sides=13):
        """A broken lump with flat faces: the hull of points scattered over a ball."""
        from scipy.spatial import ConvexHull
        d = self.rng.normal(0, 1, (sides, 3)); d /= np.linalg.norm(d, axis=1)[:, None]
        p = d * self.rng.uniform(.82, 1.08, (sides, 1)) * radius * np.array(squash)
        for corners, plane in ((s, e) for s, e in zip(ConvexHull(p).simplices, ConvexHull(p).equations)):
            q, normal = p[corners], plane[:3]
            if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), normal) < 0: q = q[::-1]
            self.add(material, q + at, np.tile(normal, (3, 1)), q[:, [0, 2]], [[0, 1, 2]], shade * self.rng.uniform(.7, 1.5))

    def blade(self, material, outline, thick, at=(0, 0, 0), shade=1.0):
        """A flat outline in the XY plane, thick in the middle and sharp at the rim."""
        o = np.array(outline, float); n = len(o)
        area = np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1])
        o = o if area > 0 else o[::-1]
        c = o.mean(0)
        inner = c + (o - c) * V(.55, .9)
        for s in (1, -1):
            for i in range(n):
                j = (i + 1) % n
                quad = np.array([[*o[i], 0], [*o[j], 0], [*inner[j], s * thick / 2], [*inner[i], s * thick / 2]]) + at
                normal = np.cross(quad[1] - quad[0], quad[2] - quad[0]); normal /= np.linalg.norm(normal) + 1e-9
                f = [[0, 1, 2], [0, 2, 3]] if s > 0 else [[0, 2, 1], [0, 3, 2]]
                self.add(material, quad, np.tile(normal * (1 if normal[2] * s > 0 else -1), (4, 1)), quad[:, :2], f, shade)
            fan = np.concatenate([[[*c, s * thick / 2]], np.c_[inner, np.full(n, s * thick / 2)]]) + at
            f = np.array([[0, i + 1, (i + 1) % n + 1] for i in range(n)])
            self.add(material, fan, np.tile(V(0, 0, s), (n + 1, 1)), fan[:, :2], f if s > 0 else f[:, ::-1], shade)

    def save(self):
        out, primitives = Glb(), []
        for material, parts in self.parts.items():
            offset = np.cumsum([0] + [len(p[0]) for p in parts[:-1]])
            pos, nor, uv = (np.concatenate([p[i] for p in parts]) for i in range(3))
            color = np.concatenate([np.full((len(p[0]), 4), [p[4]] * 3 + [1.0]) for p in parts])
            primitives.append(out.primitive(out.material(material), pos, nor, np.concatenate([p[3] + o for p, o in zip(parts, offset)]), uv, color))
        out.node(True, name=self.name, mesh=out.mesh(self.name, primitives))
        out.save(OUT / f"{self.name}.glb")


def rot(axis, degrees):
    a = np.radians(degrees); c, s = np.cos(a), np.sin(a)
    return {"x": np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), "y": np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), "z": np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[axis]


def tool(name, head, iron):
    m = Model(name)
    m.rod("timber", (0, -.12, 0), (0, .60, 0), .016, .019)
    m.rod("leather", (0, -.10, 0), (0, .06, 0), .021, .021)
    metal = "iron" if iron else "flint"
    if head == "axe":
        m.blade(metal, [(-.02, .50), (.05, .49), (.17, .43), (.195, .53), (.17, .64), (.05, .58), (-.02, .57)], .045)
        m.rod("leather", (0, .495, 0), (0, .575, 0), .026, .026)
    elif head == "pickaxe":
        for s in (1, -1):
            m.rod(metal, (0, .56, 0), (s * .15, .545, 0), .028, .022, 6)
            m.rod(metal, (s * .15, .545, 0), (s * .27, .48, 0), .022, .003, 6)
        m.rod("leather", (0, .52, 0), (0, .60, 0), .026, .026)
    elif head == "shovel":
        m.blade(metal, [(-.075, .60), (.075, .60), (.085, .74), (.05, .84), (0, .88), (-.05, .84), (-.085, .74)], .024)
        m.rod(metal, (0, .52, 0), (0, .64, 0), .024, .018, 8)
    m.save()


def weapons():
    m = Model("wooden_club")
    m.rod("timber", (0, -.12, 0), (0, .25, 0), .020, .026); m.rod("timber", (0, .25, 0), (0, .62, 0), .026, .052); m.lump("timber", (0, .62, 0), .054, rough=.05)
    m.rod("leather", (0, -.10, 0), (0, .08, 0), .025, .025); m.save()
    for name, metal, length, width in (("stone_blade", "flint", .52, .042), ("iron_sword", "iron", .80, .034)):
        m = Model(name)
        m.rod("leather", (0, -.11, 0), (0, .06, 0), .017, .017); m.lump("bronze" if metal == "iron" else "timber", (0, -.125, 0), .026, rough=.04)
        m.box("bronze" if metal == "iron" else "timber", (.20, .028, .036), (0, .075, 0))
        m.blade(metal, [(-width, .09), (width, .09), (width * .92, length * .8), (0, length + .06), (-width * .92, length * .8)], .020)
        m.save()
    for name, metal, length, width in (("flint_dagger", "flint", .24, .026), ("iron_dagger", "iron", .29, .022)):
        m = Model(name)
        m.rod("leather", (0, -.09, 0), (0, .05, 0), .014, .015); m.lump("bronze" if metal == "iron" else "timber", (0, -.10, 0), .019, rough=.04)
        m.box("bronze" if metal == "iron" else "timber", (.085, .018, .026), (0, .06, 0))
        m.blade(metal, [(-width, .07), (width, .07), (width * .85, length * .72), (0, length + .05), (-width * .85, length * .72)], .014)
        m.save()
    for name, metal in (("stone_hammer", "stone"), ("iron_hammer", "iron")):
        m = Model(name)
        m.rod("timber", (0, -.16, 0), (0, .72, 0), .019, .023); m.rod("leather", (0, -.14, 0), (0, .12, 0), .025, .025)
        if metal == "iron":
            m.box("iron", (.27, .125, .125), (0, .70, 0), bevel=.022); m.box("bronze", (.030, .140, .140), (.085, .70, 0), bevel=.006); m.box("bronze", (.030, .140, .140), (-.085, .70, 0), bevel=.006)
            m.rod("iron", (0, .76, 0), (0, .84, 0), .022, .004, 8)
        else:
            m.lump("stone", (0, .70, 0), .095, (1.45, .85, .85), rough=.10)
            for x in (-.045, 0, .045): m.rod("leather", (x - .02, .625, .05), (x + .02, .775, .05), .010, .010, 6); m.rod("leather", (x - .02, .775, -.05), (x + .02, .625, -.05), .010, .010, 6)
            m.rod("leather", (0, .60, 0), (0, .635, 0), .031, .031)
        m.save()
    m = Model("hunting_bow")
    # The string hangs on +Z, towards the archer.
    curve = [(0, -.62, .13), (0, -.50, .035), (0, -.30, -.045), (0, -.10, -.02), (0, .10, -.02), (0, .30, -.045), (0, .50, .035), (0, .62, .13)]
    thick = [.007, .011, .015, .017, .017, .015, .011, .007]
    for i in range(7): m.rod("timber", curve[i], curve[i + 1], thick[i], thick[i + 1], 10, 1.0)
    m.rod("leather", (0, -.085, -.02), (0, .085, -.02), .0205, .0205)
    for s in (1, -1): m.rod("leather", (0, s * .585, .095), (0, s * .615, .125), .010, .010, 8)
    m.rod("straw", (0, -.61, .125), (0, .61, .125), .0018, .0018, 5, caps=False); m.save()
    m = Model("arrow")
    m.rod("timber", (0, -.36, 0), (0, .36, 0), .0045, .0045, 7); m.blade("flint", [(-.013, .35), (.013, .35), (0, .42)], .007); m.rod("leather", (0, .335, 0), (0, .355, 0), .0065, .0065, 7)
    for a in range(3):
        t = a / 3 * 6.283
        m.box("straw", (.022, .10, .0015), (np.cos(t) * .013, -.29, np.sin(t) * .013), rot("y", -np.degrees(t)), bevel=.0004)
    m.save()
    m = Model("lumen_staff")
    m.rod("timber", (0, -.55, 0), (0, .62, 0), .017, .022); m.rod("leather", (0, -.09, 0), (0, .10, 0), .024, .024)
    for a in range(3):
        t = a / 3 * 6.283
        m.rod("timber", (0, .60, 0), (np.cos(t) * .06, .70, np.sin(t) * .06), .013, .010); m.rod("timber", (np.cos(t) * .06, .70, np.sin(t) * .06), (np.cos(t) * .025, .83, np.sin(t) * .025), .010, .004)
    m.rod("lumen", (0, .66, 0), (0, .73, 0), .010, .036, 6); m.rod("lumen", (0, .73, 0), (0, .83, 0), .036, .002, 6); m.save()


def torch(m, y, thin):
    """Rags soaked in resin around the end of a stick, held at y = 0."""
    m.rod("timber", (0, y - .14, 0), (0, y + .44, 0), thin, .021, 9, .8)
    for i in range(6):
        a, b = y + .36 + i * .030, y + .36 + (i + 1) * .030
        m.rod("sacking", (0, a, 0), (0, b, 0), .034 + .007 * (i % 2), .037 - .005 * (i % 2), 11, .75 - i * .08, caps=i in (0, 5))
    m.lump("char", (0, y + .545, 0), .040, (1, .8, 1), .16, rows=6, cols=10); m.lump("ember", (0, y + .562, 0), .029, (1, .8, 1), .18, rows=5, cols=9)
    for a in (y + .37, y + .50): m.rod("leather", (0, a, 0), (0, a + .012, 0), .041, .041, 10)


def resources():
    m = Model("wood")
    for x, y in ((-.075, 0), (.075, 0), (0, .125)):
        m.rod("bark", (x, y, -.26), (x, y, .26), .072, .068, 12, caps=False); m.rod("endgrain", (x, y, -.262), (x, y, .262), .070, .066, 12)
    m.save()
    m = Model("stone"); m.lump("stone", (0, .05, 0), .13, (1.2, .8, 1)); m.lump("stone", (.14, 0, .06), .075); m.save()
    m = Model("earth"); m.lump("earth", (0, 0, 0), .16, (1.2, .62, 1.1), .12, rows=9, cols=15); m.save()
    m = Model("iron_ore"); m.lump("stone", (0, .04, 0), .13, (1.1, .85, 1))
    for i in range(9):
        d = m.rng.normal(0, 1, 3); d[1] = abs(d[1]); d /= np.linalg.norm(d); m.lump("rust", V(0, .04, 0) + d * V(.13, .10, .12), m.rng.uniform(.025, .045), rows=5, cols=7)
    m.save()
    m = Model("coal")
    for at, r in (((0, .055, 0), .085), ((.105, .04, .03), .062), ((-.09, .038, .05), .058), ((.02, .035, -.095), .055), ((.03, .13, .015), .05)):
        m.shard("coal", at, r, (1.15, .85, 1), sides=16)
    m.save()
    m = Model("charcoal")
    for i, (x, y, z, turn, r) in enumerate(((-.05, .03, 0, .15, .034), (.03, .03, .01, -.12, .038), (.0, .088, -.01, 1.25, .030), (.085, .028, -.02, .4, .026))):
        way = V(np.sin(turn), .04 * (-1) ** i, np.cos(turn)) * m.rng.uniform(.10, .14); at = V(x, y, z)
        m.rod("char", at - way, at + way, r, r * .86, 9, m.rng.uniform(.8, 1.5)); m.rod("ash", at + way * .99, at + way * 1.012, r * .8, r * .7, 9)
    m.save()
    m = Model("torch"); torch(m, 0, .012); m.save()
    m = Model("torch_stand"); torch(m, .86, .020)
    m.rod("timber", (0, -.30, 0), (0, .80, 0), .010, .024, 8)
    for a in (.4, 2.5, 4.6): m.lump("stone", (np.cos(a) * .10, .02, np.sin(a) * .10), .075, (1.1, .8, 1), .14, m.rng.uniform(.6, .95), rows=6, cols=9)
    m.save()
    m = Model("iron_ingot")
    for x, y in ((-.07, .03), (.07, .03), (0, .09)):
        m.box("iron", (.11, .055, .26), (x, y, 0), bevel=.014)
    m.save()
    m = Model("fibre")
    for i in range(34):
        x, z = m.rng.normal(0, .022, 2); lean = m.rng.normal(0, .045, 2)
        m.rod("straw", (x - lean[0], -.17, z - lean[1]), (x + lean[0] * 1.6, .19, z + lean[1] * 1.6), .004, .002, 5, m.rng.uniform(.7, 1.2), caps=False)
    m.rod("leather", (0, -.018, 0), (0, .018, 0), .048, .048); m.save()
    m = Model("resin")
    for i in range(4): m.lump("amber", (m.rng.uniform(-.05, .05), .04 + i * .02, m.rng.uniform(-.05, .05)), m.rng.uniform(.05, .085), (1, 1.1, 1), .06)
    m.save()
    m = Model("lumen_shard")
    for x, h, lean in ((0, .30, .0), (.07, .20, .25), (-.065, .17, -.3)):
        m.rod("lumen", (x, 0, 0), (x + lean * h, h * .75, 0), .036, .032, 6); m.rod("lumen", (x + lean * h, h * .75, 0), (x + lean * h * 1.2, h, 0), .032, .002, 6)
    m.save()
    m = Model("sunberry")
    for x, y, z in ((-.035, .05, 0), (.04, .045, .01), (0, .10, -.01)): m.lump("berry", (x, y, z), .040, rough=.02, rows=9, cols=13)
    for a in (-.8, .7): m.blade("leaf", [(0, .13), (.03, .16), (.08, .165), (.05, .13)] if a > 0 else [(0, .13), (-.03, .165), (-.08, .16), (-.05, .125)], .006)
    m.save()
    m = Model("sunberry_tonic")
    m.rod("glass", (0, 0, 0), (0, .02, 0), .055, .062, 16); m.rod("glass", (0, .02, 0), (0, .12, 0), .062, .060, 16); m.rod("glass", (0, .12, 0), (0, .16, 0), .060, .024, 16); m.rod("glass", (0, .16, 0), (0, .20, 0), .022, .024, 14)
    m.rod("timber", (0, .195, 0), (0, .235, 0), .019, .022, 10); m.rod("leather", (0, .155, 0), (0, .17, 0), .030, .027, 12); m.save()
    m = Model("bond_charm")
    for i in range(20):
        a, b = i / 20 * 6.283, (i + 1) / 20 * 6.283
        p = lambda t, k: V(np.cos(t) * .085, np.sin(t) * .085, k * .012 * np.sin(t * 5))
        for k in (1, -1): m.rod("straw", p(a, k), p(b, k), .008, .008, 6, caps=False)
    for i in range(6):
        t = i / 6 * 6.283; q = (i + 2) / 6 * 6.283
        m.rod("straw", (np.cos(t) * .083, np.sin(t) * .083, 0), (np.cos(q) * .083, np.sin(q) * .083, 0), .0035, .0035, 5, caps=False)
    m.rod("lumen", (0, -.030, 0), (0, 0, 0), .002, .024, 6); m.rod("lumen", (0, 0, 0), (0, .038, 0), .024, .002, 6)
    for x in (-.03, .0, .03): m.blade("leaf", [(x, -.085), (x + .014, -.12), (x, -.17), (x - .014, -.12)], .005)
    m.save()
    m = Model("warden_core")
    m.lump("lumen", (0, .08, 0), .085, rough=.12, rows=6, cols=8)
    for i in range(7):
        a = i / 7 * 6.283; m.lump("stone", (np.cos(a) * .095, .08 + .05 * np.sin(a * 2), np.sin(a) * .095), .042, rows=5, cols=7)
    m.save()


def materials():
    """Shapes shared by many crafting materials. "dyed" and "gem" take the item's colour."""
    m = Model("mat_heap"); m.lump("dyed", (0, .02, 0), .13, (1.2, .42, 1.1), .16, rows=9, cols=17)
    for i in range(12): m.lump("dyed", (*(m.rng.uniform(-.15, .15, 1)), .015, *(m.rng.uniform(-.14, .14, 1))), m.rng.uniform(.010, .024), rows=5, cols=7, shade=m.rng.uniform(.6, 1.2))
    m.save()
    m = Model("mat_gland")
    for x, y, z, r in ((0, .07, 0, .072), (.055, .045, .02, .050), (-.05, .05, -.015, .046)): m.lump("dyed", (x, y, z), r, (1, 1.15, 1), .07, rows=10, cols=15, shade=m.rng.uniform(.8, 1.1))
    m.rod("leather", (0, .13, 0), (.02, .20, .01), .016, .009, 9); m.save()
    m = Model("mat_vial")
    m.rod("gem", (0, .012, 0), (0, .10, 0), .046, .046, 16); m.rod("glass", (0, 0, 0), (0, .15, 0), .052, .052, 16); m.rod("glass", (0, .15, 0), (0, .18, 0), .052, .022, 16); m.rod("glass", (0, .18, 0), (0, .205, 0), .022, .024, 14)
    m.rod("timber", (0, .20, 0), (0, .24, 0), .019, .022, 10); m.save()
    m = Model("mat_scale")
    for x, y, a, k in ((-.05, .0, 14, 1), (.055, .01, -16, .85), (.0, .055, 2, .92)):
        r = rot("z", a)[:2, :2]; o = np.array([(0, -.09), (.045, -.05), (.066, .01), (.05, .06), (0, .085), (-.05, .06), (-.066, .01), (-.045, -.05)]) * k
        m.blade("dyed", o @ r.T + V(x, y + .09), .022, (0, 0, x * .4), m.rng.uniform(.75, 1.1))
    m.save()
    m = Model("mat_pearl"); m.lump("gem", (0, .07, 0), .062, rough=.012, rows=17, cols=25)
    for s in (1, -1): m.lump("dyed", (0, .028, s * .012), .10, (1, .22, .8), .06, .7, 7, 17)
    m.save()
    m = Model("mat_feather")
    for a, k in ((10, 1), (-14, .85)):
        r = rot("z", a)[:2, :2]; o = np.array([(0, -.02), (.022, .05), (.036, .13), (.034, .22), (.016, .30), (0, .33), (-.018, .29), (-.032, .20), (-.026, .11), (-.014, .04)]) * k
        m.blade("dyed", o @ r.T, .010, (0, 0, a * .0012), m.rng.uniform(.8, 1.1)); tip = r @ V(0, .32 * k)
        m.rod("straw", (*(r @ V(0, -.09 * k)), a * .0012), (*tip, a * .0012), .0052, .0012, 6)
    m.save()
    m = Model("mat_plate")
    for i, (x, z, a) in enumerate(((0, 0, 0), (.05, .03, 40), (-.04, .04, -25))): m.box("dyed", (.20 - i * .03, .035, .15), (x, .03 + i * .034, z), rot("y", a) @ rot("x", m.rng.uniform(-7, 7)), .012)
    m.save()
    m = Model("mat_crystal")
    for x, h, lean in ((0, .26, .04), (.06, .17, .35), (-.055, .15, -.35), (.02, .12, .1)):
        z = m.rng.uniform(-.03, .03); m.rod("gem", (x, 0, z), (x + lean * h, h * .72, z), .030, .027, 6); m.rod("gem", (x + lean * h, h * .72, z), (x + lean * h * 1.25, h, z), .027, .001, 6)
    m.lump("stone", (0, .0, 0), .085, (1.1, .4, .9), .2); m.save()
    m = Model("mat_tuft")
    for i in range(70):
        a, r = m.rng.uniform(0, 6.283), m.rng.uniform(.01, .10); m.rod("dyed", (np.cos(a) * .02, 0, np.sin(a) * .02), (np.cos(a) * r, m.rng.uniform(.10, .21), np.sin(a) * r), .005, .001, 5, m.rng.uniform(.65, 1.2), caps=False)
    m.rod("leather", (0, .01, 0), (0, .035, 0), .029, .029); m.save()
    m = Model("mat_shred")
    for a, k, z in ((0, 1, 0), (70, .8, .02), (150, .7, -.02)):
        r = rot("z", a)[:2, :2]; o = np.array([(0, -.03), (.03, .02), (.05, .10), (.028, .15), (.045, .22), (.0, .17), (-.022, .20), (-.03, .10), (-.05, .04)]) * k
        m.blade("dyed", o @ r.T + V(0, .06), .006, (0, 0, z), m.rng.uniform(.7, 1.1))
    m.save()
    m = Model("mat_arc")
    for i in range(10):
        a, b = i / 10 * 3.0 + .1, (i + 1) / 10 * 3.0 + .1; k = .020 * np.sin((i + .5) / 10 * np.pi) + .006
        m.rod("gem", (np.cos(a) * .12, np.sin(a) * .12, 0), (np.cos(b) * .12, np.sin(b) * .12, 0), k, k, 9)
    m.save()
    m = Model("mat_hide"); m.blade("dyed", [(-.05, -.15), (.05, -.15), (.09, -.18), (.12, -.13), (.09, -.06), (.10, .06), (.14, .12), (.10, .17), (.04, .13), (0, .19), (-.04, .13), (-.10, .17), (-.14, .12), (-.10, .06), (-.09, -.06), (-.12, -.13), (-.09, -.18)], .022); m.save()
    m = Model("mat_tusk")
    for s, k in ((1, 1), (-1, .8)):
        pts = [V(s * (.03 + .09 * t - .05 * t * t * 1.4), .26 * t * k, s * .01) for t in np.linspace(0, 1, 9)]
        for i in range(8): m.rod("dyed", pts[i], pts[i + 1], .026 * k * (1 - i / 8.6), .026 * k * (1 - (i + 1) / 8.6), 11, .75 + .3 * i / 8)
    m.save()
    m = Model("mat_meat"); m.lump("dyed", (0, .07, 0), .10, (1.35, .75, 1), .07, rows=11, cols=19); m.rod("masonry", (-.12, .07, 0), (-.23, .075, 0), .016, .014, 9); m.lump("masonry", (-.235, .09, 0), .022); m.lump("masonry", (-.235, .06, 0), .022); m.save()
    m = Model("mat_cap")
    for x, z, k in ((0, 0, 1), (.09, .03, .6), (-.075, .05, .7)): m.rod("straw", (x, 0, z), (x, .09 * k, z), .020 * k, .015 * k, 10); m.lump("dyed", (x, .095 * k, z), .072 * k, (1, .62, 1), .04, rows=10, cols=17)
    m.save()
    m = Model("evolution_stone")
    m.lump("stone", (0, .06, 0), .105, (1.05, .75, 1), .16, .7)
    m.rod("gem", (0, .05, 0), (0, .13, 0), .070, .066, 8); m.rod("gem", (0, .13, 0), (0, .185, 0), .066, .024, 8); m.save()


def pieces():
    """Returns collision boxes per piece: (centre, size, tilt in degrees around X)."""
    solid = {}
    beam = lambda m, size, at, turn=None: m.box("timber", size, at, turn, .015, m.rng.uniform(.55, .72))
    m = Model("timber_floor")
    for i in range(5): m.box("timber", (1.99, .06, .385), (0, .17 + m.rng.uniform(-.004, .004), -.8 + i * .4))
    for x in (-.85, 0, .85): beam(m, (.14, .14, 2.0), (x, .07, 0))
    m.save(); solid["timber_floor"] = [((0, .10, 0), (2, .20, 2), 0)]

    def frame(m, door=False):
        for x in (-.93, .93): beam(m, (.14, 2.5, .16), (x, 1.25, 0))
        beam(m, (2.0, .14, .17), (0, 2.43, 0))
        if not door: beam(m, (1.72, .12, .15), (0, .06, 0))
    m = Model("timber_wall"); frame(m)
    for i in range(6): m.box("timber", (.283, 2.26, .06), (-.716 + i * .2865, 1.24, m.rng.uniform(-.006, .006)))
    beam(m, (.10, 2.35, .05), (0, 1.24, .055), rot("z", 38)); m.save(); solid["timber_wall"] = [((0, 1.25, 0), (2, 2.5, .16), 0)]
    m = Model("timber_doorway"); frame(m, True)
    for x in (-.71, .71): m.box("timber", (.28, 2.34, .06), (x, 1.19, 0))
    m.box("timber", (1.14, .24, .06), (0, 2.24, 0)); m.save()
    solid["timber_doorway"] = [((-.78, 1.25, 0), (.44, 2.5, .16), 0), ((.78, 1.25, 0), (.44, 2.5, .16), 0), ((0, 2.31, 0), (1.12, .38, .16), 0)]
    m = Model("timber_window"); frame(m)
    for x in (-.71, .71): m.box("timber", (.28, 2.26, .06), (x, 1.24, 0))
    for y in (.52, 2.1): m.box("timber", (1.14, .80 if y < 1 else .55, .06), (0, y, 0))
    beam(m, (.05, .9, .05), (0, 1.38, 0)); beam(m, (1.14, .05, .05), (0, 1.38, 0)); m.save()
    solid["timber_window"] = [((0, 1.25, 0), (2, 2.5, .16), 0)]
    m = Model("thatch_roof"); slope = 40
    length = 2.0 / np.cos(np.radians(slope)); rise = 2.0 * np.tan(np.radians(slope)); t = rot("x", slope)
    for x in (-.9, 0, .9): beam(m, (.10, .12, length + .1), V(x, rise / 2, 0), t)
    m.box("thatch", (2.06, .20, length + .28), V(0, rise / 2, 0) + t @ V(0, .15, .06), t, .05, 1.0, 2); m.save()
    solid["thatch_roof"] = [((0, rise / 2 + .08, 0), (2, .26, length + .1), slope)]
    m = Model("timber_stairs")
    for i in range(6): m.box("timber", (1.8, .07, .36), (0, .17 + i * 1.25 / 6, .83 - i * 2 / 6))
    angle = np.degrees(np.arctan2(1.25, 2)); t = rot("x", angle)
    for x in (-.88, .88): beam(m, (.10, .24, 2.42), (x, .62, 0), t)
    m.save(); solid["timber_stairs"] = [((0, .60, 0), (1.9, .16, 2.38), float(angle))]
    m = Model("timber_fence")
    for x in (-.9, 0, .9): beam(m, (.12, 1.25, .12), (x, .5, 0))
    for y in (.45, .88): m.rod("bark", (-1, y, .07), (1, y + m.rng.uniform(-.03, .03), .07), .048, .042, 9)
    m.save(); solid["timber_fence"] = [((0, .55, 0), (2, 1.1, .14), 0)]
    for name, h in (("stone_wall", 2.5), ("stone_floor", .2)):
        m = Model(name)
        if h > 1:
            m.box("masonry", (2.0, h, .34), (0, h / 2, 0), None, .02, 1.0, 0); m.box("stone", (2.02, .12, .42), (0, .05, 0), shade=.8); solid[name] = [((0, h / 2, 0), (2, h, .34), 0)]
        else:
            for i in range(3):
                for k in range(3): m.box("stone", (.65, .2, .65), (-.667 + i * .667, .1 + m.rng.uniform(-.006, .006), -.667 + k * .667), None, .03)
            solid[name] = [((0, .1, 0), (2, .2, 2), 0)]
        m.save()
    m = Model("workbench")
    for i in range(4): m.box("timber", (1.6, .07, .19), (0, .84, -.30 + i * .2))
    for x in (-.68, .68):
        for z in (-.28, .28): beam(m, (.10, .81, .10), (x, .405, z))
        beam(m, (.07, .10, .60), (x, .25, 0))
    beam(m, (1.36, .10, .06), (0, .25, 0))
    m.box("iron", (.10, .05, .22), (-.45, .90, .05)); m.rod("timber", (.15, .89, .12), (.55, .89, -.02), .016); m.lump("iron", (.55, .89, -.02), .045, (1.3, .8, .8), .03)
    m.box("leather", (.30, .02, .22), (.05, .885, -.18), rot("y", 12)); m.save(); solid["workbench"] = [((0, .44, 0), (1.6, .88, .8), 0)]
    m = Model("hearth")
    for i in range(13):
        a = i / 13 * 6.283; m.lump("stone", (np.cos(a) * .58, .10, np.sin(a) * .58), .165, (1, .85, 1), .16, m.rng.uniform(.6, 1))
    for i in range(6):
        a = i / 6 * 6.283; m.rod("char", (np.cos(a) * .42, .05, np.sin(a) * .42), (np.cos(a) * .05, .42, np.sin(a) * .05), .048, .035, 8)
    m.lump("ember", (0, .04, 0), .36, (1, .22, 1), .15, rows=6, cols=14); m.save(); solid["hearth"] = [((0, .16, 0), (1.25, .32, 1.25), 0)]
    m = Model("nest")
    for i in range(150):
        a, r = m.rng.uniform(0, 6.283), m.rng.uniform(.42, .62); h = .05 + (r - .42) * 1.1 + m.rng.uniform(0, .06)
        d = V(-np.sin(a), m.rng.normal(0, .18), np.cos(a)) * m.rng.uniform(.13, .26); p = V(np.cos(a) * r, h, np.sin(a) * r)
        m.rod("straw" if i % 3 else "bark", p - d, p + d, .010, .006, 5, m.rng.uniform(.6, 1.15), caps=False)
    m.lump("straw", (0, .04, 0), .52, (1, .14, 1), .05, .8, 7, 18); m.save(); solid["nest"] = [((0, .12, 0), (1.2, .24, 1.2), 0)]
    m = Model("lantern")
    beam(m, (.11, 1.95, .11), (0, .95, 0)); beam(m, (.07, .07, .50), (0, 1.86, -.20)); beam(m, (.05, .42, .05), (0, 1.66, -.13), rot("x", -45))
    m.rod("iron", (0, 1.82, -.40), (0, 1.72, -.40), .006); m.box("iron", (.17, .025, .17), (0, 1.71, -.40)); m.box("iron", (.17, .025, .17), (0, 1.47, -.40))
    for x in (-.072, .072):
        for z in (-.072, .072): m.box("iron", (.014, .24, .014), (x, 1.59, -.40 + z))
    m.box("lamp", (.11, .19, .11), (0, 1.585, -.40)); m.save(); solid["lantern"] = [((0, .95, 0), (.14, 1.9, .14), 0)]
    m = Model("altar")
    m.rod("masonry", (0, -.2, 0), (0, .16, 0), 1.25, 1.18, 8); m.rod("masonry", (0, .16, 0), (0, .80, 0), .50, .42, 8); m.rod("masonry", (0, .80, 0), (0, .98, 0), .66, .72, 8)
    m.rod("lumen", (0, .97, 0), (0, 1.0, 0), .30, .28, 6); m.save()
    m = Model("shrine_pillar")
    m.rod("masonry", (0, -.4, 0), (0, .35, 0), .75, .70, 8); m.rod("masonry", (0, .35, 0), (0, 4.2, 0), .52, .44, 8); m.rod("masonry", (0, 4.2, 0), (0, 4.65, 0), .60, .72, 8); m.rod("lumen", (0, 2.1, 0), (0, 2.2, 0), .505, .50, 8); m.save()
    return solid


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for head in ("axe", "pickaxe", "shovel"):
        tool(f"stone_{head}", head, False); tool(f"iron_{head}", head, True)
    weapons(); resources(); materials()
    import json
    print(json.dumps(pieces()))
