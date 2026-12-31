"""Later forms of the Umbral families: the wisp that grew hands, a mouth on legs, and
something long that swims in the dark."""
import numpy as np

from build_creatures import mix, ticked
from creature_plans import SIDES, crest, curve, leg, orb, rope, sail, serpent, strand, tube
from creature_sculpt import Sculpt, V, fbm, smooth, unit

INK, DUSK, COLD = "15112a", "33295a", "7fe6f6"


def _night(p, rng, scale, below=99.0):
    """Stars, as Gloamwisp has them in its cloak."""
    return smooth(1.55, 1.9, fbm(p, rng, scale)) * (p[:, 1] < below)


def _hand(s, bone, wrist, way, m, size, color, tip, fingers=4, glow=.35):
    """Long hooked fingers and a thumb."""
    way = unit(np.array(way, float))
    across = unit(np.cross(way, V(0, 1, 0)))
    s.limb(bone, wrist * m, (wrist + way * size * .30) * m, size * .135, size * .150, color, .1, size * .05, (1.2, .75, 1))
    for i in range(fingers):
        k = (i / (fingers - 1) - .5) * 2
        a = wrist + way * size * .28 + across * k * size * .15
        d = unit(way + across * k * .45)
        s.horn(bone, [a * m, (a + d * size * .42 + V(0, size * .10, 0)) * m, (a + d * size * .80 - V(0, size * .06, 0)) * m, (a + d * size * .92 - V(0, size * .32, 0)) * m], size * .062, color, tip, sides=7, glow=glow)
    a = wrist + way * size * .08 - V(0, size * .05, 0)
    s.horn(bone, [a * m, (a + way * size * .18 - V(0, size * .24, 0)) * m, (a + way * size * .38 - V(0, size * .30, 0)) * m], size * .055, color, tip, sides=7, glow=glow)


# --- The Gloamwisp family ---

def _tatters(s, count, y, r, drop, thick, long, reach, color=INK):
    """The hem of a cloak: strands of shadow that trail behind."""
    for i in range(count):
        a = i / count * 2 * np.pi
        out = V(np.sin(a), 0, np.cos(a) * .85)
        k = s.rng.uniform(.75, 1.1)
        strand(s, i + 1, [V(0, y, .04) + out * r, V(0, y - drop * .35 * k, .07) + out * r * reach * .8, V(0, y - drop * .7 * k, .13) + out * r * reach, V(0, y - drop * k, .24) + out * r * reach * .8], thick, thick * .10, color, 4, "root", .7, .6)


def _wisp_eyes(s, skull, R, size, glow_color=COLD):
    s.eye(skull + V(R * .44, R * .12, -R * .76), size, glow_color, (.50, .0, -1), .3, "06050e", .54, .30)
    s.bone("jaw", skull + V(0, -R * .45, -R * .2), "head")


def umbraclaw(_):
    """The horns have branched, and two long arms have come out of the smoke."""
    s = Sculpt("umbraclaw", 320)
    s.bone("root", V(0, 1.00, .02)); s.bone("spine", V(0, 1.12, 0), "root"); s.bone("neck", V(0, 1.34, -.06), "spine"); s.bone("head", V(0, 1.40, -.10), "neck")
    s.limb("spine", V(0, 1.30, .02), V(0, 1.00, .06), .205, .130, INK, .6, .1, (1.25, 1, .85), comb=(0, -1, .2))
    s.limb("neck", V(0, 1.30, .0), V(0, 1.42, -.08), .110, .095, INK, .5, .08)
    skull, R = V(0, 1.480, -.140), .150
    s.ball("head", skull, R, DUSK, .3, .05, (.96, .95, 1.05), comb=(0, -.2, 1))
    s.limb("head", skull + V(0, -.040, -.08), skull + V(0, -.085, -.175), .078, .042, DUSK, .1, .04)
    _wisp_eyes(s, skull, R, .036)
    s.limb("jaw", skull + V(0, -.100, -.05), skull + V(0, -.125, -.145), .050, .028, INK, .1, .010)
    s.groove([skull + V(0, -.092, -.19), skull + V(.040, -.085, -.15), skull + V(.085, -.050, -.08)], .0050, COLD)
    for m in (1, -1):
        s.horn("head", [skull + V(m * .075, .110, .0), skull + V(m * .200, .240, .05), skull + V(m * .190, .430, .16), skull + V(m * .290, .560, .20)], .034, INK, COLD, glow=.5, rings=.02)
        s.horn("head", [skull + V(m * .180, .250, .06), skull + V(m * .310, .310, .02), skull + V(m * .345, .400, .0)], .020, INK, COLD, glow=.5)
        s.horn("head", [skull + V(m * .195, .390, .14), skull + V(m * .110, .500, .16), skull + V(m * .125, .600, .22)], .015, INK, COLD, glow=.5)
    for side, n in SIDES:
        m = V(side, 1, 1)
        a, b, w = V(.215, 1.285, .0), V(.440, 1.060, .06), V(.430, .900, -.300)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", w * m, f"arm_{n}_lower")
        s.ball(f"arm_{n}_upper", a * m, .092, INK, .6, .07)
        s.limb(f"arm_{n}_upper", a * m, b * m, .066, .044, INK, .5, .04)
        s.limb(f"arm_{n}_lower", b * m, w * m, .050, .036, DUSK, .3, .03)
        s.horn(f"arm_{n}_lower", [b * m, (b + V(.05, .02, .08)) * m, (b + V(.07, .08, .17)) * m], .028, INK, COLD, glow=.4)
        _hand(s, f"hand_{n}", w, V(-.12, -.30, -1), m, .330, DUSK, COLD)
    _tatters(s, 9, 1.02, .100, .82, .062, 0, 1.5)
    for i in range(9):  # What is left of the lantern, higher now and turning.
        a = i / 9 * 2 * np.pi
        if i == 0:
            s.bone("orbit_1", V(0, 1.18, .02), "spine")
        c = V(np.cos(a) * .40, 1.18 + .10 * np.sin(a * 2), .02 + np.sin(a) * .40)
        s.crystal("orbit_1", c - V(0, .05, 0), V(.2 * np.cos(a * 3), 1, .2), .115, .016, "3f9fc4", "e6fdff", 1.0)
    s.crystal("spine", V(0, 1.10, -.165), V(0, 1, -.1), .17, .030, "3f9fc4", "e6fdff", 1.0)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = ticked(color, p, rng, 7, .14)
        color = mix(color, "4a3f8c", smooth(.4, 1.2, noise) * .5)
        ribs = smooth(.7, .95, np.sin((p[:, 1] - .9) * 70)) * smooth(.02, .10, np.abs(p[:, 0])) * smooth(.24, .16, np.abs(p[:, 0])) * (p[:, 2] < -.04) * (p[:, 1] > 1.02) * (p[:, 1] < 1.32)
        stars = np.maximum(_night(p, rng, 24, 1.3), ribs * .7)
        color = mix(color, "8fe8ff", stars)
        s.glow[:] = np.maximum(s.glow, stars * .8)
        return color, fur
    s.dress(900, lambda p, n: smooth(1.16, 1.02, p[:, 1]) * (np.abs(p[:, 0]) < .3) * (p[:, 1] > .5), .26, .042, lift=.30, droop=.6, tint=INK, tip="3d3478", spread=.3, segments=5, sway=2.0)
    s.dress(520, lambda p, n: smooth(1.20, 1.34, p[:, 1]) * smooth(-.12, .0, p[:, 2]), .20, .034, lift=.40, droop=.35, tint=INK, tip="4d43a0", spread=.35, sway=1.6)
    s.refine(skull, .24, 2)
    return s.name, s.build(shade, 125)


