"""Sculpts the enemies, wildlife and great guardians of the wild. None of them can be
bonded. They share body plans and bone names with the creatures, so the same animator
moves them all.

Run: python tools/build_mobs.py [names]
"""
import sys

import numpy as np

from build_creatures import antlers, ball_mask, beast, bird, build_all, fangs, humanoid, mix, ruff, ticked
from creature_sculpt import Sculpt, V, fbm, rgb, smooth, unit


def feral_boar(_):
    s = beast("feral_boar", 101, H=.60, L=.92, chest=.300, waist=.265, hips=.225, neck=.0, neck_up=-.12, neck_r=.215, head=.165, snout=.200, snout_r=.074, leg=.062, foot=.056,
              coat="3d3028", face="33281f", legs="231b16", tail=.26, tail_r=(.020, .015, .010), tail_up=(-.5, -.9, -1.1, -1.2), eye=.125, iris="a8501c", eye_at=(.66, .30, -.46), look=(.92, .10, -.40),
              slant=.34, open_=.50, brow=1.15, fur=.75, face_fur=.30, leg_fur=.30, nose="4a3630", nose_size=1.75, cheek=.46, jaw=.74, hoof=True, claw="1a1512",
              ear=(.150, .052, (.75, .85, .30), .55, "2e241d", "6b4c40"), detail=100, wide=1.02)
    c = s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = ticked(color, p, rng, 7, .16)
        color = mix(color, "15100d", smooth(.2, .9, n[:, 1] + .3 * noise) * .75)
        color = mix(color, "6b563f", smooth(.1, -.7, n[:, 1] + .2 * noise) * .55)
        mud = smooth(.36, .10, p[:, 1] + .06 * noise) * .7
        return mix(color, "594835", mud), fur * (1 - .4 * mud)
    ridge = lambda p, n: smooth(.70, .95, n[:, 1]) * smooth(.12, .03, np.abs(p[:, 0])) * (p[:, 2] < s.L * .42) * (p[:, 2] > s.skull[2] - s.R * .3)
    s.dress(1100, ridge, .19, .030, lift=1.15, droop=.05, tint="17110e", tip="7a6148", spread=.20, segments=4, roll=.4)
    s.dress(900, lambda p, n: ruff(s, 1.25)(p, n) * smooth(-.6, .2, n[:, 1]), .13, .028, lift=.45, droop=.35, tint="2a201a", tip="66523e", spread=.25)
    s.dress(160, lambda p, n: (p[:, 2] > s.tail[3][2] - .03) * (p[:, 1] < s.H * .95), .11, .020, lift=.3, droop=.8, tint="17110e", tip="4a3b2e")
    m, r = s.muzzle, s.snout_r
    for a, size in ((V(.62, -.62, .55), 1.0), (V(.66, -.18, 1.15), .60)):  # Tusks, and the shorter upper pair that whets them.
        at = m + a * r
        s.horn("jaw" if size == 1 else "head", [at - V(.012, .015, 0), at + V(.042, .018, -.020) * size, at + V(.060, .070, -.022) * size, at + V(.046, .122, .012) * size], r * .24 * size ** .5, "b79f74", "ece0c2", mirror=True, rings=.015, sides=11)
    s.horn("head", [c(.60, -.25, -.35), c(.98, -.38, -.30)], s.R * .20, "33281f", "5a4a3c", mirror=True, material="hide", blunt=.4)
    return s.name, s.build(coat, s.detail)


def razor_wolf(_):
    """The common wolf: rangy, grey, with a crest of quills."""
    return wolf("razor_wolf", 102)


def wolf(name, seed, H=.70, L=.88, chest=.198, waist=.132, neck_r=.112, head=.128, leg=.050, foot=.062, tail=.56, coat="55534f", face="67635c", legs="4a4640", tail_color="3e3c3a",
         back="1e1d1f", belly="a59b8a", muzzle="b8ad9b", mask="1b191a", iris="d8b13a", glow=.0, fur=.70, ear=.150, ears=("3a3836", "7d6a5e", "1c1a19"),
         ruff_=(1250, .150, "3a3836", "8d8678"), brush=("2c2b2b", "6f6a60"), throat=("8b8170", "c0b6a3"), quills=30, quill=(.17, "1a1a1d", "c6ccd2"), scars=3, extra=None, veins=None):
    s = beast(name, seed, H=H, L=L, chest=chest, waist=waist, hips=chest * .77, neck=.13, neck_up=.42, neck_r=neck_r, head=head, snout=head, snout_r=head * .345, leg=leg, foot=foot,
              coat=coat, face=face, legs=legs, tail=tail, tail_r=(.040, .070, .020), tail_up=(-.6, -.85, -.7, -.4), tail_color=tail_color, eye=.150, iris=iris, eye_at=(.58, .16, -.60), look=(.80, .04, -.62),
              slant=.40, open_=.48, brow=1.12, fur=fur, face_fur=.24, leg_fur=.28, nose="0f0d0d", cheek=.46, jaw=.66, claw="15120f", claw_size=1.5,
              ear=(ear, ear * .307, (.32, 1, .16), .70, ears[0], ears[1], dict(edge=ears[2])), detail=108)

    def paint(p, n, color, fur, rng):
        noise = fbm(p, rng, 7)
        color = ticked(color, p, rng, 8, .16)
        color = mix(color, back, smooth(.15, .85, n[:, 1] + .3 * noise) * .85 * (p[:, 1] > s.H * .8))
        color = mix(color, belly, smooth(.05, -.6, n[:, 1] + .2 * noise) * .75 * (p[:, 1] > s.H * .5))
        q = (p - s.skull) / s.R
        color = mix(color, muzzle, smooth(-.12, -.40, q[:, 1]) * smooth(.4, 0, q[:, 2]) * .85)
        color = mix(color, mask, smooth(.32, .10, np.abs(q[:, 0])) * smooth(-.1, .3, q[:, 1]) * smooth(.4, .0, q[:, 2]) * .8)
        # Old claw marks: pale, bare lines on the flank.
        for k in range(scars):
            line = np.abs(p[:, 1] - (s.H + .06 - k * .035) - .5 * (p[:, 2] - .10)) * (p[:, 0] > 0) + (p[:, 0] <= 0)
            scar = smooth(.008, .002, line) * smooth(.13, .08, np.abs(p[:, 2] - .10))
            color, fur = mix(color, "9a7a6e", scar), fur * (1 - scar)
        if veins:  # Light that shows through the hide where it is thin.
            seam = smooth(.10, .02, np.abs(fbm(p, rng, 9))) * smooth(.35, .75, p[:, 1] / s.H) * (p[:, 2] > s.front[2] - .02)
            color, fur = mix(color, veins, seam * .8), fur * (1 - seam * .7)
            s.glow[:] = np.maximum(s.glow, seam * .30)
        return color, fur
    s.dress(ruff_[0], ruff(s, 1.15), ruff_[1], .030, lift=.42, droop=.35, tint=ruff_[2], tip=ruff_[3], spread=.28, glow=glow)
    s.dress(560, lambda p, n: smooth(s.tail[0][2] + .02, s.tail[1][2] + .03, p[:, 2]), .125, .028, lift=.40, droop=.25, tint=brush[0], tip=brush[1], spread=.25, glow=glow)
    s.dress(420, lambda p, n: smooth(.3, -.4, n[:, 1]) * (p[:, 1] > s.H * .72) * (np.abs(p[:, 0]) < .12), .070, .024, lift=.25, droop=.6, tint=throat[0], tip=throat[1])
    # The razors: long, stiff quills in a crest that rises when it is roused.
    for i in range(quills):
        t = i / max(quills - 1, 1)
        x = s.rng.normal(0, .014)
        z = s.front[2] - .02 + t * s.L * .92
        y = s.H + np.interp(t, (0, .2, .6, 1), (s.chest * 1.10, s.chest * 1.06, s.chest * .92, s.chest * .86)) - .012
        size = quill[0] * (1 - .53 * abs(t - .22)) * s.rng.uniform(.8, 1.15)
        d = unit(V(x * 6, 1, .95))
        s.horn("spine" if t < .52 else "root", [V(x, y, z), V(x, y, z) + d * size * .55, V(x, y, z) + d * size + V(0, -size * .10, size * .16)], .0085, quill[1], quill[2], sides=6, flat=.45, glow=glow * .8)
    if extra:
        extra(s)
    fangs(s, .040 * head / .128, "e8dfc8")
    return s.name, s.build(paint, s.detail)


