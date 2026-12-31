"""The Astral families: a deer that carries a light, owls that wear the night sky, and
visitors from rather further away."""
import numpy as np

from build_creatures import beast, bird, mix, mixed, ruff, ticked
from creature_plans import SIDES, UP, curve, orb, rope, sail, strand, tube
from creature_sculpt import Sculpt, V, fbm, smooth, unit
from forms.gale import _beak, _feathered, _plume_wing

GOLD, PALE, NIGHT, VIOLET = "e8b84a", "fff6d8", "1c2350", "6a5ad0"


def _star(s, bone, at, r, color=GOLD, tip=PALE, points=5, glow=.7, facing=(0, 0, -1), long=2.4):
    """A small bright star with points."""
    facing = unit(np.array(facing, float))
    u = unit(np.cross(facing, V(.02, 1, .01))); w = np.cross(u, facing)
    orb(s, bone, at, r * .62, color, tip, glow, "glow", detail=8)
    for i in range(points):
        a = i / points * 2 * np.pi
        d = -w * np.cos(a) + u * np.sin(a)
        d = d if d @ -w < .99 else d
        s.crystal(bone, at + d * r * .2, d, r * long, r * .42, color, tip, glow, "glow")


def _starry(p, rng, scale, most=1.65):
    return smooth(most, most + .3, fbm(p, rng, scale))


# --- The Lumibud family ---

def _light_coat(s, back, belly, freckle, glow=.5):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4 / s.H)
        color = ticked(color, p, rng, 5 / s.H, .07)
        behind = p[:, 2] > s.skull[2] + s.R * .4
        color = mix(color, back, smooth(.15, .85, n[:, 1] + .25 * noise) * behind * .8)
        color = mix(color, belly, smooth(-.05, -.6, n[:, 1] + .2 * noise) * .9)
        q = (p - s.skull) / s.R
        color = mix(color, belly, smooth(-.05, -.35, q[:, 1]) * smooth(.4, .0, q[:, 2]) * .9)
        dots = smooth(.55, .75, np.sin(p[:, 2] * 46 / s.H * .5 + 2 * noise) * np.sin(p[:, 1] * 52 / s.H * .5 + np.abs(p[:, 0]) * 20)) * smooth(-.5, .1, n[:, 1]) * (p[:, 2] > s.front[2]) * (p[:, 1] > s.H * .8)
        color = mix(color, freckle, dots)
        s.glow[:] = np.maximum(s.glow, dots * glow)
        return color, fur * (1 - dots * .7)
    return coat


def lumibud(_):
    """All knees and ears, with a bud on its brow that opens after dark."""
    s = beast("lumibud", 340, H=.375, L=.29, chest=.092, waist=.080, hips=.090, neck=.125, neck_up=1.25, neck_r=.044, head=.074, snout=.026, snout_r=.029, leg=.021, foot=.019,
              coat="c8b8dc", face="d8cce8", legs="6a5c94", tail=.09, tail_r=(.022, .032, .010), tail_up=(.5, .5, .3, .2), tail_color="fff6e0", eye=.300, iris="5a3aa8", eye_at=(.66, .10, -.44), look=(.93, .04, -.36),
              slant=-.05, open_=.90, lid="3a3054", fur=.46, face_fur=.18, leg_fur=.12, nose="5a4678", nose_size=.8, cheek=.46, hoof=True, claw="e8c878", upright=1.35, detail=104,
              ear=(.170, .042, (1.0, .62, .25), .62, "a898c8", "ffd8c0", dict(edge="fff6e0", blunt=.05)))
    c = s.c
    stalk = [c(0, .80, -.20), c(0, 1.35, -.55), c(0, 1.80, -.75), c(0, 2.02, -1.10)]
    rope(s, "head", stalk, .0062, .0042, "8a7ab0", "c8b8dc", "horn", 7, 18)
    bud = stalk[-1]
    orb(s, "head", bud - V(0, .004, 0), .0175, GOLD, PALE, .7, "glow", (1, 1.1, 1), 12)
    for ring, (count, long, lean) in enumerate(((5, .050, .55), (6, .040, 1.15))):  # Petals, half open.
        for i in range(count):
            a = i / count * 2 * np.pi + ring * .5
            d = unit(V(np.sin(a) * lean, 1, -np.cos(a) * lean))
            s.card("head", bud - V(0, .014, 0), bud + d * long, .030, .010, unit(V(np.sin(a), -.2, -np.cos(a))), "c8a0e8", "fff0d8", "feather", 0, fold=.004, segments=5, glow=.25)
    s.dress(260, ruff(s, .8), .048, .014, lift=.4, droop=.4, tint="b8a8d0", tip="fff8ec", spread=.3)
    s.dress(140, lambda p, n: smooth(s.tail[0][2], s.tail[1][2], p[:, 2]), .070, .018, lift=.5, droop=.0, tint="fff0d0", tip="ffffff", spread=.4)
    s.dress(120, lambda p, n: smooth(.085, .055, p[:, 1]) * (p[:, 1] > .025), .036, .010, lift=.5, droop=.5, tint="d8cce8", tip="ffffff", spread=.4)
    return s.name, s.build(_light_coat(s, "8a7ab8", "fff4ea", "ffe28a"), s.detail)


def _halo_antlers(s, bone, root, wide, high, r, color, tip, tines, glow=.35):
    """Antlers that lean together until they close in a ring. Returns the ring's middle."""
    middle = root * V(0, 1, 1) + V(0, high * .60, high * .10)
    for m in (1, -1):
        foot = root * V(m, 1, 1)
        a = np.linspace(-.72 * np.pi, .985 * np.pi * .5, 16)
        ring = np.stack([m * np.cos(a) * wide, middle[1] + np.sin(a) * high * .50, middle[2] + .10 * high * np.sin(a)], 1)
        ring = ring[ring[:, 1] > foot[1] + high * .06]
        path = np.concatenate([[foot - V(0, .02, 0)], ring])
        rope(s, bone, path, r, r * .55, color, tip, "horn", 10, 60, glow * .4)
        line = curve(path, 40)
        for k in np.linspace(.30, .92, tines):
            q = line[int(k * 39)]
            out = unit((q - middle) * V(1, 1, 0) + V(0, .15, 0))
            long = high * (.26 - .10 * abs(k - .6))
            s.horn(bone, [q, q + out * long * .5 + V(0, long * .10, -long * .1), q + out * long + V(0, long * .35, 0)], r * .62, color, tip, "horn", glow=glow)
    return middle