def noctyrr(_):
    """It sat up. Four arms, a crown of antlers that carries small cold lamps, and a night sky
    for a cloak."""
    s = Sculpt("noctyrr", 321)
    y = 1.55
    s.bone("root", V(0, y, .04)); s.bone("spine", V(0, y + .20, .02), "root"); s.bone("neck", V(0, y + .62, -.06), "spine"); s.bone("head", V(0, y + .74, -.14), "neck")
    s.limb("spine", V(0, y + .54, .04), V(0, y + .10, .05), .290, .150, INK, .5, .14, (1.45, 1, .80), comb=(0, -1, .2))
    s.limb("root", V(0, y + .10, .05), V(0, y - .30, .10), .155, .235, INK, .6, .12, (1.1, 1, 1), comb=(0, -1, .2))
    s.limb("neck", V(0, y + .56, .02), V(0, y + .76, -.12), .125, .100, INK, .4, .10)
    skull, R = V(0, y + .860, -.200), .165
    s.ball("head", skull, R, DUSK, .1, .05, (.88, 1.0, 1.05))
    s.limb("head", skull + V(0, -.050, -.09), skull + V(0, -.150, -.330), .092, .044, "b8b4c8", 0, .05, (.95, 1, 1))  # A long pale face, like a stag's skull.
    _wisp_eyes(s, skull, R, .036, "c8a8ff")
    s.limb("jaw", skull + V(0, -.150, -.08), skull + V(0, -.215, -.270), .044, .024, "8a86a0", 0, .010)
    for m in (1, -1):
        s.cut(skull + V(m * .020, -.128, -.372), skull + V(m * .024, -.108, -.345), .010, .007, INK)
        beam = curve([skull + V(m * .080, .130, .02), skull + V(m * .330, .280, .10), skull + V(m * .520, .560, .12), skull + V(m * .440, .900, .0), skull + V(m * .250, 1.080, -.10)], 22)
        rope(s, "head", beam, .046, .012, INK, "a88aff", "horn", 10, 40, .25)
        for j, (k, way, long) in enumerate(((3, V(.10, .2, -1), .26), (7, V(.8, .7, -.3), .30), (10, V(-.35, 1, -.2), .24), (13, V(.9, .5, .2), .26), (16, V(-.6, .5, -.5), .20))):
            d = unit(way * V(m, 1, 1))
            q = beam[k]
            s.horn("head", [q, q + d * long * .5 + V(0, .03, 0), q + d * long + V(0, .10, 0)], .024 - .002 * j, INK, "a88aff", glow=.4)
            end = q + d * long * .8 + V(0, .06, 0)
            rope(s, "head", [end, end - V(0, .06, 0), end - V(0, .12, 0)], .0025, .0025, DUSK, DUSK, "horn", 4, 6)
            s.crystal("head", end - V(0, .20, 0), V(0, 1, 0), .085, .018, "3f9fc4", "e6fdff", 1.0)
    for side, n in SIDES:  # The main pair of arms.
        m = V(side, 1, 1)
        a, b, w = V(.390, y + .56, .02), V(.720, y + .26, .12), V(.780, y + .02, -.380)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", w * m, f"arm_{n}_lower")
        s.ball(f"arm_{n}_upper", a * m, .135, INK, .6, .09)
        s.limb(f"arm_{n}_upper", a * m, b * m, .095, .058, INK, .4, .05); s.limb(f"arm_{n}_lower", b * m, w * m, .068, .044, DUSK, .2, .04)
        _hand(s, f"hand_{n}", w, V(-.10, -.25, -1), m, .460, "4a4468", "c8a8ff")
        for i in range(4):  # Blades over the shoulder.
            q = V(.25 + .08 * i, y + .66 - .04 * i, .10)
            s.horn("spine", [q * m, (q + V(.08 + .03 * i, .14, .06)) * m, (q + V(.18 + .06 * i, .24 - .03 * i, .16)) * m], .040, INK, "a88aff", glow=.25)
    for i, side in enumerate((1, -1)):  # And a thinner pair, folded in front.
        root = V(side * .220, y + .24, -.06)
        path = [root, root + V(side * .24, -.18, -.06), root + V(side * .12, -.20, -.32), root + V(-side * .10, -.06, -.44)]
        strand(s, 13 + i, path, .055, .030, DUSK, 4, "spine", .2)
        for j in range(3):
            q = np.array(path[-1])
            s.horn(f"strand_{13 + i}_4", [q, q + V(-side * .05, .06 - .05 * j, -.06), q + V(-side * .11, .06 - .09 * j, -.05)], .016, "4a4468", "c8a8ff", sides=6, glow=.3)
    _tatters(s, 12, y - .22, .200, 1.28, .115, 0, 1.75)
    s.crystal("root", V(0, y + .10, -.120), V(0, 1, 0), .30, .055, "6a4ad0", "f0e6ff", 1.0)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 3)
        color = ticked(color, p, rng, 5, .12)
        color = mix(color, "3f3488", smooth(.3, 1.2, noise) * .6 * (p[:, 1] < y + .7))
        stars = np.maximum(_night(p, rng, 16, y + .5), _night(p, rng, 30, y + .5) * .6)
        color = mix(color, "d8e8ff", stars)
        milky = smooth(.35, .1, np.abs(noise + .5 * p[:, 0])) * smooth(y, y - .7, p[:, 1])
        color = mix(color, "7a6ad8", milky * .4)
        s.glow[:] = np.maximum(s.glow, np.maximum(stars * .9, milky * .15))
        q = (p - skull) / R
        color = mix(color, INK, smooth(.36, .20, np.linalg.norm((np.abs(q) - V(.44, .12, .80)) * V(.9, 1.1, .5), axis=1)) * .8)
        return color, fur
    s.dress(1400, lambda p, n: smooth(y + .1, y - .2, p[:, 1]) * (np.abs(p[:, 0]) < .55), .40, .062, lift=.25, droop=.7, tint=INK, tip="4a3f98", spread=.3, segments=5, sway=2.0)
    s.dress(800, lambda p, n: smooth(y + .42, y + .60, p[:, 1]) * smooth(-.10, .02, p[:, 2]) * (np.abs(p[:, 0]) < .5), .32, .052, lift=.45, droop=.45, tint=INK, tip="5d4fb8", spread=.35, sway=1.6)
    s.refine(skull + V(0, -.05, -.12), .34, 2)
    return s.name, s.build(shade, 150)