def alpha_wolf(_):
    """Half as heavy again as its pack, with an old male's silver cape and the marks of every
    fight that got it there."""
    return wolf("alpha_wolf", 127, H=.90, L=1.10, chest=.272, waist=.178, neck_r=.158, head=.158, leg=.066, foot=.080, tail=.66, coat="4a4644", face="8d8780", legs="3b3836", tail_color="4b4846",
                back="141315", belly="8f867a", muzzle="cfc8bd", iris="e8902a", fur=.95, ear=.158, ears=("2a2827", "6d5a50", "141213"), ruff_=(2300, .250, "4a4745", "d8d4cc"), brush=("2a2928", "b4aea5"),
                throat=("a69d90", "e2dcd0"), quills=38, quill=(.23, "17171a", "dfe4e8"), scars=6)


def frost_wolf(_):
    """Low, thickset and white, with a back of rime that never melts."""
    def rime(s):
        for i in range(46):
            t = s.rng.uniform(0, 1)
            x = s.rng.normal(0, .042)
            y = s.H + np.interp(t, (0, .5, 1), (s.chest * 1.0, s.chest * .92, s.chest * .80)) - abs(x) * .75 - .030
            z = s.front[2] + .01 + t * s.L * .86
            s.crystal("spine" if t < .52 else "root", V(x, y, z), unit(V(x * 7, 1, .55 + s.rng.uniform(-.2, .3))), s.rng.uniform(.06, .19) * (1.15 - t * .5), s.rng.uniform(.010, .021), "7fb4d6", "eefaff", glow=.18)
        for side in (1, -1):
            for k in range(5):
                s.crystal("neck", s.skull + V(side * s.R * (.92 + .1 * k), -s.R * (.10 + .20 * k), s.R * (.75 + .12 * k)), unit(V(side * .8, -.35, .9)), .075 - .006 * k, .010, "8fc2e0", "f4fcff", glow=.18)
    return wolf("frost_wolf", 128, H=.72, L=.94, chest=.228, waist=.168, neck_r=.136, head=.136, leg=.058, foot=.082, tail=.52, coat="c9d1d8", face="dfe4e8", legs="b4bfc8", tail_color="d4dbe1",
                back="8ea0b0", belly="f0f3f5", muzzle="f6f8f9", mask="7d8d9c", iris="7fd0f4", fur=1.05, ear=.112, ears=("aab6c1", "b99a94", "8796a4"), ruff_=(1900, .185, "b9c5cf", "f7fafc"), brush=("b4c0ca", "f4f8fb"),
                throat=("dfe6eb", "ffffff"), quills=0, scars=0, extra=rime)


def umbral_wolf(_):
    """Long-legged and starved-looking. Its mane goes up like smoke, and light shows
    through the seams of it."""
    def horns(s):
        for side in (1, -1):
            a = s.skull + V(side * s.R * .42, s.R * .86, s.R * .10)
            s.horn("head", [a, a + V(side * .035, .085, .060), a + V(side * .030, .135, .165), a + V(side * -.005, .150, .260)], .017, "120d1a", "8f5fe0", sides=8, rings=.05, glow=.5)
    return wolf("umbral_wolf", 129, H=.86, L=.96, chest=.190, waist=.112, neck_r=.104, head=.130, leg=.044, foot=.066, tail=.74, coat="1f1a27", face="2b2436", legs="15111b", tail_color="17121f",
                back="0b0910", belly="3a3047", muzzle="4a3d5c", mask="0a080e", iris="c58bff", glow=.18, fur=.50, ear=.185, ears=("18131f", "5a3f7c", "0b090f"), ruff_=(1500, .270, "17121f", "6a4c9e"), brush=("130f1a", "5f4590"),
                throat=("2a2236", "5a4678"), quills=22, quill=(.24, "0e0b13", "a878f0"), scars=0, extra=horns, veins="9a62f0")