def solaryn(_):
    """The bud has become a pair of antlers that meet over its head, with a small sun hung
    where they join."""
    s = beast("solaryn", 341, H=.96, L=.74, chest=.200, waist=.158, hips=.180, neck=.44, neck_up=1.22, neck_r=.092, head=.122, snout=.110, snout_r=.046, leg=.043, foot=.040,
              coat="c8a87a", face="dcc49c", legs="6a5070", tail=.20, tail_r=(.045, .060, .020), tail_up=(.6, .6, .4, .2), tail_color="fff2d0", eye=.200, iris="e8a020", eye_at=(.66, .12, -.42), look=(.94, .02, -.34),
              slant=.06, open_=.74, lid="3a2a34", fur=.55, face_fur=.18, leg_fur=.18, nose="4a3440", cheek=.44, hoof=True, claw="ffd880", upright=1.3, detail=116,
              ear=(.205, .052, (1.0, .30, .35), .62, "b89a78", "ffe0c8", dict(edge="fff2d0", blunt=.05)))
    c = s.c
    middle = _halo_antlers(s, "head", c(.34, .74, .10), .270, .620, .0230, "b88a4a", "fff0c0", 6)
    orb(s, "head", middle, .060, "ffcf5a", "fffbe8", .9, "glow")
    for i in range(12):
        a = i / 12 * 2 * np.pi
        d = V(np.sin(a), np.cos(a), 0)
        s.crystal("head", middle + d * .068, d, .055 + .035 * (i % 2), .0100, "ffcf5a", "fffbe8", .8, "glow")
    s.dress(1100, ruff(s, 1.3), .200, .034, lift=.40, droop=.45, tint="d8b888", tip="fff8e4", spread=.25)
    s.dress(300, lambda p, n: smooth(s.tail[0][2], s.tail[1][2], p[:, 2]), .200, .034, lift=.5, droop=.1, tint="ffe8b8", tip="ffffff", spread=.4)
    s.dress(380, lambda p, n: smooth(.24, .15, p[:, 1]) * (p[:, 1] > .06), .085, .020, lift=.5, droop=.5, tint="e8d0a8", tip="ffffff", spread=.4)
    for m in (1, -1):  # Rays painted from the shoulder, as raised gold.
        for i in range(5):
            a = -.6 + .42 * i
            hub = V(m * .175, s.H + .05, s.front[2] + .16)
            d = V(0, np.sin(a), np.cos(a))
            s.horn("spine", [hub + d * .05, hub + d * .13 + V(m * .012, 0, 0), hub + d * (.24 - .02 * i)], .0100, GOLD, PALE, "glow", flat=.5, glow=.45)
        orb(s, "spine", V(m * .182, s.H + .05, s.front[2] + .16), .026, GOLD, PALE, .5, "glow", (.5, 1, 1), 10)
    return s.name, s.build(_light_coat(s, "8a5c4a", "fff2dc", "fff0b0", .4), s.detail)


def aurorion(_):
    """A great stag with the dawn for a mane. The halo has come loose from its antlers and
    turns above them, and its tail goes on for a while, like a comet's."""
    s = beast("aurorion", 342, H=1.42, L=1.10, chest=.300, waist=.225, hips=.262, neck=.62, neck_up=1.15, neck_r=.145, head=.165, snout=.165, snout_r=.064, leg=.064, foot=.058,
              coat="d8dcf0", face="eef0fa", legs="5a68a8", tail=.40, tail_r=(.090, .085, .045), tail_up=(.5, .4, .2, .1), tail_color="b8f0f0", eye=.165, iris="4ad8f0", eye_at=(.64, .14, -.44), look=(.93, .02, -.36),
              slant=.14, open_=.62, lid="20284a", fur=.55, face_fur=.16, leg_fur=.18, nose="2c3258", cheek=.44, hoof=True, claw="a8f0ff", upright=1.25, detail=124,
              ear=(.250, .060, (1.0, .22, .45), .62, "a8b4dc", "f0d8f0", dict(edge="ffffff", blunt=.05)))
    c = s.c
    for m in (1, -1):  # Two tall crescents of antler.
        path = [c(m * .32, .72, .10), c(m * 1.25, 1.75, .45), c(m * 2.55, 3.10, .35), c(m * 2.75, 4.80, -.05), c(m * 1.70, 6.00, -.35)]
        rope(s, "head", path, .040, .010, "8a94c8", "ffffff", "horn", 10, 60, .15)
        line = curve(path, 40)
        for i, k in enumerate((8, 14, 20, 26, 31)):
            q = line[k]
            d = unit(V(m * (.75 - .1 * i), .75, (-.75, .3, -.5, .3, -.3)[i]))
            s.horn("head", [q, q + d * .13 + V(0, .02, 0), q + d * .27 + V(0, .10, 0)], .024 - .002 * i, "8a94c8", "ffffff", "horn", glow=.3)
            _star(s, "head", q + d * .27 + V(0, .10, 0), .015, "8af0e8", "ffffff", 4, .7)
    at = c(0, 4.0, -.05)
    s.bone("orbit_1", at, "head")
    ring = lambda r, a: at + V(np.sin(a) * r, .05 * np.sin(a * 2), np.cos(a) * r)
    rope(s, "orbit_1", [ring(.36, a) for a in np.linspace(0, 2 * np.pi, 41)], .0130, .0130, GOLD, PALE, "glow", 7, 90, .7)
    for i in range(9):
        a = i / 9 * 2 * np.pi
        _star(s, "orbit_1", ring(.36, a), .030 if i % 3 == 0 else .018, GOLD, PALE, 5, .7, (np.sin(a), .1, np.cos(a)))

    def dawn(pos, color):
        t = np.sin(pos[:, 2] * 5.5 + pos[:, 1] * 2.5)
        color = mix(mix(color, "ff9ac0", smooth(.0, .9, t) * .8), "7ab0ff", smooth(-.1, -.9, t) * .8)
        return color, .22 + .18 * smooth(.3, .9, np.sin(pos[:, 2] * 40 + pos[:, 1] * 9))
    # Curtains of light, from the neck and the shoulders.
    y = s.H
    for pair, (start, mid, end, low, parent) in enumerate((
            (V(.05, y + .92, -.72), V(.24, y + 1.02, -.32), V(.40, y + .96, .22), .46, "neck"),
            (V(.12, y + .58, -.48), V(.42, y + .70, .02), V(.66, y + .62, .66), .54, "spine"),
            (V(.16, y + .22, .24), V(.42, y + .40, .62), V(.60, y + .30, 1.18), .46, "root")), 1):
        lead = [start, mid, end]
        trail = [start - V(0, low * .10, -.02), start * .5 + mid * .5 - V(-.03, low * .95, -.06), mid * .45 + end * .55 - V(-.05, low, -.12), end - V(-.02, low * .06, -.10)]
        sail(s, pair, lead, trail, "58f0b8", "e8fff6", parent, ribs=10, spar=.006, spar_color="c8fff0", paint=dawn, count=27, rows=11)
    for i in range(11):  # The comet's tail.
        k = (i - 5) / 5
        root = s.tail[1] + V(k * .05, .02 - .03 * abs(k), 0)
        s.card("tail_2", root, root + V(k * .42, .16 - .30 * abs(k), 1.45 - .35 * abs(k)), .150, .16, UP, ("7af0d0", "9ac0ff", "ffb0d0")[i % 3], "ffffff", "feather", 3, tip_bone="tail_4", fold=.010, segments=11, glow=.35)
    s.dress(1300, ruff(s, 1.4), .30, .044, lift=.42, droop=.45, tint="c0c8e8", tip="ffffff", spread=.25)
    s.dress(420, lambda p, n: smooth(.36, .22, p[:, 1]) * (p[:, 1] > .08), .14, .030, lift=.5, droop=.5, tint="c8d0f0", tip="ffffff", spread=.4)
    return s.name, s.build(_light_coat(s, "7a88c8", "ffffff", "8af0e8", .5), s.detail)