# --- The Murklet family ---

def _gape(s, at, wide, high, deep, teeth, long, r, tooth="d8d0e0", gum="3a1430", row=2):
    """A great curved mouth, cut across a round body, with rows of teeth above and below."""
    for i in range(9):
        a = (i / 8 - .5) * 2
        q = at + V(a * wide, .22 * high * a * a, deep * a * a)
        q2 = at + V((a + .22) * wide if i < 8 else a * wide, .22 * high * (a + .22) ** 2 if i < 8 else .22 * high, deep * (a + .22) ** 2 if i < 8 else deep)
        s.cut(q, q2, high * .5 * (1 - .55 * abs(a)), high * .5 * (1 - .55 * min(abs(a + .22), 1)), gum, high * .10)
    for i in range(teeth):
        a = ((i + .5) / teeth - .5) * 1.9
        for up in (1, -1):
            k = (1 - .55 * abs(a)) * s.rng.uniform(.75, 1.15)
            q = at + V((a + .03 * up) * wide, .22 * high * a * a + up * high * .44 * (1 - .55 * abs(a)), deep * a * a - r * .3)
            s.horn("head" if up > 0 else "jaw", [q + V(0, up * r, r * .4), q - V(0, up * long * k * .5, r * .8), q - V(0, up * long * k, -r * .2)], r * (.7 + .3 * k), tooth, "ffffff", sides=7)


def murklet(_):
    """Two feet, two eyes, and between them a grin."""
    s = Sculpt("murklet", 322)
    s.bone("root", V(0, .235, .02)); s.bone("spine", V(0, .24, 0), "root"); s.bone("neck", V(0, .25, -.02), "spine"); s.bone("head", V(0, .26, -.03), "neck"); s.bone("jaw", V(0, .215, -.02), "head")
    coat = "463c62"
    s.ball("head", V(0, .285, .0), .165, coat, .7, .05, (1.08, .92, 1.0)); s.ball("root", V(0, .195, .025), .135, coat, .7, .08, (1.08, .82, 1.0))
    _gape(s, V(0, .205, -.150), .118, .082, .088, 8, .040, .0105)
    s.eye(V(.070, .335, -.128), .0330, "ffe04a", (.44, .16, -.88), .5, "120e1e", .90, .06, proud=.55)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.bone(f"leg_1_{n}_upper", V(.070, .13, .02) * m, "root"); s.bone(f"leg_1_{n}_lower", V(.078, .080, .0) * m, f"leg_1_{n}_upper"); s.bone(f"leg_1_{n}_foot", V(.080, .030, .0) * m, f"leg_1_{n}_lower")
        s.limb(f"leg_1_{n}_upper", V(.070, .13, .02) * m, V(.080, .070, .0) * m, .038, .030, "1c1830", .4, .02)
        s.limb(f"leg_1_{n}_foot", V(.080, .030, .010) * m, V(.086, .026, -.045) * m, .029, .032, "1c1830", .3, .02, (1.2, .8, 1))
        for j in (-1, 0, 1):
            a = V(.086 + .021 * j, .020, -.070)
            s.horn(f"leg_1_{n}_foot", [a * m, (a + V(.004 * j, .006, -.022)) * m, (a + V(.006 * j, -.014, -.036)) * m], .0085, "6a6080", "c8c0d8", sides=6)
        s.horn("head", [V(.075, .415, .0) * m, V(.105, .465, .012) * m, V(.095, .510, .040) * m], .020, "1c1830", "8a7ab8", blunt=.2)
        s.limb("root", V(.130, .215, -.03) * m, V(.158, .180, -.075) * m, .022, .017, "1c1830", .3, .02)
    s.horn("root", [V(0, .19, .150), V(0, .20, .215), V(0, .26, .265)], .030, coat, "8a7ab8", "skin", blunt=.2)
    s.dress(1300, lambda p, n: smooth(.0, .06, np.linalg.norm(p - V(0, .22, -.16), axis=1) - .115) * (p[:, 1] > .10), .052, .013, lift=.45, droop=.3, tint="241e38", tip="6a5a98", spread=.45)
    s.refine(V(0, .26, -.13), .15, 1)

    def shade(p, n, color, fur, rng):
        color = ticked(color, p, rng, 18, .14)
        color = mix(color, "5a4a86", smooth(.4, 1.0, fbm(p, rng, 9)) * .4)
        return mix(color, "8a7ab8", smooth(.05, .02, np.linalg.norm((np.abs(p) - V(.07, .335, .13)) * V(1, 1, .4), axis=1)) * .5), fur
    return s.name, s.build(shade, 118)


