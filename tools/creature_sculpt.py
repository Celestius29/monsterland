"""The sculpting engine behind build_creatures.py.

A body is a signed distance field: tapered capsules melted together, with others cut
away. It becomes a mesh through surface nets, is refined where detail is needed, and
is then dressed with cards of hair, feathers or leaves. Everything is skinned to the
bones that its parts belong to. Units are metres, +Y is up and -Z is forward.

What each vertex carries:
  COLOR      skin colour, and fur length in alpha (0 is bare)
  UV, UV2.x  unposed position, so surface detail does not swim when the body moves
             (on cards: UV is the place on the card, UV2.x a value per card)
  UV2.y      how strongly it glows
  CUSTOM0    unposed normal, and baked ambient occlusion in w
  TANGENT    the way the hair lies
"""
from pathlib import Path

import numpy as np
from numba import njit
from scipy import ndimage as ndi

from glb import Glb

OUT = Path(__file__).resolve().parent.parent / "assets/models/creatures"
V = lambda *a: np.array(a, float)


def rgb(text):
    """sRGB hex to the linear colours that vertex colours are stored in."""
    if not isinstance(text, str):
        return np.array(text, float)
    c = np.array([int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)


def fbm(pos, rng, scale):
    """Smooth noise at 3D points."""
    total = np.zeros(len(pos))
    for o, amp in ((1, .6), (2.1, .3), (4.3, .15)):
        g = ndi.gaussian_filter(rng.standard_normal((24, 24, 24)), 1, mode="wrap")
        total += amp * ndi.map_coordinates(g / g.std(), ((pos * scale * o + 50) % 24).T, order=1, mode="grid-wrap")
    return total


@njit(fastmath=True, cache=True)
def _distances(points, parts, out):
    """Distance from each point to each part. A part is a, b, ra, rb, melt, squash."""
    for j in range(parts.shape[0]):
        ax, ay, az, bx, by, bz, ra, rb, _, sx, sy, sz = parts[j]
        mx, my, mz = (ax + bx) / 2, (ay + by) / 2, (az + bz) / 2
        ux, uy, uz = (bx - ax) / sx, (by - ay) / sy, (bz - az) / sz
        length = max(ux * ux + uy * uy + uz * uz, 1e-12)
        least = min(sx, sy, sz)
        for i in range(points.shape[0]):
            px, py, pz = (points[i, 0] - mx) / sx, (points[i, 1] - my) / sy, (points[i, 2] - mz) / sz
            h = min(max((px * ux + py * uy + pz * uz) / length + .5, 0.), 1.)
            t = h - .5
            dx, dy, dz = px - ux * t, py - uy * t, pz - uz * t
            out[i, j] = (np.sqrt(dx * dx + dy * dy + dz * dz) - (ra + (rb - ra) * h)) * least


@njit(fastmath=True, cache=True)
def _blend(each, solid, melts, cuts, cut_melts, out):
    for i in range(each.shape[0]):
        d = each[i, 0]
        for j in range(1, solid):
            k = min(max(.5 + .5 * (d - each[i, j]) / melts[j], 0.), 1.)
            d = d + (each[i, j] - d) * k - melts[j] * k * (1 - k)
        for j in range(cuts.shape[1]):
            c = -cuts[i, j]
            k = min(max(.5 - .5 * (d - c) / cut_melts[j], 0.), 1.)
            d = d + (c - d) * k + cut_melts[j] * k * (1 - k)
        out[i] = d


class Sculpt:
    def __init__(self, name, seed=1):
        self.name, self.rng, self.material, self.edge = name, np.random.default_rng(seed), "skin", .9
        self.bones, self.parts, self.cuts, self.hard, self.eyes = [], [], [], [], []
        self.fine, self.dressings, self.growths = [], [], []
        self.lips = None

    # --- Shape ---

    def bone(self, name, at, parent=None, basis=None):
        self.bones.append((name, np.array(at, float), parent, np.eye(3) if basis is None else np.array(basis, float)))
        return name

    def limb(self, bone, a, b, ra, rb, color, fur=.6, melt=.05, squash=(1, 1, 1), mirror=False, comb=None):
        """A tapered capsule. `squash` scales it per axis around its middle. Hair lies
        along `comb`, which is from a to b unless given."""
        a, b = np.array(a, float), np.array(b, float)
        lie = unit(b - a) if comb is None else unit(np.array(comb, float))
        self.parts.append((bone, a, b, ra, rb, rgb(color), fur, melt, np.array(squash, float), lie))
        if mirror:
            m = V(-1, 1, 1)
            self.limb(bone.replace("_l", "_r"), a * m, b * m, ra, rb, color, fur, melt, squash, False, lie * m)

    def ball(self, bone, at, r, color, fur=.6, melt=.05, squash=(1, 1, 1), mirror=False, comb=(0, -.2, 1)):
        self.limb(bone, at, np.array(at, float) + V(0, 1e-4, 0), r, r, color, fur, melt, squash, mirror, comb)

    def cut(self, a, b, ra, rb, color=None, melt=.004, squash=(1, 1, 1), mirror=False):
        """Carves a tapered capsule away, and paints the inside if a colour is given."""
        a, b = np.array(a, float), np.array(b, float)
        self.cuts.append((a, b, ra, rb, None if color is None else rgb(color), melt, np.array(squash, float)))
        if mirror:
            self.cut(a * V(-1, 1, 1), b * V(-1, 1, 1), ra, rb, color, melt, squash)

    def refine(self, at, r, levels=1):
        """Splits triangles near a point, for detail finer than the body's own grid."""
        self.fine.append((np.array(at, float), r, levels))

    # --- Hard parts ---

    def _add_hard(self, bone, material, pos, nor, faces, color, **more):
        color = np.broadcast_to(rgb(color), (len(pos), 3)) if np.ndim(color) < 2 else color
        faces = np.array(faces)
        a, b, c = (pos[faces[:, i]] for i in range(3))
        inward = (np.cross(b - a, c - a) * nor[faces[:, 0]]).sum(1) < 0
        faces[inward] = faces[inward][:, ::-1]
        self.hard.append(dict(bone=bone, material=material, pos=pos, nor=nor, faces=faces, color=color, **more))

    def eye(self, at, r, iris, look=(1, .1, -.75), pupil=1.0, lid="20150f", open_=.62, slant=.12, parent="head", proud=.42):
        """An eyeball that can turn and a lid that can close over it. Added on both sides.
        `pupil` below 1 narrows it to an upright slit."""
        phi, theta = np.meshgrid(np.linspace(0, np.pi, 19), np.linspace(0, 2 * np.pi, 29), indexing="ij")
        ball = np.stack([np.sin(phi) * np.cos(theta), np.sin(phi) * np.sin(theta), np.cos(phi)], -1).reshape(-1, 3)
        i = (np.arange(18)[:, None] * 29 + np.arange(28)[None]).reshape(-1)
        ball_faces = np.concatenate([np.stack([i, i + 1, i + 29], 1), np.stack([i + 1, i + 30, i + 29], 1)])
        at = self._seat(np.array(at, float), unit(np.array(look, float)), r, proud)
        for side, n in ((1, "l"), (-1, "r")):
            m = V(side, 1, 1)
            where = at * m
            self.cut(where, where + V(0, 1e-4, 0), r * 1.03, r * 1.03, lid, r * .12)
            self.eyes.append((where, r))
            d = unit(np.array(look, float) * m)
            x = unit(np.cross(V(0, 1, 0), d)); y = np.cross(d, x)  # Right-handed: x, y, and d as z.
            tilt = slant * side
            x, y = x * np.cos(tilt) + y * np.sin(tilt), y * np.cos(tilt) - x * np.sin(tilt)
            frame = np.stack([x, y, d])
            self.bone(f"eye_{n}", where, parent, frame); self.bone(f"lid_{n}", where, parent, frame)
            nor = ball @ frame
            self._add_hard(f"eye_{n}", "eye", nor * r + where, nor, ball_faces, iris, rest=ball, alpha=pupil)
            # Lids: strips of a slightly larger ball, their free edge curved like an almond.
            for upper in (1, -1):
                a = np.linspace(-1.42, 1.42, 23)
                rim = open_ * np.clip(np.cos(a * 1.08), 0, 1) ** .8 * (1 if upper > 0 else .62)
                t = np.linspace(0, 1, 9)
                up = rim[None] + (1.75 - rim[None]) * np.clip(t[:, None] - .12, 0, 1) / .88
                swell = 1.06 + .11 * np.sin(np.clip(t * 4, 0, 1) * np.pi * .5)[:, None] - .10 * t[:, None] ** 2
                swell[0] = 1.0
                aa = np.broadcast_to(a[None], up.shape)
                p = np.stack([np.sin(aa) * np.cos(up), np.sin(up) * upper, np.cos(aa) * np.cos(up)], -1)
                q = p * swell[..., None]
                du, dv = np.gradient(q, axis=1), np.gradient(q, axis=0)
                nn = unit(np.cross(du, dv) * upper).reshape(-1, 3) @ frame
                k = (np.arange(8)[:, None] * 23 + np.arange(22)[None]).reshape(-1)
                f = np.concatenate([np.stack([k, k + 1, k + 23], 1), np.stack([k + 1, k + 24, k + 23], 1)])
                self._add_hard(f"lid_{n}" if upper > 0 else parent, "lid", (q.reshape(-1, 3) * r) @ frame + where, nn,
                               f[:, ::-1] if upper > 0 else f, lid)

    def _seat(self, at, look, r, proud):
        """Finds where the skin is in front of an eye, and sinks the ball into it so that
        `proud` of its radius stands out."""
        self._prepare()
        t = np.linspace(-3, 6, 400)[:, None] * r
        depth = self.field(at + look * t)
        outside = np.nonzero(depth < 0)[0]
        front = t[outside[-1], 0] if len(outside) else 0
        return at + look * (front - r * (1 - proud))

    def groove(self, points, r, color, melt=.003):
        """A thin line cut into the skin along points, such as a mouth. Each point is moved
        out or in, away from the middle line, until it lies on the surface."""
        self._prepare()
        points = np.array(points, float)
        middle = V(0, points[:, 1].mean(), points[:, 2].max())
        line = []
        for p in points:
            out = unit((p - middle) * V(1, 0, 1))
            t = np.linspace(0, 1.6, 600)[:, None] * np.linalg.norm(p - middle)
            ray = V(middle[0], p[1], middle[2]) + out * t
            inside = np.nonzero(self.field(ray) < 0)[0]
            line.append(ray[inside[-1]] if len(inside) else p)
        for a, b in zip(line, line[1:]):
            self.cut(a, b, r, r, color, melt, mirror=True)
        return np.array(line)

    def mouth(self, line, depth, fangs=1.0):
        """Lets the jaw part from the skull along `line`, which runs from under the nose to
        the left corner. Inside are a palate, a floor, a tongue and teeth. A fang is
        `fangs` thirds of `depth` long; below a half all teeth are blunt."""
        line = np.array(line, float)
        line[:, 2] = np.maximum.accumulate(line[:, 2]) + np.arange(len(line)) * 1e-6  # Interpolated along Z below.
        self.lips = line
        t = np.linspace(0, 1, 16) ** 1.4
        at = lambda k: np.stack([np.interp(k, np.linspace(0, 1, len(line)), line[:, i]) for i in range(3)], -1)
        edge, u = at(t), np.linspace(-1, 1, 11)
        k = (np.arange(15)[:, None] * 11 + np.arange(10)[None]).reshape(-1)
        faces = np.concatenate([np.stack([k, k + 1, k + 11], 1), np.stack([k + 1, k + 12, k + 11], 1)])
        hollow = np.sin(np.clip(t * 1.25, 0, 1) * np.pi * .5) * (1 - .55 * t ** 3)
        for up in (1, -1):
            pos = np.stack([edge[:, :1] * u, edge[:, 1:2] + up * depth * (.62 if up > 0 else .50) * hollow[:, None] * (1 - u ** 2) ** .6,
                            np.repeat(edge[:, 2:3], 11, 1)], -1)
            nor = unit(np.cross(np.gradient(pos, axis=1), np.gradient(pos, axis=0)))
            nor *= -up * np.sign(nor[..., 1:2] + 1e-9)
            tone = rgb("8a4543") + (rgb("260c0d") - rgb("8a4543")) * smooth(.45, 1, t)[:, None, None]
            tone = np.broadcast_to(tone, pos.shape) * (.62 + .38 * (1 - np.abs(u)[None, :, None] ** 3))
            weights = None
            if up < 0:
                loose = np.repeat(smooth(0, .35, (line[-1, 2] - edge[:, 2]) / (line[-1, 2] - line[0, 2])), 11)
                weights = {"jaw": loose, "head": 1 - loose}
            self._add_hard("head", "skin", pos.reshape(-1, 3), nor.reshape(-1, 3), faces, tone.reshape(-1, 3), alpha=0.0, weights=weights,
                           ao=np.repeat(1 - .6 * t, 11))
        back, front = at(.86) * V(0, 1, 1), at(.16) * V(0, 1, 1)
        low = V(0, -depth * .20, 0)
        self.horn("jaw", [back + low, (back + front) / 2 + low * .4, front + low * .7], np.interp(.5, t, edge[:, 0]) * .72, "8f4246", "a85a58", "skin", flat=.32, blunt=.45)
        self.hard[-1]["alpha"] = 0.0  # No fur on a tongue.
        for up in (1, -1):
            for i, k in enumerate((.045, .09, .17, .30, .40, .50, .60, .69)):
                root = at(k + (.0 if up > 0 else .022)) * V(.84, 1, 1) + V(0, up * depth * .06, depth * .05)
                fang = i == 2 and fangs >= .5
                tall = depth * (.40 if fang else (.13, .13, .13, .17, .20, .22, .20, .16)[i]) * (fangs if fang else min(fangs, 1) ** .5)
                wide = tall * .30 if fang else depth * (.065 if i < 2 else .085)
                lean = V(-root[0] * .06, 0, tall * (.22 if fang else 0))
                self.horn("head" if up > 0 else "jaw", [root, root - V(0, up * tall * .55, 0) + lean * .3, root - V(0, up * tall, 0) + lean], wide,
                          "cfc3a4", "e9e2cd", mirror=False, sides=6, blunt=.15 if fangs >= .5 else .7)
                self.horn("head" if up > 0 else "jaw", [p * V(-1, 1, 1) for p in (root, root - V(0, up * tall * .55, 0) + lean * .3, root - V(0, up * tall, 0) + lean)], wide,
                          "cfc3a4", "e9e2cd", mirror=False, sides=6, blunt=.15 if fangs >= .5 else .7)

    def _part_lips(self, faces, weight, names, *layers):
        """Cuts the skin along the lips. What is below follows the jaw, what is above the
        skull, and at the corners both still hold together."""
        head, jaw = names.index("head"), names.index("jaw")
        line, pos = self.lips, layers[0]
        z0, z1 = line[0, 2], line[-1, 2]
        above = pos[:, 1] - np.interp(pos[:, 2], line[:, 2], line[:, 1])
        ours = (pos[:, 2] < z1) & (weight[:, head] + weight[:, jaw] > .4)
        high = above > 0
        split = ours[faces].all(1) & (high[faces].any(1) & ~high[faces].all(1))
        kept, new = [faces[~split]], []
        made, count = {}, len(pos)

        def between(a, b, top):
            """The point where the edge from a to b meets the lips, one for each side."""
            nonlocal count
            key = (min(a, b), max(a, b), top)
            if key not in made:
                made[key] = count; count += 1
                new.append((a, b, above[a] / (above[a] - above[b]), top))
            return made[key]
        extra = []
        for tri in faces[split]:
            alone = [i for i in range(3) if (high[tri] == high[tri[i]]).sum() == 1][0]
            a, b, c = tri[alone], tri[(alone + 1) % 3], tri[(alone + 2) % 3]
            top = bool(high[a])
            ab, ac = between(a, b, top), between(a, c, top)
            ab2, ac2 = between(a, b, not top), between(a, c, not top)
            extra += [(a, ab, ac), (ab2, b, c), (ab2, c, ac2)]
        kept.append(np.array(extra, int).reshape(-1, 3))
        a, b, t, top = (np.array(v) for v in zip(*new))
        mix_ = lambda v: np.concatenate([v, v[a] + (v[b] - v[a]) * (t[:, None] if v.ndim > 1 else t)])
        weight, layers = mix_(weight), [mix_(v) for v in layers]
        high, ours = np.concatenate([high, top]), np.concatenate([ours, np.ones(len(a), bool)])
        loose = smooth(0, .35, (z1 - layers[0][:, 2]) / (z1 - z0)) * ours
        both = weight[:, head] + weight[:, jaw]
        share = np.where(high, weight[:, jaw] * (1 - loose), np.maximum(weight[:, jaw], both * loose))
        weight[:, head] = np.where(ours, both - share, weight[:, head])
        weight[:, jaw] = np.where(ours, share, weight[:, jaw])
        return (np.concatenate(kept), weight, *layers)

    def _prepare(self):
        self._part_table, self._cut_table = self._table(self.parts), self._table(self.cuts, 0)
        self._melts, self._cut_melts = np.array([p[7] for p in self.parts], float), np.array([c[5] for c in self.cuts], float)

    def horn(self, bone, points, r, color, tip=None, material="horn", mirror=False, sides=9, flat=1.0, rings=0.0, glow=0.0, blunt=.04):
        """A tapering curved tube through the points."""
        p = np.array(points, float)
        t = np.linspace(0, 1, 14)
        k = np.linspace(0, 1, len(p))
        if len(p) >= 3:
            coeffs = np.polyfit(k, p, min(len(p) - 1, 3))
            curve = np.stack([np.polyval(coeffs[:, i], t) for i in range(3)], 1)
        else:
            curve = p[0] + (p[1] - p[0]) * t[:, None]
        tan = unit(np.gradient(curve, axis=0))
        side = unit(np.cross(tan, V(.13, .22, .97)))
        up = np.cross(tan, side)
        a = np.linspace(0, 2 * np.pi, sides + 1)
        n = side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None] / flat
        radius = r * (1 - t ** 1.6 * (1 - blunt)) * (1 + rings * np.sin(t * 60))
        pos = curve[:, None] + (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None] * flat) * radius[:, None, None]
        i = (np.arange(13)[:, None] * (sides + 1) + np.arange(sides)[None]).reshape(-1)
        faces = np.concatenate([np.stack([i, i + 1, i + sides + 1], 1), np.stack([i + 1, i + sides + 2, i + sides + 1], 1)])
        c0, c1 = rgb(color), rgb(color if tip is None else tip)
        c = np.repeat(c0 + (c1 - c0) * (t ** 1.5)[:, None], sides + 1, 0)
        shine = np.repeat(glow * t, sides + 1)
        for s in ((1, -1) if mirror else (1,)):
            m = V(s, 1, 1)
            self._add_hard(bone if s == 1 else bone.replace("_l", "_r"), material, pos.reshape(-1, 3) * m, unit(n).reshape(-1, 3) * m,
                           faces if s == 1 else faces[:, ::-1], c, glow=shine)

    def crystal(self, bone, base, direction, length, r, color, tip, glow=.35, material="crystal"):
        """A six-sided prism with a pointed end and flat faces."""
        d = unit(np.array(direction, float))
        u = unit(np.cross(d, V(.3, .8, .52))); w = np.cross(d, u)
        a = np.arange(6) / 6 * 2 * np.pi + self.rng.uniform(0, 1)
        wide = self.rng.uniform(.75, 1.2, 6) * r
        ring = (u[None] * np.cos(a)[:, None] + w[None] * np.sin(a)[:, None]) * wide[:, None]
        shoulder = length * self.rng.uniform(.62, .80, 6)
        low, high, top = base + ring * .82, base + ring + d * shoulder[:, None], base + d * length + ring[0] * .25
        tri, col, shine = [], [], []
        c0, c1 = rgb(color), rgb(tip)
        for i in range(6):
            j = (i + 1) % 6
            for t, k in (((low[i], low[j], high[j]), (0, 0, .7)), ((low[i], high[j], high[i]), (0, .7, .7)), ((high[i], high[j], top), (.7, .7, 1))):
                tri += t; col += [c0 + (c1 - c0) * v for v in k]; shine += [glow * v for v in k]
        tri = np.array(tri)
        n = unit(np.cross(tri[1::3] - tri[0::3], tri[2::3] - tri[0::3]))
        out = np.sign((n * (tri[0::3] - base - d * length * .4)).sum(1))
        faces = np.arange(len(tri)).reshape(-1, 3)
        faces[out < 0] = faces[out < 0][:, ::-1]
        self._add_hard(bone, material, tri, np.repeat(n * out[:, None], 3, 0), faces, np.array(col), glow=np.array(shine))

    def ear(self, bone, base, tip, width, cup, color, inner, fur=.4, mirror=True, material="skin", edge=None, blunt=.0, facing=(0, 0, -1)):
        """A cupped, pointed ear with a back and an inside, as one closed sheet."""
        base, tip = np.array(base, float), np.array(tip, float)
        axis = tip - base
        up = unit(axis)
        front = unit(np.array(facing, float) - up * np.dot(facing, up))
        across = np.cross(up, front)
        v, u = np.meshgrid(np.linspace(0, 1, 17), np.linspace(-1, 1, 15), indexing="ij")
        wide = width * (.66 + .34 * smooth(0, .38, v)) * np.clip((1 - v) / .66, 0, 1) ** (.80 - blunt * .42)
        wide = np.maximum(wide, width * .012)
        curl = cup * (np.abs(u) ** 2) * (1 - .55 * v)
        middle = base + axis * v[..., None] + across * (u * wide * (1 - .18 * np.abs(u) * (1 - v)))[..., None] + front * (curl * width)[..., None]
        middle = middle - front * (np.sin(v * np.pi) * width * .20)[..., None]
        n = unit(np.cross(np.gradient(middle, axis=1), np.gradient(middle, axis=0)))
        n *= np.sign((n * front).sum(-1, keepdims=True) + 1e-9)
        thick = width * .10 * (1 - np.abs(u) ** 4) * (1 - v ** 3 * .8) + width * .012
        k = (np.arange(16)[:, None] * 15 + np.arange(14)[None]).reshape(-1)
        quad = np.concatenate([np.stack([k, k + 1, k + 15], 1), np.stack([k + 1, k + 16, k + 15], 1)])
        inside, back, rim = rgb(inner), rgb(color), rgb(edge or color)
        for face, c, f in ((1, inside, fur * .18), (-1, back, fur)):
            pos = (middle + n * (thick * face)[..., None]).reshape(-1, 3)
            shade = np.abs(u) ** 3 if face > 0 else smooth(.55, 1, v)
            col = c + (rim - c) * shade.reshape(-1, 1)
            if face > 0:
                col = col * (.45 + .55 * smooth(0, .5, v)).reshape(-1, 1)
            flat = np.cross(pos[quad[:, 1]] - pos[quad[:, 0]], pos[quad[:, 2]] - pos[quad[:, 0]])
            right = (flat * (n * face).reshape(-1, 3)[quad[:, 0]]).sum() > 0
            for s, name in ((1, bone), (-1, bone.replace("_l", "_r"))) if mirror else ((1, bone),):
                m = V(s, 1, 1)
                self._add_hard(name, material, pos * m, (n * face).reshape(-1, 3) * m, quad if right == (s == 1) else quad[:, ::-1], col,
                               alpha=np.clip(f * (1 - .5 * np.abs(u) ** 2), 0, 1).reshape(-1), comb=np.broadcast_to(up * m, pos.shape),
                               ao=(.55 + .45 * v if face > 0 else np.ones_like(v)).reshape(-1))
        if material == "skin" and fur > .05:  # Long hair grows from the rims across the opening.
            for s in ((1, -1) if mirror else (1,)):
                m = V(s, 1, 1)
                for i in range(18):
                    at, rim_side = self.rng.uniform(.06, .52), self.rng.choice([-1, 1])
                    row, col_at = int(at * 16), 7 + rim_side * int(self.rng.integers(3, 7))
                    root = middle[row, col_at] + n[row, col_at] * width * .06
                    end = root + (up * self.rng.uniform(.7, 1.2) - across * rim_side * self.rng.uniform(.3, .8) + front * .35) * width * self.rng.uniform(.7, 1.15)
                    self.card(bone if s == 1 else bone.replace("_l", "_r"), root * m, end * m, width * .30, width * .06, front * m, rgb(inner) * .8, rgb(inner) * 1.5, "hair", int(self.rng.integers(4)), segments=4)

    def card(self, bone, root, tip, width, bend, up, color, tip_color=None, kind="feather", cell=2, glow=0.0, tip_bone=None, fold=0.0, segments=6):
        """One large feather, fin or leaf. `bend` lifts its middle along `up`."""
        t = np.linspace(0, 1, segments + 1)
        root, tip, up = np.array(root, float), np.array(tip, float), np.array(up, float)
        line = root + (tip - root) * t[:, None] + up * (np.sin(t * np.pi) * bend)[:, None]
        tan = unit(np.gradient(line, axis=0))
        side = unit(np.cross(tan, up)); n = np.cross(side, tan)
        pos = np.concatenate([line - side * width / 2 - n * fold, line, line + side * width / 2 - n * fold])
        k = segments + 1
        i = np.arange(segments)
        faces = np.concatenate([np.stack([i + o, i + o + k, i + o + 1], 1) for o in (0, k)] + [np.stack([i + o + 1, i + o + k, i + o + k + 1], 1) for o in (0, k)])
        uv = np.stack([np.repeat([0, .5, 1], k) * .996 / 4 + (cell + .002) / 4, np.tile(t, 3)], 1)
        c0, c1 = rgb(color), rgb(color if tip_color is None else tip_color)
        col = np.tile(c0 + (c1 - c0) * smooth(.35, 1, t)[:, None], (3, 1))
        weights = None
        if tip_bone:
            weights = {bone: 1 - np.tile(smooth(.25, .9, t), 3), tip_bone: np.tile(smooth(.25, .9, t), 3)}
        self._add_hard(bone, kind, pos, np.tile(n, (3, 1)), faces, col, uv=uv, glow=np.tile(glow * t, 3), comb=np.tile(tan, (3, 1)), weights=weights,
                       lone=self.rng.random())

    def membrane(self, bones, root, edge, color, tip, kind="fin", rows=5):
        """Skin stretched from a line on the body to a free edge, with a rib per column."""
        root, edge = np.array(root, float), np.array(edge, float)
        n = len(root)
        t = np.linspace(0, 1, rows)
        pos = (root[None] + (edge - root)[None] * t[:, None, None]).reshape(-1, 3)
        grid = pos.reshape(rows, n, 3)
        nor = unit(np.cross(np.gradient(grid, axis=1), np.gradient(grid, axis=0))).reshape(-1, 3)
        k = (np.arange(rows - 1)[:, None] * n + np.arange(n - 1)[None]).reshape(-1)
        faces = np.concatenate([np.stack([k, k + 1, k + n], 1), np.stack([k + 1, k + n + 1, k + n], 1)])
        c0, c1 = rgb(color), rgb(tip)
        col = np.repeat(c0 + (c1 - c0) * smooth(.2, 1, t)[:, None], n, 0)
        owners = [dict() for _ in range(rows * n)]
        for r in range(rows):
            for i, b in enumerate(bones):
                owners[r * n + i] = {b: 1.0}
        weights = {b: np.array([o.get(b, 0.0) for o in owners]) for b in set(bones)}
        uv = np.stack([np.tile(np.arange(n), rows), np.repeat(t, n)], 1).astype(float)
        self._add_hard(bones[0], kind, pos, nor, faces, col, uv=uv, weights=weights, lone=self.rng.random(), comb=np.tile(unit(edge - root), (rows, 1)))

    # --- Dressing: many small cards grown from the finished skin ---

    def dress(self, count, where, length, width, lift=.35, droop=.4, kind="hair", cells=(0, 1, 2, 3), tint=None, tip=None, glow=0.0,
              segments=4, roll=.5, spread=0.0, sway=1.0, even=False, material="skin"):
        """Grows cards where `where(pos, normal)` is high (0 to 1). `lift` is how far a
        card stands off the skin, `droop` how far gravity pulls it over."""
        self.dressings.append(dict(count=count, where=where, length=length, width=width, lift=lift, droop=droop, kind=kind, cells=cells, tint=tint,
                                   tip=tip, glow=glow, segments=segments, roll=roll, spread=spread, sway=sway, even=even))

    def grow(self, material, where, height, cell, color=None, tilt=.35, gap=.12, vary=.5):
        """Turns the skin into plates of stone or bark where `where` is above a half."""
        self.growths.append(dict(material=material, where=where, height=height, cell=cell, color=color, tilt=tilt, gap=gap, vary=vary))

    def _dress(self, d, pos, normal, comb, color, faces, weight):
        rng = self.rng
        tri = pos[faces]
        area = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1)
        chance = np.clip(d["where"](pos, normal), 0, 1)
        p = area * chance[faces].mean(1)
        if p.sum() <= 0:
            return
        n = d["count"]
        pick = rng.choice(len(faces), n * (4 if d["even"] else 1), p=p / p.sum())
        b = rng.dirichlet((1, 1, 1), len(pick))
        at = lambda values: (values[faces[pick]] * b[..., None]).sum(1)
        root, nor, lie, col, w, k = at(pos), unit(at(normal)), at(comb), at(color), at(weight), at(chance[:, None])[:, 0]
        if d["even"]:  # Keep the points that are furthest apart, so feathers tile.
            keep = _spread(root, n)
            root, nor, lie, col, w, k = (a[keep] for a in (root, nor, lie, col, w, k))
        lie = unit(lie - nor * (lie * nor).sum(1, keepdims=True))
        if d["spread"]:
            side = np.cross(nor, lie)
            lie = unit(lie + side * rng.normal(0, d["spread"], n)[:, None])
        size = d["length"] * (.55 + .45 * k) * rng.uniform(.75, 1.2, n)
        lift = d["lift"] * rng.uniform(.7, 1.3, n)
        s = d["segments"]
        t = np.linspace(0, 1, s + 1)
        heading = unit(lie + nor * lift[:, None])
        pull = V(0, -1, 0) * d["droop"]
        line = root[:, None] - nor[:, None] * (size * .04)[:, None, None] + (heading[:, None] * t[None, :, None] + (pull * .5 + (lie - heading) * .6)[:, None] * (t ** 2)[None, :, None]) * size[:, None, None]
        tan = unit(np.gradient(line, axis=1))
        side = unit(np.cross(tan, nor[:, None]))
        roll = rng.normal(0, d["roll"], n)[:, None, None]
        side = side * np.cos(roll) + np.cross(tan, side) * np.sin(roll)
        wide = (d["width"] * rng.uniform(.75, 1.25, n))[:, None, None]
        flip = rng.choice([-1, 1], n)
        verts = np.stack([line - side * wide / 2, line + side * wide / 2], 2).reshape(-1, 3)
        # Cards are lit like the body under them, which keeps a coat from looking papery.
        face = np.cross(side, tan); face *= np.sign((face * nor[:, None]).sum(-1, keepdims=True) + 1e-9)
        shade = unit(nor[:, None] * (1.0 if d["kind"] == "hair" else .45) + face * .5)
        cells = rng.choice(d["cells"], n)
        u = np.stack([.5 - flip * .496, .5 + flip * .496], 1)
        uv = np.zeros((n, s + 1, 2, 2))
        uv[..., 0] = (cells[:, None] + u)[:, None] / 4
        uv[..., 1] = t[None, :, None]
        base = col if d["tint"] is None else np.broadcast_to(rgb(d["tint"]), col.shape) * rng.uniform(.8, 1.2, (n, 1))
        end = base if d["tip"] is None else np.broadcast_to(rgb(d["tip"]), col.shape)
        tone = base[:, None] + (end - base)[:, None] * smooth(.45, 1, t)[None, :, None]
        q = np.arange(s)
        strip = np.concatenate([np.stack([q * 2, q * 2 + 1, q * 2 + 2], 1), np.stack([q * 2 + 1, q * 2 + 3, q * 2 + 2], 1)])
        fs = (strip[None] + (np.arange(n) * (s + 1) * 2)[:, None, None]).reshape(-1, 3)
        r = (s + 1) * 2
        self._add_hard(None, d["kind"], verts, np.repeat(shade, 2, 1).reshape(-1, 3), fs, np.repeat(tone, 2, 1).reshape(-1, 3), uv=uv.reshape(-1, 2),
                       glow=np.tile(np.repeat(d["glow"] * t ** 1.5, 2), n), comb=np.repeat(tan, 2, 1).reshape(-1, 3), skin=np.repeat(w, r, 0),
                       lone=np.repeat(rng.random(n), r), alpha=np.full(n * r, d["sway"]))

    # --- Building ---

    def _table(self, items, a=1):
        return np.array([[*p[a], *p[a + 1], p[a + 2], p[a + 3], 0, *p[8 if a else 6]] for p in items], float).reshape(-1, 12)

    def field(self, points, full=False):
        points = np.ascontiguousarray(points, float).reshape(-1, 3)
        each, cuts = np.empty((len(points), len(self.parts))), np.empty((len(points), len(self.cuts)))
        _distances(points, self._part_table, each)
        if self.cuts:
            _distances(points, self._cut_table, cuts)
        out = np.empty(len(points))
        _blend(each, len(self.parts), self._melts, cuts, self._cut_melts, out)
        return (out, each, cuts) if full else out

    def slope(self, pos, e):
        return np.stack([self.field(pos + V(*np.eye(3)[i]) * e) - self.field(pos - V(*np.eye(3)[i]) * e) for i in range(3)], 1)

    def settle(self, pos, e, rounds=2):
        """Slides points onto the exact surface."""
        for _ in range(rounds):
            grad = self.slope(pos, e)
            f = self.field(pos)
            pos = pos - unit(grad) * np.clip(f, -e * 4, e * 4)[:, None]
        return pos

    def build(self, pattern=None, detail=88, carve=None):
        self._prepare()
        lo = np.min([np.minimum(p[1], p[2]) - max(p[3], p[4]) * p[8].max() for p in self.parts], 0) - .06
        hi = np.max([np.maximum(p[1], p[2]) + max(p[3], p[4]) * p[8].max() for p in self.parts], 0) + .06
        step = (hi - lo).max() / detail
        axes = [np.arange(lo[i], hi[i] + step, step) for i in range(3)]
        grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
        field = np.concatenate([self.field(slab).reshape(slab.shape[:3]) for slab in np.array_split(grid, 16)])
        pos, faces = surface_nets(field)
        pos = self.settle(pos * step + lo, step * .3)
        fine = step
        for level in range(max([f[2] for f in self.fine], default=0)):
            near = np.zeros(len(pos), bool)
            for at, r, levels in self.fine:
                if levels > level:
                    near |= np.linalg.norm(pos - at, axis=1) < r * (1 - .12 * level)
            pos, faces = subdivide(pos, faces, near)
            fine *= .5
            pos = self.settle(pos, fine * .3)
        grad = self.slope(pos, fine * .25)
        normal = unit(grad)

        _, each, cuts = self.field(pos, True)
        names = [b[0] for b in self.bones]
        away = each - each.min(1, keepdims=True)
        weight = np.zeros((len(pos), len(names)))
        soft = np.minimum(self._melts * .45, step * 3) + step * .6
        close = np.exp(-away / soft)
        for j, part in enumerate(self.parts):
            weight[:, names.index(part[0])] += close[:, j]
        weight[weight < .02] = 0
        weight /= weight.sum(1, keepdims=True)
        tint = np.exp(-away / (step * self.edge)); tint /= tint.sum(1, keepdims=True)
        color = tint @ np.array([p[5] for p in self.parts])
        fur = tint @ np.array([p[6] for p in self.parts])
        comb = np.exp(-away / (step * 5)) @ np.array([p[9] for p in self.parts])
        comb = comb - normal * (comb * normal).sum(1, keepdims=True)
        comb = unit(comb + V(0, -1e-3, 1e-3))
        glow = np.zeros(len(pos))
        self.glow = glow
        if pattern:
            color, fur = pattern(pos, normal, color, fur, self.rng)
        for at, r in self.eyes:  # Very short hair and dark skin around the eyes.
            near = np.linalg.norm(pos - at, axis=1) / r
            fur = fur * (.08 + .92 * smooth(1.25, 2.1, near))
            color = color * (.28 + .72 * smooth(1.15, 1.55, near))[:, None]
        for j, c in enumerate(self.cuts):
            if c[4] is not None:
                inside = smooth(.0035, .0005, np.abs(cuts[:, j]))
                color, fur = color + (c[4] - color) * inside[:, None], fur * (1 - inside)
        reach = (hi - lo).max()
        ao = np.ones(len(pos))
        for d in (.015, .04, .09):
            ao -= .36 * np.clip(1 - self.field(pos + normal * d * reach) / (d * reach), 0, 1)
        ao = np.clip(ao, .25, 1)
        if carve:
            pos = pos + normal * carve(pos)[:, None]
            normal = face_normals(pos, faces, normal)
        if self.lips is not None:
            faces, weight, pos, normal, color, fur, comb, glow, ao = self._part_lips(faces, weight, names, pos, normal, color, fur, comb, glow, ao)
        for d in self.dressings:
            self._dress(d, pos, normal, comb, color, faces, weight)
        split = [("skin", faces)]
        shape = (pos, normal, color, fur)
        extra = []
        for g in self.growths:
            mask = g["where"](pos, normal)
            grown = (mask[faces] > .5).all(1)
            extra.append((g["material"], faces[grown], *self._plates(g, pos, normal, color, faces, mask)))
            split = [(m, f[~(mask[f] > .62).all(1)]) for m, f in split]
        groups = [(self.material, f, *shape) for _, f in split] + [(m, f, p, n, c, fur * 0) for m, f, p, n, c in extra]
        self.write(groups, comb, glow, ao, weight, names)
        return sum(len(g[1]) for g in groups) + sum(len(h["faces"]) for h in self.hard)

    def _plates(self, g, pos, normal, color, faces, mask):
        """Raises Voronoi plates, each tilted a little, with cracks between them."""
        rng = self.rng
        inside = pos[mask > .4]
        if not len(inside):
            return pos, normal, color
        sites = inside[_spread(inside[rng.permutation(len(inside))[:6000]], max(int(len(np.unique(np.round(inside / g["cell"]), axis=0)) * .8), 3), True)]
        near, edge = np.zeros(len(pos), int), np.zeros(len(pos))
        warp = pos + np.stack([fbm(pos, rng, .5 / g["cell"]) for _ in range(3)], 1) * g["cell"] * .10
        for part in np.array_split(np.arange(len(pos)), 60):
            d = np.linalg.norm(warp[part][:, None] - sites[None], axis=-1)
            two = np.argsort(d, 1)[:, :2]
            near[part] = two[:, 0]
            edge[part] = np.take_along_axis(d, two[:, 1:], 1)[:, 0] - np.take_along_axis(d, two[:, :1], 1)[:, 0]
        tall = rng.uniform(1 - g["vary"], 1, len(sites))
        lean = rng.normal(0, g["tilt"], (len(sites), 3))
        tone = rng.uniform(.72, 1.18, len(sites))
        crack = smooth(-.15 * g["gap"] * g["cell"], g["gap"] * g["cell"] * 2, edge)
        rise = g["height"] * (tall[near] * crack + np.clip(((pos - sites[near]) * lean[near]).sum(1) / g["height"], -.6, .6) * crack - .25 * (1 - crack))
        rise = rise * smooth(.45, .75, mask) - .004 * (1 - smooth(.45, .62, mask))
        rise += g["height"] * .10 * fbm(pos, rng, 2.2 / g["cell"]) * crack
        out = pos + normal * rise[:, None]
        base = color if g["color"] is None else np.broadcast_to(rgb(g["color"]), color.shape)
        tint = base * tone[near][:, None] * (.35 + .65 * crack)[:, None]
        return out, face_normals(out, faces, normal), tint

    def write(self, groups, comb, glow, ao, weight, names):
        out = Glb()

        def skinned(material, p, n, f, c, w, uv, uv2, tangent, custom):
            used = np.unique(f)
            index = np.zeros(len(p), int); index[used] = np.arange(len(used))
            p, n, c, w, uv, uv2, tangent, custom, f = p[used], n[used], c[used], w[used], uv[used], uv2[used], tangent[used], custom[used], index[f]
            order = np.argsort(-w, 1)[:, :4]
            if order.shape[1] < 4:
                order = np.pad(order, ((0, 0), (0, 4 - order.shape[1])))
            ww = np.take_along_axis(w, order, 1)
            ww[ww < .02] = 0
            ww /= ww.sum(1, keepdims=True)
            # Godot reads clockwise triangles as facing, glTF counter-clockwise: the importer flips.
            return out.compact(material, p, n, f, uv, c, order, ww, uv2, tangent, custom)

        def tangents(t, n):
            t = unit(t - n * (t * n).sum(1, keepdims=True) + V(1e-5, 2e-5, 1e-5))
            return np.concatenate([t, np.ones((len(t), 1))], 1)

        primitives, materials = [], {}
        for material, f, p, n, c, fur in groups:
            if not len(f):
                continue
            materials.setdefault(material, out.material(material))
            rest = p
            primitives.append((material, p, n, f, np.concatenate([np.clip(c, 0, 1), np.clip(fur, 0, 1)[:, None]], 1), weight,
                               rest[:, :2], np.stack([rest[:, 2], np.clip(glow, 0, 1)], 1), tangents(comb, n), np.concatenate([n, ao[:, None]], 1)))
        for h in self.hard:
            k = len(h["pos"])
            full = lambda key, default: np.broadcast_to(np.asarray(h.get(key, default) if h.get(key) is not None else default, float), (k,)).copy()
            if h.get("skin") is not None:
                w = h["skin"]
            else:
                w = np.zeros((k, len(names)))
                for b, v in (h.get("weights") or {h["bone"]: 1.0}).items():
                    w[:, names.index(b)] = v
            rest = h.get("rest", h["pos"])
            uv, third = (h["uv"], full("lone", 0)) if h.get("uv") is not None else (rest[:, :2], rest[:, 2])
            lie = h.get("comb") if h.get("comb") is not None else np.broadcast_to(V(0, .3, 1), (k, 3))
            primitives.append((h["material"], h["pos"], h["nor"], h["faces"], np.concatenate([np.clip(h["color"], 0, 1), full("alpha", 1.0)[:, None]], 1), w,
                               uv, np.stack([third, np.clip(full("glow", 0), 0, 1)], 1), tangents(np.array(lie), h["nor"]),
                               np.concatenate([h["nor"], full("ao", 1.0)[:, None]], 1)))
        merged = []
        for material in dict.fromkeys(p[0] for p in primitives):
            group = [p for p in primitives if p[0] == material]
            offset = np.cumsum([0] + [len(p[1]) for p in group[:-1]])
            columns = [np.concatenate([p[i] + (o if i == 3 else 0) for p, o in zip(group, offset)]) for i in range(1, 10)]
            merged.append(skinned(materials.get(material) if material in materials else out.material(material), *columns))
        mesh = out.mesh("Body", merged)
        index, world = {}, {b[0]: (b[1], b[3]) for b in self.bones}
        for name, at, parent, basis in self.bones:
            base, frame = world.get(parent, (V(0, 0, 0), np.eye(3)))
            fields = {"translation": (frame @ (at - base)).tolist()}
            local = basis @ frame.T  # Rows are axes, so this is the transposed local rotation.
            if not np.allclose(local, np.eye(3)):
                fields["rotation"] = quaternion(local.T)
            index[name] = out.node(name=name, **fields)
        for name, _, parent, _ in self.bones:
            if parent:
                out.doc["nodes"][index[parent]].setdefault("children", []).append(index[name])
        inverse = np.tile(np.eye(4), (len(names), 1, 1))
        for i, (_, at, _, basis) in enumerate(self.bones):
            inverse[i, :3, :3] = basis.T  # Column-major storage of the inverse rotation.
            inverse[i, 3, :3] = -(basis @ at)
        out.doc["skins"] = [{"joints": [index[n] for n in names], "skeleton": index[names[0]],
                             "inverseBindMatrices": out.accessor(inverse.astype(np.float32).reshape(-1, 16), "MAT4", 5126)}]
        body = out.node(name="Body", mesh=mesh, skin=0)
        out.node(True, name=self.name, children=[index[names[0]], body])
        out.save(OUT / f"{self.name}.glb")


