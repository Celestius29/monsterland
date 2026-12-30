"""Sculpts every creature, the traveller and the Warden. All designs are original.

Run: python tools/build_creatures.py [name ...]

Bodies are signed distance fields: tapered capsules melted together, turned into a
smooth mesh with surface nets, then skinned to the bones the capsules belong to.
Units are metres, +Y is up and -Z is forward.

Vertex colour: RGB skin colour, A fur length (0 is bare skin).
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(Path(__file__).resolve().parent))
from glb import Glb

OUT = Path(__file__).resolve().parent.parent / "assets/models/creatures"
V = lambda *a: np.array(a, float)


def rgb(text):
    """sRGB hex to the linear colours that vertex colours are stored in."""
    c = np.array([int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


class Sculpt:
    def __init__(self, name, seed=1):
        self.name, self.rng, self.material, self.edge = name, np.random.default_rng(seed), "skin", .9
        self.bones, self.parts, self.hard, self.eyes = [], [], [], []

    def bone(self, name, at, parent=None):
        self.bones.append((name, np.array(at, float), parent))
        return name

    def limb(self, bone, a, b, ra, rb, color, fur=.6, melt=.05, squash=(1, 1, 1), mirror=False):
        """A tapered capsule. `squash` scales it per axis around its middle."""
        self.parts.append((bone, np.array(a, float), np.array(b, float), ra, rb, rgb(color), fur, melt, np.array(squash, float)))
        if mirror:
            m = V(-1, 1, 1)
            self.limb(bone.replace("_l", "_r"), np.array(a) * m, np.array(b) * m, ra, rb, color, fur, melt, squash)

    def ball(self, bone, at, r, color, fur=.6, melt=.05, squash=(1, 1, 1), mirror=False):
        self.limb(bone, at, np.array(at, float) + V(0, 1e-4, 0), r, r, color, fur, melt, squash, mirror)

    def _add_hard(self, bone, material, pos, nor, faces, color):
        self.hard.append((bone, material, pos, nor, faces, rgb(color)))

    def eye(self, bone, at, r, iris, look=(1, .1, -.75)):
        """Glossy eyeball with an iris and pupil facing outwards. Added on both sides."""
        phi, theta = np.meshgrid(np.linspace(0, np.pi, 15), np.linspace(0, 2 * np.pi, 21), indexing="ij")
        for side in (1, -1):
            self.eyes.append((np.array(at) * V(side, 1, 1), r))
            d = np.array(look, float) * V(side, 1, 1)
            d /= np.linalg.norm(d)
            u = np.cross(d, V(0, 1, 0)); u /= np.linalg.norm(u)
            w = np.cross(u, d)
            n = (np.sin(phi)[..., None] * (np.cos(theta)[..., None] * u + np.sin(theta)[..., None] * w) + np.cos(phi)[..., None] * d).reshape(-1, 3)
            i = (np.arange(14)[:, None] * 21 + np.arange(20)[None]).reshape(-1)
            faces = np.concatenate([np.stack([i, i + 1, i + 21], 1), np.stack([i + 1, i + 22, i + 21], 1)])
            angle = phi.reshape(-1)
            c = np.where((angle < .60)[:, None], rgb("050505"), np.where((angle < 1.05)[:, None], rgb(iris) * (.30 + .62 * angle)[:, None], rgb("1a120d")))
            self.hard.append((bone, "eye", n * r + np.array(at) * V(side, 1, 1), n, faces, c))

    def horn(self, bone, points, r, color, tip=None, material="horn", mirror=False, sides=9, flat=1.0, rings=0.0):
        """A tapering curved tube through the points."""
        p = np.array(points, float)
        t = np.linspace(0, 1, 14)
        k = np.linspace(0, 1, len(p))
        if len(p) >= 3:
            coeffs = np.polyfit(k, p, min(len(p) - 1, 3))
            curve = np.stack([np.polyval(coeffs[:, i], t) for i in range(3)], 1)
        else:
            curve = p[0] + (p[1] - p[0]) * t[:, None]
        tan = np.gradient(curve, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True)
        side = np.cross(tan, V(.13, .22, .97)); side /= np.linalg.norm(side, axis=1, keepdims=True)
        up = np.cross(tan, side)
        a = np.linspace(0, 2 * np.pi, sides + 1)
        n = side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None] / flat
        radius = r * (1 - t ** 1.6 * .96) * (1 + rings * np.sin(t * 60))
        pos = curve[:, None] + (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None] * flat) * radius[:, None, None]
        n /= np.linalg.norm(n, axis=-1, keepdims=True)
        i = (np.arange(13)[:, None] * (sides + 1) + np.arange(sides)[None]).reshape(-1)
        faces = np.concatenate([np.stack([i, i + 1, i + sides + 1], 1), np.stack([i + 1, i + sides + 2, i + sides + 1], 1)])
        c0, c1 = rgb(color), rgb(tip or color)
        c = np.repeat(c0 + (c1 - c0) * (t ** 1.5)[:, None], sides + 1, 0)
        for s in ((1, -1) if mirror else (1,)):
            m = V(s, 1, 1)
            self.hard.append((bone if s == 1 else bone.replace("_l", "_r"), material, pos.reshape(-1, 3) * m, n.reshape(-1, 3) * m,
                              faces if s == 1 else faces[:, ::-1], c))

    def field(self, points):
        """Blended distance, plus the distance to every part."""
        result, each = None, []
        for _, a, b, ra, rb, _, _, melt, squash in self.parts:
            mid = (a + b) / 2
            p = (points - mid) / squash
            a2, axis = (a - mid) / squash, (b - a) / squash
            h = np.clip(((p - a2) @ axis) / max(axis @ axis, 1e-9), 0, 1)
            d = (np.linalg.norm(p - a2 - h[..., None] * axis, axis=-1) - (ra + (rb - ra) * h)) * squash.min()
            each.append(d)
            if result is None:
                result = d
            else:
                k = np.clip(.5 + .5 * (result - d) / melt, 0, 1)
                result = result + (d - result) * k - melt * k * (1 - k)
        return result, each

    def build(self, pattern=None, detail=88, carve=None):
        lo = np.min([np.minimum(p[1], p[2]) - max(p[3], p[4]) * p[8].max() for p in self.parts], 0) - .06
        hi = np.max([np.maximum(p[1], p[2]) + max(p[3], p[4]) * p[8].max() for p in self.parts], 0) + .06
        step = (hi - lo).max() / detail
        axes = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
        grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
        field = np.concatenate([self.field(slab)[0] for slab in np.array_split(grid, 12)])
        pos, faces = surface_nets(field)
        pos = pos * step + lo
        # Slide vertices onto the exact surface and take exact normals.
        e = step * .35
        for _ in range(2):
            grad = np.stack([self.field(pos + V(*np.eye(3)[i]) * e)[0] - self.field(pos - V(*np.eye(3)[i]) * e)[0] for i in range(3)], 1)
            normal = grad / (np.linalg.norm(grad, axis=1, keepdims=True) + 1e-9)
            pos = pos - normal * self.field(pos)[0][:, None]
        _, each = self.field(pos)
        each = np.array(each)

        names = [b[0] for b in self.bones]
        weight = np.zeros((len(pos), len(names)))
        close = np.exp(-(each - each.min(0)) / (step * 1.5))
        for part, w in zip(self.parts, close):
            weight[:, names.index(part[0])] += w
        tint = np.exp(-(each - each.min(0)) / (step * self.edge)); tint /= tint.sum(0)
        color = (tint[..., None] * np.array([p[5] for p in self.parts])[:, None]).sum(0)
        fur = (tint * np.array([p[6] for p in self.parts])[:, None]).sum(0)
        if pattern:
            color, fur = pattern(pos, normal, color, fur, self.rng)
        for at, r in self.eyes:  # Short hair and dark lids around the eyes.
            near = np.linalg.norm(pos - at, axis=1) / r
            fur = fur * smooth(1.2, 3.2, near)
            color = color * (.25 + .75 * smooth(1.05, 1.7, near))[:, None]
        if carve:
            pos = pos + normal * carve(pos)[:, None]
            a, b, c = (pos[faces[:, i]] for i in range(3))
            flat = np.cross(b - a, c - a)
            normal = np.zeros_like(pos)
            for i in range(3):
                np.add.at(normal, faces[:, i], flat)
            normal *= np.sign((normal * grad).sum(1))[:, None]
            normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-9
        self.write(pos, normal, faces, color, fur, weight, names)
        return len(faces)

    def write(self, pos, normal, faces, color, fur, weight, names):
        out = Glb()

        def skinned(material, p, n, f, c, w):
            order = np.argsort(-w, 1)[:, :4]
            if order.shape[1] < 4:
                order = np.pad(order, ((0, 0), (0, 4 - order.shape[1])))
            ww = np.take_along_axis(w, order, 1)
            ww[ww < .02] = 0
            ww /= ww.sum(1, keepdims=True)
            # Unposed position, so fur and skin detail stay fixed while the body moves.
            rest = np.pad(p, ((0, 0), (0, 1)))
            return out.primitive(material, p, n, f, rest[:, :2], c, order, ww, rest[:, 2:])
        primitives = [skinned(out.material(self.material), pos, normal, faces, np.concatenate([np.clip(color, 0, 1), np.clip(fur, 0, 1)[:, None]], 1), weight)]
        for material in ("eye", "horn", "glow"):
            group = [h for h in self.hard if h[1] == material]
            if not group:
                continue
            offsets = np.cumsum([0] + [len(h[2]) for h in group[:-1]])
            w = np.zeros((sum(len(h[2]) for h in group), len(names)))
            for h, o in zip(group, offsets):
                w[o:o + len(h[2]), names.index(h[0])] = 1
            c = np.concatenate([np.broadcast_to(h[5], (len(h[2]), 3)) for h in group])
            primitives.append(skinned(out.material(material), np.concatenate([h[2] for h in group]), np.concatenate([h[3] for h in group]),
                                      np.concatenate([h[4] + o for h, o in zip(group, offsets)]), np.concatenate([c, np.ones((len(c), 1))], 1), w))
        mesh = out.mesh("Body", primitives)
        index = {}
        for name, at, parent in self.bones:
            base = next((b[1] for b in self.bones if b[0] == parent), V(0, 0, 0))
            index[name] = out.node(name=name, translation=(at - base).tolist())
        for name, _, parent in self.bones:
            if parent:
                out.doc["nodes"][index[parent]].setdefault("children", []).append(index[name])
        inverse = np.tile(np.eye(4), (len(names), 1, 1))
        for i, (_, at, _) in enumerate(self.bones):
            inverse[i, 3, :3] = -at  # Column-major, so the translation is in the last row.
        out.doc["skins"] = [{"joints": [index[n] for n in names], "skeleton": index[names[0]],
                             "inverseBindMatrices": out.accessor(inverse.astype(np.float32).reshape(-1, 16), "MAT4", 5126)}]
        body = out.node(name="Body", mesh=mesh, skin=0)
        out.node(True, name=self.name, children=[index[names[0]], body])
        out.save(OUT / f"{self.name}.glb")


def surface_nets(field):
    inside = field < 0
    corners = [(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)]
    cut = lambda a, c: a[c[0]:a.shape[0] - 1 + c[0], c[1]:a.shape[1] - 1 + c[1], c[2]:a.shape[2] - 1 + c[2]]
    count = sum(cut(inside, c).astype(int) for c in corners)
    active = (count > 0) & (count < 8)
    cells = np.argwhere(active)
    index = -np.ones(active.shape, int)
    index[tuple(cells.T)] = np.arange(len(cells))
    value = {c: cut(field, c)[active] for c in corners}
    total, hits = np.zeros((len(cells), 3)), np.zeros(len(cells))
    for c in corners:
        for axis in range(3):
            if c[axis] == 0:
                d = tuple(1 if i == axis else c[i] for i in range(3))
                a, b = value[c], value[d]
                cross = (a < 0) != (b < 0)
                t = np.where(cross, a / np.where(cross, a - b, 1), 0)
                total += np.where(cross[:, None], np.array(c) + (np.array(d) - np.array(c)) * t[:, None], 0)
                hits += cross
    vertices, faces = cells + total / hits[:, None], []
    for axis in range(3):
        u, v = np.eye(3, dtype=int)[(axis + 1) % 3], np.eye(3, dtype=int)[(axis + 2) % 3]
        a = inside[tuple(slice(0, -1) if i == axis else slice(None) for i in range(3))]
        b = inside[tuple(slice(1, None) if i == axis else slice(None) for i in range(3))]
        for forward in (True, False):
            at = np.argwhere(a & ~b if forward else ~a & b)
            quad = [index[tuple((at - o).T)] for o in (u + v, v, 0 * u, u)]
            q = np.stack(quad, 1)
            if not forward:
                q = q[:, ::-1]
            faces += [q[:, [0, 1, 2]], q[:, [0, 2, 3]]]
    return vertices, np.concatenate(faces)


# --- Patterns ---

def fbm(pos, rng, scale):
    """Smooth noise at 3D points."""
    total = np.zeros(len(pos))
    for o, amp in ((1, .6), (2.1, .3), (4.3, .15)):
        g = ndi.gaussian_filter(rng.standard_normal((24, 24, 24)), 1, mode="wrap")
        total += amp * ndi.map_coordinates(g / g.std(), ((pos * scale * o + 50) % 24).T, order=1, mode="grid-wrap")
    return total


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def coat(belly=None, back=None, stripes=None, spots=None, freq=6, scale=9):
    def apply(pos, normal, color, fur, rng):
        blend = lambda c, target, t: c + (rgb(target) - c) * np.clip(t, 0, 1)[:, None]
        n = fbm(pos, rng, scale)
        color = color * (1 + .10 * n + .05 * fbm(pos, rng, scale * 5))[:, None]
        if back:
            color = blend(color, back, smooth(.25, .95, normal[:, 1] + .22 * n) * .85)
        if stripes:
            wave = np.sin(pos[:, 2] * freq * 2 * np.pi + n * 1.1)
            color = blend(color, stripes, smooth(.45, .75, wave) * smooth(-.35, .35, normal[:, 1]) * .85)
        if spots:
            color = blend(color, spots, smooth(.75, 1.05, fbm(pos, rng, scale * 1.8)) * smooth(-.5, .2, normal[:, 1]) * .8)
        if belly:
            color = blend(color, belly, smooth(-.15, -.75, normal[:, 1] + .15 * n) * (pos[:, 1] > pos[:, 1].max() * .22) * .9)
        return color, fur
    return apply


# --- Body plans ---

def quadruped(name, seed, H=.5, L=.62, chest=.17, belly=.15, hips=.155, neck=.24, neck_up=.75, head=.13, snout=.13,
              snout_r=.065, leg=.055, foot=.052, tail=.45, tail_r=.05, tail_tip=.03, tail_up=.35, ear=None, coat_color="aa7744",
              face=None, legs=None, tail_color=None, iris="d08a20", eye=.03, fur=.6, pattern=None, extra=None, detail=96, nose="17110f"):
    s = Sculpt(name, seed)
    face, legs, tail_color = face or coat_color, legs or coat_color, tail_color or coat_color
    front, rear = V(0, H, -L / 2), V(0, H * .98, L / 2)
    s.bone("root", V(0, H, L * .32))
    s.bone("spine", V(0, H, 0), "root")
    neck_base = front + V(0, chest * .45, -chest * .25)
    d = V(0, neck_up, -1 + neck_up * .45); d /= np.linalg.norm(d)
    skull = neck_base + d * neck
    s.bone("neck", neck_base, "spine")
    s.bone("head", skull, "neck")
    s.limb("spine", front, V(0, H * 1.0, 0), chest, belly, coat_color, fur, .09, (.88, 1.06, 1))
    s.limb("root", V(0, H * 1.0, 0), rear, belly, hips, coat_color, fur, .09, (.9, 1.02, 1))
    s.limb("neck", neck_base, skull, chest * .72, head * .82, coat_color, fur, .07)
    s.ball("head", skull + V(0, head * .12, -head * .1), head, face, fur * .6, .05, (.94, .94, 1.02))
    muzzle = skull + V(0, -head * .22, -head * .7)
    s.limb("head", muzzle, muzzle + V(0, -snout * .22, -snout), snout_r * 1.25, snout_r * .8, face, fur * .25, .045, (1, .86, 1))
    tip = muzzle + V(0, -snout * .1, -snout - snout_r * .72)
    s.ball("head", tip, snout_r * .36, nose, 0, .008, (1.25, .85, .8))
    s.ball("head", skull + V(head * .50, head * .46, -head * .62), head * .27, face, fur * .3, .03, mirror=True)  # Brow.
    s.eye("head", skull + V(head * .70, head * .20, -head * .66), eye * 1.02, iris)
    if ear:
        kind, length, width, color, inner = ear
        s.bone("ear_l", skull + V(head * .55, head * .75, 0), "head"); s.bone("ear_r", skull + V(-head * .55, head * .75, 0), "head")
        a = skull + V(head * .52, head * .68, head * .05)
        d = {"up": V(.42, 1, .12), "side": V(1, .35, .2), "back": V(.4, .55, .9), "drop": V(.85, -.65, .1)}[kind]
        d /= np.linalg.norm(d)
        s.limb("ear_l", a, a + d * length * .55, width * .62, width, color, fur * .5, .03, (1, 1, .42), True)
        s.limb("ear_l", a + d * length * .5, a + d * length, width * .95, width * .18, color, fur * .5, .03, (1, 1, .42), True)
        s.limb("ear_l", a + d * length * .25 + V(0, 0, -width * .42), a + d * length * .75 + V(0, 0, -width * .36), width * .42, width * .28, inner, .1, .012, (1, 1, .35), True)
    for bone, z, top_r in (("front", -L / 2 + leg * .3, 1.45), ("back", L / 2 - leg * .1, 1.9)):
        rearward = bone == "back"
        hip = V(chest * .62, H * .92, z)
        knee = V(chest * .70, H * .50, z + (-.06 if rearward else .035) * H / .5)
        ankle = V(chest * .70, H * .17, z + (.075 if rearward else -.005) * H / .5)
        paw = V(chest * .70, foot * .62, z + (.02 if rearward else -.04) * H / .5)
        for side in ("l", "r"):
            m = V(1 if side == "l" else -1, 1, 1)
            s.bone(f"{bone}_{side}_upper", hip * m, "root" if rearward else "spine")
            s.bone(f"{bone}_{side}_lower", knee * m, f"{bone}_{side}_upper")
            s.bone(f"{bone}_{side}_foot", ankle * m, f"{bone}_{side}_lower")
            s.limb(f"{bone}_{side}_upper", hip * m, knee * m, leg * top_r, leg * 1.05, coat_color, fur * .8, .06)
            s.limb(f"{bone}_{side}_lower", knee * m, ankle * m, leg * 1.0, leg * .72, legs, fur * .4, .03)
            s.limb(f"{bone}_{side}_foot", ankle * m, paw * m, leg * .72, foot * .8, legs, fur * .3, .025)
            s.limb(f"{bone}_{side}_foot", paw * m, (paw + V(0, -foot * .1, -foot * .85)) * m, foot, foot * .82, legs, fur * .2, .02, (1.1, .72, 1))
            for toe in (-.55, 0, .55):
                p = (paw + V(foot * toe, -foot * .22, -foot * 1.5 + abs(toe) * foot * .35)) * m
                s.ball(f"{bone}_{side}_foot", p, foot * .36, legs, 0, .012)
    at, parent = rear + V(0, hips * .45, hips * .6), "root"
    for i in range(4):
        s.bone(f"tail_{i + 1}", at, parent)
        parent = f"tail_{i + 1}"
        lift = tail_up + .25 * i
        step = V(0, np.sin(lift), np.cos(lift)) * tail / 4
        r0 = tail_r + (tail_tip - tail_r) * i / 4
        s.limb(parent, at, at + step, r0, tail_r + (tail_tip - tail_r) * (i + 1) / 4, tail_color, min(fur * 1.4, 1), .04)
        at = at + step
    s.tail_end, s.skull, s.head_r, s.front, s.rear = at, skull, head, front, rear
    s.H, s.L, s.chest = H, L, chest
    if extra:
        extra(s)
    return name, s.build(pattern, detail)


def flame_crest(s, count, size, colors, bone="neck", start=None, end=None):
    start = s.skull + V(0, s.head_r * .7, s.head_r * .3) if start is None else start
    end = s.front + V(0, s.chest * .9, s.chest * .5) if end is None else end
    for i in range(count):
        t = i / max(count - 1, 1)
        p = start + (end - start) * t
        k = size * (1 - .35 * abs(t - .4)) * s.rng.uniform(.85, 1.15)
        x = s.rng.normal(0, size * .16)
        s.horn(bone, [p + V(x, -.02, 0), p + V(x * 1.6, k * .55, k * .38), p + V(x * .8, k * 1.05, k * .9)], k * .20, *colors, "glow", flat=.55, sides=6)


def back_plates(s, count, size, color, tip, spread=.4, material="horn"):
    for i in range(count):
        t = (i + .5) / count
        z = -s.L * .55 + s.L * 1.15 * t
        k = size * (1 - .5 * abs(t - .5) * 2 * .7)
        for side in ((-1, 1) if spread else (0,)):
            base = V(side * spread * s.chest, s.H + s.chest * (.92 - .1 * spread), z)
            s.horn("spine" if t < .5 else "root", [base - V(0, .03, 0), base + V(side * k * .35, k * .6, k * .12), base + V(side * k * .5, k, k * .4)], k * .42, color, tip, material, flat=.45, sides=7)


def antlers(s, size, color, tip, spread=.75, material="horn", bone="head"):
    root = s.skull + V(s.head_r * .42, s.head_r * .78, s.head_r * .1)
    a, b, c = root + V(spread * .45, .55, .20) * size, root + V(spread, 1.05, .05) * size, root + V(spread * .85, 1.6, -.25) * size
    s.horn(bone, [root - V(0, .03, 0), a, b, c], size * .085, color, tip, material, True, rings=.02)
    for at, d in ((.35, V(.05, .45, -.5)), (.6, V(.45, .35, .25)), (.8, V(-.3, .45, .05))):
        p = root + (c - root) * at + V(spread * .22 * size * np.sin(at * np.pi), 0, .12 * size * np.sin(at * np.pi))
        s.horn(bone, [p, p + d * size * .32, p + d * size * .62 + V(0, .06, 0) * size], size * .045, color, tip, material, True)


def cindlet(_):
    return quadruped("cindlet", 3, H=.36, L=.40, chest=.115, belly=.10, hips=.11, neck=.15, head=.125, snout=.085, snout_r=.048, leg=.038, foot=.042,
                     tail=.46, tail_r=.05, tail_tip=.075, tail_up=.55, ear=("up", .22, .062, "8e3d1c", "e8b48a"), coat_color="b9552a", face="c9683a", legs="3a1f18",
                     tail_color="d9763a", iris="ffb02a", eye=.030, fur=.75, pattern=coat("f0d9b8", "8e3818"),
                     extra=lambda s: (flame_crest(s, 7, .13, ("ff7a18", "ffe08a")), flame_crest(s, 6, .15, ("ff6a10", "ffdf80"), "tail_4", s.tail_end - V(0, .02, .05), s.tail_end + V(0, .02, .06))))


def pyremane(_):
    return quadruped("pyremane", 4, H=.98, L=1.05, chest=.30, belly=.23, hips=.26, neck=.42, neck_up=.9, head=.215, snout=.20, snout_r=.10, leg=.088, foot=.098,
                     tail=1.0, tail_r=.075, tail_tip=.13, tail_up=.1, ear=("up", .26, .075, "5a2212", "d99a70"), coat_color="96401d", face="a94f28", legs="27130f",
                     tail_color="b3561f", iris="ffc040", eye=.040, fur=.7, pattern=coat("d8a878", "4a1a0c", stripes="2a0f0a", freq=3.2, scale=4),
                     extra=lambda s: (flame_crest(s, 13, .34, ("f2600e", "ffd66a")), flame_crest(s, 9, .26, ("f2600e", "ffd66a"), "neck", s.skull + V(.13, .02, .12), s.front + V(.2, .1, -.1)),
                                      flame_crest(s, 9, .26, ("f2600e", "ffd66a"), "neck", s.skull + V(-.13, .02, .12), s.front + V(-.2, .1, -.1)),
                                      flame_crest(s, 7, .28, ("f2600e", "ffd66a"), "tail_4", s.tail_end - V(0, .02, .1), s.tail_end + V(0, .05, .1))))


def sprouts(s, count, size, spread=.55):
    for i in range(count):
        t = (i + .5) / count
        x = s.rng.uniform(-spread, spread) * s.chest
        base = V(x, s.H + s.chest * .86, -s.L * .45 + s.L * .95 * t)
        k = size * s.rng.uniform(.7, 1.2)
        d = V(x / s.chest * .8, 1, s.rng.normal(0, .35))
        s.horn("spine" if t < .5 else "root", [base - V(0, .02, 0), base + d * k * .5, base + d * k + V(np.sign(x + .001) * k * .35, -k * .1, 0)], k * .19, "3e6b22", "a5c94c", flat=.25, sides=6)


def mossling(_):
    return quadruped("mossling", 5, H=.32, L=.40, chest=.155, belly=.165, hips=.15, neck=.10, head=.135, snout=.07, snout_r=.062, leg=.052, foot=.054,
                     tail=.18, tail_r=.05, tail_tip=.03, ear=("drop", .20, .060, "5f6f34", "b9b07a"), coat_color="6d7f3c", face="8c8a55", legs="574a33", iris="6e4a1e", eye=.032,
                     fur=.9, pattern=coat("c4b98a", "3f5c22", spots="93a653"), extra=lambda s: sprouts(s, 16, .10))


def bramblehart(_):
    return quadruped("bramblehart", 6, H=1.18, L=1.02, chest=.29, belly=.25, hips=.26, neck=.60, neck_up=1.25, head=.17, snout=.25, snout_r=.082, leg=.074, foot=.066,
                     tail=.28, tail_r=.07, tail_tip=.04, ear=("side", .26, .068, "5d5130", "c9b080"), coat_color="6b5a35", face="78673f", legs="362b1c", iris="3b2a10", eye=.042,
                     fur=.75, pattern=coat("b8a77a", "3d4a20", spots="8d8f4c", scale=4),
                     extra=lambda s: (antlers(s, .62, "4a3a24", "a8bf62"), sprouts(s, 22, .16, .6)))


def fins(s, size, color, tip):
    for z, k in ((-.30, .8), (-.10, 1), (.12, 1), (.34, .8)):
        base = V(0, s.H + s.chest * .85, z * s.L)
        s.horn("spine" if z < 0 else "root", [base - V(0, .03, 0), base + V(0, k * size * .7, k * size * .35), base + V(0, k * size, k * size * .95)], size * .42, color, tip, flat=.14, sides=7)
    for side in (1, -1):
        root = s.skull + V(side * s.head_r * .8, s.head_r * .05, s.head_r * .35)
        for a in (.55, .1, -.35):
            s.horn("head", [root, root + V(side * .6, a, .45) * size * .6, root + V(side * .9, a * 1.4, .9) * size], size * .15, color, tip, flat=.3, sides=6)


def rillet(_):
    return quadruped("rillet", 7, H=.25, L=.50, chest=.115, belly=.12, hips=.105, neck=.14, neck_up=.85, head=.115, snout=.07, snout_r=.056, leg=.040, foot=.050,
                     tail=.55, tail_r=.07, tail_tip=.03, tail_up=.0, ear=("side", .07, .035, "2d5f70", "8fc3c4"), coat_color="3a7f92", face="4a93a3", legs="24505f", iris="1c2c38", eye=.032,
                     fur=.28, pattern=coat("d9e9df", "1e4c60", spots="67b7bd"), extra=lambda s: fins(s, .12, "2b8ca0", "a8f0e4"))


def torrusk(_):
    def tusks(s):
        fins(s, .30, "1d6f86", "8fe6e0")
        root = s.skull + V(.075, -.09, -.30)
        s.horn("head", [root, root + V(.03, -.16, -.06), root + V(.02, -.25, -.16), root + V(-.01, -.27, -.27)], .034, "e6dcc4", "fff8e6", mirror=True)
    return quadruped("torrusk", 8, H=.72, L=1.25, chest=.38, belly=.39, hips=.33, neck=.32, neck_up=.7, head=.25, snout=.17, snout_r=.145, leg=.115, foot=.135,
                     tail=.95, tail_r=.17, tail_tip=.06, tail_up=-.15, ear=("side", .12, .05, "1e4a58", "8fc3c4"), coat_color="2c6476", face="3a7788", legs="1c3f4c", iris="e0c060", eye=.036,
                     fur=.15, pattern=coat("b7cfc6", "143743", stripes="17404e", freq=2.1, scale=3), extra=tusks)


def pebblit(_):
    return quadruped("pebblit", 9, H=.27, L=.42, chest=.16, belly=.17, hips=.155, neck=.09, neck_up=.4, head=.105, snout=.10, snout_r=.050, leg=.052, foot=.052,
                     tail=.30, tail_r=.065, tail_tip=.02, tail_up=-.1, ear=("up", .10, .034, "6c6258", "b5a08a"), coat_color="857868", face="978873", legs="5e554b", iris="2a1c10", eye=.026,
                     fur=.12, pattern=coat("c2ac8c", "565049", scale=8), extra=lambda s: (back_plates(s, 6, .15, "5b5650", "a29a8c", .55), back_plates(s, 7, .13, "4e4a46", "989080", 0)))


def cragback(_):
    def armour(s):
        back_plates(s, 7, .42, "4d4a47", "a59c8e", .55); back_plates(s, 8, .38, "403e3c", "9a9184", 0)
        root = s.skull + V(0, .02, -.42)
        s.horn("head", [root, root + V(0, .16, -.10), root + V(0, .38, -.10)], .085, "3e3b38", "bcb2a0", rings=.03)
    return quadruped("cragback", 10, H=.82, L=1.30, chest=.44, belly=.46, hips=.42, neck=.26, neck_up=.25, head=.27, snout=.27, snout_r=.15, leg=.15, foot=.155,
                     tail=.75, tail_r=.16, tail_tip=.05, tail_up=-.3, ear=("up", .16, .055, "4c463f", "a08c78"), coat_color="6b6157", face="776b5e", legs="463f38", iris="e08a28", eye=.036,
                     fur=.05, pattern=coat("a08f78", "3f3b37", spots="8a8070", scale=3), extra=armour)


def frostuft(_):
    return quadruped("frostuft", 11, H=.38, L=.38, chest=.15, belly=.145, hips=.155, neck=.13, head=.135, snout=.065, snout_r=.050, leg=.044, foot=.056,
                     tail=.30, tail_r=.075, tail_tip=.095, tail_up=.9, ear=("up", .34, .052, "b9cbdc", "e7c9cc"), coat_color="d4e0ea", face="e6eef4", legs="a9bccd", iris="3b7fd0", eye=.032,
                     fur=1.0, pattern=coat("ffffff", "93aec6"), extra=lambda s: back_plates(s, 4, .11, "8fc7ea", "eafaff", .25, "glow"))


def rimehorn(_):
    def horns(s):
        root = s.skull + V(.10, .15, .04)
        s.horn("head", [root - V(.03, .04, 0), root + V(.24, .16, .10), root + V(.42, .02, .06), root + V(.40, -.16, -.20)], .085, "6fa8cc", "f2fcff", mirror=True, rings=.05)
        back_plates(s, 6, .26, "7fbfe4", "f0fcff", .3, "glow")
    return quadruped("rimehorn", 12, H=1.02, L=1.12, chest=.38, belly=.36, hips=.34, neck=.36, neck_up=.6, head=.22, snout=.22, snout_r=.115, leg=.11, foot=.11,
                     tail=.40, tail_r=.10, tail_tip=.09, ear=("side", .18, .05, "8ea4b8", "d9c0c4"), coat_color="b4c5d4", face="8698a9", legs="59697a", iris="5fb0ff", eye=.038,
                     fur=1.0, pattern=coat("e8f1f6", "7e97ad", scale=4), extra=horns)


def bird(name, seed, H, body, neck, head, beak, wing, leg, tail, main, belly, dark, accent, tip, iris, crest, eye):
    s = Sculpt(name, seed)
    core = V(0, H, 0)
    s.bone("root", core); s.bone("spine", core + V(0, .1, -body * .3), "root")
    chest = core + V(0, body * .28, -body * .55)
    skull = chest + V(0, neck, -neck * .35)
    s.bone("neck", chest, "spine"); s.bone("head", skull, "neck")
    s.limb("root", core + V(0, 0, body * .55), core + V(0, body * .05, 0), body * .52, body * .82, main, .7, .08)
    s.limb("spine", core, chest, body * .84, body * .66, main, .7, .08)
    s.limb("neck", chest, skull, body * .55, head * .8, main, .7, .07)
    s.ball("head", skull, head, main, .5, .04)
    b = skull + V(0, -head * .08, -head * .8)
    s.horn("head", [b + V(0, .01, .05), b + V(0, .012, -beak * .55), b + V(0, -beak * .35, -beak)], head * .36, dark, "c9a14a", flat=.8)
    s.eye("head", skull + V(head * .74, head * .2, -head * .58), eye * 1.02, iris)
    for i in range(crest):
        k = head * (1.5 - .12 * i)
        p = skull + V(0, head * .75, -head * .3 + i * head * .3)
        s.horn("head", [p, p + V(0, k * .5, k * .45), p + V(0, k * .75, k * 1.25)], head * .16, accent, tip, flat=.35, sides=6)
    for side in (1, -1):
        n = "l" if side == 1 else "r"
        shoulder = core + V(side * body * .72, body * .42, -body * .25)
        s.bone(f"wing_{n}", shoulder, "spine"); s.bone(f"wing_{n}_tip", shoulder + V(side * .02, -body * .35, body * .7), f"wing_{n}")
        s.limb(f"wing_{n}", shoulder, shoulder + V(side * .02, -body * .35, body * .7), body * .34, body * .28, main, .7, .05, (.55, 1, 1))
        for i in range(8):
            t = i / 7
            a = shoulder + V(side * body * .10, body * (.05 - .45 * t), body * (.05 + .55 * t))
            e = a + V(side * wing * .06, -wing * (.42 - .22 * t), wing * (.62 + .38 * t))
            s.horn(f"wing_{n}_tip" if t > .4 else f"wing_{n}", [a, (a + e) / 2 + V(side * .02, .02, 0), e], body * .17, dark if i % 2 else main, tip, flat=.22, sides=6)
        hip, knee = core + V(side * body * .42, -body * .5, body * .12), V(side * body * .46, H * .42, body * .02)
        ankle, foot = V(side * body * .46, H * .16, body * .34), V(side * body * .46, .022, body * .10)
        s.bone(f"back_{n}_upper", hip, "root"); s.bone(f"back_{n}_lower", knee, f"back_{n}_upper"); s.bone(f"back_{n}_foot", ankle, f"back_{n}_lower")
        s.limb(f"back_{n}_upper", hip, knee, body * .36, leg * 1.5, main, .6, .06)
        s.limb(f"back_{n}_lower", knee, ankle, leg * 1.1, leg * .8, "4d3b28", 0, .02)
        s.limb(f"back_{n}_foot", ankle, foot, leg * .8, leg * .9, "4d3b28", 0, .02)
        for a in (-.5, 0, .5, np.pi):
            s.limb(f"back_{n}_foot", foot, foot + V(np.sin(a), 0, -np.cos(a)) * leg * (5 if a < 3 else 3), leg * .85, leg * .5, "4d3b28", 0, .012)
    parent, at = "root", core + V(0, body * .1, body * .9)
    for i in range(3):
        s.bone(f"tail_{i + 1}", at, parent); parent = f"tail_{i + 1}"; at = at + V(0, .02, tail / 6)
    for i in range(9):
        a = (i - 4) * .16
        p = core + V(np.sin(a) * body * .5, body * .12, body * .9)
        s.horn("tail_1", [p - V(0, 0, .05), p + V(np.sin(a) * tail * .5, tail * .12, tail * .5), p + V(np.sin(a) * tail * 1.1, tail * .05, tail)], body * .17, main if i % 2 else accent, tip, flat=.2, sides=6)
    return name, s.build(coat(belly, dark, scale=6), 92)


def zephkin(_):
    return bird("zephkin", 13, .40, .145, .13, .092, .085, .34, .018, .26, "7d93b0", "efe6d2", "44566f", "e2b84c", "f6eac0", "f0a020", 3, .025)


def galecrest(_):
    return bird("galecrest", 14, 1.12, .34, .50, .175, .24, .95, .044, .80, "5b7291", "e9dcc0", "2b3a50", "e0a63a", "fff0bf", "ffc030", 5, .040)


def gloamwisp(_):
    s = Sculpt("gloamwisp", 15)
    s.bone("root", V(0, .95, 0)); s.bone("spine", V(0, 1.0, 0), "root"); s.bone("head", V(0, 1.12, -.05), "spine")
    s.limb("spine", V(0, 1.12, -.02), V(0, .86, .04), .20, .15, "1b1530", .55, .1)
    s.ball("head", V(0, 1.17, -.09), .175, "241c3e", .3, .06, (1.05, .92, 1))
    for i in range(9):
        a = i / 9 * 2 * np.pi
        p, parent = V(np.cos(a) * .11, .84, np.sin(a) * .11), "root"
        length = s.rng.uniform(.10, .17)
        for k in range(3):
            q = p + V(np.cos(a) * .035, -length, np.sin(a) * .035 + .03)
            if k == 0 and i < 4:
                parent = s.bone(f"tail_{i + 1}", p, "root")
            s.limb(parent, p, q, .055 * (1 - .3 * k), .055 * (.7 - .3 * k), "2f2456" if k else "1b1530", .5, .04)
            p = q
    s.eye("head", V(.085, 1.20, -.225), .040, "9af0ff", (.55, .05, -1))
    s.horn("head", [V(.08, 1.30, -.05), V(.17, 1.44, .02), V(.13, 1.60, .13)], .038, "3a2f66", "8fe8ff", mirror=True)
    for i in range(5):
        a = i / 5 * 2 * np.pi
        c = V(np.cos(a) * .36, 1.02 + .1 * np.sin(a * 2), np.sin(a) * .36)
        s.horn("spine", [c - V(0, .06, 0), c + V(0, .07, 0)], .024, "5fd8ff", "e6fdff", "glow", sides=5)
    return "gloamwisp", s.build(coat(None, "0d0a1c", spots="4a3f8c", scale=6), 84)


def humanoid(name, seed, scale, build):
    s = Sculpt(name, seed)
    u = lambda *a: V(*a) * scale
    s.bone("root", u(0, .95, 0)); s.bone("spine", u(0, 1.12, 0), "root"); s.bone("neck", u(0, 1.46, 0), "spine"); s.bone("head", u(0, 1.54, 0), "neck")
    for side, n in ((1, "l"), (-1, "r")):
        s.bone(f"arm_{n}_upper", u(side * .19, 1.40, 0), "spine"); s.bone(f"arm_{n}_lower", u(side * .25, 1.13, .01), f"arm_{n}_upper")
        s.bone(f"hand_{n}", u(side * .265, .88, -.03), f"arm_{n}_lower")
        s.bone(f"back_{n}_upper", u(side * .095, .93, 0), "root"); s.bone(f"back_{n}_lower", u(side * .105, .50, -.01), f"back_{n}_upper")
        s.bone(f"back_{n}_foot", u(side * .105, .10, .02), f"back_{n}_lower")
    return name, build(s, u, scale)


def traveller_body(s, u, k):
    coat_c, trim, hide, dark, skin = "3b4a3c", "8f7448", "54402c", "241d19", "b98262"
    limb = lambda bone, a, b, ra, rb, c, fur=0, melt=.03, squash=(1, 1, 1), mirror=False: s.limb(bone, a, b, ra, rb, c, fur, melt, squash, mirror)
    # Long coat over trousers, belted at the waist.
    limb("spine", u(0, 1.36, 0), u(0, 1.10, 0), .155, .128, coat_c, 0, .05, (1.12, 1, .74))
    limb("root", u(0, 1.10, 0), u(0, .92, 0), .130, .152, coat_c, 0, .04, (1.08, 1, .80))
    limb("root", u(0, 1.075, 0), u(0, 1.045, 0), .137, .137, hide, 0, .006, (1.10, 1, .84))
    s.ball("root", u(0, 1.06, -.112), .026, trim, 0, .004, (1.2, 1, .5))
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        limb(f"arm_{n}_upper", u(.125, 1.395, 0) * m, u(.225, 1.33, 0) * m, .078, .070, coat_c, 0, .05)
        limb(f"arm_{n}_upper", u(.21, 1.35, 0) * m, u(.25, 1.13, .01) * m, .066, .053, coat_c)
        limb(f"arm_{n}_lower", u(.25, 1.13, .01) * m, u(.265, .95, -.02) * m, .053, .046, coat_c)
        limb(f"arm_{n}_lower", u(.259, 1.03, -.006) * m, u(.265, .935, -.02) * m, .052, .046, hide, 0, .006)
        limb(f"hand_{n}", u(.266, .905, -.025) * m, u(.262, .835, -.045) * m, .038, .032, hide, 0, .02, (.72, 1, 1))
        limb(f"hand_{n}", u(.262, .825, -.045) * m, u(.255, .775, -.065) * m, .030, .020, hide, 0, .015, (.75, 1, 1.25))
        limb(f"hand_{n}", u(.245, .885, -.05) * m, u(.225, .835, -.08) * m, .015, .012, hide, 0, .012)
        limb(f"back_{n}_upper", u(.09, .97, 0) * m, u(.115, .72, .005) * m, .118, .122, coat_c, 0, .04, (.92, 1, .95))
        limb(f"back_{n}_upper", u(.09, .90, 0) * m, u(.105, .50, -.01) * m, .088, .062, "3b352d")
        limb(f"back_{n}_lower", u(.105, .50, -.01) * m, u(.105, .36, .005) * m, .062, .062, "3b352d")
        limb(f"back_{n}_lower", u(.105, .40, .0) * m, u(.105, .12, .02) * m, .072, .055, hide, 0, .008)
        limb(f"back_{n}_lower", u(.105, .405, .0) * m, u(.105, .385, .0) * m, .076, .076, trim, 0, .004)
        limb(f"back_{n}_foot", u(.105, .10, .03) * m, u(.108, .055, -.12) * m, .056, .046, hide, 0, .02, (.95, .95, 1))
        limb(f"back_{n}_foot", u(.105, .022, .03) * m, u(.108, .022, -.13) * m, .050, .048, dark, 0, .006, (1, .45, 1))
        s.ball(f"arm_{n}_upper", u(.19, 1.43, 0) * m, .062, hide, 0, .010, (1.15, .55, 1.1))
    # Hood, scarf and a face in shadow.
    limb("neck", u(0, 1.42, 0), u(0, 1.52, -.01), .062, .056, skin)
    s.ball("head", u(0, 1.655, -.012), .098, skin, 0, .02, (.86, 1.12, .98))
    limb("head", u(0, 1.595, -.055), u(0, 1.60, -.07), .046, .040, skin, 0, .03, (1, .9, 1))
    limb("head", u(0, 1.655, -.098), u(0, 1.632, -.118), .010, .015, skin, 0, .015)
    limb("head", u(0, 1.70, .032), u(0, 1.62, .045), .132, .124, coat_c, 0, .008, (.94, 1.06, .95))
    limb("head", u(0, 1.765, .02), u(0, 1.75, .135), .085, .030, coat_c, 0, .06)
    for side in (1, -1):
        limb("head", u(side * .088, 1.74, -.065), u(side * .094, 1.60, -.055), .024, .026, trim, 0, .012)
    limb("head", u(.05, 1.795, -.068), u(-.05, 1.795, -.068), .024, .024, trim, 0, .012)
    limb("neck", u(-.075, 1.50, -.045), u(.075, 1.49, -.05), .052, .052, "6a3b2c", 0, .03, (1, .85, 1))
    limb("head", u(-.030, 1.595, -.082), u(.030, 1.590, -.082), .056, .056, "6a3b2c", 0, .02, (1, 1.05, .82))
    limb("neck", u(-.05, 1.545, -.055), u(.05, 1.54, -.055), .056, .056, "6a3b2c", 0, .03)
    limb("neck", u(-.08, 1.49, .06), u(.08, 1.49, .06), .054, .054, "6a3b2c", 0, .03, (1, .85, 1))
    limb("spine", u(.055, 1.45, -.105), u(.075, 1.24, -.135), .034, .026, "6a3b2c", 0, .012, (1.25, 1, .5))
    s.eye("head", u(.034, 1.668, -.094), .0125, "4c7a5a", (.15, 0, -1))
    # Pack with a bedroll.
    limb("spine", u(0, 1.34, .155), u(0, 1.14, .16), .105, .112, hide, 0, .012, (1.18, 1, .78))
    limb("spine", u(0, 1.19, .245), u(0, 1.13, .245), .052, .054, "6b4a31", 0, .012, (1.25, 1, .7))
    limb("spine", u(-.16, 1.475, .165), u(.16, 1.475, .165), .058, .058, "7b7a5c", 0, .006)
    for side in (1, -1):
        limb("spine", u(side * .10, 1.445, .05), u(side * .115, 1.25, -.118), .018, .018, dark, 0, .006)
        limb("spine", u(side * .10, 1.445, .05), u(side * .10, 1.40, .14), .018, .018, dark, 0, .006)
        s.limb("spine", u(side * .10, 1.475, .165), u(side * .115, 1.475, .165), .063, .063, dark, 0, .003)
    s.material, s.edge = "cloth", .22
    folds = lambda p: .0045 * np.sin(p[:, 1] * 34 + 5 * np.sin(p[:, 0] * 13 + p[:, 2] * 9) + p[:, 2] * 22) * (p[:, 1] < 1.44) * (p[:, 1] > .42)
    return s.build(lambda p, n, c, f, r: (c * (1 + .07 * fbm(p, r, 9))[:, None], f), 205, folds)


def warden_body(s, u, k):
    stone, dark, moss = "5a5c62", "2c2d33", "4c5a30"
    r = lambda v: v * k
    s.limb("spine", u(0, 1.36, .03), u(0, 1.12, .02), r(.25), r(.17), stone, 0, r(.06), (1.25, 1, .85))
    s.limb("root", u(0, 1.08, .01), u(0, .95, 0), r(.15), r(.15), dark, 0, r(.05), (1.2, 1, .9))
    s.limb("neck", u(0, 1.45, -.04), u(0, 1.55, -.12), r(.10), r(.09), dark, 0, r(.05))
    s.limb("head", u(0, 1.60, -.14), u(0, 1.55, -.26), r(.115), r(.075), stone, 0, r(.03), (.9, 1, 1))
    s.limb("head", u(0, 1.50, -.18), u(0, 1.47, -.27), r(.06), r(.045), dark, 0, r(.02))
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.ball(f"arm_{n}_upper", u(.30, 1.46, .02) * m, r(.155), stone, 0, r(.04), (1.1, .9, 1))
        s.limb(f"arm_{n}_upper", u(.28, 1.40, 0) * m, u(.36, 1.08, .02) * m, r(.105), r(.085), dark, 0, r(.04))
        s.limb(f"arm_{n}_lower", u(.36, 1.08, .02) * m, u(.38, .74, -.06) * m, r(.11), r(.135), stone, 0, r(.03))
        s.ball(f"hand_{n}", u(.38, .66, -.08) * m, r(.12), dark, 0, r(.03), (.9, 1, 1.1))
        for f in (-.06, 0, .06):
            s.limb(f"hand_{n}", (u(.38, .60, -.12 + f) + u(f * .3, 0, 0)) * m, (u(.36, .50, -.15 + f)) * m, r(.040), r(.026), stone, 0, r(.02))
        s.limb(f"back_{n}_upper", u(.12, .93, 0) * m, u(.15, .52, -.03) * m, r(.125), r(.09), dark, 0, r(.04))
        s.limb(f"back_{n}_lower", u(.15, .52, -.03) * m, u(.15, .12, .02) * m, r(.10), r(.12), stone, 0, r(.03))
        s.limb(f"back_{n}_foot", u(.15, .06, .04) * m, u(.16, .05, -.13) * m, r(.10), r(.085), stone, 0, r(.03), (1.1, .6, 1))
    s.head_r, s.skull = r(.10), u(0, 1.60, -.15)
    antlers(s, k * .42, "23222a", "79e4ff", .85)
    s.eye("head", u(.055, 1.605, -.245), r(.022), "8af2ff", (.3, 0, -1))
    core = u(0, 1.30, -.215)
    for i in range(6):
        a = i / 6 * 2 * np.pi
        d = V(np.cos(a), np.sin(a), -.25) * k
        s.horn("spine", [core + d * .02, core + d * .10], r(.022), "49cfff", "eaffff", "glow", sides=5)
    s.horn("spine", [core + u(0, 0, .05), core + u(0, 0, -.07)], r(.06), "49cfff", "f4ffff", "glow", sides=6)

    def weathered(p, n, c, f, rng):
        noise = fbm(p / k, rng, 7)
        green = smooth(.2, .9, n[:, 1] + .35 * noise)[:, None]
        crack = smooth(.045, .0, chips(p)[1])[:, None]
        c = (c * (1 + .28 * noise)[:, None]) * (1 - green * .75) + rgb(moss) * green * .75
        return c * (1 - .75 * crack), f * 0

    sites = s.rng.uniform([-1.4, 0, -1], [1.4, 5, 1], (900, 3))
    offsets = s.rng.uniform(-1, 1, 900)

    def chips(p):
        """Splits the body into broken slabs: slab height, and distance to a crack."""
        order, dist = [], []
        for part in np.array_split(p, 40):
            d = np.linalg.norm(part[:, None] - sites[None], axis=-1)
            i = np.argpartition(d, 2, 1)[:, :2]
            dd = np.take_along_axis(d, i, 1)
            swap = dd[:, 0] > dd[:, 1]
            i[swap], dd[swap] = i[swap][:, ::-1], dd[swap][:, ::-1]
            order.append(i[:, 0]); dist.append(dd[:, 1] - dd[:, 0])
        return offsets[np.concatenate(order)], np.concatenate(dist)

    def carve(p):
        slab, edge = chips(p)
        return .045 * slab * smooth(0, .09, edge) - .05 * smooth(.05, 0, edge)
    return s.build(weathered, 190, carve)


def traveller(_):
    return humanoid("traveller", 16, 1.0, traveller_body)


def hollow_warden(_):
    return humanoid("hollow_warden", 17, 2.7, warden_body)


ALL = [cindlet, pyremane, mossling, bramblehart, rillet, torrusk, pebblit, cragback, frostuft, rimehorn, zephkin, galecrest, gloamwisp, traveller, hollow_warden]


def run(name):
    return globals()[name](0)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(8) as pool:
        for name, triangles in pool.map(run, sys.argv[1:] or [f.__name__ for f in ALL]):
            print(name, triangles)