def dreadmaw(_):
    """A jaw like a gin trap, slung between four bowed legs. The eyes have been moved to the
    sides, to make room."""
    s = Sculpt("dreadmaw", 323)
    hide, dark = "54486a", "2a2238"
    s.bone("root", V(0, .50, .16)); s.bone("spine", V(0, .52, -.02), "root"); s.bone("neck", V(0, .52, -.12), "spine"); s.bone("head", V(0, .54, -.16), "neck"); s.bone("jaw", V(0, .44, -.10), "head")
    s.limb("root", V(0, .46, .42), V(0, .56, .14), .110, .230, hide, .4, .10)
    s.limb("spine", V(0, .56, .14), V(0, .60, -.08), .245, .270, hide, .4, .10, (1.12, 1, 1))
    s.limb("head", V(0, .640, -.14), V(0, .600, -.44), .245, .155, hide, .2, .08, (1.20, .72, 1))
    s.limb("jaw", V(0, .400, -.10), V(0, .345, -.52), .205, .150, dark, .1, .03, (1.30, .62, 1))  # The under-bite.
    _gape(s, V(0, .470, -.560), .225, .130, .300, 11, .105, .0200, gum="4a1230")
    for m in (1, -1):
        s.horn("jaw", [V(m * .165, .400, -.555), V(m * .195, .520, -.625), V(m * .165, .680, -.590)], .036, "a89cb0", "f4ecf4", sides=9)
        s.horn("head", [V(m * .190, .740, -.16), V(m * .330, .800, -.12), V(m * .400, .760, -.24)], .046, dark, "8a7a9c", rings=.3)
        for i in range(3):  # Small spare eyes.
            orb(s, "head", V(m * (.200 + .020 * i), .690 - .035 * i, -.330 + .075 * i), .0120, "ff5a3a", "ffb04a", .5)
    s.eye(V(.165, .710, -.390), .0310, "ff7a2a", (.70, .25, -.66), .3, "0c0810", .64, .34, proud=.50)
    for i, (z, reach, thick) in enumerate(((-.04, -.10, 1.15), (.30, .10, .95))):
        leg(s, i + 1, V(.200, .50, z), V(.360, .36, z + reach * .6), V(.350, .100, z + reach), V(.365, .012, z + reach - .09), (.112 * thick, .078 * thick, .064 * thick), dark, "spine" if i == 0 else "root", tip="b8acc4", fur=.4, claw=.7)
        for side, n in SIDES:
            for j in (-1, 1):
                a = V(.355 + .055 * j, .050, z + reach - .03) * V(side, 1, 1)
                s.horn(f"leg_{i + 1}_{n}_foot", [a, a + V(.010 * j, .02, -.055), a + V(.014 * j, -.036, -.098)], .026, dark, "b8acc4", sides=7)
    for i in range(9):  # Quills down the back.
        z = -.16 + .072 * i
        y = np.interp(z, (-.2, .0, .3, .45), (.80, .86, .76, .58))
        for m in ((0,) if i % 2 else (.09, -.09)):
            s.horn("spine" if z < .1 else "root", [V(m, y - .03, z), V(m * 1.3, y + .11, z + .05), V(m * 1.5, y + .19 - .010 * i, z + .15)], .024, dark, "8a7a9c", sides=7)
    at, parent = V(0, .47, .46), "root"
    pts = curve([at, V(0, .44, .62), V(0, .50, .78)], 7)
    for i in range(3):
        s.bone(f"tail_{i + 1}", pts[i * 2], parent); parent = f"tail_{i + 1}"
    tube(s, pts, np.linspace(.085, .022, 7), [f"tail_{i // 2 + 1}" for i in range(6)], hide, .3, .4)
    s.dress(1200, lambda p, n: smooth(-.24, -.10, p[:, 2]) * smooth(-.5, .1, n[:, 1]) * (p[:, 1] > .40), .105, .022, lift=.35, droop=.35, tint="241c30", tip="7a6a92", spread=.35)
    s.refine(V(0, .54, -.40), .38, 1)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = ticked(color, p, rng, 9, .16)
        color = mix(color, dark, smooth(.2, .9, n[:, 1] + .4 * noise) * .7)
        scars = smooth(.03, .01, np.abs(np.sin(p[:, 0] * 9 + p[:, 1] * 23 + 2 * noise))) * (p[:, 2] < -.05) * smooth(.2, .8, noise)
        return mix(color, "9a8aa8", scars * .7), fur
    return s.name, s.build(shade, 140)


def vesperax(_):
    """It goes on its knuckles, with a cape of dusk from wrist to hip. Where the cape falls the
    light is already going."""
    s = Sculpt("vesperax", 324)
    hide, dark = "564c70", "2a2338"
    s.bone("root", V(0, .72, .36)); s.bone("spine", V(0, .90, .10), "root"); s.bone("neck", V(0, 1.18, -.20), "spine"); s.bone("head", V(0, 1.22, -.32), "neck")
    s.limb("root", V(0, .62, .44), V(0, .80, .24), .185, .220, dark, .5, .10)
    s.limb("spine", V(0, .82, .22), V(0, 1.14, -.10), .240, .330, dark, .6, .12, (1.25, 1, .95))
    s.limb("neck", V(0, 1.14, -.10), V(0, 1.20, -.32), .260, .170, dark, .6, .12)
    skull, R = V(0, 1.180, -.440), .185
    s.ball("head", skull, R, hide, .1, .07, (1.10, .92, 1.0))
    s.limb("head", skull + V(0, -.030, -.09), skull + V(0, -.050, -.235), .125, .105, hide, 0, .05, (1.15, .80, 1))
    s.bone("jaw", skull + V(0, -.085, -.02), "head")
    s.limb("jaw", skull + V(0, -.150, -.04), skull + V(0, -.155, -.235), .115, .090, hide, 0, .02, (1.25, .62, 1))
    _gape(s, skull + V(0, -.100, -.325), .125, .075, .150, 8, .062, .0130, gum="4a1230")
    s.eye(skull + V(.092, .042, -.150), .0310, "ff9a4a", (.52, .02, -.84), .4, "0a0810", .54, .30, proud=.48)
    s.limb("head", skull + V(-.12, .100, -.140), skull + V(.12, .100, -.140), .042, .042, dark, .1, .04)
    for m in (1, -1):  # Crescent horns, forward, like a bull's.
        s.horn("head", [skull + V(m * .150, .080, .02), skull + V(m * .390, .160, .02), skull + V(m * .480, .330, -.16), skull + V(m * .360, .440, -.32)], .062, dark, "ffb87a", glow=.12, rings=.4)
        s.ear("head", skull + V(m * .165, .000, .05), skull + V(m * .330, -.050, .14), .055, .6, dark, "6a4a68", mirror=False)
    for side, n in SIDES:
        m = V(side, 1, 1)
        a, b, w = V(.360, 1.140, -.12), V(.560, .640, -.10), V(.500, .150, -.300)
        for name, at, parent in ((f"leg_1_{n}_upper", a, "spine"), (f"leg_1_{n}_lower", b, f"leg_1_{n}_upper"), (f"leg_1_{n}_foot", w, f"leg_1_{n}_lower")):
            s.bone(name, at * m, parent)
        s.ball(f"leg_1_{n}_upper", a * m, .190, dark, .6, .10)
        s.limb(f"leg_1_{n}_upper", a * m, b * m, .150, .098, dark, .5, .06); s.limb(f"leg_1_{n}_lower", b * m, w * m, .125, .092, hide, .3, .05)
        s.limb(f"leg_1_{n}_foot", w * m, (w + V(-.01, -.060, -.05)) * m, .105, .095, hide, .1, .04, (1.25, .9, 1.1))
        for j in range(4):
            q = w + V(-.095 + .062 * j, -.075, -.115)
            s.horn(f"leg_1_{n}_foot", [q * m, (q + V(0, -.03, -.05)) * m, (q + V(0, -.050, .02)) * m], .032, "4a4060", "9a8ab0", sides=7, blunt=.4)
    leg(s, 2, V(.170, .62, .42), V(.310, .46, .30), V(.290, .120, .46), V(.310, .012, .34), (.140, .095, .068), dark, "root", tip="9a8ab0", fur=.4, claw=.8)

    def fall(pos, color):  # The cape: sunset at the shoulder, then night with stars.
        t = np.clip((1.20 - pos[:, 1]) / 1.0, 0, 1)
        color = mix(color, "e8703a", smooth(.25, .0, t) * .8)
        color = mix(color, "8a3a78", smooth(.45, .2, t) * smooth(.0, .2, t) * .7)
        stars = (np.random.default_rng(3).random(len(pos)) > .93) * smooth(.4, .6, t)
        return mix(color, "e8e0ff", stars), np.maximum(stars * .9, smooth(.22, .0, t) * .25)
    lead = [V(.10, 1.40, .06), V(.52, 1.18, .02), V(.66, .66, .02), V(.58, .24, -.16)]
    trail = [V(.06, 1.02, .56), V(.36, .66, .74), V(.56, .34, .70), V(.62, .12, .36)]
    sail(s, 1, lead, trail, "2a1e48", "120e24", "spine", ribs=9, spar=.018, spar_color=dark, paint=fall, count=25, rows=15)
    s.dress(1500, lambda p, n: smooth(.95, 1.10, p[:, 1]) * smooth(-.42, -.28, p[:, 2]) * smooth(-.6, 0, n[:, 1]), .19, .034, lift=.40, droop=.4, tint="1c1628", tip="8a5a88", spread=.3)
    s.dress(700, lambda p, n: (p[:, 1] > .35) * (p[:, 1] < .95) * (np.abs(p[:, 0]) < .30), .11, .026, lift=.35, droop=.5, tint="1c1628", tip="5a4a70", spread=.3)
    s.refine(skull + V(0, -.05, -.10), .30, 1)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        color = ticked(color, p, rng, 7, .14)
        color = mix(color, "5a4a78", smooth(.5, 1.1, noise) * .4)
        q = (p - skull) / R
        return mix(color, "8a7aa0", smooth(-.2, -.6, q[:, 1]) * smooth(-.4, -.8, q[:, 2]) * .4), fur
    return s.name, s.build(shade, 145)