def quaternion(m):
    """Rotation matrix (columns are axes) to x, y, z, w."""
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3
    values, vectors = np.linalg.eigh(k)
    return vectors[:, np.argmax(values)].tolist()


@njit(cache=True)
def _spread(points, count, first=False):
    """Indices of `count` points, each chosen as far as possible from those before it."""
    n = len(points)
    count = min(count, n)
    best = np.full(n, 1e18)
    chosen = np.zeros(count, np.int64)
    at = 0
    for i in range(count):
        chosen[i] = at
        far = -1.
        following = 0
        for j in range(n):
            d = (points[j, 0] - points[at, 0]) ** 2 + (points[j, 1] - points[at, 1]) ** 2 + (points[j, 2] - points[at, 2]) ** 2
            if d < best[j]:
                best[j] = d
            if best[j] > far:
                far = best[j]
                following = j
        at = following
    return chosen


def face_normals(pos, faces, like):
    a, b, c = (pos[faces[:, i]] for i in range(3))
    flat = np.cross(b - a, c - a)
    normal = np.zeros_like(pos)
    for i in range(3):
        np.add.at(normal, faces[:, i], flat)
    normal *= np.sign((normal * like).sum(1) + 1e-12)[:, None]
    return unit(np.where(np.linalg.norm(normal, axis=1, keepdims=True) > 1e-12, normal, like))