# --- The Starling family ---

def _face_disc(s, skull, head, eye_at, inner, outer, edge, reach=(.62, .50), glow=0.0):
    """The dish of stiff feathers round an owl's eyes, which between them make a heart."""
    for m in (1, -1):
        hub = skull + V(m * eye_at[0], eye_at[1], eye_at[2]) * head
        for ring, (count, r0, r1, c0, c1) in enumerate(((22, .20, reach[0] + .14, outer, edge), (20, .16, reach[1], inner, outer))):
            for i in range(count):
                a = i / count * 2 * np.pi
                d = V(np.sin(a), np.cos(a), 0)
                if d[0] * m < -.55 and ring == 0:
                    continue
                bend = lambda r: V(d[0] * r, d[1] * r, .42 * r * r + (.16 if d[0] * m > 0 else -.02) * r) * head
                s.card("head", hub + bend(r0) - V(0, 0, .015 * ring) * head, hub + bend(r1) - V(0, 0, .03 * ring) * head, head * .19, 0, V(0, 0, -1), c0, c1, "feather", 0, fold=0, segments=3, glow=glow)


def starling(_):
    """A ball of down with a map on the front of it."""
    eye_at = (.44, .10, -.78)

    def owlet(s, core, skull):
        _face_disc(s, skull, .108, eye_at, "fff4dc", "e0d0c0", "4a4a80")
        for i in range(17):  # The map.
            x, z = s.rng.uniform(-.062, .062), s.rng.uniform(-.075, .045)
            at = core + V(x, z, -.150 + x * x * 9 + max(z, 0) * -.1 + abs(z) * .25)
            _star(s, "spine", at, .0040 + .0028 * (i % 3 == 0), GOLD, PALE, 5, .7, long=2.0)
        for m in (1, -1):
            for i in range(4):
                p = skull + V(m * .052, .080, -.010)
                s.card("head", p, p + V(m * (.030 + .012 * i), .066 - .008 * i, .020), .022, .006, V(0, .2, -1), "3a3a70", "c8b8f0", "feather", 3, segments=4)
    return bird("starling", 343, .235, .118, .004, .108, .030, .46, .0100, .10, "5a5a98", "e8dcd8", "2a2a58", "8a80c8", "ffe8a8", "ffb83a", 0, .0300, .040, hook=.75, extra=owlet, detail=112,
                eye_at=eye_at, look=(.26, .02, -1), open_=.95, slant=0, masked=False)


def astralisk(_):
    """A tall owl with a white heart for a face. Stars are pricked out along every quill."""
    eye_at = (.40, .10, -.80)

    def chart(s, core, skull):
        head = .150
        _face_disc(s, skull, head, eye_at, "ffffff", "e8e0f0", "6a5ac8", (.74, .60))
        span, body = 1.30, .165
        a = body * .50 * V(1, 0, 0) + core + V(0, body * .46, -body * .42)
        e = a + V(.92, 0, .39) * span * .21; w = e + V(.93, 0, -.37) * span * .27
        for side, n in SIDES:
            m = V(side, 1, 1)
            for i in range(9):
                bone = f"wing_{n}_fore" if i < 6 else f"wing_{n}_hand"
                at = e + (w - e) * min(i / 6, 1) + (V(.99, 0, .12) * span * .05 * (i - 6) if i > 6 else 0) + V(0, .040, .015)
                _star(s, bone, at * m, .0095 + .0045 * (i % 3 == 0), GOLD, PALE, 5, .7, (0, 1, 0))
            for i in range(6):  # Tufts like quills behind the ear.
                p = skull + V(m[0] * .085, .100, .000)
                s.card("head", p, p + V(side * (.050 + .030 * i), .175 - .020 * i, .06 + .015 * i), .038, .016, V(0, .2, -1), "2a2a58", "ffe8a8" if i % 2 else "a898f0", "feather", 3, segments=6)
        for i in range(14):
            x, z = s.rng.uniform(-.09, .09), s.rng.uniform(-.13, .10)
            _star(s, "spine", core + V(x, z, -.205 + x * x * 6 + abs(z) * .30), .0065 + .0035 * (i % 4 == 0), GOLD, PALE, 5, .7)
        orb(s, "spine", skull + V(0, -.215, -.110), .026, "8a7af0", "ffffff", .6, "glow", (1, 1, .6))
    return bird("astralisk", 344, .60, .165, .050, .150, .055, 1.30, .0145, .34, "4a4a8c", "e0d8f0", "1e1e48", "8a80d8", "ffe8a8", "8a6af0", 0, .0400, .062, hook=.70, extra=chart, detail=128,
                eye_at=eye_at, look=(.24, .0, -1), open_=.84, slant=.06, masked=False)