def eclipseon(_):
    """A giant on two legs with the sun it stood in front of still behind its shoulders."""
    s = Sculpt("eclipseon", 325)
    hide, dark, fire = "3c3650", "1a1626", "ffc46a"
    s.bone("root", V(0, 1.02, .06)); s.bone("spine", V(0, 1.30, .04), "root"); s.bone("neck", V(0, 1.72, -.12), "spine"); s.bone("head", V(0, 1.74, -.24), "neck")
    s.limb("root", V(0, .98, .06), V(0, 1.18, .04), .270, .290, hide, .3, .12, (1.15, 1, .95))
    s.limb("spine", V(0, 1.24, .04), V(0, 1.60, .02), .330, .420, hide, .3, .14, (1.30, 1, .85))
    s.limb("neck", V(0, 1.64, -.04), V(0, 1.72, -.24), .240, .190, hide, .3, .10)
    skull, R = V(0, 1.730, -.340), .200
    s.ball("head", skull, R, hide, 0, .07, (1.10, .95, 1.0))
    s.limb("head", skull + V(0, -.040, -.10), skull + V(0, -.070, -.230), .140, .125, hide, 0, .05, (1.20, .78, 1))
    s.bone("jaw", skull + V(0, -.10, -.02), "head")
    s.limb("jaw", skull + V(0, -.180, -.03), skull + V(0, -.190, -.235), .140, .115, hide, 0, .02, (1.30, .62, 1))
    _gape(s, skull + V(0, -.128, -.335), .150, .085, .170, 9, .080, .0160, gum="6a1a20")
    s.eye(skull + V(.098, .040, -.155), .0330, fire, (.50, .0, -.86), .3, "05040a", .48, .34, proud=.46)
    s.limb("head", skull + V(-.13, .110, -.150), skull + V(.13, .110, -.150), .050, .050, dark, 0, .04)
    for m in (1, -1):
        s.horn("head", [skull + V(m * .150, .110, .0), skull + V(m * .420, .180, .06), skull + V(m * .560, .420, .0), skull + V(m * .440, .700, -.10)], .076, dark, fire, glow=.22, rings=.4)
        for i in range(3):
            q = V(m * (.38 + .10 * i), 1.96 - .05 * i, .06)
            s.horn("spine", [q, q + V(m * .10, .16, .04), q + V(m * .26, .26 - .05 * i, .12)], .070, dark, "8a7a9c", rings=.3)
    for side, n in SIDES:
        m = V(side, 1, 1)
        a, b, w = V(.600, 1.700, .0), V(.850, 1.140, .04), V(.800, .660, -.280)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", w * m, f"arm_{n}_lower")
        s.ball(f"arm_{n}_upper", a * m, .240, hide, .3, .12)
        s.limb(f"arm_{n}_upper", a * m, b * m, .185, .135, hide, .3, .07); s.limb(f"arm_{n}_lower", b * m, w * m, .185, .130, dark, .1, .06)
        s.limb(f"hand_{n}", w * m, (w + V(-.02, -.14, -.08)) * m, .155, .150, dark, 0, .05, (1.15, 1, .95))
        for j in range(4):
            q = w + V(-.13 + .082 * j, -.23, -.17)
            s.horn(f"hand_{n}", [q * m, (q + V(0, -.10, -.08)) * m, (q + V(-.01, -.22, -.03)) * m], .046, dark, "a89ab8", sides=8, blunt=.10)
        s.horn(f"hand_{n}", [(w + V(-.14, -.10, -.10)) * m, (w + V(-.21, -.20, -.18)) * m, (w + V(-.18, -.30, -.20)) * m], .044, dark, "a89ab8", sides=8, blunt=.10)
    leg(s, 1, V(.200, .96, .06), V(.300, .54, -.10), V(.290, .150, .08), V(.310, .012, -.13), (.235, .170, .135), hide, "root", tip="a89ab8", fur=.2, claw=.9)
    for side, n in SIDES:
        for j in (-1, 1):
            q = V(side * (.300 + .105 * j), .070, -.02)
            s.horn(f"leg_1_{n}_foot", [q, q + V(.01 * j, .02, -.09), q + V(.015 * j, -.052, -.17)], .056, dark, "a89ab8", sides=8)
    # The disc: black, with fire all round its edge.
    s.bone("orbit_1", V(0, 1.98, .46), "spine")
    at = V(0, 2.02, .44)
    s.ball("spine", at, .640, dark, 0, .01, (1, 1, .09))
    ring = lambda r, a: at + V(np.sin(a) * r, np.cos(a) * r, 0)
    rope(s, "spine", [ring(.655, a) for a in np.linspace(0, 2 * np.pi, 49)], .026, .026, fire, "fff2c0", "glow", 7, 120, 1.0)
    for i in range(44):  # The corona streams off unevenly, as the real one does.
        a = i / 44 * 2 * np.pi
        long = .10 + .22 * abs(np.sin(a * 2.5 + .6)) * s.rng.uniform(.5, 1.0)
        d = V(np.sin(a), np.cos(a), .12)
        s.horn("spine", [ring(.65, a), ring(.65 + long * .5, a + .04) + V(0, 0, .02), ring(.65 + long, a + .10) + V(0, 0, .05)], .030, "ff9a3a", "fff0b8", "glow", flat=.35, sides=6, glow=.75)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 3)
        color = ticked(color, p, rng, 6, .14)
        disc = (p[:, 2] > .34) * (p[:, 1] > 1.35)
        cracks = smooth(.055, .015, np.abs(noise + .3 * fbm(p, rng, 8))) * (1 - disc) * smooth(.3, .9, p[:, 1])
        color = mix(color, "ff8a3a", cracks * .85)
        color = mix(color, "05040a", disc * .95)
        s.glow[:] = np.maximum(s.glow, cracks * .55)
        return color, fur * (1 - disc)
    s.grow("basalt", lambda p, n: ((p[:, 1] > 1.40) * (p[:, 2] < .30) * (p[:, 2] > -.16) * smooth(-.3, .0, n[:, 1]) + (np.abs(p[:, 0]) > .66) * (p[:, 1] < 1.2) * (p[:, 1] > .74)) * 1.0, .035, .17, "2c2638", tilt=.2, gap=.08, vary=.4)
    s.refine(skull + V(0, -.05, -.10), .34, 1); s.refine(V(0, 1.6, 0), .5, 1)
    return s.name, s.build(shade, 160)