def sporeling(_):
    s = Sculpt("sporeling", 103)
    stem, gill, cap = "b9a888", "d6bfa0", "7c4a2e"
    s.bone("root", V(0, .16, 0)); s.bone("spine", V(0, .22, 0), "root"); s.bone("neck", V(0, .34, 0), "spine"); s.bone("head", V(0, .38, 0), "neck")
    s.limb("root", V(0, .13, .005), V(0, .24, 0), .100, .112, stem, 0, .05)
    s.limb("spine", V(0, .24, 0), V(0, .36, -.005), .108, .086, stem, 0, .05)
    s.limb("neck", V(0, .335, 0), V(0, .345, 0), .112, .118, "cfc0a2", 0, .010, (1, .16, 1))  # A torn ring, like a skirt.
    s.limb("head", V(0, .37, -.005), V(0, .44, 0), .080, .082, stem, 0, .03)
    s.ball("head", V(0, .505, .005), .205, cap, 0, .02, (1.0, .56, 1.0))
    s.ball("head", V(.02, .575, .02), .105, cap, 0, .07, (1.0, .72, 1.0))
    s.bone("jaw", V(0, .345, -.05), "head")
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.bone(f"back_{n}_upper", V(.055, .13, 0) * m, "root"); s.bone(f"back_{n}_lower", V(.062, .075, 0) * m, f"back_{n}_upper"); s.bone(f"back_{n}_foot", V(.064, .030, 0) * m, f"back_{n}_lower")
        s.limb(f"back_{n}_upper", V(.055, .13, 0) * m, V(.062, .075, 0) * m, .046, .040, stem, 0, .03)
        s.limb(f"back_{n}_lower", V(.062, .075, 0) * m, V(.064, .035, 0) * m, .038, .036, "8f7e62", 0, .02)
        s.limb(f"back_{n}_foot", V(.064, .024, .01) * m, V(.070, .020, -.050) * m, .032, .026, "6e5f49", 0, .015, (1.1, .75, 1))
        s.bone(f"arm_{n}_upper", V(.095, .29, -.01) * m, "spine"); s.bone(f"arm_{n}_lower", V(.150, .245, -.03) * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", V(.170, .195, -.055) * m, f"arm_{n}_lower")
        s.limb(f"arm_{n}_upper", V(.090, .295, -.01) * m, V(.150, .245, -.03) * m, .026, .020, stem, 0, .03)
        s.limb(f"arm_{n}_lower", V(.150, .245, -.03) * m, V(.170, .195, -.055) * m, .020, .024, "a5936f", 0, .012)
        for k in (-1, 0, 1):
            s.limb(f"hand_{n}", V(.170, .192, -.058) * m, (V(.176, .165, -.066) + V(k * .014, 0, -k * .010)) * m, .012, .008, "8f7e62", 0, .008)
    s.eye(V(.036, .398, -.078), .0165, "2a1a10", (.35, .05, -1), 1.0, "6f5d44", .80, .0)
    s.groove(np.array([[0, .352, -.10], [.012, .351, -.10], [.026, .356, -.09]]), .0022, "3a2a1c")
    s.refine(V(0, .385, -.06), .07, 1)
    for i in range(26):  # Warts of the torn veil lie on the cap.
        a, k = s.rng.uniform(0, 2 * np.pi), np.sqrt(s.rng.uniform(.03, .85))
        at = V(np.cos(a) * .195 * k, .505 + .113 * np.sqrt(1 - k * k * .9), np.sin(a) * .195 * k)
        s.ball("head", at, s.rng.uniform(.008, .019), "d9caa8", 0, .004, (1, .55, 1))
    for x, z, h in ((.075, .055, .10), (-.085, .035, .075), (.035, .09, .065)):  # Its young grow on its back.
        a = V(x, .27, z)
        s.limb("spine", a, a + V(x * .5, h * .8, z * .3), .010, .008, stem, 0, .006)
        s.ball("spine", a + V(x * .5, h * .85, z * .3), .030, "8f5a36", 0, .003, (1, .6, 1))

    def flesh(p, n, color, fur, rng):
        noise = fbm(p, rng, 16)
        color = ticked(color, p, rng, 18, .10)
        top = (p[:, 1] > .47)
        r = np.hypot(p[:, 0], p[:, 2])
        color = mix(color, "4a2618", smooth(.10, .0, r + .02 * noise) * top * .7)
        color = mix(color, "b98a58", smooth(.165, .205, r + .012 * noise) * top * .7)
        fibre = np.sin(np.arctan2(p[:, 2], p[:, 0]) * 26 + 2 * noise) * (p[:, 1] < .42)
        color = color * (1 + .07 * fibre)[:, None]
        color = mix(color, "4c5a2c", smooth(.14, .02, p[:, 1] + .03 * noise) * .6)
        under = smooth(-.15, -.45, n[:, 1]) * smooth(.085, .105, r) * (p[:, 1] > .40)
        color = mix(color, gill, under)
        color = color * (1 - .55 * under * (.5 + .5 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 44)))[:, None]
        spots = smooth(1.35, 1.6, fbm(p, rng, 34)) * (p[:, 1] < .36) * (p[:, 1] > .20)
        s.glow[:] = np.maximum(s.glow, spots * .7)
        return mix(color, "9fe0c0", spots), fur

    def hollow(p):
        """Lifts the underside of the cap into a bowl, ribbed with gills."""
        r = np.hypot(p[:, 0], p[:, 2])
        under = smooth(.498, .470, p[:, 1]) * (p[:, 1] > .385) * smooth(.088, .110, r)
        return -under * (.046 * smooth(.200, .150, r) + .006 * (.5 + .5 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 44)))
    s.refine(V(0, .46, 0), .22, 1)
    s.material = "hide"
    return s.name, s.build(flesh, 105, hollow)