def _owl_body(s, y, body, skull, R, main, legs=True):
    """Upright: a barrel of a body with the head set straight on top of it."""
    s.bone("root", V(0, y, .04)); s.bone("spine", V(0, y + body * .5, 0), "root"); s.bone("neck", V(0, y + body * 1.2, -.02), "spine"); s.bone("head", skull - V(0, R * .5, 0), "neck")
    s.limb("root", V(0, y - body * .70, body * .55), V(0, y, .04), body * .42, body * .82, main, 0, body * .5, comb=(0, -1, .5))
    s.limb("spine", V(0, y, .04), V(0, y + body * .95, -.02), body * .86, body * .80, main, 0, body * .5, comb=(0, -1, .2))
    s.limb("neck", V(0, y + body * .95, -.02), skull, body * .70, R * .80, main, 0, body * .4, comb=(0, -1, .3))
    s.ball("head", skull, R * .95, main, 0, R * .3, (1.02, .94, 1.0), comb=(0, -.2, 1))
    for side, n in SIDES:
        m = V(side, 1, 1)
        hip, knee, ankle = V(body * .42, y - body * .50, .02), V(body * .46, y - body * 1.05, -.06), V(body * .44, y - body * 1.50, .06)
        s.bone(f"back_{n}_upper", hip * m, "root"); s.bone(f"back_{n}_lower", knee * m, f"back_{n}_upper"); s.bone(f"back_{n}_foot", ankle * m, f"back_{n}_lower")
        s.limb(f"back_{n}_upper", hip * m, knee * m, body * .34, body * .20, main, 0, body * .2, comb=(0, -1, .2))
        s.limb(f"back_{n}_lower", knee * m, ankle * m, body * .18, body * .085, main, 0, body * .05, comb=(0, -1, .1))
        for k in (-.5, 0, .5, np.pi):
            d = V(np.sin(k), -.55, -np.cos(k))
            end = ankle + d * body * .34
            s.limb(f"back_{n}_foot", ankle * m, end * m, body * .075, body * .055, "c8a868", 0, body * .03)
            s.horn(f"back_{n}_foot", [end * m, (end + d * body * .12) * m, (end + V(d[0] * .6, -1.2, d[2] * .5) * body * .22) * m], body * .050, "2a2440", GOLD, sides=7)
        s.refine(ankle * m, body * .5, 1)


def _owl_coat(s, y, body, skull, R, main, belly, dark, light):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 3 / body)
        color = ticked(color, p, rng, 3 / body, .08)
        front = smooth(-.1, -.6, n[:, 2] + .15 * noise) * (np.abs(p[:, 0]) < body) * (p[:, 1] < skull[1] - R * .5)
        color = mix(color, belly, front * .9)
        bars = smooth(.45, .75, np.sin(p[:, 1] * 9 / body + 6 * np.abs(p[:, 0]) / body)) * front
        color = mix(color, light, bars * .8)
        color = mix(color, dark, smooth(.2, .8, n[:, 2] + .2 * noise) * .6)
        return color, fur * 0
    return coat


def celesthorn(_):
    """Four wings now, the lower pair for steering, and a crescent on its brow with lamps hung
    from the points."""
    s = Sculpt("celesthorn", 345)
    y, body, R = 1.10, .230, .195
    skull = V(0, 1.600, -.060)
    main, dark = "34448a", "141c48"
    _owl_body(s, y, body, skull, R, main)
    eye_at = (.40, .06, -.80)
    s.eye(skull + V(*eye_at) * R, .0480, "ffe07a", (.24, .0, -1), .55, dark, .80, .18)
    _beak(s, skull - V(0, .02, .02), R, .075, .70, "c8a868", "fff0c8")
    _face_disc(s, skull, R, eye_at, "fff8e8", "c8d0f0", "3a4ab0", (.76, .60))
    # The crescent, points up.
    a = np.linspace(-1.95, 1.95, 25)
    hub = skull + V(0, .400, -.02)
    path = np.stack([np.sin(a) * .330, hub[1] - np.cos(a) * .270, hub[2] + .04 * np.cos(a) + 0 * a], 1)
    for i in range(24):
        k = (i + .5) / 24
        thick = .012 + .046 * np.sin(k * np.pi) ** 1.2
        s.horn("head", [path[i], (path[i] + path[i + 1]) / 2, path[i + 1] + (path[i + 1] - path[i]) * .2], thick, "d8b058", "f0d890", "horn", flat=.55, sides=10, blunt=.95, glow=.10)
    for i, m in ((0, -1), (24, 1)):
        rope(s, "head", [path[i], path[i] - V(0, .06, 0), path[i] - V(0, .12, 0)], .004, .004, GOLD, GOLD, "horn", 5, 6)
        orb(s, "head", path[i] - V(0, .150, 0), .030, "ffcf5a", "fffbe8", .8, "glow")
        s.crystal("head", path[i] - V(0, .175, 0), V(0, -1, 0), .050, .010, GOLD, PALE, .6)
    _star(s, "head", hub + V(0, .02, -.01), .036, GOLD, PALE, 8, .7)
    upper = [V(.10, 1.46, .02), V(.42, 1.74, -.10), V(.86, 1.86, -.02), V(1.36, 1.78, .26)]
    lower = [V(.12, 1.10, .10), V(.40, 1.12, .10), V(.70, 1.02, .24), V(.98, .86, .46)]
    _plume_wing(s, 1, upper, lambda k: .46 + .20 * np.sin(k * 2.4), lambda k: (.05 + 1.05 * k ** 1.6, -.35 + .15 * k, 1), .115, main, dark, "6a80d8", "ffe8a8", (.090, .024), 24, .42)
    _plume_wing(s, 2, lower, lambda k: .36 + .12 * np.sin(k * 2.4), lambda k: (.05 + .9 * k ** 1.6, -.45, 1), .095, "5a4a9c", "221848", "9a88e8", "fff0c8", (.066, .018), 18, .45, "root")
    for side, n in SIDES:
        line = curve(upper, 12)
        for i in range(1, 11):
            _star(s, f"sail_{n}1" if i < 5 else f"sail_{n}1_tip", line[i] * V(side, 1, 1) + V(0, .065 - .004 * i, .02), .013 + .006 * (i % 3 == 0), GOLD, PALE, 5, .7, (0, 1, 0))
    parent = "root"
    for i in range(3):
        s.bone(f"tail_{i + 1}", V(0, y - .16 - .08 * i, .20 + .16 * i), parent); parent = f"tail_{i + 1}"
    for i in range(11):
        k = (i - 5) / 5
        p = V(k * .05, y - .12, .16)
        s.card("tail_1", p, p + unit(V(k * .5, -.62, 1)) * (.62 - .10 * abs(k)), .115, .02, UP, mixed(main, dark, .4), "ffe8a8" if i % 2 else dark, "feather", 3, tip_bone="tail_3", fold=.006, segments=7)
    s.refine(skull, R * 1.4, 1)
    _feathered(s, skull, R, lambda p: (np.abs(p[:, 0]) < body * 1.05) * (p[:, 1] > y - body * 1.4), .088, 1300, 600, .048, lambda p: (np.abs(p[:, 0]) > body * 1.05), 420)
    return s.name, s.build(_owl_coat(s, y, body, skull, R, main, "d8def4", dark, "7a88d8"), 150)