# --- The Shadefin family ---

def _lure(s, bone, at, way, long, r, glow_color="a8f0ff"):
    path = [at, at + V(0, long * .5, -long * .1) + np.array(way) * long * .3, at + np.array(way) * long]
    rope(s, bone, path, r * .35, r * .22, INK, DUSK, "wet", 6, 20)
    orb(s, bone, path[-1], r, glow_color, "ffffff", 1.0, "glow")


def shadefin(_):
    """A skate no bigger than a plate, with a paper-thin disc of a body and a whip behind."""
    s = Sculpt("shadefin", 326)
    s.material = "slime"
    y = .40
    ink, belly = "1c1836", "8a80b8"
    s.bone("root", V(0, y, .04)); s.bone("spine", V(0, y, -.02), "root"); s.bone("neck", V(0, y, -.09), "spine"); s.bone("head", V(0, y, -.11), "neck"); s.bone("jaw", V(0, y - .02, -.14), "head")
    s.limb("root", V(0, y, .16), V(0, y + .005, .02), .026, .056, ink, 0, .04, (1.9, .50, 1)); s.limb("spine", V(0, y + .005, .02), V(0, y, -.10), .058, .054, ink, 0, .04, (2.0, .50, 1))
    s.ball("head", V(0, y + .005, -.140), .060, ink, 0, .04, (1.75, .52, 1.0))
    s.eye(V(.060, y + .034, -.160), .0220, "a8f0ff", (.60, .45, -.62), .7, "0c0a1a", .92, .0, proud=.62)
    s.groove([V(0, y - .012, -.21), V(.022, y - .016, -.205), V(.044, y - .008, -.190)], .0026, "7a5ab8")

    def edge(pos, color):
        r = np.linalg.norm((pos - V(0, y, .02)) * V(1, 0, 1), axis=1)
        dots = smooth(.55, .9, np.sin(pos[:, 0] * 95) * np.sin(pos[:, 2] * 95)) * smooth(.12, .18, r)
        return mix(color, "8fe8ff", dots * .9), dots * .7
    lead = [V(.050, y + .010, -.205), V(.170, y + .030, -.150), V(.300, y + .060, .020)]
    trail = [V(.030, y, .150), V(.110, y + .012, .165), V(.292, y + .055, .055)]
    sail(s, 1, lead, trail, "2a2350", "7a68c8", "spine", ribs=9, spar=.005, spar_color=ink, paint=edge, count=25, rows=13)
    for i in range(1, 6):
        s.bone(f"wave_{i}", V(0, y, .10 + .085 * i), "root" if i == 1 else f"wave_{i - 1}")
    pts = curve([V(0, y, .15), V(.02, y + .01, .32), V(-.02, y + .03, .50), V(.02, y + .05, .66)], 16)
    tube(s, pts, np.linspace(.024, .003, 16), [f"wave_{min(i // 3 + 1, 5)}" for i in range(15)], ink, 0, .4)
    orb(s, "wave_5", pts[-1], .0110, "a8f0ff", "ffffff", 1.0, "glow")
    for m in (1, -1):
        s.horn("head", [V(m * .046, y, -.185), V(m * .062, y + .002, -.225), V(m * .050, y - .004, -.258)], .010, ink, "7a68c8", "slime", flat=.5)
    s.refine(V(0, y, -.14), .11, 1)

    def shade(p, n, color, fur, rng):
        color = mix(color, belly, smooth(-.2, -.7, n[:, 1]) * .8)
        stars = _night(p, rng, 40)
        s.glow[:] = np.maximum(s.glow, stars * .8)
        return mix(color, "8fe8ff", stars), fur * 0
    return s.name, s.build(shade, 125)


def _veil_paint(scale, color2, light="b8f0ff"):
    def paint(pos, color):
        bands = smooth(.2, .9, np.sin(pos[:, 2] * scale + pos[:, 0] * scale * .6))
        dots = smooth(.75, .95, np.sin(pos[:, 0] * scale * 5.3) * np.sin(pos[:, 2] * scale * 4.7 + 1))
        return mix(mix(color, color2, bands * .5), light, dots), dots * .8
    return paint