def _golem_body(s, u, k):
    rock, dark = "6b655c", "39352f"
    r = lambda v: v * k
    s.limb("spine", u(0, 1.34, .05), u(0, 1.08, .03), r(.30), r(.25), rock, 0, r(.06), (1.18, .95, .95))
    s.limb("root", u(0, 1.02, .02), u(0, .88, .02), r(.21), r(.20), dark, 0, r(.05), (1.15, 1, .95))
    s.limb("neck", u(0, 1.42, -.14), u(0, 1.46, -.20), r(.15), r(.14), dark, 0, r(.04))
    s.limb("head", u(0, 1.49, -.24), u(0, 1.44, -.34), r(.155), r(.120), rock, 0, r(.03), (1.12, .92, 1))
    s.limb("head", u(-.10, 1.575, -.335), u(.10, 1.575, -.335), r(.050), r(.050), rock, 0, r(.025))
    s.limb("head", u(0, 1.35, -.26), u(0, 1.33, -.36), r(.095), r(.075), dark, 0, r(.02), (1.2, .8, 1))
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.ball(f"arm_{n}_upper", u(.33, 1.40, .02) * m, r(.165), rock, 0, r(.03), (1, .95, 1))
        s.limb(f"arm_{n}_upper", u(.33, 1.36, 0) * m, u(.41, 1.05, .0) * m, r(.105), r(.095), dark, 0, r(.03))
        s.limb(f"arm_{n}_lower", u(.42, 1.02, -.01) * m, u(.43, .64, -.07) * m, r(.125), r(.175), rock, 0, r(.03))
        s.ball(f"hand_{n}", u(.43, .52, -.09) * m, r(.165), rock, 0, r(.03), (.95, .9, 1.05))
        for f in (-.09, 0, .09):
            s.limb(f"hand_{n}", u(.42, .46, -.13 + f) * m, u(.38, .36, -.15 + f) * m, r(.052), r(.040), dark, 0, r(.015))
        s.limb(f"back_{n}_upper", u(.14, .90, .01) * m, u(.18, .50, -.04) * m, r(.15), r(.12), dark, 0, r(.04))
        s.limb(f"back_{n}_lower", u(.18, .48, -.04) * m, u(.18, .14, .02) * m, r(.14), r(.165), rock, 0, r(.03))
        s.limb(f"back_{n}_foot", u(.18, .08, .04) * m, u(.19, .07, -.15) * m, r(.135), r(.115), rock, 0, r(.03), (1.1, .62, 1))
    s.eye(u(.066, 1.490, -.425), r(.030), "ffb648", (.3, -.05, -1), 1.0, "1c1714", .50, .25)
    everywhere = lambda p, n: np.ones(len(p)) * (np.min([np.linalg.norm(p - at, axis=1) for at, _ in s.eyes], 0) > r(.055))
    s.grow("stone", everywhere, r(.050), r(.170), "77706a", tilt=.20, gap=.085, vary=.45)
    # Ore stands out of its shoulders and back, where nothing has worn it down.
    for i in range(26):
        a, h = s.rng.uniform(-1.9, 1.9), s.rng.uniform(1.12, 1.55)
        at = u(np.sin(a) * .30, h, .06 + np.cos(a) * .24)
        s.crystal("spine", at, V(np.sin(a) * .8, .75, np.cos(a) * .7) + s.rng.normal(0, .2, 3), r(s.rng.uniform(.10, .26)), r(s.rng.uniform(.018, .034)), "a4561c", "ffc46a", .45)
    for i in range(9):  # What moves it shows between the slabs.
        a = s.rng.uniform(-1.0, 1.0)
        at = u(np.sin(a) * .24, s.rng.uniform(1.05, 1.35), .03 - np.cos(a) * .235)
        s.horn("spine", [at, at + u(s.rng.normal(0, .05), .05, -.012), at + u(s.rng.normal(0, .05), .12, -.004)], r(.014), "ff8a28", "ffd890", "glow", sides=5)

    def weathered(p, n, c, f, rng):
        noise = fbm(p / k, rng, 6)
        c = ticked(c, p, rng, 6, .20)
        return mix(c, "57602f", smooth(.55, 1.1, n[:, 1] + .4 * noise) * .7), f * 0
    s.material = "stone"
    return s.build(weathered, 128)


def rock_golemlet(_):
    return humanoid("rock_golemlet", 104, .78, _golem_body)


