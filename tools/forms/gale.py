"""Later forms of the Gale families: a bird with a train, gliders that hardly ever land, and
things that simply float."""
import numpy as np

from build_creatures import bird, mix, mixed, ticked
from creature_plans import SIDES, UP, curve, orb, rope, sail, smile, strand
from creature_sculpt import Sculpt, V, fbm, smooth, unit


def _along(line, k):
    """The point a share k of the way along evenly spaced points."""
    x = k * (len(line) - 1)
    i = min(int(x), len(line) - 2)
    return line[i] + (line[i + 1] - line[i]) * (x - i)


def _plume_wing(s, pair, line, size, way, width, main, dark, accent, tip, arm, count=22, split=.45, parent="spine"):
    """A feathered wing that is always open, and its twin. The arm follows `line` from the
    shoulder out. `size(k)` and `way(k)` give the length and direction of the feather at k."""
    pts = curve(line, 41)
    reach = np.linalg.norm(pts[-1] - pts[0])
    for side, n in SIDES:
        m = V(side, 1, 1)
        inner = s.bone(f"sail_{n}{pair}", pts[0] * m, parent)
        outer = s.bone(f"sail_{n}{pair}_tip", _along(pts, split) * m, inner)
        for i in range(8):
            a, b = i / 8 * .92, (i + 1) / 8 * .92
            ra, rb = (arm[0] + (arm[1] - arm[0]) * t ** .7 for t in (i / 8, (i + 1) / 8))
            s.limb(inner if b <= split + .03 else outer, _along(pts, a) * m, _along(pts, b) * m, ra, rb, main, 0, ra * .7, (1, .62, 1), comb=(side * .4, 0, 1))
        for i in range(count):
            k = i / (count - 1)
            bone, at, d, long = inner if k < split else outer, _along(pts, k), unit(np.array(way(k), float)), size(k)
            s.card(bone, (at - d * long * .05) * m, (at + d * long) * m, width, -long * .035, UP, mixed(main, dark, .55), dark if i % 2 else mixed(dark, tip, .35), "feather", 2, fold=width * .05)
            s.hard[-1]["pos"][:, 1] -= reach * .0011 * i
            for share, up, c0, c1, cell in ((.62, .012, main, accent, 1), (.34, .020, mixed(main, accent, .4), main, 0)):
                s.card(bone, (at - d * long * .07) * m, (at + d * long * share) * m, width * .92, long * .02, UP, c0, c1, "feather", cell, fold=width * .05)
                s.hard[-1]["pos"][:, 1] += reach * (up - .0009 * i)


def _beak(s, skull, R, beak, hook, color="2b2622", tip="6a5a48", gape=None):
    b = skull + V(0, -R * .10, -R * .72)
    s.horn("head", [b + V(0, R * .06, R * .25), b + V(0, R * .10, -beak * .45), b + V(0, -beak * .02, -beak * .88), b + V(0, -beak * hook, -beak)], R * .40, color, tip, flat=.82, sides=14)
    s.bone("jaw", b + V(0, -R * .18, R * .3), "head")
    s.horn("jaw", [b + V(0, -R * .20, R * .25), b + V(0, -R * .26, -beak * .30), b + V(0, -beak * .16 - R * .10, -beak * .72)], R * .27, gape or color, tip, flat=.6, sides=12)


def _feathered(s, skull, R, body, size, many, few, eye, arms=None, armed=300):
    """Small feathers over the trunk, smaller ones on the face, but none over the eyes."""
    eyes = lambda p, n: smooth(eye * 1.25, eye * 1.7, np.min([np.linalg.norm(p - at, axis=1) for at, _ in s.eyes], 0))
    face = lambda p, n: (np.linalg.norm(p - skull, axis=1) < R * 1.35) * smooth(-R * .80, -R * .62, p[:, 2] - skull[2])
    s.dress(many, lambda p, n: body(p) * (np.linalg.norm(p - skull, axis=1) > R * .85), size, size * .72, lift=.14, droop=0, kind="feather", cells=(0, 0, 1), roll=.10, segments=3, even=True, sway=.25)
    s.dress(few, lambda p, n: face(p, n) * eyes(p, n), size * .42, size * .34, lift=.10, droop=0, kind="feather", cells=(0,), roll=.10, segments=2, even=True, sway=.1)
    if arms:
        s.dress(armed, lambda p, n: arms(p), size * .9, size * .58, lift=.08, droop=0, kind="feather", cells=(1,), roll=.06, segments=2, even=True, sway=.1)


# --- The Zephkin family ---

def tempestrix(_):
    """Galecrest grown tall and slender, with a crown of plumes and a train that is longer
    than the bird. Each plume of it ends in an eye the colour of clear sky."""
    def train(s, core, skull):
        for i in range(17):
            k = (i - 8) / 8
            long = (2.25 if i % 2 else 1.75) - .55 * abs(k) ** 1.6
            root = core + V(k * .10, .10 - .03 * abs(k), .28)
            end = V(k * 1.25, .16 + .34 * abs(k) ** 1.5 + .10 * (i % 2 == 0), root[2] + long)
            s.card("tail_1", root, end, .170, .20, UP, mixed("2c4258", "1d2836", abs(k)), "4a7a92", "feather", 3, tip_bone="tail_3", fold=.012, segments=12)
            s.hard[-1]["pos"][:, 1] += .012 * (1 - abs(k)) - .030 * (i % 2)
            d = unit(end - root)
            for size, color, tip, up in ((.27, "a87a30", "e8cd84", .010), (.17, "1d5a78", "46c8e8", .018), (.075, "0c1c2a", "14344a", .026)):  # The eye.
                at = end - d * (.17 + size * .5) + V(0, .022 + up - .030 * (i % 2), 0)
                s.card("tail_3", at, at + d * size, size * .74, size * .04, UP, color, tip, "feather", 0, glow=.35 if size == .17 else 0, fold=0, segments=5)
        for i in range(9):
            k = (i - 4) / 4
            root = skull + V(k * .055, .135, .02 + abs(k) * .03)
            end = root + V(k * .22, .40 - .10 * abs(k), .16 + .10 * abs(k))
            s.card("head", root, end, .030, .05, V(0, .3, -1), "a87a30", "e8cd84", "feather", 3, fold=.003, segments=6)
            s.card("head", end - unit(end - root) * .05, end + unit(end - root) * .055, .062, .0, V(0, .3, -1), "2a7a98", "7fe0f4", "feather", 0, glow=.3, segments=3)
    return bird("tempestrix", 270, 1.30, .285, .72, .150, .215, 1.95, .026, .62, "3a5872", "d6ccb4", "17222f", "b08434", "8fd8ea", "ffc02a", 0, .029, .110, hook=.42, extra=train, detail=140)