def radiarch(_):
    """Six wings. Two are lifted, two are open, and two are folded round whoever needs it. The
    face is a mask of gold, and the sun behind it is its own."""
    s = Sculpt("radiarch", 346)
    y, body, R = 1.55, .330, .235
    skull = V(0, 2.270, -.080)
    main, dark, gold = "e8e0f4", "8a7ac8", "d8a83a"
    _owl_body(s, y, body, skull, R, main)
    eye_at = (.40, .04, -.82)
    s.eye(skull + V(*eye_at) * R, .0540, "8af0ff", (.22, .0, -1), .5, "6a4a14", .66, .24)
    _beak(s, skull - V(0, .02, .02), R, .090, .75, gold, "fff0c0")
    _face_disc(s, skull, R, eye_at, "ffe89a", "e8b848", "fff6d8", (.80, .62), .12)
    s.bone("orbit_1", skull + V(0, .55, .05), "head")
    ring = lambda r, a, z=.16: skull + V(np.sin(a) * r, .06 + np.cos(a) * r, z)
    for r, thick in ((.42, .022), (.52, .012)):
        rope(s, "head", [ring(r, a) for a in np.linspace(0, 2 * np.pi, 49)], thick, thick, gold, PALE, "glow", 8, 110, .55)
    for i in range(24):
        a = i / 24 * 2 * np.pi
        if abs(np.sin(a / 2)) > .93:
            continue
        d = V(np.sin(a), np.cos(a), 0)
        long = (.30, .14, .20, .14)[i % 4]
        s.horn("head", [ring(.53, a), ring(.53 + long * .5, a), ring(.53 + long, a)], .022, gold, PALE, "glow", flat=.5, sides=6, glow=.6)
    for i in range(5):  # A crown of small flames, turning.
        a = i / 5 * 2 * np.pi
        _star(s, "orbit_1", skull + V(np.sin(a) * .20, .42 + .03 * (i % 2), .05 - np.cos(a) * .20), .026, "ffcf5a", PALE, 5, .8, (np.sin(a), 0, -np.cos(a)))
    up = [V(.16, 2.02, .08), V(.46, 2.52, .10), V(.74, 3.02, .14), V(.86, 3.62, .26)]
    out = [V(.20, 1.88, .06), V(.70, 2.12, -.06), V(1.30, 2.16, .06), V(1.96, 1.96, .40)]
    down = [V(.22, 1.62, -.04), V(.62, 1.62, -.24), V(.86, 1.28, -.46), V(.70, .84, -.62)]
    _plume_wing(s, 1, out, lambda k: .66 + .28 * np.sin(k * 2.4), lambda k: (.05 + 1.05 * k ** 1.6, -.40 + .15 * k, 1), .160, main, dark, "ffffff", "ffd87a", (.125, .032), 26, .42)
    _plume_wing(s, 2, up, lambda k: .56 + .20 * np.sin(k * 2.4), lambda k: (.75 - .3 * k, .10 + .9 * k ** 1.5, .75), .140, "ffe8b8", "c89a4a", "ffffff", "fff6d8", (.100, .026), 22, .45)
    _plume_wing(s, 3, down, lambda k: .60 + .16 * np.sin(k * 2.4), lambda k: (.55 - .75 * k, -1, .20 - .3 * k), .145, "c8bcf0", "5a4aa8", "f0ecff", "ffe8a8", (.095, .026), 20, .45)
    for i in range(3):
        s.bone(f"tail_{i + 1}", V(0, y - .22 - .16 * i, .26 + .20 * i), "root" if i == 0 else f"tail_{i}")
    for i in range(13):
        k = (i - 6) / 6
        p = V(k * .08, y - .18, .24)
        s.card("tail_1", p, p + unit(V(k * .55, -.80, .9)) * (1.05 - .25 * abs(k)), .160, .05, UP, mixed(main, dark, .4), gold if i % 2 else "ffffff", "feather", 3, tip_bone="tail_3", fold=.008, segments=8)
    orb(s, "spine", V(0, y + .34, -.300), .050, "8af0ff", "ffffff", .7, "glow", (1, 1, .6))
    for i in range(7):  # A collar of gold leaves about it.
        a = (i - 3) * .42
        p = V(np.sin(a) * .090, y + .34 - np.cos(a) * .085, -.292 + .10 * abs(np.sin(a)))
        s.horn("spine", [p, p + V(np.sin(a) * .07, -np.cos(a) * .07, -.012), p + V(np.sin(a) * .13, -np.cos(a) * .15, .01)], .026, gold, PALE, flat=.4, sides=8)
    s.refine(skull, R * 1.4, 1)
    _feathered(s, skull, R, lambda p: (np.abs(p[:, 0]) < body * 1.02) * (p[:, 1] > y - body * 1.4), .125, 1400, 600, .054, lambda p: (np.abs(p[:, 0]) > body * 1.02), 520)
    return s.name, s.build(_owl_coat(s, y, body, skull, R, main, "fff8ec", dark, "e8c878"), 160)


# --- The Cometlet family ---

def _space(s, dust, second, scale):
    """A skin with nebulae and stars under it."""
    def coat(p, n, color, fur, rng):
        noise, other = fbm(p, rng, scale), fbm(p + 9, rng, scale * 1.3)
        color = mix(color, dust, smooth(.1, 1.1, noise) * .85)
        color = mix(color, second, smooth(.3, 1.2, other) * .75)
        stars = np.maximum(_starry(p, rng, scale * 5), _starry(p, rng, scale * 9, 1.8))
        color = mix(color, "ffffff", stars)
        s.glow[:] = np.maximum(s.glow, np.maximum(stars * .9, smooth(.6, 1.3, noise) * .12))
        return color, fur * 0
    return coat