def void_wraith(_):
    s = Sculpt("void_wraith", 105)
    dark, deep = "17131f", "0c0912"
    s.bone("root", V(0, 1.02, 0)); s.bone("spine", V(0, 1.22, 0), "root"); s.bone("neck", V(0, 1.62, -.06), "spine"); s.bone("head", V(0, 1.74, -.10), "neck")
    s.limb("spine", V(0, 1.52, .0), V(0, 1.16, .02), .165, .095, dark, .3, .08, (1.25, 1, .78), comb=(0, -1, .1))
    s.limb("root", V(0, 1.14, .02), V(0, .72, .08), .092, .060, dark, .3, .08, comb=(0, -1, .2))
    s.limb("neck", V(0, 1.58, -.03), V(0, 1.72, -.10), .070, .060, deep, .2, .05)
    # A long, eyeless-looking skull under a cowl of shadow.
    s.ball("head", V(0, 1.82, -.12), .098, dark, .1, .04, (.84, 1.02, 1.10))
    s.limb("head", V(0, 1.79, -.18), V(0, 1.71, -.235), .062, .036, "2a2434", 0, .04, (.9, 1, 1))
    s.limb("head", V(.022, 1.87, -.185), V(.075, 1.862, -.140), .020, .018, "2a2434", 0, .02, mirror=True)
    s.limb("head", V(0, 1.90, .02), V(0, 1.72, .06), .118, .112, deep, .2, .02, (.95, 1.1, .85))
    s.limb("head", V(.095, 1.86, -.06), V(.090, 1.66, -.055), .034, .026, deep, .2, .03, mirror=True)
    s.bone("jaw", V(0, 1.735, -.15), "head")
    s.limb("jaw", V(0, 1.72, -.15), V(0, 1.665, -.200), .034, .022, "2a2434", 0, .012)
    for i in range(7):
        x = (i - 3) * .0085
        s.horn("head", [V(x, 1.708, -.254 + abs(x) * 1.2), V(x, 1.685, -.256 + abs(x) * 1.2)], .0038, "b7adc4", "e9e2f2", sides=5)
        s.horn("jaw", [V(x * .9, 1.672, -.220 + abs(x) * 1.2), V(x * .9, 1.694, -.230 + abs(x) * 1.2)], .0034, "b7adc4", "e9e2f2", sides=5)
    s.eye(V(.040, 1.832, -.205), .0170, "c07bff", (.35, -.05, -1), .3, "050308", .52, .35)
    s.refine(V(0, 1.79, -.17), .15, 1)
    for i, (x, h, z) in enumerate(((.045, .20, .05), (.085, .15, .09), (.0, .24, .08))):  # A crown of splinters.
        s.horn("head", [V(x, 1.90, -.02), V(x * 1.5, 1.93 + h * .55, z * .5), V(x * 1.7, 1.92 + h, z * 1.6)], .016, "201a2c", "7b4fc0", mirror=x > 0, glow=.35, sides=7)
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        a, b, c_ = V(.215, 1.52, .0), V(.330, 1.20, .05), V(.365, .86, -.08)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", c_ * m, f"arm_{n}_lower")
        s.limb("spine", V(.10, 1.55, 0) * m, a * m, .085, .066, dark, .3, .06, comb=(side, -1, 0))
        s.limb(f"arm_{n}_upper", a * m, b * m, .054, .034, dark, .3, .03)
        s.limb(f"arm_{n}_lower", b * m, c_ * m, .034, .022, "221c2e", .1, .02)
        for f in range(4):  # Fingers twice too long.
            k = f - 1.5
            p0 = c_ + V(k * .012, -.02, k * .014)
            p1, p2 = p0 + V(.008 + k * .010, -.095, -.050 + k * .006), p0 + V(.002 + k * .016, -.175, -.105 + k * .010)
            s.limb(f"hand_{n}", p0 * m, p1 * m, .013, .009, "221c2e", 0, .008)
            s.horn(f"hand_{n}", [p1 * m, (p1 + p2) / 2 * m + V(0, .008, 0), p2 * m, (p2 + V(0, -.055, .010)) * m], .0095, "221c2e", "8a63c8", sides=6, glow=.2)
    for i in range(11):  # A mantle in long, torn strips.
        a = np.interp(i, (0, 10), (-1.9, 1.9))
        d = V(np.sin(a), 0, np.cos(a))
        top = V(0, 1.60 - .10 * abs(np.sin(a)), .02) + d * V(.20, 0, .10)
        q = [top, top + d * .10 + V(0, -.32, .02), top + d * .12 + V(0, -.72 - s.rng.uniform(0, .2), .07)]
        for k in range(2):
            s.limb("spine" if k == 0 else "root", q[k], q[k + 1], .052 - .012 * k, .034 - .018 * k, deep, .3, .035, comb=(0, -1, .1))
    for i in range(4):  # Below the waist there is only smoke, hung on the tail bones.
        s.bone(f"tail_{i + 1}", V(0, .78 - i * .17, .07 + i * .035), "root" if i == 0 else f"tail_{i}")
    for i in range(13):
        a = i / 13 * 2 * np.pi
        p = V(np.cos(a) * .075, .84, .07 + np.sin(a) * .060)
        for k in range(4):
            q = p + V(np.cos(a) * .022, -s.rng.uniform(.13, .20), np.sin(a) * .020 + .030)
            s.limb(f"tail_{k + 1}", p, q, .034 * (1 - .22 * k), .034 * (.78 - .22 * k), deep, .3, .03, comb=(0, -1, .2))
            p = q
    low = lambda p, n: smooth(1.25, 1.0, p[:, 1])
    s.dress(46, low, .50, .10, lift=.16, droop=.8, tint="0e0a16", tip="33285a", spread=.25, segments=5, sway=2.4)
    s.dress(34, lambda p, n: smooth(1.38, 1.50, p[:, 1]) * (p[:, 1] < 1.62) * (np.abs(p[:, 0]) < .27) * smooth(-.5, .3, n[:, 2] + np.abs(n[:, 0])), .50, .080, lift=.18, droop=.95, tint="120d1c", tip="3a2a5e", spread=.22, segments=6, sway=2.0)
    s.dress(26, lambda p, n: smooth(1.72, 1.82, p[:, 1]) * smooth(.0, .07, p[:, 2]), .42, .060, lift=.25, droop=.6, tint="100b18", tip="5b3f96", spread=.2, segments=5, sway=2.2)
    s.dress(20, lambda p, n: (np.abs(p[:, 0]) > .24) * (p[:, 1] > 1.10), .30, .050, lift=.15, droop=1.0, tint="120d1c", tip="33285a", spread=.3, segments=5, sway=2.2)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 8)
        color = mix(ticked(color, p, rng, 9, .15), "3b2a63", smooth(.3, 1.2, noise) * .6)
        core = smooth(.12, .02, np.linalg.norm((p - V(0, 1.42, -.12)) * V(1, .7, 1), axis=1) + .03 * noise)
        s.glow[:] = np.maximum(s.glow, core * .6)
        return mix(color, "9a62ff", core), fur
    s.material = "veil"
    return s.name, s.build(shade, 120)


def _jagged(rng, a, b, bends, wander):
    """A lightning-like path from a to b."""
    t = np.linspace(0, 1, bends + 2)[:, None]
    line = a + (b - a) * t
    line[1:-1] += rng.normal(0, wander, (bends, 3))
    return line