# --- The Skyrill family ---

def skyrill(_):
    """A chick that is nearly all wing: long shins, a big head, and nowhere to put its elbows."""
    def down(s, core, skull):
        for i in range(26):
            a = s.rng.uniform(-1.9, 1.9)
            d = V(np.sin(a) * .7, 1, .55 + .3 * np.cos(a))
            at = skull + unit(V(np.sin(a) * .8, .9, .35)) * .052
            s.card("head", at, at + unit(d) * s.rng.uniform(.030, .060), .016, .008, V(0, 0, -1), "c8ccd0", "ffffff", "hair", i % 4, segments=3)
    return bird("skyrill", 271, .345, .078, .085, .068, .062, .92, .0085, .13, "8696a6", "f0e8da", "354454", "c4622e", "f2b27a", "3a2210", 0, .0215, .036, hook=.12, extra=down)


def cloudrazor(_):
    """Two scythes with a small bird between them, and a tail like a pair of shears."""
    s = Sculpt("cloudrazor", 272)
    y, main, dark, white, rust = .64, "3e5670", "141e2a", "e2e2da", "7c3418"
    s.bone("root", V(0, y, .06)); s.bone("spine", V(0, y + .01, -.08), "root"); s.bone("neck", V(0, y + .02, -.25), "spine"); s.bone("head", V(0, y + .03, -.31), "neck")
    skull, R = V(0, y + .035, -.375), .068
    s.limb("root", V(0, y - .01, .30), V(0, y, .06), .026, .078, main, 0, .05, comb=(0, 0, 1))
    s.limb("spine", V(0, y, .06), V(0, y + .01, -.18), .080, .088, main, 0, .05, comb=(0, 0, 1))
    s.limb("neck", V(0, y + .01, -.18), V(0, y + .03, -.34), .084, .058, main, 0, .05, comb=(0, 0, 1))
    s.ball("head", skull, R * .94, main, 0, .02, (.96, .84, 1.12), comb=(0, 0, 1))
    _beak(s, skull, R, .055, .30, "1c1a1c", "4a4240")
    s.eye(skull + V(.044, .010, -.030), .0205, "4a2a12", (.84, .05, -.54), 1.0, dark, .60, .22)
    s.refine(skull, R * 1.4, 1)
    line = [V(.045, y + .055, -.19), V(.23, y + .115, -.335), V(.54, y + .130, -.245), V(.90, y + .060, .150)]
    _plume_wing(s, 1, line, lambda k: .165 + .10 * np.sin(k * 2.2) + .10 * k ** 3, lambda k: (.02 + .95 * k ** 1.7, 0, 1), .064, main, dark, "5e7c98", "9fb8cc", (.046, .012), 26, .42)
    parent = "root"
    for i in range(3):
        parent = s.bone(f"tail_{i + 1}", V(0, y - .01, .27 + .16 * i), parent)
    for i in range(12):
        k = (i - 5.5) / 5.5
        long = .20 + .60 * abs(k) ** 2.4
        root = V(k * .022, y - .004 - .004 * abs(k), .25)
        s.card("tail_1", root, root + unit(V(k * .36, -.02, 1)) * long, .046, .010, UP, mixed(main, dark, .5), dark, "feather", 2, tip_bone="tail_3", fold=.003, segments=8)
        s.hard[-1]["pos"][:, 1] -= abs(k) * .008
    for side, n in SIDES:  # Feet it seldom uses.
        s.horn("root", [V(side * .030, y - .055, .10), V(side * .034, y - .080, .15), V(side * .034, y - .078, .20)], .012, "3a2e28", "1a1614", sides=7)

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 24, .08)
        inner = np.abs(p[:, 0]) < .10
        color = mix(color, white, smooth(.15, -.35, n[:, 1] + .15 * fbm(p, rng, 30)) * inner)
        q = p - skull
        color = mix(color, rust, smooth(.0, -.018, q[:, 1]) * smooth(.13, .08, q[:, 2]) * inner)
        color = mix(color, dark, smooth(.020, .008, np.abs(q[:, 1] - .012)) * smooth(.10, .04, q[:, 2]) * (np.abs(q[:, 0]) > .02) * inner)
        return color, fur * 0
    _feathered(s, skull, R, lambda p: (np.abs(p[:, 0]) < .095) * 1.0, .044, 900, 420, .0205, lambda p: (np.abs(p[:, 0]) >= .08) * 1.0, 420)
    return s.name, s.build(skin, 160)