def subdivide(pos, faces, near):
    """Splits every edge between two flagged vertices, keeping the mesh watertight."""
    edges = np.sort(np.concatenate([faces[:, [0, 1]], faces[:, [1, 2]], faces[:, [2, 0]]]), 1)
    unique, inverse = np.unique(edges, axis=0, return_inverse=True)
    inverse = inverse.reshape(-1)
    cut = near[unique].all(1)
    middle = np.where(cut, len(pos) + np.cumsum(cut) - 1, -1)
    fresh = pos[unique[cut]].mean(1)
    m = middle[inverse].reshape(3, -1).T  # Midpoints of edges 01, 12 and 20.
    a, b, c = faces.T
    x, y, z = m.T
    count = (m >= 0).sum(1)
    out = [faces[count == 0]]
    pick = count == 3
    for tri in ((a, x, z), (x, b, y), (z, y, c), (x, y, z)):
        out.append(np.stack(tri, 1)[pick])
    for k in range(3):  # One or two split edges: rotate each into the same case.
        p, q, r = np.roll(faces, -k, 1).T
        s, t, u = np.roll(m, -k, 1).T
        pick = (count == 1) & (s >= 0)
        out += [np.stack(tri, 1)[pick] for tri in ((p, s, r), (s, q, r))]
        pick = (count == 2) & (s >= 0) & (t >= 0)
        out += [np.stack(tri, 1)[pick] for tri in ((s, q, t), (p, s, t), (p, t, r))]
    return np.concatenate([pos, fresh]), np.concatenate(out)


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