def storm_elemental(_):
    s = Sculpt("storm_elemental", 106)
    cloud, slate = "2f3644", "3b4252"
    s.bone("root", V(0, 1.15, 0)); s.bone("spine", V(0, 1.45, 0), "root"); s.bone("neck", V(0, 2.02, -.05), "spine"); s.bone("head", V(0, 2.12, -.08), "neck")
    rng = s.rng
    for i in range(58):  # A thunderhead with shoulders.
        a, h = rng.uniform(0, 2 * np.pi), rng.uniform(0, 1)
        wide = np.interp(h, (0, .35, .75, 1), (.10, .20, .40, .26))
        s.ball("spine" if h > .3 else "root", V(np.cos(a) * wide, 1.0 + h * .98, np.sin(a) * wide * .62), rng.uniform(.085, .19) * (.6 + .5 * h), cloud, 0, .022)
    s.limb("spine", V(0, 1.90, 0), V(0, 1.30, .02), .30, .16, cloud, 0, .1, (1.2, 1, .8))
    for i in range(4):  # It narrows into a funnel.
        parent = "root" if i == 0 else f"tail_{i}"
        at = V(.05 * np.sin(i * 1.7), 1.0 - i * .22, .05 * np.cos(i * 1.7))
        s.bone(f"tail_{i + 1}", at, parent)
        s.limb(f"tail_{i + 1}", at, at + V(.03 * np.sin(i * 1.7 + 1), -.24, .03), .165 - i * .037, .125 - i * .034, cloud, 0, .05)
    s.limb("head", V(0, 2.20, -.10), V(0, 2.10, -.19), .130, .092, slate, 0, .05, (1, 1, 1.05))
    s.limb("head", V(-.075, 2.255, -.185), V(.075, 2.255, -.185), .034, .034, slate, 0, .03)
    s.bone("jaw", V(0, 2.06, -.12), "head")
    s.limb("jaw", V(0, 2.045, -.13), V(0, 2.02, -.205), .070, .048, slate, 0, .02)
    s.eye(V(.048, 2.195, -.245), .0220, "bfeaff", (.35, -.05, -1), .6, "0c1018", .50, .35)
    s.refine(V(0, 2.15, -.16), .18, 1)
    for x, y, z, r in ((.07, .34, .10, .030), (.16, .22, .13, .024)):
        s.horn("head", [V(x, 2.28, -.06), V(x * 2.0, 2.32 + y * .5, z * .3), V(x * 1.9, 2.28 + y, z * 1.6)], r, "262c38", "9ad8ff", mirror=True, glow=.45, sides=7, rings=.03)
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        a, b, c_ = V(.46, 1.86, 0), V(.62, 1.46, .02), V(.66, 1.04, -.12)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", c_ * m, f"arm_{n}_lower")
        s.ball(f"arm_{n}_upper", a * m, .150, cloud, 0, .03, (1.05, .95, .95))
        for j in range(16):
            t = rng.uniform(0, 1)
            q = (a + (b - a) * t * 2 if t < .5 else b + (c_ - b) * (t * 2 - 1)) + rng.normal(0, .055, 3)
            s.ball(f"arm_{n}_{'upper' if t < .5 else 'lower'}", q * m, rng.uniform(.060, .115), cloud, 0, .022)
        s.limb(f"arm_{n}_upper", a * m, b * m, .115, .080, cloud, 0, .06)
        s.limb(f"arm_{n}_lower", b * m, c_ * m, .085, .125, cloud, 0, .05)
        s.ball(f"hand_{n}", (c_ + V(0, -.10, -.02)) * m, .115, slate, 0, .04)
        for f in (-1, 0, 1):
            p = c_ + V(f * .035, -.17, -.03 + f * .03)
            s.horn(f"hand_{n}", [p * m, (p + V(f * .02, -.11, -.04)) * m, (p + V(f * .01, -.20, -.11)) * m], .030, "262c38", "9ad8ff", glow=.4, sides=7)
        for j in range(4):  # Broken plates of storm-glass turn around each forearm.
            q = b + (c_ - b) * (j + .5) / 4 + V(np.cos(j * 2.1) * .13, 0, np.sin(j * 2.1) * .13)
            s.crystal(f"arm_{n}_lower", (q - V(0, .06, 0)) * m, V(np.cos(j * 2.1) * .25, 1, np.sin(j * 2.1) * .25), .20, .030, "3f6f9c", "d4f2ff", .5)
        for j in range(5):
            start = V(.20, rng.uniform(1.45, 1.90), -.20) * m
            s.horn("spine", _jagged(rng, start, start + V(rng.uniform(-.05, .30), rng.uniform(-.35, .05), rng.uniform(-.12, .05)) * m, 1, .05), .010, "9fdcff", "ffffff", "glow", sides=5)
    for i in range(13):  # Shards hang in a ring, drawn by the charge.
        a = i / 13 * 2 * np.pi + rng.normal(0, .08)
        at = V(np.cos(a) * .62, 1.42 + .16 * np.sin(a * 2 + 1), np.sin(a) * .56)
        s.crystal("spine", at, V(np.cos(a) * .5, 1, np.sin(a) * .5) + rng.normal(0, .3, 3), rng.uniform(.12, .26), rng.uniform(.018, .036), "35608c", "c8ecff", .5)
    core = V(0, 1.66, -.27)
    for i in range(9):
        d = rng.normal(0, 1, 3) * V(1, 1, .35); d[2] = -abs(d[2])
        s.horn("spine", _jagged(rng, core, core + unit(d) * rng.uniform(.12, .30), 1, .025), .013, "bfe9ff", "ffffff", "glow", sides=5)

    def sky(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        color = mix(ticked(color, p, rng, 5, .16), "76839a", smooth(.2, 1.0, n[:, 1] + .5 * noise) * .6)
        lit = smooth(.34, .05, np.linalg.norm(p - core, axis=1) + .07 * noise)
        veins = smooth(.05, .0, np.abs(fbm(p, rng, 9))) * smooth(-.2, .5, noise)
        s.glow[:] = np.maximum(s.glow, np.clip(lit * .55 + veins * .45, 0, 1))
        return mix(color, "a8ddff", np.clip(lit * .8 + veins * .7, 0, 1)), fur * 0
    s.material = "veil"
    return s.name, s.build(sky, 120)


def ember_wasp(_):
    s = Sculpt("ember_wasp", 107)
    black, amber = "1d1613", "b8651c"
    s.bone("root", V(0, .52, 0)); s.bone("spine", V(0, .54, -.05), "root"); s.bone("neck", V(0, .55, -.13), "spine"); s.bone("head", V(0, .55, -.155), "neck")
    s.ball("spine", V(0, .545, -.05), .080, black, .5, .02, (.92, .92, 1.15))
    s.limb("root", V(0, .535, .035), V(0, .525, .065), .018, .022, black, 0, .012)
    s.ball("head", V(0, .545, -.180), .058, black, .15, .012, (1.12, .95, .78))
    s.eye(V(.045, .555, -.200), .0300, "7a2c10", (.75, .15, -.65), 1.0, "120c0a", 1.0, 0)
    s.bone("jaw", V(0, .515, -.21), "head")
    for side in (1, -1):
        s.horn("jaw", [V(side * .022, .510, -.205), V(side * .034, .490, -.235), V(side * .008, .478, -.250)], .010, "3a2015", "c98a40", sides=7)
        s.horn("head", [V(side * .018, .585, -.215), V(side * .045, .640, -.260), V(side * .075, .625, -.330)], .0055, "2a1a12", "6b3a18", sides=6)
    at, parent = V(0, .525, .070), "root"
    s.tail = [at]
    for i in range(4):  # The abdomen, in rings, with fire showing between them.
        s.bone(f"tail_{i + 1}", at, parent); parent = f"tail_{i + 1}"
        step = V(0, -.022 - i * .020, .070 - i * .012)
        r0, r1 = (.040, .070, .066, .046)[i], (.070, .068, .050, .018)[i]
        s.limb(parent, at, at + step, r0, r1, amber if i % 2 else black, .12, .006)
        at = at + step
        s.tail.append(at)
    s.horn("tail_4", [at - V(0, 0, .01), at + V(0, -.030, .028), at + V(0, -.085, .030)], .014, "3a1c0e", "ff9a3c", glow=.6, sides=8)
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        for i, (z, out, back) in enumerate(((-.085, .115, -.055), (-.045, .135, .020), (-.005, .125, .100))):
            a = V(.045, .500, z); b = a + V(out * .62, .018, back * .45); d = b + V(out * .30, -.105, back * .45); e = d + V(.018, -.080, back * .45)
            for p, q, r0, r1 in ((a, b, .012, .010), (b, d, .010, .006), (d, e, .006, .003)):
                s.limb("spine", p * m, q * m, r0, r1, "3a2015", 0, .004)
        for i, (long, turn) in enumerate(((.33, .10), (.22, .34))):  # Two pairs of glassy wings.
            name = s.bone(f"buzz_{n}{i + 1}", V(.030, .615, -.065 + i * .050) * m, "spine")
            t = np.linspace(0, 1, 9)
            lead = V(.030, .615, -.065 + i * .05) + np.outer(t * long, unit(V(1, .10, turn + .02)))
            trail = lead + np.stack([t * 0, -t * .010, .105 * np.sin(t ** .8 * np.pi * .93) + .006], 1)
            s.membrane([name] * 9, lead * m, trail * m, "6b3a1a", "e0a25c")
            s.horn(name, [lead[0] * m, lead[4] * m + V(0, .004, 0), lead[8] * m], .0055, "2a1a12", "7a4a22", sides=5)

    def shell(p, n, color, fur, rng):
        color = ticked(color, p, rng, 22, .10)
        along = p[:, 2]
        seam = smooth(.0085, .002, np.min([np.abs(along - q[2]) for q in s.tail[1:4]], 0)) * (along > .09)
        s.glow[:] = np.maximum(s.glow, seam * .9)
        return mix(color, "ff8a2a", seam), fur
    s.dress(520, ball_mask(V(0, .56, -.05), .085, .11), .032, .010, lift=.7, droop=.1, tint="5a3216", tip="c98238", spread=.5, segments=3)
    s.material = "wet"
    return s.name, s.build(shell, 130)


def mire_ooze(_):
    s = Sculpt("mire_ooze", 108)
    s.bone("root", V(0, .22, 0)); s.bone("spine", V(0, .30, -.02), "root"); s.bone("neck", V(0, .44, -.08), "spine"); s.bone("head", V(0, .50, -.10), "neck"); s.bone("jaw", V(0, .36, -.26), "head")
    mud, gloss = "3a3a20", "55562a"
    rng = s.rng
    s.ball("root", V(0, .16, .04), .42, mud, 0, .12, (1.05, .48, 1.10))
    s.ball("spine", V(0, .30, -.02), .30, gloss, 0, .16, (1, .85, 1))
    s.limb("head", V(0, .44, -.08), V(0, .50, -.14), .200, .155, gloss, 0, .12)
    for i in range(16):  # It is always running, and never runs out.
        a = i / 16 * 2 * np.pi + rng.normal(0, .12)
        d = V(np.cos(a), 0, np.sin(a))
        reach = rng.uniform(.42, .60)
        bone = "root" if i % 4 else s.bone(f"tail_{i // 4 + 1}", d * .32 + V(0, .10, .03), "root")
        s.limb(bone, d * .28 + V(0, .13, .03), d * reach + V(0, .035, .03), .10, rng.uniform(.040, .075), mud, 0, .09, (1, .8, 1))
    s.cut(V(-.095, .385, -.30), V(.095, .385, -.30), .040, .040, "161b0c", .03, (1, .75, 1.3))
    s.eye(V(.085, .565, -.235), .034, "d8c24a", (.35, .10, -1), .5, "2a3216", .72, .1)
    s.refine(V(0, .48, -.22), .22, 1)
    for i in range(20):
        a, k = rng.uniform(0, 2 * np.pi), rng.uniform(.1, 1)
        s.ball("spine" if k < .5 else "root", V(np.cos(a) * .32 * k ** .5, .30 - .15 * k + .10 * (1 - k), .02 + np.sin(a) * .32 * k ** .5) + V(0, .10, 0), rng.uniform(.020, .050), "6e7d34", 0, .02)
    for i in range(9):  # What it has rolled over stays in it: bones, sticks and reeds.
        a = rng.uniform(.6, 5.6)
        at = V(np.sin(a) * .24, rng.uniform(.26, .42), .02 - np.cos(a) * .24)
        d = unit(V(np.sin(a), rng.uniform(.3, 1.3), -np.cos(a)) + rng.normal(0, .3, 3))
        size = rng.uniform(.12, .24)
        s.horn("spine", [at - d * .05, at + d * size * .5 + V(0, .01, 0), at + d * size], .013, *(("b8aa88", "d8ccac") if i % 3 == 0 else ("4a3826", "6b5338")), "horn" if i % 3 == 0 else "bark", sides=7, blunt=.5)

    def slime(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = mix(ticked(color, p, rng, 7, .15), "1d2612", smooth(.24, .06, p[:, 1] + .05 * noise) * .8)
        return mix(color, "9aa445", smooth(.9, 1.5, fbm(p, rng, 13)) * .6), fur * 0
    s.material = "slime"
    return s.name, s.build(slime, 110)


# --- Wildlife ---

def _deer_coat(s, main_dark, pale, spots):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = ticked(color, p, rng, 8, .08)
        color = mix(color, main_dark, smooth(.5, .95, n[:, 1] + .2 * noise) * .55 * (p[:, 1] > s.H * .8))
        color = mix(color, pale, smooth(-.15, -.7, n[:, 1] + .15 * noise) * .85 * (p[:, 1] > s.H * .55))
        color = mix(color, pale, smooth(s.rear[2] + .02, s.rear[2] + .08, p[:, 2]) * (np.abs(p[:, 0]) < .10) * .9)
        q = (p - s.skull) / s.R
        color = mix(color, pale, smooth(-.18, -.42, q[:, 1]) * smooth(.3, 0, q[:, 2]) * .8)
        if spots:
            dots = smooth(1.15, 1.35, fbm(p, rng, 17)) * smooth(-.2, .3, n[:, 1]) * (p[:, 1] > s.H * .92) * (p[:, 2] > s.front[2])
            color = mix(color, pale, dots * .8)
        return color, fur
    return coat


def _deer(name, seed, scale, coat_c, dark, pale, with_antlers, spots):
    k = scale
    s = beast(name, seed, H=.80 * k, L=.86 * k, chest=.185 * k, waist=.165 * k, hips=.165 * k, neck=.28 * k, neck_up=1.25, neck_r=.070 * k, head=.098 * k, snout=.105 * k, snout_r=.036 * k, leg=.040 * k, foot=.038 * k,
              coat=coat_c, face=coat_c, legs=dark, tail=.17 * k, tail_r=(.022 * k, .030 * k, .012 * k), tail_up=(-.6, -.9, -1.0, -1.1), tail_color=pale, eye=.225, iris="2e1c10", eye_at=(.66, .16, -.42), look=(.96, .06, -.28),
              slant=.02, open_=.74, fur=.35, face_fur=.14, leg_fur=.10, nose="14100e", cheek=.40, jaw=.66, hoof=True, claw="1a1512", upright=1.35,
              ear=(.185 * k, .046 * k, (1.0, .55, .25), .80, coat_c, "c0a48e", dict(blunt=.3)), detail=112)
    if with_antlers:
        s.head_r = s.R
        antlers(s, .30 * k, "6a5138", "cdbb98", .85)
        s.dress(520, ruff(s, .9), .085 * k, .024 * k, lift=.25, droop=.6, tint=dark, tip=coat_c, spread=.2)
    return s.name, s.build(_deer_coat(s, dark, pale, spots), s.detail)


def red_deer(_):
    return _deer("red_deer", 120, 1.18, "8a6442", "543c28", "d2be9c", True, False)


def fallow_doe(_):
    return _deer("fallow_doe", 121, .92, "9a6a40", "5e4028", "e0d0b0", False, True)


def _hare(name, seed, coat_c, dark, pale):
    s = beast(name, seed, H=.150, L=.235, chest=.064, waist=.068, hips=.078, neck=.012, neck_up=.95, neck_r=.044, head=.052, snout=.018, snout_r=.021, leg=.019, foot=.024,
              coat=coat_c, face=coat_c, legs=coat_c, tail=.05, tail_r=(.018, .024, .014), tail_up=(.6, .8, .8, .8), tail_color=pale, eye=.260, iris="5a3416", eye_at=(.72, .14, -.34), look=(.98, .08, -.18),
              slant=0, open_=.78, fur=.75, face_fur=.26, leg_fur=.35, nose="6b4a44", nose_size=.7, cheek=.52, claw="2a2320", claw_size=.7,
              ear=(.135, .021, (.18, 1, .30), .95, dark, "b89484", dict(blunt=.5, edge="1c1613")), detail=92)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 18)
        color = ticked(color, p, rng, 26, .18)
        color = mix(color, dark, smooth(.35, .95, n[:, 1] + .3 * noise) * .55)
        color = mix(color, pale, smooth(-.15, -.6, n[:, 1] + .15 * noise) * .9)
        return color, fur
    s.dress(40, lambda p, n: smooth(s.muzzle[2] + .012, s.muzzle[2] - .010, p[:, 2]) * (np.abs(n[:, 0]) > .5), .055, .003, lift=.7, droop=.2, tint="d8ccb8", tip="ffffff", spread=.4)
    return s.name, s.build(coat, s.detail)


def brown_hare(_):
    return _hare("brown_hare", 122, "86684a", "4a3826", "d8c8ac")


def snow_hare(_):
    return _hare("snow_hare", 123, "cfd3d4", "8f999f", "f2f4f4")


def pond_turtle(_):
    s = beast("pond_turtle", 124, H=.105, L=.250, chest=.080, waist=.092, hips=.080, neck=.045, neck_up=.15, neck_r=.030, head=.036, snout=.006, snout_r=.021, leg=.026, foot=.030,
              coat="4a4a2c", face="5a5a34", legs="42442a", tail=.09, tail_r=(.016, .010, .004), tail_up=(-.3, -.3, -.2, 0), eye=.25, iris="b08a2a", eye_at=(.68, .24, -.46), look=(.92, .16, -.38),
              slant=0, open_=.62, lid="2c2c1a", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.42, claw="2a2618", toes=4, material="hide", wide=1.35, detail=112)
    s.ball("spine", V(0, .148, .010), .170, "5a4a2a", 0, .006, (.92, .50, 1.12))
    s.limb("spine", V(0, .085, -.09), V(0, .085, .11), .105, .105, "b8a05c", 0, .012, (1.20, .36, 1))

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 26, .14)
        shell = (p[:, 1] > .128) * (np.hypot(p[:, 0] / .16, (p[:, 2] - .01) / .19) < 1.04)
        lines = smooth(.55, .85, np.sin(p[:, 1] * 260 + 6 * p[:, 2])) * (p[:, 2] < -.12)
        color = mix(color, "c9b44a", lines * .75)
        return np.where(shell[:, None], mix(color, "2c2414", smooth(.3, 1.1, fbm(p, rng, 22)) * .6), color), fur
    shell = lambda p, n: ((p[:, 1] > .142) * (np.hypot(p[:, 0] / .158, (p[:, 2] - .01) / .188) < .99)).astype(float)
    s.grow("hide", shell, .0075, .058, "5e4b28", tilt=.06, gap=.05, vary=.2)
    s.refine(V(0, .17, .01), .20, 1)
    return s.name, s.build(skin, s.detail)


def crow(_):
    return bird("crow", 125, .235, .066, .035, .046, .062, .40, .0080, .17, "17181d", "202127", "0c0d10", "2c3440", "22242c", "2a1c12", 0, .0110, .036, hook=.12)


def heath_grouse(_):
    return bird("heath_grouse", 126, .215, .092, .030, .042, .026, .32, .0110, .13, "7a4a2e", "b39a78", "3c2518", "a06a40", "d8c4a0", "3a2412", 0, .0100, .040, hook=.30)


ALL = [feral_boar, razor_wolf, alpha_wolf, frost_wolf, umbral_wolf, sporeling, rock_golemlet, void_wraith, storm_elemental, ember_wasp, mire_ooze,
       red_deer, fallow_doe, brown_hare, snow_hare, pond_turtle, crow, heath_grouse]


def run(name):
    return globals()[name](0)


if __name__ == "__main__":
    build_all(run, sys.argv[1:] or [f.__name__ for f in ALL])