def _ribbon(s, number, points, color, tip, r, long, parent, joints=5, count=46):
    """A streamer: a thin quill with a vane on both sides, broadest near its end."""
    line = strand(s, number, points, r, r * .3, color, joints=joints, parent=parent)
    for i in range(count):
        t = i / (count - 1)
        at, d, rr, bone, left, up = line(.04 + .95 * t)
        size = long * (.35 + .65 * np.sin(np.pi * (.12 + .80 * t ** 1.5)))
        for k in (1, -1):
            s.card(bone, at, at + unit(left * k + d * 1.3) * size, size * .55, size * .06, up, color, tip, "feather", i % 3, glow=.12 * t, fold=.002, segments=4)


def aetherwing(_):
    """Wings so long and narrow that it need not beat them, a crane's neck, and ribbons that
    show it which way the wind is going."""
    s = Sculpt("aetherwing", 273)
    y, main, dark, dawn, gold = 1.05, "dfe4ea", "27365e", "e8a894", "d8a850"
    s.bone("root", V(0, y, .10)); s.bone("spine", V(0, y + .02, -.12), "root"); s.bone("neck", V(0, y + .06, -.42), "spine"); s.bone("head", V(0, y + .27, -.90), "neck")
    s.limb("root", V(0, y - .01, .52), V(0, y, .10), .040, .120, main, 0, .08, comb=(0, 0, 1))
    s.limb("spine", V(0, y, .10), V(0, y + .03, -.30), .128, .135, main, 0, .08, comb=(0, 0, 1))
    skull, R = V(0, y + .305, -.985), .085
    neck = curve([V(0, y + .03, -.30), V(0, y + .07, -.52), V(0, y + .21, -.72), V(0, y + .30, -.95)], 7)
    for i in range(6):
        s.limb("spine" if i < 1 else "neck" if i < 5 else "head", neck[i], neck[i + 1], (.122, .092, .070, .058, .052, .052)[i], (.092, .070, .058, .052, .052, .054)[i], main, 0, .04, comb=neck[i] - neck[i + 1])
    s.ball("head", skull, R * .86, main, 0, .03, (.86, .84, 1.15), comb=(0, 0, 1))
    _beak(s, skull, R, .30, .02, "8a5a3a", "2c2a30")
    s.eye(skull + V(.052, .014, -.034), .0215, "7ab4e8", (.88, .04, -.46), 1.0, dark, .60, .14)
    s.refine(skull, R * 1.4, 1)
    line = [V(.07, y + .10, -.27), V(.58, y + .235, -.455), V(1.24, y + .245, -.330), V(1.92, y + .090, .060)]
    _plume_wing(s, 1, line, lambda k: .30 - .07 * np.sin(k * np.pi) + .16 * k ** 4, lambda k: (.02 + 1.1 * k ** 2.6, 0, 1), .108, main, dark, "f4ece4", dawn, (.075, .016), 32, .40)
    parent = "root"
    for i in range(3):
        parent = s.bone(f"tail_{i + 1}", V(0, y - .01, .48 + .14 * i), parent)
    for i in range(9):
        k = (i - 4) / 4
        root = V(k * .035, y - .004, .46)
        s.card("tail_1", root, root + unit(V(k * .50, -.03, 1)) * (.42 - .10 * abs(k)), .095, .012, UP, main, dawn if i % 2 else dark, "feather", 2, tip_bone="tail_3", fold=.005, segments=6)
        s.hard[-1]["pos"][:, 1] -= abs(k) * .010
    number = 1
    for side, n in SIDES:
        m = V(side, 1, 1)
        _ribbon(s, number, [V(.030, y - .02, .50) * m, V(.11, y - .16, .95) * m, V(.05, y - .20, 1.45) * m, V(.16, y - .42, 2.00) * m], dark, dawn, .010, .105, "tail_1")
        tip = line[-1]
        _ribbon(s, number + 1, [tip * m, (tip + V(.08, -.10, .30)) * m, (tip + V(.00, -.16, .62)) * m, (tip + V(.10, -.32, .95)) * m], dark, "f0c0ac", .007, .070, f"sail_{n}1_tip", 4, 32)
        number += 2
        for i in range(4):  # Long plumes laid back from the brow.
            root = skull + V(side * .030, .040 - .012 * i, .030)
            s.card("head", root, root + V(side * (.05 + .035 * i), .10 - .045 * i, .30 - .03 * i), .034, .03, UP, dark, gold, "feather", 3, fold=.003, segments=6)
        s.horn("root", [V(side * .045, y - .085, .26), V(side * .050, y - .10, .42), V(side * .050, y - .085, .62)], .015, "8a5a3a", "3a2a24", sides=7)

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 12, .06)
        color = mix(color, dawn, smooth(.1, -.7, n[:, 1] + .2 * fbm(p, rng, 9)) * .55)
        q = p - skull
        color = mix(color, dark, smooth(.028, .012, np.abs(q[:, 1] - .014)) * smooth(.12, .02, q[:, 2]) * (np.linalg.norm(q, axis=1) < .16))
        return color, fur * 0
    _feathered(s, skull, R, lambda p: (np.abs(p[:, 0]) < .15) * 1.0, .066, 1300, 380, .0215, lambda p: (np.abs(p[:, 0]) >= .13) * 1.0, 620)
    return s.name, s.build(skin, 190)