def cometlet(_):
    """A five-armed star with a blunt little face in the middle and its tail still lit."""
    s = Sculpt("cometlet", 347)
    s.material = "slime"
    at = V(0, .36, -.02)
    body, pale = "e8a83a", "fff0c0"
    s.bone("root", at + V(0, 0, .04)); s.bone("spine", at, "root"); s.bone("neck", at - V(0, 0, .02), "spine"); s.bone("head", at - V(0, 0, .03), "neck")
    s.ball("head", at, .098, body, 0, .05, (1, 1, .72))
    for i in range(5):
        a = i / 5 * 2 * np.pi
        d = V(np.sin(a), np.cos(a), .12)
        strand(s, i + 1, [at + d * .05, at + d * .125 + V(0, 0, .010), at + d * .185 + V(0, 0, -.004), at + d * .235 + V(0, 0, -.030)], .052, .017, body, 3, "spine", 0, .6)
        for j in range(4):  # Small feet under each arm, as on a starfish.
            q = at + d * (.115 + .032 * j) - V(0, 0, .030 - .003 * j)
            orb(s, f"strand_{i + 1}_{min(j // 2 + 1, 3)}", q, .0075 - .001 * j, pale, "ffffff", .15, detail=7)
    s.eye(at + V(.036, .012, -.060), .0270, "4a5ae0", (.30, .04, -.95), 1.0, "a8621a", .96, .0, proud=.55)
    s.bone("jaw", at + V(0, -.03, -.05), "head")
    s.groove([at + V(0, -.030, -.09), at + V(.012, -.034, -.09), at + V(.022, -.027, -.08)], .0026, "7a3a10")
    for i in range(3):
        s.bone(f"tail_{i + 1}", at + V(0, .02 + .02 * i, .07 + .12 * i), "root" if i == 0 else f"tail_{i}")
    for i in range(16):  # The tail streams back and a little up.
        a = i * 2.4
        k = np.sqrt((i + .5) / 16)
        root = at + V(np.cos(a) * .045 * k, np.sin(a) * .045 * k, .045)
        s.card("tail_1", root, root + V(np.cos(a) * .10 * k, .10 + np.sin(a) * .10 * k, .50 - .20 * k), .055, .02, V(np.cos(a + 1), np.sin(a + 1), 0), ("ffb84a", "ff9a6a", "8ad0ff")[i % 3], "ffffff", "feather", 3, tip_bone="tail_3", segments=7, glow=.4)
    s.bone("orbit_1", at, "root")
    for i in range(4):
        a = i / 4 * 2 * np.pi
        s.crystal("orbit_1", at + V(np.sin(a) * .30, .05 * np.cos(i * 2), np.cos(a) * .30), s.rng.normal(0, 1, 3), .030, .009, "b8a8e8", "ffffff", .4)
    s.refine(at - V(0, 0, .05), .14, 1)

    def coat(p, n, color, fur, rng):
        r = np.linalg.norm((p - at)[:, :2], axis=1)
        color = mix(color, "f07a4a", smooth(.10, .24, r) * .8)
        color = mix(color, pale, smooth(-.2, -.8, n[:, 2]) * smooth(.12, .04, r) * .55)
        dots = _starry(p, rng, 26, 1.4) * smooth(.4, -.2, n[:, 2])
        s.glow[:] = np.maximum(s.glow, dots * .5)
        return mix(color, "ffffff", dots), fur * 0
    return s.name, s.build(coat, 125)


