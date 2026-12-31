"""Body plans for creatures that do not stand on four legs: serpents, insects and other
crawlers, bodies with arms, and things that drift. Their bones get the names by which
scripts/creatures/loose_limbs.gd finds and moves them; it lists them all. Units and axes are
those of creature_sculpt.py."""
import numpy as np
from scipy.interpolate import CubicSpline

from build_creatures import head_on
from creature_sculpt import Sculpt, V, rgb, smooth, unit

UP = V(0, 1, 0)
SIDES = ((1, "l"), (-1, "r"))


def curve(points, count):
    """`count` points at even distances along a smooth line through the given ones."""
    p = np.array(points, float)
    reach = lambda q: np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    fine = CubicSpline(reach(p), p, bc_type="natural")(np.linspace(0, reach(p)[-1], 400)) if len(p) > 2 else np.linspace(p[0], p[1], 400)
    far = reach(fine)
    return np.stack([np.interp(np.linspace(0, far[-1], count), far, fine[:, i]) for i in range(3)], 1)


class Line:
    """A curve through a body: how thick the body is along it, and which bone moves each
    stretch. Places on it run from 0, at the head, to 1 at the tip of the tail."""

    def __init__(self, points, radii, bones):
        self.points, self.radii, self.bones = np.array(points, float), np.array(radii, float), bones
        steps = np.linalg.norm(np.diff(self.points, axis=0), axis=1)
        self.length = steps.sum()
        self.places = np.concatenate([[0], np.cumsum(steps)]) / self.length

    def __call__(self, place):
        """Where that is, the way towards the tail, the radius, the bone, and which ways
        are left and up there."""
        point = lambda t: np.array([np.interp(t, self.places, self.points[:, i]) for i in range(3)])
        along = unit(point(min(place + .012, 1)) - point(max(place - .012, 0)))
        left = unit(np.cross(UP, along)) if abs(along[1]) < .97 else V(1, 0, 0)
        bone = self.bones[min(np.searchsorted(self.places, place, "right") - 1, len(self.bones) - 1)]
        return point(place), along, np.interp(place, self.places, self.radii), bone, left, np.cross(along, left)

    def near(self, points):
        """The nearest place on the line to each point, and how far away that is."""
        least, place = np.full(len(points), np.inf), np.zeros(len(points))
        for i, (a, b) in enumerate(zip(self.points, self.points[1:])):
            h = np.clip((points - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            d = np.linalg.norm(points - a - h[:, None] * (b - a), axis=1)
            place = np.where(d < least, self.places[i] + h * (self.places[i + 1] - self.places[i]), place)
            least = np.minimum(least, d)
        return place, least


def tube(s, points, radii, bones, color, fur=0, melt=.35, squash=(1, 1, 1)):
    """Limbs end to end along points, one bone name for each stretch."""
    for i in range(len(points) - 1):
        s.limb(bones[i], points[i], points[i + 1], radii[i], radii[i + 1], color, fur, max(radii[i], .004) * melt, squash)
    return Line(points, radii, bones)


def serpent(name, seed, length, girth, rise, head, coat, face=None, joints=8, thick=((0, .22, .6, 1), (.82, 1, .72, .07)), neck_r=.62, bend=.07, winds=1.4, lean=.40,
            floats=0.0, flat=1.0, fur=0, material="hide", snout=.1, snout_r=.05, neck_fur=0, **terms):
    """A body without legs. It lies along the ground and rears up in front, or swims
    through the air at a height of `floats`."""
    s = Sculpt(name, seed)
    s.material = material
    face = face or coat
    y = floats or girth * flat
    base = V(0, y, 0)
    if floats:
        low, high = base + V(0, rise * .20, -rise * .9), base + V(0, rise * .72, -rise * 1.75)
        skull = high + V(0, rise * .28, -rise * .7 - head * .4)
    else:
        low, high = base + V(0, rise * .30, -rise * .36), base + V(0, rise * .74, -rise * .40)
        skull = base + V(0, rise, -rise * lean - head * .55)
    s.bone("root", base); s.bone("spine", base + (low - base) * .4, "root"); s.bone("neck", low + (high - low) * .45, "spine"); s.bone("head", high + (skull - high) * .45, "neck")
    front = curve([base, low, high, skull + V(0, -head * .12, head * .40)], 10)
    slim = np.interp(np.linspace(0, 1, 10), (0, .45, 1), (thick[1][0] * girth, (thick[1][0] * .55 + neck_r * .45) * girth, neck_r * girth))
    names = ["root"] * 2 + ["spine"] * 3 + ["neck"] * 3 + ["head"]
    tube(s, front, slim, names, coat, neck_fur, .30, (1, 1, 1))
    t = np.linspace(0, 1, joints * 3 + 1)
    radii = np.interp(t, *thick) * girth
    sway = bend * length * np.sin(t * winds * 2 * np.pi) * smooth(0, .25, t)
    height = floats + .10 * rise * np.sin(t * 5) * smooth(0, .3, t) if floats else radii * flat
    back = np.stack([sway, height, t * length], 1)
    kind = "wave" if floats else "coil"
    bones = [f"{kind}_{i // 3 + 1}" for i in range(joints * 3)]
    for i in range(joints):
        s.bone(bones[i * 3], back[i * 3], "root" if i == 0 else bones[i * 3 - 1])
    tube(s, back, radii, bones, coat, fur, .30, (1, flat, 1))
    s.line = Line(np.concatenate([front[::-1], back[1:]]), np.concatenate([slim[::-1], radii[1:]]), names[::-1] + bones)
    s.start = 1 - Line(back, radii, bones).length / s.line.length  # Where the lying part begins.
    s.skull, s.R, s.girth, s.c = skull, head, girth, lambda x, y, z: skull + V(x, y, z) * head
    s.muzzle = head_on(s, skull, head, face, snout, snout_r, **{"face_fur": 0, "nose": None, **terms})
    s.snout_r = snout_r
    return s


def leg(s, pair, hip, knee, ankle, toe, r, color, parent="spine", tip=None, fur=0, claw=.9):
    """One of many legs, and its twin on the other side. `r` is its thickness at the joints."""
    hip, knee, ankle, toe = (np.array(p, float) for p in (hip, knee, ankle, toe))
    for side, n in SIDES:
        m = V(side, 1, 1)
        upper, lower, foot = (f"leg_{pair}_{n}_{part}" for part in ("upper", "lower", "foot"))
        s.bone(upper, hip * m, parent); s.bone(lower, knee * m, upper); s.bone(foot, ankle * m, lower)
        s.limb(upper, hip * m, knee * m, r[0], r[1], color, fur, r[1] * .6)
        s.limb(lower, knee * m, ankle * m, r[1] * .92, r[2], color, fur, r[2] * .6)
        s.limb(foot, ankle * m, (ankle + (toe - ankle) * .55) * m, r[2] * .95, r[2] * .66, color, fur, r[2] * .5)
        s.horn(foot, [(ankle + (toe - ankle) * .35) * m, (ankle + (toe - ankle) * .72 + V(.10, .06, 0) * r[2]) * m, toe * m], r[2] * claw, tip or color, tip, sides=8, blunt=.08)


def strand(s, number, points, r0, r1, color, joints=4, parent="root", fur=0, melt=.35, flat=1.0, bulge=0.0):
    """An arm, a feeler or a veil's edge, thinning from r0 to r1. Number them from 1."""
    line = curve(points, joints * 3 + 1)
    k = np.linspace(0, 1, len(line))
    radii = r0 + (r1 - r0) * k ** .85 + bulge * r0 * np.sin(k * np.pi)
    bones = [f"strand_{number}_{i // 3 + 1}" for i in range(joints * 3)]
    for i in range(joints):
        s.bone(bones[i * 3], line[i * 3], parent if i == 0 else bones[i * 3 - 1])
    return tube(s, line, radii, bones, color, fur, melt, (1, flat, 1))


def sail(s, pair, lead, trail, color, tip, parent="spine", split=.5, ribs=8, spar=.012, spar_color="2a1a12", paint=None, count=21, rows=11):
    """A broad thin wing between its leading and its trailing edge, both from the body
    outwards, and its twin. `paint(pos, color)` returns the colours and how they glow."""
    lead, trail = curve(lead, count), curve(trail, count)
    middle = int(count * split)
    for side, n in SIDES:
        m = V(side, 1, 1)
        inner = s.bone(f"sail_{n}{pair}", lead[0] * m, parent)
        outer = s.bone(f"sail_{n}{pair}_tip", lead[middle] * m, inner)
        s.membrane([inner if i < middle else outer for i in range(count)], lead * m, trail * m, color, tip, rows=rows)
        part = s.hard[-1]
        part["uv"] = part["uv"] * V(ribs / (count - 1), 1)
        if paint:
            part["color"], part["glow"] = paint(part["pos"] * m, np.array(part["color"]))
        s.horn(inner, [lead[0] * m, lead[middle // 2] * m, lead[middle] * m], spar, spar_color, sides=7, blunt=.62)
        s.horn(outer, [lead[middle] * m, lead[(middle + count) // 2] * m, lead[-1] * m], spar * .64, spar_color, sides=7)


def rope(s, bones, points, r0, r1, color, tip=None, material="hide", sides=7, count=40, glow=0.0, flat=1.0):
    """A tendril, root or cable through any number of points. `bones` is one bone, or one for
    each equal stretch of it."""
    line = curve(points, count)
    t = np.linspace(0, 1, count)
    tan = unit(np.gradient(line, axis=0))
    side = [unit(np.cross(tan[0], V(.13, .22, .97)))]
    for d in tan[1:]:  # Carried along, so that the tube never twists.
        side.append(unit(side[-1] - d * (side[-1] @ d)))
    side = np.array(side); up = np.cross(tan, side)
    a = np.linspace(0, 2 * np.pi, sides + 1)
    ring = side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None] * flat
    radius = (r0 + (r1 - r0) * t) * np.minimum(1, np.sqrt((1 - t) * 14 + .02))
    k = (np.arange(count - 1)[:, None] * (sides + 1) + np.arange(sides)[None]).reshape(-1)
    faces = np.concatenate([np.stack([k, k + 1, k + sides + 1], 1), np.stack([k + 1, k + sides + 2, k + sides + 1], 1)])
    bones = [bones] if isinstance(bones, str) else list(bones)
    owner = np.repeat(np.minimum((t * len(bones)).astype(int), len(bones) - 1), sides + 1)
    weights = {b: np.isin(owner, [i for i, name in enumerate(bones) if name == b]).astype(float) for b in dict.fromkeys(bones)}
    c0, c1 = rgb(color), rgb(tip or color)
    s._add_hard(bones[0], material, (line[:, None] + ring * radius[:, None, None]).reshape(-1, 3), unit(ring).reshape(-1, 3), faces,
                np.repeat(c0 + (c1 - c0) * t[:, None], sides + 1, 0), glow=np.repeat(glow * t, sides + 1), weights=weights, alpha=0.0)
    return line


def crest(s, a, b, way, height, color, tip, count=25, lean=.35, kind="fin", rows=5):
    """A fin along a serpent's s.line from place a to b. `way(up, left)` is where it points
    and `height(k)` how far, for k from 0 to 1. `lean` lays it back."""
    root, edge, bones = [], [], []
    for k in np.linspace(0, 1, count):
        at, along, r, bone, left, up = s.line(a + (b - a) * k)
        d = unit(way(up, left))
        root.append(at + d * r * .88); edge.append(at + d * r * .88 + unit(d + along * lean) * height(k)); bones.append(bone)
    s.membrane(bones, root, edge, color, tip, kind, rows)


def fan(s, bone, at, first, last, length, color, tip, ribs=9, root=.06, notch=.10, spine=None, rows=7, arch=0.0):
    """A fin that spreads from one point, from the way `first` to the way `last`. `length(k)`
    is how long each rib is. `spine` colours hard rays that stand out past the skin."""
    first, last = unit(np.array(first, float)), unit(np.array(last, float))
    angle = np.arccos(np.clip(first @ last, -1, 1))
    k = np.linspace(0, 1, ribs * 2 - 1)
    ways = (np.sin((1 - k) * angle)[:, None] * first + np.sin(k * angle)[:, None] * last) / np.sin(angle)
    size = np.array([length(v) for v in k]) * (1 - notch * (np.arange(len(k)) % 2))
    near = at + ways * root
    far = at + ways * size[:, None] + V(0, arch, 0) * size[:, None]
    s.membrane([bone] * len(k), near, far, color, tip, rows=rows)
    s.hard[-1]["uv"] = s.hard[-1]["uv"] * V(.5, 1)
    if spine:
        for i in range(0, len(k), 2):
            s.horn(bone, [at + ways[i] * root * .5, (near[i] + far[i]) / 2, far[i] + (far[i] - near[i]) * .07], size[i] * .014, spine[0], spine[1], sides=6)


def smile(s, at, R, front, low, wide=.60, corner=.45, up=.12, fangs=1.0, depth=.45, line=.018):
    """A mouth for a head of any shape, from the middle of its front to a corner on each
    side, in head radii. Add the bone "jaw" and what hangs from it first."""
    k = np.linspace(0, 1, 10)
    path = at + R * np.stack([.03 + wide * k ** .62, low + up * k ** 1.5, -front + (front - corner) * k ** 1.3], 1)
    s.mouth(s.groove(path, max(R * line, .0016), "1d0f0d"), depth * R, fangs)


def feeler(s, bone, points, r, color, tip, length=.05, count=26, width=.012, bristle=None, glow=0.0, fringe=2):
    """A feathered antenna, and its twin: a stalk with rows of fine hairs."""
    stalk = curve(points, count + 2)
    for side in (1, -1):
        m = V(side, 1, 1)
        b = bone if side == 1 else bone.replace("_l", "_r")
        s.horn(b, [stalk[0] * m, stalk[count // 2] * m, stalk[-1] * m], r, color, tip, sides=6, glow=glow)
        for i in range(2, count + 1):
            d = unit(stalk[i + 1] - stalk[i - 1])
            across = unit(np.cross(d, V(0, .2, 1)))
            size = length * np.sin((i / count) ** .8 * np.pi * .92 + .12)
            for out in ((1, -1) if fringe == 2 else (1,)):
                end = stalk[i] + (across * out + d * .45) * size
                s.card(b, stalk[i] * m, end * m, width, size * .06, V(0, .2, 1), bristle or color, tip, "hair", i % 4, glow=glow, segments=3)


def orb(s, bone, at, r, color, tip=None, glow=0.0, material="wet", squash=(1, 1, 1), detail=14):
    """A hard, smooth ball: a lamp, a berry, a lure or a small planet. `tip` colours its top."""
    phi, theta = np.meshgrid(np.linspace(0, np.pi, detail), np.linspace(0, 2 * np.pi, detail * 2), indexing="ij")
    ball = np.stack([np.sin(phi) * np.cos(theta), np.cos(phi), np.sin(phi) * np.sin(theta)], -1).reshape(-1, 3)
    w = detail * 2
    k = (np.arange(detail - 1)[:, None] * w + np.arange(w - 1)[None]).reshape(-1)
    faces = np.concatenate([np.stack([k, k + 1, k + w], 1), np.stack([k + 1, k + w + 1, k + w], 1)])
    size = V(*squash)
    up = (ball[:, 1:2] + 1) / 2
    s._add_hard(bone, material, ball * size * r + np.array(at, float), unit(ball / size), faces, rgb(color) + (rgb(tip or color) - rgb(color)) * up, glow=glow, alpha=0.0)


def prism(s, bone, base, direction, length, r, color, tip=None, sides=6, material="stone", glow=0.0, slant=.35):
    """A column with flat sides and a flat top that is not quite level, like basalt."""
    d = unit(np.array(direction, float))
    u = unit(np.cross(d, V(.3, .8, .52))); w = np.cross(d, u)
    a = np.arange(sides) / sides * 2 * np.pi + s.rng.uniform(0, 2)
    ring = (u[None] * np.cos(a)[:, None] + w[None] * np.sin(a)[:, None]) * (s.rng.uniform(.84, 1.14, sides) * r)[:, None]
    tilt = s.rng.normal(0, slant, 2)
    low, high = base + ring, base + d * length + ring * .93 + d * ((ring @ u) * tilt[0] + (ring @ w) * tilt[1])[:, None]
    middle, c0, c1 = high.mean(0), rgb(color), rgb(tip or color)
    tri, col, shine = [], [], []
    for i in range(sides):
        j = (i + 1) % sides
        for t, k in (((low[i], low[j], high[j]), (0, 0, 1)), ((low[i], high[j], high[i]), (0, 1, 1)), ((high[i], high[j], middle), (1, 1, 1))):
            tri += t; col += [c0 + (c1 - c0) * v for v in k]; shine += [glow * (1 - v) for v in k]
    tri = np.array(tri)
    n = unit(np.cross(tri[1::3] - tri[0::3], tri[2::3] - tri[0::3]))
    n *= np.sign((n * (tri.reshape(-1, 3, 3).mean(1) - base - d * length * .4)).sum(1))[:, None]
    s._add_hard(bone, material, tri, np.repeat(n, 3, 0), np.arange(len(tri)).reshape(-1, 3), np.array(col), glow=np.array(shine))


__all__ = ["UP", "SIDES", "curve", "Line", "tube", "serpent", "leg", "strand", "sail", "rope", "crest", "fan", "smile", "feeler", "orb", "prism"]