def skydrake(_):
    """A hunter from before there were birds: teeth in its beak, wings on its arms and wings on
    its legs, and a tail feathered all the way down."""
    s = Sculpt("skydrake", 274)
    y, main, dark, cream, gold = 1.45, "2c4a68", "101a2a", "d8c4a0", "e0a040"
    s.bone("root", V(0, y, .28)); s.bone("spine", V(0, y + .03, -.12), "root"); s.bone("neck", V(0, y + .10, -.62), "spine"); s.bone("head", V(0, y + .26, -1.02), "neck")
    s.limb("root", V(0, y - .02, .62), V(0, y, .22), .130, .215, main, 0, .14, comb=(0, 0, 1))
    s.limb("spine", V(0, y, .22), V(0, y + .02, -.42), .225, .265, main, 0, .14, (1, 1.05, 1), comb=(0, 0, 1))
    skull, R = V(0, y + .31, -1.16), .155
    neck = curve([V(0, y + .06, -.42), V(0, y + .16, -.72), V(0, y + .27, -.98), V(0, y + .31, -1.12)], 6)
    for i in range(5):
        s.limb("spine" if i < 1 else "neck" if i < 4 else "head", neck[i], neck[i + 1], (.235, .190, .155, .135, .130)[i], (.190, .155, .135, .130, .125)[i], main, 0, .09, comb=neck[i] - neck[i + 1])
    s.ball("head", skull, R * .88, main, 0, .05, (.90, .86, 1.15), comb=(0, -.1, 1))
    s.limb("head", skull + V(.050, .072, -.110), skull + V(.112, .078, .000), .026, .024, main, 0, .03, mirror=True, comb=(0, 0, 1))
    _beak(s, skull, R, .34, .24, "221e1e", "7a5a34")
    b = skull + V(0, -R * .10, -R * .72)
    for side, n in SIDES:
        for i in range(8):  # Teeth, which no bird has had for a long time.
            z = -.045 - .030 * i
            at = b + V(side * (.046 - .0036 * i), -.010 - .002 * i, z)
            s.horn("head", [at, at + V(side * .002, -.018, -.002), at + V(-side * .002, -.034 + .0014 * i, .004)], .0072, "e8dcc0", "fff6e0", sides=6)
    s.eye(skull + V(.088, .034, -.062), .0330, gold, (.84, .06, -.52), .62, dark, .60, .30)
    s.refine(skull, R * 1.4, 1)
    line = [V(.15, y + .14, -.40), V(.72, y + .34, -.74), V(1.48, y + .36, -.52), V(2.20, y + .16, .02)]
    _plume_wing(s, 1, line, lambda k: .62 + .16 * np.sin(k * 2.6), lambda k: (.03 + 1.25 * k ** 1.9, 0, 1), .185, main, dark, "46789a", gold, (.135, .030), 30, .42)
    s.bone("hand_l", V(1.46, y + .36, -.56), "sail_l1_tip"); s.bone("hand_r", V(-1.46, y + .36, -.56), "sail_r1_tip")
    for side, n in SIDES:
        for i in range(3):  # Claws at the bend of the wing.
            at = V(side * (1.36 + .07 * i), y + .355, -.60 + .015 * i)
            s.horn(f"hand_{n}", [at, at + V(side * .02, -.02, -.09), at + V(side * .02, -.09, -.13)], .022, "2a2220", "8a6a3a", sides=7)
    behind = [V(.13, y - .06, .42), V(.44, y - .10, .52), V(.80, y - .13, .72), V(1.12, y - .20, 1.04)]
    _plume_wing(s, 2, behind, lambda k: .40 + .06 * np.sin(k * np.pi), lambda k: (.08 + .85 * k ** 1.6, 0, 1), .140, main, dark, "46789a", gold, (.115, .030), 18, .45, "root")
    for side, n in SIDES:
        m = V(side, 1, 1)
        at = behind[-1] + V(-.06, -.01, -.06)
        for k in (-.5, 0, .5):
            d = unit(V(.55 + k, -.25, .75 - abs(k) * .3))
            s.horn(f"sail_{n}2_tip", [at * m, (at + d * .11 + V(0, .015, 0)) * m, (at + d * .19 - V(0, .05, 0)) * m], .026, "5a4a34", "1a1614", sides=8)
    tail = curve([V(0, y - .02, .58), V(0, y - .01, 1.10), V(0, y - .10, 1.70), V(0, y - .06, 2.40)], 13)
    bones, parent = [], "root"
    for i in range(12):
        if i % 4 == 0:
            parent = s.bone(f"tail_{i // 4 + 1}", tail[i], parent)
        bones.append(parent)
        s.limb(parent, tail[i], tail[i + 1], .125 * (1 - i / 13) ** .9 + .010, .125 * (1 - (i + 1) / 13) ** .9 + .010, main, 0, .05, comb=(0, 0, 1))
    for i in range(30):
        t = i / 29
        at, bone = _along(tail, t), bones[min(int(t * 12), 11)]
        for side in (1, -1):
            d = unit(V(side * (1.05 - .80 * t), -.03, 1))
            long = .30 + .30 * np.sin(np.pi * min(t * .85 + .1, 1)) + .10 * t
            s.card(bone, at, at + d * long, .125, .012, UP, mixed(main, dark, .4), gold if i % 5 == 0 else dark, "feather", 2, fold=.008, segments=6)
            s.hard[-1]["pos"][:, 1] -= .0014 * i
            s.card(bone, at, at + d * long * .55, .110, .015, UP, main, "46789a", "feather", 1, fold=.008, segments=4)
            s.hard[-1]["pos"][:, 1] += .014 - .0004 * i
    for i in range(22):  # A mane that stands when it is angry.
        t = i / 21
        at = _along(neck, 1 - t) if t < .85 else _along(neck, .15) + V(0, 0, (t - .85) * 1.2)
        r = .11 + .12 * t
        for k in (-1, 0, 1):
            root = at + V(k * .05, r * .9, .02)
            s.card("head" if t < .22 else "neck" if t < .8 else "spine", root, root + V(k * .10, .10 + .04 * np.sin(t * 3), .24), .085, .05, V(0, .6, -1), dark, gold if k == 0 else "46789a", "feather", 3, fold=.005, segments=5)

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 8, .08)
        trunk = np.abs(p[:, 0]) < .30
        color = mix(color, cream, smooth(.0, -.6, n[:, 1] + .2 * fbm(p, rng, 6)) * trunk * .85)
        color = mix(color, dark, smooth(.4, .9, n[:, 1]) * trunk * .6)
        q = p - skull
        color = mix(color, gold, smooth(.030, .010, np.abs(q[:, 1] + .030 - .2 * q[:, 2])) * smooth(-.02, .06, q[:, 2]) * (np.linalg.norm(q, axis=1) < .26) * .8)
        return color, fur * 0
    _feathered(s, skull, R, lambda p: (np.abs(p[:, 0]) < .30) * 1.0, .120, 1700, 420, .0330, lambda p: (np.abs(p[:, 0]) >= .26) * 1.0, 800)
    return s.name, s.build(skin, 210)