def nebulyn(_):
    """A bell of coloured dust with young stars alight in it."""
    s = Sculpt("nebulyn", 348)
    s.material = "slime"
    y = .66
    night = "3a2a78"
    s.bone("root", V(0, y, 0)); s.bone("spine", V(0, y + .06, 0), "root"); s.bone("neck", V(0, y + .06, -.05), "spine"); s.bone("head", V(0, y + .06, -.08), "neck"); s.bone("bell", V(0, y + .10, 0), "root")
    s.ball("head", V(0, y + .085, -.02), .175, night, 0, .06, (1.12, .92, 1.05))
    for i in range(12):  # A scalloped rim.
        a = i / 12 * 2 * np.pi
        s.ball("bell", V(np.sin(a) * .185, y + .000 - .014 * (i % 2), np.cos(a) * .180), .050, "8a4ab8", 0, .05)
    skull = V(0, y + .080, -.150)
    s.eye(skull + V(.066, .010, -.020), .0330, "ffd8f0", (.42, .02, -.90), .9, "1c1240", .90, .06, proud=.52)
    s.bone("jaw", skull + V(0, -.05, .0), "head")
    s.groove([skull + V(0, -.050, -.05), skull + V(.014, -.055, -.05), skull + V(.028, -.048, -.045)], .0030, "ffb0e0")
    for ring, (count, r, long, thick) in enumerate(((6, .165, .50, .017), (4, .060, .62, .026))):
        for i in range(count):
            a = i / count * 2 * np.pi + ring * .6
            out = V(np.sin(a), 0, np.cos(a))
            number = i + 1 + ring * 6
            path = curve([V(0, y - .03, 0) + out * r, V(0, y - .03 - long * .35, .02) + out * r * 1.25, V(0, y - .03 - long * .7, .06) + out * r * .85, V(0, y - .03 - long, .10) + out * r * 1.2], 13)
            for j in range(4):
                s.bone(f"strand_{number}_{j + 1}", path[j * 3], "bell" if j == 0 else f"strand_{number}_{j}")
            bones = [f"strand_{number}_{j + 1}" for j in range(4)]
            if ring:  # Frilled arms in the middle.
                side = np.cross(out, UP)
                wave = np.sin(np.linspace(0, 9, 13))[:, None] * .035
                s.membrane([bones[min(j // 3, 3)] for j in range(13)], path - side * .035 + out * wave, path + side * .035 - out * wave, "c86ad8", "ffe0f8", "fin")
            rope(s, bones, path, thick * .55, thick * .14, "9a5ad0", "ffd0f0", "slime", 7, 40, .15)
            _star(s, bones[-1], path[-1], .0095, "ffb8e8", "ffffff", 4, .7)
    s.bone("orbit_1", V(0, y + .10, 0), "root")
    for i in range(9):
        a = i / 9 * 2 * np.pi
        _star(s, "orbit_1", V(np.sin(a) * (.30 + .03 * (i % 3)), y + .10 + .07 * np.sin(i * 1.7), np.cos(a) * (.30 + .03 * (i % 3))), .011 + .005 * (i % 3 == 0), ("ffd87a", "8ad8ff", "ffa8d8")[i % 3], "ffffff", 4 + i % 2, .8, (np.sin(a), 0, np.cos(a)))
    s.refine(skull, .17, 1)
    return s.name, s.build(_space(s, "d85ab8", "3a8ae0", 6), 140)


def galaxion(_):
    """Flat as a plate and always turning: a bright core that looks at you, and four arms of
    stars wound about it."""
    s = Sculpt("galaxion", 349)
    s.material = "slime"
    at = V(0, 1.05, 0)
    night = "1e2050"
    s.bone("root", at); s.bone("spine", at + V(0, .02, 0), "root"); s.bone("neck", at + V(0, .04, -.05), "spine"); s.bone("head", at + V(0, .05, -.08), "neck")
    s.ball("head", at + V(0, .04, 0), .215, "e8b860", 0, .05, (1, .86, 1))
    skull = at + V(0, .060, -.150)
    s.eye(skull + V(.082, .020, -.030), .0420, "4ad0f0", (.44, .04, -.90), .7, "7a4a1a", .82, .12, proud=.50)
    s.bone("jaw", skull + V(0, -.05, .0), "head")
    s.groove([skull + V(0, -.050, -.06), skull + V(.022, -.058, -.055), skull + V(.044, -.046, -.05)], .0040, "8a4a18")
    s.bone("orbit_1", at, "root")
    tilt = lambda r, a: at + V(np.sin(a) * r, .020 * np.sin(a) * r / .4, np.cos(a) * r)
    s.ball("orbit_1", at, .30, night, 0, .02, (1, .20, 1))
    for arm in range(4):  # The arms, thick with stars, thinning outwards.
        a0 = arm / 4 * 2 * np.pi
        spiral = [tilt(.22 + .60 * k ** .9, a0 + 2.7 * k) for k in np.linspace(0, 1, 22)]
        for i in range(21):
            k = i / 21
            r = .072 * (1 - k) ** .7 + .018
            s.limb("orbit_1", spiral[i], spiral[i + 1], r, r * .95, mixed("6a58c8", "2a6ac8", k), 0, .03, (1, .50, 1))
        for i in range(24):
            k = s.rng.uniform(.05, 1)
            q = tilt(.22 + .60 * k ** .9, a0 + 2.7 * k) + V(*s.rng.normal(0, .035 * (1.2 - k), 3)) * V(1, .7, 1) + V(0, .030 * (1 - k), 0)
            orb(s, "orbit_1", q, s.rng.uniform(.006, .017), ("ffd87a", "a8d8ff", "ffffff", "ffb0d8")[i % 4], "ffffff", .8, "glow", detail=6)
        _star(s, "orbit_1", spiral[-1], .026, "a8d8ff", "ffffff", 5, .8, (0, 1, 0))
    for i in range(6):  # Limbs below, that never quite touch down.
        a = i / 6 * 2 * np.pi + .3
        out = V(np.sin(a), 0, np.cos(a))
        strand(s, i + 1, [at + out * .11 - V(0, .10, 0), at + out * .24 - V(0, .28, 0), at + out * .16 - V(0, .50, -.02), at + out * .26 - V(0, .72, -.05)], .040, .013, "3a3a90", 4, "root", 0, .5)
        _star(s, f"strand_{i + 1}_4", at + out * .26 - V(0, .735, -.05), .016, "ffd87a", "ffffff", 4, .8)
    s.refine(skull, .22, 1)
    space = _space(s, "7a4ac8", "2a80d0", 4)

    def coat(p, n, color, fur, rng):
        core = smooth(.255, .20, np.linalg.norm((p - at - V(0, .04, 0)) * V(1, 1.15, 1), axis=1))
        plain = color.copy()
        color, fur = space(p, n, color, fur, rng)
        color = color + (plain - color) * core[:, None]
        swirl = smooth(.2, .9, np.sin(3 * np.arctan2(p[:, 0], p[:, 1] - at[1]) + 16 * np.linalg.norm((p - skull)[:, :2], axis=1))) * core
        color = mix(color, "fff0c0", swirl * .6)
        s.glow[:] = np.where(core > .5, .10 + .12 * swirl, s.glow)
        return color, fur
    return s.name, s.build(coat, 175)


def starlance(_):
    """A lance with a face near the point. Eight fins stand out round it like the rays of a
    star seen in a cold sky."""
    s = Sculpt("starlance", 350)
    s.material = "wet"
    y = 1.30
    steel, night, gold = "8a9ad8", "1c2454", "e8b84a"
    s.bone("root", V(0, y, .30)); s.bone("spine", V(0, y, -.05), "root"); s.bone("neck", V(0, y, -.45), "spine"); s.bone("head", V(0, y, -.60), "neck")
    tube(s, [V(0, y, 1.25), V(0, y, .80), V(0, y, .35), V(0, y, -.05), V(0, y, -.45), V(0, y, -.85)], [.022, .070, .135, .175, .165, .110], ["root", "root", "root", "spine", "neck"], steel, 0, .5)
    s.limb("head", V(0, y, -.60), V(0, y, -1.05), .150, .062, steel, 0, .05, (1, .95, 1))
    s.crystal("head", V(0, y, -1.00), V(0, 0, -1), 1.02, .062, "8ad0ff", "ffffff", .40)  # The point.
    for i in range(6):
        a = i / 6 * 2 * np.pi
        d = V(np.sin(a), np.cos(a), 0)
        s.horn("head", [V(0, y, -.92) + d * .085, V(0, y, -1.14) + d * .100, V(0, y, -1.40) + d * .060], .022, gold, PALE, flat=.6, glow=.1)
    s.eye(V(.112, y + .058, -.800), .0360, "ffd84a", (.80, .22, -.56), .4, night, .62, .32, proud=.46)
    s.bone("jaw", V(0, y - .06, -.78), "head")
    s.groove([V(0, y - .075, -1.00), V(.052, y - .066, -.94), V(.105, y - .040, -.82)], .0055, night)
    for i in range(8):  # The rays.
        a = i / 8 * 2 * np.pi + np.pi / 8
        d = V(np.sin(a), np.cos(a), 0)
        side = V(np.cos(a), -np.sin(a), 0)
        long = 1.02 if i % 2 else .74
        root = V(0, y, .02) + d * .15
        s.bone(f"strand_{i + 1}_1", root, "spine"); s.bone(f"strand_{i + 1}_2", root + d * long * .45 + V(0, 0, .12), f"strand_{i + 1}_1")
        lead = np.array([root + d * long * k + V(0, 0, -.16 + .55 * k ** 1.6) for k in np.linspace(0, 1, 15)])
        trail = np.array([root + d * long * k * .97 + V(0, 0, .26 + .34 * k ** 1.2 - .20 * np.sin(k * np.pi)) for k in np.linspace(0, 1, 15)])
        bones = [f"strand_{i + 1}_{1 if k < 7 else 2}" for k in range(15)]
        s.membrane(bones, lead, trail, "4a5ac0", "c8e8ff", "fin")
        rope(s, [f"strand_{i + 1}_1", f"strand_{i + 1}_2"], lead, .020, .005, gold, PALE, "horn", 7, 30, .1)
        _star(s, f"strand_{i + 1}_2", lead[-1], .022, gold, PALE, 4, .8, side)
    s.bone("orbit_1", V(0, y, 0), "root")
    for i in range(3):
        s.bone(f"tail_{i + 1}", V(0, y, 1.05 + .30 * i), "root" if i == 0 else f"tail_{i}")
    for i in range(12):
        a = i / 12 * 2 * np.pi
        d = V(np.sin(a), np.cos(a), 0)
        root = V(0, y, 1.02) + d * .045
        s.card("tail_1", root, root + d * (.24 + .10 * (i % 2)) + V(0, 0, 1.05 - .22 * (i % 2)), .095, .05, d, ("8ad0ff", "ffd87a", "c8a8ff")[i % 3], "ffffff", "feather", 3, tip_bone="tail_3", segments=8, glow=.4)
    s.refine(V(0, y, -.82), .24, 1)

    def coat(p, n, color, fur, rng):
        color, fur = _space(s, "5a4ac0", "2a80c8", 5)(p, n, color, fur, rng)
        bands = smooth(.80, .95, np.sin(p[:, 2] * 22)) * (p[:, 2] > -.55)
        return mix(color, gold, bands * .8), fur
    return s.name, s.build(coat, 165)


def cosmiore(_):
    """An orrery with somebody in the middle of it. Eight arms keep the planets where they
    should be."""
    s = Sculpt("cosmiore", 351)
    s.material = "slime"
    y = 1.75
    night, gold = "181c4c", "d8a83a"
    s.bone("root", V(0, y - .25, .02)); s.bone("spine", V(0, y, 0), "root"); s.bone("neck", V(0, y + .36, -.02), "spine"); s.bone("head", V(0, y + .44, -.04), "neck")
    s.limb("spine", V(0, y + .26, .0), V(0, y - .06, .02), .250, .190, night, 0, .12, (1.15, 1, .95))
    s.limb("root", V(0, y - .06, .02), V(0, y - .60, .06), .190, .085, night, 0, .10); s.limb("root", V(0, y - .60, .06), V(0, y - 1.15, .16), .085, .020, night, 0, .08)
    skull = V(0, y + .600, -.060)
    s.ball("head", skull, .230, night, 0, .08, (1.0, 1.12, .98)); s.limb("neck", V(0, y + .28, 0), V(0, y + .46, -.03), .130, .115, night, 0, .08)
    s.eye(skull + V(.092, .030, -.170), .0480, "ffe07a", (.42, .0, -.91), .5, "0a0c28", .72, .20, proud=.48)
    _star(s, "head", skull + V(0, .150, -.205), .026, "8af0ff", "ffffff", 8, .8)  # A third, for distances.
    s.bone("jaw", skull + V(0, -.07, -.05), "head")
    s.groove([skull + V(0, -.105, -.23), skull + V(.030, -.110, -.22), skull + V(.062, -.095, -.20)], .0052, "ffe0a0")
    for i in range(9):  # A crown.
        a = i / 9 * 2 * np.pi
        d = V(np.sin(a), 0, -np.cos(a))
        q = skull + V(0, .170, .0) + d * .165
        s.horn("head", [q, q + d * .05 + V(0, .10, 0), q + d * .03 + V(0, .22 + .06 * (i % 3 == 0), 0)], .022, gold, PALE, glow=.2, flat=.7)
    s.crystal("spine", V(0, y + .10, -.215), UP, .20, .048, "8ad8ff", "ffffff", .9)
    for i in range(8):  # Arms: four high, four low.
        side, row = (1, -1)[i % 2], i // 2
        lift = (.42, .14, -.14, -.42)[row]
        root = V(side * .22, y + .22 - .09 * row, .03)
        path = [root, root + V(side * .36, lift * .6, -.10 + .04 * row), root + V(side * .66, lift * 1.3 + .04, -.28 + .12 * row), root + V(side * .92, lift * 1.9 + .02, -.46 + .24 * row)]
        strand(s, i + 1, path, .062, .024, "2c3480", 4, "spine", 0, .5)
        end = np.array(path[-1])
        for j in range(3):
            w = unit(end - np.array(path[-2]) + V(0, .10 * (j - 1), .08 * (j - 1)))
            s.horn(f"strand_{i + 1}_4", [end, end + w * .06 + V(0, .012, 0), end + w * .125], .014, "4a58b8", PALE, sides=6, glow=.2)
        orb(s, f"strand_{i + 1}_2", (np.array(path[1]) * .8 + np.array(path[2]) * .2), .062, gold, PALE, .05, "horn", (.45, 1, 1), 10)
    turn = lambda v, ax, an: v * np.cos(an) + np.cross(ax, v) * np.sin(an) + ax * (v @ ax) * (1 - np.cos(an))
    hub = V(0, y + .05, 0)
    worlds = ((.78, .10, V(0, 0, 1), (("e8783a", "ffd0a0", .070, 0),)),
              (1.10, -.16, V(1, 0, 0), (("4a90d8", "f0fff8", .095, 0), ("c8c0b8", "ffffff", .042, 0))),
              (1.45, .12, unit(V(1, 0, 1)), (("d8b878", "fff0d0", .150, 1), ("7a58c8", "f0c8ff", .080, 0), ("7ad0b0", "e8fff0", .060, 0))))
    for number, (r, lean, axis, planets) in enumerate(worlds, 1):
        bone = s.bone(f"orbit_{number}", hub, "root")
        path = [hub + turn(V(np.sin(a), 0, np.cos(a)) * r, axis, lean) for a in np.linspace(0, 2 * np.pi, 61)]
        rope(s, bone, path, .0105, .0105, gold, gold, "horn", 7, 130, .08)
        for i, (color, tip, size, ringed) in enumerate(planets):
            q = path[(int(i * 60 / len(planets)) + 10 * number) % 60]
            orb(s, bone, q, size, color, tip, .06, "wet", detail=16)
            if ringed:
                for k, shade in ((1.45, "e8d0a0"), (1.70, "b89868"), (1.92, "f0e0c0")):
                    rope(s, bone, [q + turn(V(np.sin(a), 0, np.cos(a)) * size * k, V(0, 0, 1), .42) for a in np.linspace(0, 2 * np.pi, 33)], size * .10, size * .10, shade, shade, "horn", 6, 60, 0, .25)
            orb(s, bone, q + V(size * 1.5, size * .8, 0), size * .20, "d8d8e8", "ffffff", .1, detail=8)
        for i in range(12):
            q = path[(i * 5 + 2) % 60]
            _star(s, bone, q, .010 + .006 * (i % 4 == 0), "ffe8a8", "ffffff", 4, .7, UP)
    s.refine(skull, .32, 1)
    return s.name, s.build(_space(s, "6a3ab8", "2a78c8", 4), 160)


FORMS = [lumibud, solaryn, aurorion, starling, astralisk, celesthorn, radiarch, cometlet, nebulyn, galaxion, starlance, cosmiore]