def abyssveil(_):
    """It has grown out of the plate and into a gown: a slim fish hung with six wide veils."""
    s = serpent("abyssveil", 327, 1.10, .085, .16, .115, "241d44", joints=6, thick=((0, .25, .7, 1), (1.0, 1.1, .55, .10)), neck_r=.86, floats=.80, bend=.055, winds=1.0, flat=1.20, material="slime",
                snout=.055, snout_r=.070, eye=.235, iris="b8f0ff", pupil=.8, eye_at=(.66, .16, -.48), look=(.88, .10, -.44), slant=.0, open_=.92, lid="0c0a1a", cheek=.46, jaw=.70, fangs=.4)
    c, y = s.c, .80
    for pair, (z, wide, up, long, tint, tip) in enumerate(((-.10, .52, .16, .52, "3a2c78", "b8a0ff"), (.18, .44, -.16, .62, "2a4a8a", "8fe0ff"), (.50, .34, .10, .56, "4a2c78", "e0a8ff")), 1):
        lead = [V(.06, y + .02, z), V(wide * .5, y + up * .7 + .04, z + .04), V(wide, y + up, z + .26)]
        trail = [V(.05, y - .04, z + .22), V(wide * .55, y + up * .5 - .12, z + long * .9), V(wide * 1.05, y + up - .10, z + long * 1.25)]
        sail(s, pair, lead, trail, tint, tip, "spine" if pair == 1 else f"wave_{pair * 2 - 2}", ribs=8, spar=.006, spar_color=INK, paint=_veil_paint(14, "6a5ab8"), count=25, rows=13)
    crest(s, .20, .95, lambda up, left: up, lambda k: .20 * np.sin(np.pi * min(k * .9 + .1, 1)) * (1 + .15 * np.sin(k * 30)), "3a2c78", "c8b0ff", 40, .6)
    s.bone("strand_1_1", c(0, .80, -.10), "head"); s.bone("strand_1_2", c(0, 1.6, -.8), "strand_1_1")
    _lure(s, "strand_1_1", c(0, .80, -.10), V(0, .55, -.95), .190, .0200)
    for i in range(6):  # Long threads trail from the chin and tail.
        side = (1, -1)[i % 2]
        root = V(side * .03, y - .06, -.12 + .16 * (i // 2))
        path = curve([root, root + V(side * .04, -.14, .10), root + V(side * .07, -.26, .30), root + V(side * .04, -.34, .60)], 13)
        for j in range(4):
            s.bone(f"strand_{i + 2}_{j + 1}", path[j * 3], ("spine" if i < 2 else "root") if j == 0 else f"strand_{i + 2}_{j}")
        rope(s, [f"strand_{i + 2}_{j + 1}" for j in range(4)], path, .0085, .0025, "5a4aa0", "c8b0ff", "slime", 6, 40, .1)
        orb(s, f"strand_{i + 2}_4", path[-1], .0110, "a8f0ff", "ffffff", .8, "glow", detail=8)
    s.refine(s.skull, s.R * 1.7, 1)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 9)
        color = mix(color, "7a68b8", smooth(-.1, -.7, n[:, 1]) * .8)
        stars = np.maximum(_night(p, rng, 26), smooth(.03, .008, np.abs(p[:, 1] - y - .012 * np.sin(p[:, 2] * 22))) * smooth(.62, .8, np.sin(p[:, 2] * 70)) * (p[:, 2] > -.1))
        s.glow[:] = np.maximum(s.glow, stars * .8)
        return mix(mix(color, "3a3070", smooth(.3, 1.0, noise) * .5), "a8f0ff", stars), fur * 0
    return s.name, s.build(shade, 135)


def nullmourn(_):
    """A small whale that has been hollow for a long time. The ribs show, there is a light where
    the heart was, and it carries a bell under its chin."""
    s = Sculpt("nullmourn", 328)
    s.material = "slime"
    y = 1.15
    ink, pale = "221d3a", "b8b4cc"
    s.bone("root", V(0, y, .30)); s.bone("spine", V(0, y, -.05), "root"); s.bone("neck", V(0, y, -.42), "spine"); s.bone("head", V(0, y, -.52), "neck")
    tube(s, [V(0, y + .02, .62), V(0, y + .06, .34), V(0, y + .10, .02), V(0, y + .09, -.30), V(0, y + .06, -.56)], [.140, .185, .215, .250, .260], ["root", "root", "spine", "spine"], ink, 0, .5, (1.05, .80, 1))
    s.limb("head", V(0, y + .04, -.55), V(0, y + .01, -.92), .275, .185, ink, 0, .10, (1.08, .82, 1))
    skull = V(0, y + .02, -.72)
    s.bone("jaw", V(0, y - .10, -.56), "head")
    s.limb("jaw", V(0, y - .130, -.54), V(0, y - .110, -1.00), .170, .110, "3a3458", 0, .015, (1.35, .55, 1))
    line = [V(0, y - .055, -1.10), V(.12, y - .065, -1.03), V(.215, y - .045, -.86), V(.262, y + .015, -.62)]
    s.groove(line, .0060, INK)
    s.eye(V(.248, y + .075, -.66), .0360, "a8f0ff", (.92, .02, -.38), .8, "0c0a1a", .62, -.34, proud=.46)  # Lids that droop outwards.
    for side in (1, -1):  # Ribs, with nothing between them.
        for i in range(7):
            z = -.26 + .125 * i
            k = np.sin(np.pi * (i + 1.4) / 9)
            top = V(side * .13, y + .02, z)
            rope(s, "spine" if z < .14 else "root", [top, V(side * (.20 + .13 * k), y - .06 - .06 * k, z + .02), V(side * (.17 + .11 * k), y - .18 - .16 * k, z + .05), V(side * .035, y - .24 - .20 * k, z + .08)], .026, .012, pale, "e8e4f4", "horn", 8, 26)
    s.crystal("spine", V(0, y - .27, .06), V(0, 1, .1), .22, .050, "4ab8e0", "f0feff", 1.0)
    for pair, (z, wide, sweep) in enumerate(((-.36, .92, .62), (.42, .40, .34)), 1):
        lead = [V(.20, y - .02, z), V(wide * .55, y - .02, z + sweep * .30), V(wide, y - .16, z + sweep)]
        trail = [V(.17, y - .06, z + .24), V(wide * .50, y - .10, z + sweep * .75), V(wide * .96, y - .20, z + sweep * 1.18)]
        sail(s, pair, lead, trail, "2c2650", "8a80c8", "spine" if pair == 1 else "root", ribs=8, spar=.020, spar_color=ink, paint=_veil_paint(9, "4a4088"), count=23, rows=11)
    pts = curve([V(0, y + .02, .60), V(.03, y + .0, .90), V(-.03, y + .05, 1.20), V(0, y + .12, 1.48)], 19)
    for i in range(6):
        s.bone(f"wave_{i + 1}", pts[i * 3], "root" if i == 0 else f"wave_{i}")
    tube(s, pts, np.linspace(.145, .030, 19), [f"wave_{i // 3 + 1}" for i in range(18)], ink, 0, .4)
    end = pts[-1]
    lead = [end, end + V(.20, .03, .08), end + V(.44, .06, .34)]; trail = [end + V(0, .0, .12), end + V(.16, .0, .24), end + V(.40, .03, .46)]
    sail(s, 3, lead, trail, "2c2650", "8a80c8", "wave_6", ribs=7, spar=.012, spar_color=ink, count=17, rows=9)
    # The bell, on a chain of small stones.
    s.bone("strand_1_1", V(0, y - .20, -.80), "jaw"); s.bone("strand_1_2", V(0, y - .32, -.80), "strand_1_1")
    for i in range(4):
        orb(s, "strand_1_1", V(0, y - .215 - .036 * i, -.80), .0135, "8a80b0", "d8d4e8", .1, detail=8)
    for i in range(7):
        q = V(0, y - .360 - .021 * i, -.80)
        orb(s, "strand_1_2", q, .030 + .0085 * i + .010 * (i == 6), "5a5478", "a8a0c8", 0, "horn", (1, .50, 1), 11)
    orb(s, "strand_1_2", V(0, y - .515, -.80), .0220, "a8f0ff", "ffffff", 1.0, "glow")
    s.refine(skull, .40, 1)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        pleats = smooth(.55, .9, np.sin(p[:, 0] * 150)) * smooth(-.1, -.5, n[:, 1]) * (p[:, 2] < -.45)
        color = mix(color, INK, pleats * .7)
        color = mix(color, "4a4270", smooth(.3, 1.0, noise) * .5)
        color = mix(color, "8a84a8", smooth(-.1, -.8, n[:, 1]) * .6)
        stars = _night(p, rng, 18) * smooth(-.1, .3, n[:, 1])
        tears = smooth(.018, .006, np.abs(np.abs(p[:, 0]) - .262 + .10 * (p[:, 1] - y - .05))) * smooth(.025, .008, np.abs(p[:, 2] + .665 - .10 * (y + .05 - p[:, 1]))) * (p[:, 1] < y + .05) * (p[:, 1] > y - .10)
        glow = np.maximum(stars, tears)
        s.glow[:] = np.maximum(s.glow, glow * .9)
        return mix(color, "a8f0ff", glow), fur * 0
    return s.name, s.build(shade, 150)


def voidreaver(_):
    """All edge. A shark's head on a serpent's length, and fins like the blades of scythes."""
    s = serpent("voidreaver", 329, 3.40, .235, .42, .300, "16122a", joints=9, thick=((0, .18, .55, 1), (1.0, 1.18, .62, .07)), neck_r=.92, floats=1.35, bend=.065, winds=1.2, flat=1.25, material="wet",
                snout=.300, snout_r=.150, eye=.095, iris="ff4a7a", pupil=.3, eye_at=(.74, .16, -.52), look=(.90, .02, -.42), slant=.28, open_=.56, brow=1.2, lid="05040c", cheek=.46, jaw=1.0, fangs=2.6)
    c, y = s.c, 1.35
    for m in (1, -1):
        for i in range(3):  # A second and third eye behind the first.
            orb(s, "head", c(m * (.86 - .02 * i), .22 + .09 * i, -.18 + .30 * i), .0230 - .003 * i, "ff4a7a", "ffc0d8", .7, detail=9)
        for i in range(5):  # Gills, with the void behind them.
            at = c(m * (.90 + .012 * i), .10, .75 + .24 * i)
            rope(s, "neck", [at + V(0, .12, -.03), at + V(m * .022, 0, .02), at + V(0, -.14, .0)], .016, .008, "8a5aff", "e0c8ff", "glow", 6, 12, .9)
        s.horn("head", [c(m * .55, .55, .10), c(m * .90, .85, .90), c(m * .80, .95, 1.90)], .062, "1c1630", "a88aff", glow=.2, rings=.25)

    def scythe(bone, root, points, wide, m=1):
        """A curved blade: a hard back and a thin bright cutting edge in front of it."""
        q = curve([root + np.array(p) * V(m, 1, 1) for p in points], 24)
        t = np.linspace(0, 1, 24)
        inside = unit(np.cross(np.gradient(q, axis=0), np.cross(q[12] - q[0], q[-1] - q[0]))) * (wide * np.sin(np.pi * (t * .86 + .10)) ** .8)[:, None]
        rope(s, bone, q, .034, .006, "1c1630", "a88aff", "horn", 8, 40, .1, .7)
        s.membrane([bone] * 24, q, q - inside, "2c2250", "c0a0ff", "fin")
    for side, n in SIDES:
        for pair, (z, points, wide, parent) in enumerate((
                (-.30, [(0, 0, 0), (.55, .16, .02), (1.10, .08, .38), (1.32, -.22, .98)], .26, "spine"),
                (.62, [(0, 0, 0), (.36, .02, .06), (.70, -.10, .34), (.82, -.32, .76)], .17, "wave_2")), 1):
            root = V(side * .17, y, z)
            s.bone(f"sail_{n}{pair}", root, parent); s.bone(f"sail_{n}{pair}_tip", root + V(side * .6, .1, .2), f"sail_{n}{pair}")
            scythe(f"sail_{n}{pair}", root, points, wide, side)
    scythe("root", V(0, y + .24, .10), [(0, 0, -.10), (0, .42, .02), (0, .74, .34), (0, .82, .80)], .26)
    scythe("wave_3", V(0, y + .20, 1.15), [(0, 0, -.06), (0, .22, .04), (0, .38, .22), (0, .42, .46)], .14)
    end = s.line(.985)[0]
    s.bone("wave_10", end, "wave_9")
    scythe("wave_10", end, [(0, 0, -.10), (0, .34, .12), (0, .66, .38), (0, .92, .84)], .20)
    scythe("wave_10", end, [(0, 0, -.10), (0, -.20, .10), (0, -.40, .28), (0, -.52, .54)], .13)
    s.refine(s.skull, s.R * 1.7, 1)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.5)
        color = mix(color, "6a6088", smooth(-.25, -.75, n[:, 1] + .15 * noise) * .85)
        seam = smooth(.030, .010, np.abs(p[:, 1] - y - .05 * np.sin(p[:, 2] * 5) - .03 * noise)) * (p[:, 2] > -.35)
        rift = smooth(.05, .012, np.abs(fbm(p, rng, 4))) * smooth(.4, 1.0, noise)
        lit = np.maximum(seam, rift)
        color = mix(color, "b07aff", lit)
        stars = _night(p, rng, 14) * smooth(-.2, .2, n[:, 1])
        s.glow[:] = np.maximum(s.glow, np.maximum(lit * .9, stars * .7))
        return mix(color, "d8e8ff", stars), fur * 0
    return s.name, s.build(shade, 165)


FORMS = [umbraclaw, noctyrr, murklet, dreadmaw, vesperax, eclipseon, shadefin, abyssveil, nullmourn, voidreaver]