# --- The Whiflet family ---

def _float(name, seed, at, R):
    """Bones for a body that is one round thing in the air."""
    s = Sculpt(name, seed)
    s.bone("root", at); s.bone("spine", at + V(0, .01, 0), "root"); s.bone("neck", at + V(0, .02, 0), "spine"); s.bone("head", at + V(0, .02, -R * .1), "neck")
    return s


def _ball(rng, count):
    """Directions spread evenly over a ball."""
    i = np.arange(count) + .5
    phi, a = np.arccos(1 - 2 * i / count), np.pi * (1 + 5 ** .5) * i
    return unit(np.stack([np.cos(a) * np.sin(phi), np.cos(phi), np.sin(a) * np.sin(phi)], 1) + rng.normal(0, .04, (count, 3)))


def whiflet(_):
    """A seed with a face, in a ball of its own parachutes. It draws breath and rises."""
    at, R = V(0, .37, 0), .062
    s = _float("whiflet", 275, at, R)
    s.bone("bell", at, "spine")
    s.limb("head", at + V(0, .012, 0), at + V(0, -.040, .004), R, R * .72, "8a6a48", 0, .02, (1, 1, .96))
    s.limb("spine", at + V(0, -.07, .004), at + V(0, -.125, .010), .020, .007, "6a4a30", 0, .02)
    s.eye(at + V(.026, .006, -.045), .0205, "2a5a78", (.44, .06, -.88), 1.0, "3a2616", .90, .02, proud=.52)
    s.bone("jaw", at + V(0, -.030, -.030), "head")
    s.groove([at + V(x, -.030 - .004 * np.cos(x * 200), -.06) for x in np.linspace(-.012, .012, 7)], .0022, "2a1810")
    s.refine(at, R * 1.3, 1)
    for d in _ball(s.rng, 210):
        if d[2] < -.60 and d[1] < .62 and d[1] > -.75:
            continue  # It likes to see where it is going.
        long = s.rng.uniform(.150, .178)
        root, end = at + d * R * .9, at + d * long
        side = unit(np.cross(d, V(.3, .8, .5)))
        s.card("bell", root, end, .0030, .003, side, "c8b898", "f4f0e4", "hair", 0, segments=2)
        out = np.cross(d, side)
        for k in range(7):  # The parachute.
            a = k / 7 * 2 * np.pi + s.rng.uniform(0, .5)
            way = unit(d * .55 + side * np.cos(a) + out * np.sin(a))
            s.card("bell", end, end + way * .036, .0110, .004, d, "f0f2f0", "ffffff", "hair", k % 4, glow=.10, segments=2)
    strand(s, 1, [at + V(0, -.12, .010), at + V(.012, -.18, .018), at + V(-.006, -.24, .010), at + V(.010, -.30, .022)], .0060, .0025, "6a4a30", 3, "root")
    orb(s, "strand_1_3", at + V(.010, -.305, .022), .011, "b08a58", "e8d0a0", detail=8)

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 40, .12)
        a = np.arctan2(p[:, 0], p[:, 2])
        color = mix(color, "5a3e26", smooth(.4, .9, np.sin(a * 11)) * .45 * (p[:, 2] > -.02))
        color = mix(color, "d8bc90", smooth(-.4, -.8, n[:, 2]) * .55)
        return color, fur * 0
    return s.name, s.build(skin, 110)


def _vane(s, bone, hub, a, long, wide, lift, color, tip, cup=.10, count=15):
    """One blade of a maple seed, a thick leading edge and a papery web behind it."""
    out, across = V(np.sin(a), 0, -np.cos(a)), V(np.cos(a), 0, np.sin(a))
    k = np.linspace(0, 1, count)
    lead = hub + out * (.10 + .90 * k[:, None]) * long + UP * (lift * k ** 1.4)[:, None] + across * (.10 * wide * np.sin(k * np.pi))[:, None]
    back = lead - across * (wide * (.16 + .84 * np.sin(np.pi * k ** .75 * .92 + .10)))[:, None] - UP * (cup * wide * np.sin(np.pi * k))[:, None]
    s.membrane([bone] * count, lead, back, color, tip, rows=7)
    s.horn(bone, [hub, lead[count // 2], lead[-1]], long * .042, "6a4a2a", color, sides=8, blunt=.35)


def cycloroc(_):
    """Whiflet has traded its down for blades. It hangs under a rotor of three great vanes, and
    two small ones below turn the other way."""
    at, R = V(0, .50, 0), .118
    s = _float("cycloroc", 276, at, R)
    s.limb("head", at + V(0, .030, 0), at + V(0, -.075, .006), R, R * .66, "8a5c34", 0, .04, (1, 1, .97))
    s.limb("spine", at + V(0, .10, .0), at + V(0, .245, .004), .060, .026, "5a3c22", 0, .06)
    s.limb("spine", at + V(0, -.12, .006), at + V(0, -.250, .014), .044, .010, "5a3c22", 0, .05)
    for i in range(11):  # The cup it grew from sits on it like a cap.
        a = i / 11 * 2 * np.pi
        d = V(np.sin(a), 0, -np.cos(a))
        s.horn("head", [at + d * .055 + V(0, .135, 0), at + d * .100 + V(0, .105, 0), at + d * .150 + V(0, .055 + .012 * (i % 2), 0)], .026, "5a4426", "b0a060", sides=8, flat=.5, blunt=.2)
    s.eye(at + V(.052, .010, -.086), .0350, "58b8d8", (.48, .06, -.86), .85, "2a1a10", .84, .10, proud=.50)
    s.bone("jaw", at + V(0, -.055, -.050), "head")
    s.limb("jaw", at + V(0, -.070, -.050), at + V(0, -.072, -.085), .030, .022, "a87848", 0, .014)
    smile(s, at, R, 1.08, -.46, .36, .60, .12, fangs=.2, depth=.22, line=.022)
    s.refine(at + V(0, 0, -.05), R * 1.1, 1)
    hub, low = at + V(0, .245, .004), at + V(0, -.215, .012)
    s.bone("orbit_1", hub, "spine"); s.bone("orbit_2", low, "spine")
    orb(s, "orbit_1", hub, .034, "6a4a2a", "a8804a", detail=10); orb(s, "orbit_2", low, .022, "6a4a2a", "a8804a", detail=8)
    for i in range(3):
        _vane(s, "orbit_1", hub, i / 3 * 2 * np.pi, .56, .215, .075, "a87c3c", "e4d29a")
    for i in range(2):
        _vane(s, "orbit_2", low, i * np.pi + .6, .27, .105, -.030, "8a9a5a", "d8dca0")

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 26, .12)
        q = p - at
        a = np.arctan2(q[:, 0], q[:, 2])
        color = mix(color, "4a2c18", smooth(.55, .95, np.sin(a * 14 + fbm(p, rng, 20))) * .5 * (np.abs(q[:, 1]) < .16))
        color = mix(color, "d8b47c", smooth(-.35, -.85, n[:, 2]) * (np.abs(q[:, 1]) < .10) * .6)
        return color, fur * 0
    return s.name, s.build(skin, 120)


def vayurath(_):
    """A balloon that breathes, with a small grave face where the basket would be, and veils
    that feel their way through the trees."""
    face, R = V(0, .74, 0), .112
    s = _float("vayurath", 277, face, R)
    s.material = "slime"
    s.bone("bell", face + V(0, .16, .01), "spine")
    s.limb("head", face + V(0, .015, 0), face + V(0, -.050, .004), R, R * .80, "7ab8cc", 0, .03, (1, .96, .96))
    s.limb("bell", face + V(0, .12, .006), face + V(0, .30, .012), .092, .175, "8cc8d8", 0, .09)
    s.limb("bell", face + V(0, .42, .016), face + V(0, .56, .020), .275, .285, "9cd4e0", 0, .10)
    s.eye(face + V(.050, .006, -.080), .0310, "f0d078", (.50, .04, -.86), .70, "2a4a5a", .70, -.10, proud=.50)
    s.bone("jaw", face + V(0, -.050, -.045), "head")
    s.groove([face + V(x, -.052 + .0015 * np.cos(x * 90), -.10) for x in np.linspace(-.024, .024, 9)], .0030, "2a4a5a")
    s.refine(face + V(0, 0, -.05), R * 1.1, 1)
    top, big = face + V(0, .50, .018), .285
    for i in range(12):  # Ribs from crown to neck.
        a = (i + .5) / 12 * 2 * np.pi
        d = V(np.sin(a), 0, -np.cos(a))
        rope(s, "bell", [top + V(0, .35, 0) + d * .03, top + d * big * .80 + V(0, .235, 0), top + d * big * 1.02 + V(0, -.02, 0), top + d * big * .68 + V(0, -.26, 0), face + d * .100 + V(0, .10, .004)], .0045, .0070, "e8f8f4", "d0a860", "wet", count=30)
    for i in range(7):
        d = _ball(s.rng, 7)[i] * V(.16, .16, .16)
        orb(s, "bell", top + d, .020 + .010 * (i % 3), "e8f4d8", "fffbe0", .55, detail=8)
    for i in range(8):  # Veils, each a pair of threads with a skin between them.
        a = (i + .5) / 8 * 2 * np.pi
        d, across = V(np.sin(a), 0, -np.cos(a)), V(np.cos(a), 0, np.sin(a))
        long = .50 + .12 * (i % 2)
        pts = [face + d * .080 - V(0, .075, 0), face + d * .150 - V(0, .22, 0), face + d * .120 - V(0, .38, 0), face + d * .190 - V(0, long, 0)]
        line = strand(s, i + 1, pts, .0110, .0035, "a8dce4", 4, "root")
        root, edge, bones = [], [], []
        for t in np.linspace(.02, .98, 21):
            p, along, r, bone, left, up = line(t)
            root.append(p); bones.append(bone)
            edge.append(p + (across + d * .3 * np.sin(t * 9 + i)) * (.045 + .110 * np.sin(np.pi * t ** .8)) + d * .02 * np.sin(t * 14 + i))
        s.membrane(bones, root, edge, "7cbccc", "e4f6f0", "fin", 7)
        s.hard[-1]["uv"] = s.hard[-1]["uv"][:, ::-1] * V(3 / 1, 1 / 20)  # Folds that run down, not across.

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 10, .06)
        q = p - top
        up = smooth(-.30, .30, q[:, 1])
        color = mix(color, "f4e4c0", smooth(.6, 1.0, up) * .55)
        color = mix(color, "3a7a9a", smooth(-.10, -.42, q[:, 1]) * smooth(.62, .70, p[:, 1]) * .55)
        spots = smooth(1.0, 1.3, fbm(p, rng, 13)) * (q[:, 1] > -.2)
        color = mix(color, "fffbe8", spots * .6)
        return color, fur * 0
    return s.name, s.build(skin, 150)


def _cloud(s, bone, at, r, color, melt=.5):
    s.ball(bone, at, r, color, .8, r * melt, (1, .86, 1), comb=unit(V(*s.rng.normal(0, 1, 3)) + V(0, .5, 0)))


def stormsoar(_):
    """A ray made of cloud. It carries its own drizzle under it and a little weather inside."""
    y = 1.42
    s = Sculpt("stormsoar", 278)
    top, low, slate = "e4e8ec", "76869a", "3c4a5e"
    s.bone("root", V(0, y, .16)); s.bone("spine", V(0, y + .02, -.10), "root"); s.bone("neck", V(0, y + .01, -.42), "spine"); s.bone("head", V(0, y, -.52), "neck")
    s.limb("root", V(0, y + .02, .62), V(0, y + .03, .10), .070, .230, top, .8, .14, (1.35, .74, 1), comb=(0, .2, 1))
    s.limb("spine", V(0, y + .03, .10), V(0, y + .02, -.34), .240, .235, top, .8, .14, (1.45, .74, 1), comb=(0, .2, 1))
    skull, R = V(0, y - .005, -.60), .200
    s.ball("head", skull, R, top, .5, .12, (1.30, .72, .95), comb=(0, .1, 1))
    for i in range(30):  # Billows on its back.
        x, z = s.rng.uniform(-.30, .30), s.rng.uniform(-.42, .42)
        _cloud(s, "spine" if z < .05 else "root", V(x, y + .175 - .7 * x * x - .12 * abs(z), z), s.rng.uniform(.070, .125), top)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.horn("head", [(skull + V(.130, -.030, -.130)) * m, (skull + V(.175, -.050, -.270)) * m, (skull + V(.120, -.080, -.370)) * m], .036, low, top, sides=10, flat=.5, blunt=.3)
    s.eye(skull + V(.215, .010, -.070), .0330, "8fd8ff", (.90, .10, -.42), .75, slate, .66, .10, proud=.46)
    s.bone("jaw", skull + V(0, -.070, -.050), "head")
    s.limb("jaw", skull + V(0, -.090, -.040), skull + V(0, -.092, -.130), .085, .060, low, .1, .04, (1.5, .7, 1))
    s.tone = low
    smile(s, skull, R, .95, -.34, .95, .20, .10, fangs=.2, depth=.24, line=.016)
    s.refine(skull + V(0, 0, -.08), R * 1.3, 1)
    lead = [V(.24, y + .06, -.42), V(.72, y + .17, -.46), V(1.22, y + .20, -.20), V(1.68, y + .06, .34)]
    trail = [V(.16, y + .02, .50), V(.52, y + .05, .58), V(1.02, y + .10, .56), V(1.66, y + .05, .40)]
    sail(s, 1, lead, trail, "a8b4c4", "f4f6f8", spar=.040, spar_color=top, ribs=5, count=41, rows=17, split=.42)
    pts = curve(lead, 30)
    for side, n in SIDES:
        m = V(side, 1, 1)
        for i, p in enumerate(pts[:-1]):  # The front of each wing is a bank of cloud.
            k = i / 29
            r = .115 * (1 - k) ** .7 + .026
            _cloud(s, f"sail_{n}1" if k < .42 else f"sail_{n}1_tip", (p + V(0, s.rng.uniform(0, .02), .05 + s.rng.uniform(0, .03))) * m, r * s.rng.uniform(.85, 1.15), top, .7)
    tail = curve([V(0, y + .02, .58), V(0, y - .02, .95), V(0, y + .02, 1.35), V(0, y - .06, 1.85)], 10)
    parent = "root"
    for i in range(9):
        if i % 3 == 0:
            parent = s.bone(f"tail_{i // 3 + 1}", tail[i], parent)
        _cloud(s, parent, tail[i], .074 * (1 - i / 10) + .016, top, .8)
        s.limb(parent, tail[i], tail[i + 1], .060 * (1 - i / 9.6) + .008, .060 * (1 - (i + 1) / 9.6) + .008, top, .7, .04, comb=(0, 0, 1))
    for i in range(170):  # Drizzle.
        x, z = s.rng.normal(0, .17), s.rng.uniform(-.34, .46)
        at = V(np.clip(x, -.38, .38), y - .13, z)
        long = s.rng.uniform(.16, .46) * (1 - abs(at[0]) * 1.2)
        s.card("spine" if z < .05 else "root", at, at + V(0, -long, long * .30), .016, .0, V(0, .2, 1), "8ea6bc", "d4ecfa", "hair", i % 4, glow=.10, segments=3)
    s.glints = [V(-.16, y, -.10), V(.18, y, .16), V(.02, y, .36)]

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 7, .05)
        color = mix(color, low, smooth(.35, -.45, n[:, 1] + .15 * fbm(p, rng, 6)))
        color = mix(color, slate, smooth(-.45, -1.0, n[:, 1]) * .55)
        lit = np.max([smooth(.20, .02, np.linalg.norm((p - g) * V(1, .55, 1), axis=1)) for g in s.glints], 0) * (n[:, 1] < .2)
        color = mix(color, "bfe8ff", lit * .8)
        s.glow[:] = np.maximum(s.glow, lit * .75)
        return color, fur
    s.dress(5200, lambda p, n: smooth(-.55, .10, n[:, 1]) * (np.linalg.norm((p - skull) * V(.8, 1, 1), axis=1) > .235), .085, .050, lift=.75, droop=-.05, kind="hair", tip="ffffff", spread=.9, roll=1.2, segments=3, sway=.7)
    return s.name, s.build(skin, 200)


def aetherion(_):
    """A round piece of sky with a face. A ring of plumes and a ring of small clouds go about
    it, and what hangs below is the end of a rainbow."""
    at, R = V(0, 1.80, 0), .52
    s = _float("aetherion", 279, at, R)
    s.material = "wet"
    sky, deep, white = "5c9cd8", "1c3a78", "f6f8fa"
    s.ball("head", at, R, sky, 0, .10, (1, .97, .97))
    s.limb("spine", at + V(0, -.36, .02), at + V(0, -.92, .05), .30, .035, sky, 0, .22)
    s.limb("head", at + V(.13, .150, -.420), at + V(.33, .130, -.330), .048, .036, sky, 0, .08, mirror=True)
    s.eye(at + V(.200, .040, -.440), .0980, "ffe9a8", (.42, .02, -.90), .85, deep, .56, -.10, proud=.42)
    s.bone("jaw", at + V(0, -.17, -.24), "head")
    s.limb("jaw", at + V(0, -.250, -.300), at + V(0, -.250, -.390), .120, .090, sky, 0, .08)
    smile(s, at, R, 1.06, -.44, .24, .80, .09, fangs=.2, depth=.12, line=.011)
    s.refine(at + V(0, 0, -.30), R * .75, 1)
    s.bone("orbit_1", at + V(0, .27, 0), "spine"); s.bone("orbit_2", at + V(0, -.10, 0), "spine")
    for i in range(76):  # Long white plumes, each lying over the next.
        a = i / 76 * 2 * np.pi
        out, on = V(np.sin(a), 0, -np.cos(a)), V(np.cos(a), 0, np.sin(a))
        wave = V(0, .035 * np.sin(a * 4), 0)
        root = at + out * .66 + V(0, .27, 0) + wave
        s.card("orbit_1", root, root + on * .34 + out * (.24 + .09 * (i % 2)), .150, .03, UP, white, ("e8b87a", "f0dca0", "9cc8f0", "f6f8fa")[i % 4], "feather", 2, fold=.010, segments=6)
        s.hard[-1]["pos"][:, 1] += .005 * (i % 2)
        s.card("orbit_1", root + V(0, .012, 0), root + on * .20 + out * .10 + V(0, .012, 0), .085, .02, UP, "dce8f4", white, "feather", 1, fold=.008, segments=4)
    for k in range(5):  # Small clouds, each a clump of soft tufts.
        a = k / 5 * 2 * np.pi
        c = at + V(np.sin(a) * 1.22, -.12 + .10 * np.sin(k * 2.4), -np.cos(a) * 1.22)
        for lump in range(5):
            o = c + V(np.cos(a) * (lump - 2) * .058, .030 * (2 - abs(lump - 2)), np.sin(a) * (lump - 2) * .058)
            r = .062 - .011 * abs(lump - 2)
            _cloud(s, "orbit_2", o, r * 1.15, white, .8)
    colors = ("e07a5a", "f0b860", "e8e48a", "7ac88a", "5a9ae0", "8a70c8")
    for i in range(6):  # The rainbow's end.
        a = (i + .5) / 6 * 2 * np.pi
        d = V(np.sin(a), 0, -np.cos(a))
        _ribbon(s, i + 1, [at + d * .16 + V(0, -.62, .04), at + d * .30 + V(0, -.92, .04), at + d * .20 + V(0, -1.24, .06), at + d * .34 + V(0, -1.62, .04)], colors[i], mixed(colors[i], white, .7), .016, .115, "root", 4, 36)
    for i in range(15):  # A crown of thin high cloud.
        k = (i - 7) / 7
        root = at + V(k * .26, .47 - .10 * k * k, .06)
        s.card("head", root, root + V(k * .30, .36 - .14 * abs(k), .30), .085, .08, V(0, .5, -1), "dce8f4", white, "feather", 3, fold=.008, segments=6)

    def skin(p, n, color, fur, rng):
        q = p - at
        color = mix(np.broadcast_to(color, color.shape).copy(), "a8d4f0", smooth(-.1, .5, q[:, 1]) * .55)
        color = mix(color, deep, smooth(-.05, -.75, q[:, 1]) * .85)
        cloud = smooth(.25, 1.0, fbm(p * V(1, 2.4, 1), rng, 2.6) + .35 * fbm(p * V(1, 2, 1), rng, 9)) * smooth(-.35, -.05, q[:, 1])
        color = mix(color, white, cloud * .85)
        star = smooth(1.35, 1.6, fbm(p, rng, 26)) * smooth(-.25, -.45, q[:, 1])
        color = mix(color, "ffffff", star)
        s.glow[:] = np.maximum(s.glow, star * .9)
        out = np.linalg.norm(q * V(1, 0, 1), axis=1) > .90
        color = np.where(out[:, None], mix(np.broadcast_to(np.array([.80, .86, .92]), color.shape).copy(), white, smooth(-.4, .5, n[:, 1])), color)
        return color, fur * 0
    away = lambda p, n: (np.linalg.norm((p - at) * V(1, 0, 1), axis=1) > .90) * 1.0
    s.dress(1500, away, .062, .042, lift=.8, droop=-.05, kind="hair", tip="ffffff", spread=.9, roll=1.2, segments=3, sway=.7)
    return s.name, s.build(skin, 140)


FORMS = [tempestrix, skyrill, cloudrazor, aetherwing, skydrake, whiflet, cycloroc, vayurath, stormsoar, aetherion]
