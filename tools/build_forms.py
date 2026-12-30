"""Sculpts the later-added forms of the creature families, element by element.

Run: python tools/build_forms.py [names]
"""
import sys

import numpy as np

from build_creatures import antlers, ball_mask, beast, build_all, mix, ruff, ticked
from creature_sculpt import V, fbm, smooth, unit


# --- Verdant ---

def mossback(_):
    s = beast("mossback", 200, H=.72, L=1.00, chest=.400, waist=.420, hips=.380, neck=.04, neck_up=.22, neck_r=.270, head=.225, snout=.100, snout_r=.098, leg=.120, foot=.118,
              coat="4a5228", face="6e5d3e", legs="44352a", tail=.34, tail_r=(.09, .08, .03), tail_up=(-.1, -.3, -.5, -.6), tail_color="50602a", eye=.150, iris="6a4418", eye_at=(.60, .12, -.58), look=(.80, .04, -.58),
              slant=-.04, open_=.60, brow=1.1, fur=.42, face_fur=.14, leg_fur=.10, tail_fur=.6, wide=1.10, cheek=.56, nose="241a14", nose_size=1.1, claw="6a5a44", claw_size=1.0, detail=86)
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        color = ticked(color, p, rng, 5, .16)
        q = (p - s.skull) / R
        color = mix(color, "8d7a54", smooth(-.15, -.7, n[:, 1] + .2 * noise) * .75)
        moss = smooth(-.10, .45, n[:, 1] + .35 * noise) * smooth(-.6, -.1, q[:, 2] + .3 * q[:, 1])
        color = mix(color, "3a521c", moss * .9)
        color = mix(color, "889c44", smooth(.7, 1.3, fbm(p, rng, 10)) * moss * .8)
        return color, fur * (.35 + .9 * moss)
    legs = lambda p, n: smooth(s.H * .62, s.H * .48, p[:, 1] + .03 * np.sin(p[:, 0] * 30)) * (p[:, 1] > .03)
    brow = lambda p, n: ball_mask(c(0, .66, -.45), .10, .19)(p, n)
    flank = lambda p, n: smooth(.55, .25, np.abs(n[:, 1] - .15)) * smooth(s.front[2] - .1, s.front[2] + .2, p[:, 2]) * (p[:, 1] > s.H * .85) * smooth(.20, .32, np.abs(p[:, 0]))
    s.grow("bark", lambda p, n: np.maximum(np.maximum(legs(p, n), brow(p, n)), flank(p, n)), .020, .110, "5f4a32", tilt=.14, gap=.09)
    back = lambda p, n: smooth(.35, .85, n[:, 1]) * smooth(s.skull[2] + R * .3, s.skull[2] + R, p[:, 2]) * (p[:, 1] > s.H)
    s.dress(620, back, .13, .100, lift=.9, droop=.2, kind="frond", tint="4c5a2c", cells=(3,), roll=.8, sway=.3)
    s.dress(70, back, .40, .115, lift=1.1, droop=.7, kind="frond", tint="5a6c34", cells=(0, 1, 2), roll=.3, segments=6)
    s.dress(260, lambda p, n: smooth(.3, -.2, n[:, 1]) * (p[:, 1] > s.H * .62) * (p[:, 1] < s.H * 1.1) * (np.abs(p[:, 0]) > .12), .24, .050, lift=.15, droop=1.0, tint="46502a", tip="8b9654", segments=5)  # Hanging moss.
    base = c(.64, .46, .16)
    s.bone("ear_l", base, "head"); s.bone("ear_r", base * V(-1, 1, 1), "head")
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.card(f"ear_{n}", (base - V(.05, .02, 0)) * m, (base + V(.30, .02, .09)) * m, .17, .040, V(0, 1, -.35), "4c6b22", "8ea844", "leaf", 0, fold=.02, segments=8)
        s.card(f"ear_{n}", (base - V(.04, 0, -.02)) * m, (base + V(.17, .14, .11)) * m, .11, .030, V(0, 1, -.35), "587a28", "9fb84e", "leaf", 0, fold=.014, segments=8)
    top = s.H + s.chest
    for x, z, lean, h in ((.02, .12, .10, .62), (-.12, -.10, -.30, .40), (.15, .34, .28, .34)):  # A sapling, and two that hope to be.
        a = V(x, top - .06, z)
        b, e = a + V(lean * .3, h * .5, .02), a + V(lean * .5, h, .05)
        s.horn("spine" if z < .2 else "root", [a, b, e], .030 * h / .5, "5a4630", "6e6a3a", material="bark", sides=9, blunt=.3)
        for i in range(int(46 * h / .5)):
            t = s.rng.uniform(.45, 1.0)
            at = a + (e - a) * t + s.rng.normal(0, .02, 3)
            d = unit(s.rng.normal(0, 1, 3) + V(0, .5, 0))
            s.card("spine" if z < .2 else "root", at, at + d * s.rng.uniform(.10, .19), .085, .015, unit(np.cross(d, V(.3, 1, .2))), "4a6a22", "8fae48", "leaf", 0, fold=.008, segments=4)
    for i in range(9):  # Toadstools on the shady flank.
        side, z = s.rng.choice([-1, 1]), s.rng.uniform(-.25, .40)
        k = s.rng.uniform(.8, 1.9)
        at = V(side * s.chest * .80, s.H + s.chest * s.rng.uniform(.35, .60), z)
        s.horn("spine", [at, at + V(side * .03, .02, 0) * k, at + V(side * .045, .055, 0) * k], .013 * k, "d8cbb0", blunt=.9, material="wet")
        s.horn("spine", [at + V(side * .045, .045, 0) * k, at + V(side * .046, .060, 0) * k, at + V(side * .046, .080, 0) * k], .040 * k, "9a4a2a", "c07a48", material="wet", sides=14)
    return s.name, s.build(coat, s.detail)


def _leaf_plates(s, count, where_z, size, bone_split):
    """Overlapping leaves along the shoulders and back, like armour."""
    for i in range(count):
        t = i / max(count - 1, 1)
        z = where_z[0] + (where_z[1] - where_z[0]) * t
        for side in (1, -1):
            a = s.rng.uniform(.25, .95)
            at = V(side * np.sin(a) * s.chest * .90, s.H + np.cos(a) * s.chest * 1.02, z)
            out = unit(V(side * np.sin(a) * .8, .15, .9))
            s.card("spine" if z < bone_split else "root", at, at + out * size * s.rng.uniform(.8, 1.2), size * .55, size * .12, V(side * np.sin(a), np.cos(a), .2), "3f5a20", "86a046", "leaf", 0, fold=size * .07, segments=6)


def _fawn_coat(s, dark, pale, moss):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 5 / s.H)
        color = ticked(color, p, rng, 6 / s.H, .08)
        color = mix(color, dark, smooth(.35, .95, n[:, 1] + .2 * noise) * .7 * (p[:, 1] > s.H * .7))
        color = mix(color, pale, smooth(-.2, -.7, n[:, 1] + .15 * noise) * .85 * (p[:, 1] > s.H * .55))
        dots = smooth(1.05, 1.25, fbm(p, rng, 12 / s.H)) * smooth(-.3, .3, n[:, 1]) * (p[:, 1] > s.H * .85) * (p[:, 2] > s.front[2])
        color = mix(color, moss, dots * .85)
        return color, fur
    return coat


def sproutfawn(_):
    s = beast("sproutfawn", 201, H=.44, L=.42, chest=.105, waist=.092, hips=.098, neck=.13, neck_up=1.35, neck_r=.048, head=.078, snout=.050, snout_r=.029, leg=.028, foot=.026,
              coat="8a6a42", face="94744a", legs="5a4229", tail=.11, tail_r=(.020, .026, .012), tail_up=(.2, .1, -.2, -.4), tail_color="6d7a38", eye=.270, iris="2f3a14", eye_at=(.66, .12, -.42), look=(.95, .04, -.30),
              slant=0, open_=.78, fur=.42, face_fur=.16, leg_fur=.12, nose="1c1410", cheek=.44, hoof=True, claw="2c2018", upright=1.35, detail=100)
    R, c = s.R, s.c
    base = c(.60, .52, .15)
    s.bone("ear_l", base, "head"); s.bone("ear_r", base * V(-1, 1, 1), "head")
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.card(f"ear_{n}", (base - V(.02, .01, 0)) * m, (base + V(.130, .060, .035)) * m, .060, .016, V(0, .5, -1), "527226", "a0bc58", "leaf", 0, fold=.008, segments=8)
        s.horn("head", [c(.30, .72, .02) * m, (c(.34, 1.25, .05)) * m, (c(.46, 1.62, .18)) * m], .0085, "5c4a2c", "7c8a42", material="bark", sides=7)
        for k in (.55, .8, 1.0):  # Its first two leaves came in this spring. So did the rest.
            at = c(.30 + .16 * k, .72 + .90 * k, .02 + .16 * k)
            s.card("head", at * m, (at + V(.030 + .02 * k, .022, .02 - .03 * k)) * m, .024, .005, V(0, .4, -1), "5d8028", "b4d066", "leaf", 0, fold=.003, segments=4)
    s.dress(150, lambda p, n: smooth(.55, .9, n[:, 1]) * (p[:, 1] > s.H) * (p[:, 2] > s.front[2]), .050, .040, lift=.9, droop=.2, kind="frond", tint="4c5a2c", cells=(3,), roll=.8, sway=.3)
    s.dress(200, ruff(s, .8), .045, .016, lift=.4, droop=.4, tint="6a5432", tip="a8945e", spread=.3)
    _leaf_plates(s, 5, (s.front[2] + .02, s.rear[2] - .04), .075, 0)
    return s.name, s.build(_fawn_coat(s, "56431f", "d4c294", "a9b867"), s.detail)


def thornkin(_):
    s = beast("thornkin", 202, H=.86, L=.80, chest=.190, waist=.155, hips=.168, neck=.30, neck_up=1.45, neck_r=.078, head=.108, snout=.120, snout_r=.042, leg=.046, foot=.042,
              coat="6e5632", face="78603a", legs="35281c", tail=.17, tail_r=(.03, .04, .015), tail_up=(-.3, -.6, -.8, -.9), tail_color="5a6a30", eye=.215, iris="4a5a1c", eye_at=(.64, .14, -.46), look=(.95, .04, -.32),
              slant=.12, open_=.64, fur=.40, face_fur=.15, leg_fur=.12, tail_fur=.7, jaw=.64, cheek=.38, hoof=True, claw="1a1511", upright=1.45,
              ear=(.165, .044, (1, .45, .22), .7, "57462a", "b09a70"), detail=112)
    s.head_r = s.R
    antlers(s, .42, "4e3e26", "8a8250", .90, material="bark")
    root = s.skull + V(s.R * .42, s.R * .78, s.R * .1)
    for i in range(40):
        side, t = s.rng.choice([-1, 1]), s.rng.uniform(.15, .95)
        at = root + V(.55 * np.sin(t * 1.9) + .04, .25 + .75 * t, .14 * np.sin(t * 3) - .06) * .42 + s.rng.normal(0, .018, 3)
        end = at + V(s.rng.normal(0, .5), s.rng.uniform(-.6, .8), s.rng.normal(0, .5)) * .075
        s.card("head", at * V(side, 1, 1), end * V(side, 1, 1), .045, .008, unit(V(s.rng.normal(), 1, s.rng.normal())), "4c6b22", "93ad48", "leaf", 0, fold=.005)
    # Vines wind round the neck and forelegs, with thorns that have seen use.
    a, b = s.skull + V(0, -s.R * .6, s.R * .7), s.front + V(0, .02, .02)
    for turn in range(2):
        t = np.linspace(0, 1, 26)
        r = np.interp(t, (0, 1), (.086, .165))
        ang = t * 9 + turn * np.pi
        line = a + (b - a) * t[:, None] + np.stack([np.cos(ang) * r * .92, np.sin(ang) * r * .5, np.sin(ang) * r * .8], 1)
        for i in range(0, 24, 3):
            seg = line[i:i + 4]
            bone = "neck" if t[i] < .7 else "spine"
            s.horn(bone, seg, .0125, "4b5a28", "4b5a28", material="bark", blunt=1.0, sides=7)
            out = unit(seg[1] - (a + (b - a) * t[i + 1]))
            s.horn(bone, [seg[1], seg[1] + out * .020, seg[1] + out * .048 + V(0, .012, 0)], .0075, "6a5a34", "d6c08c", sides=6)
    _leaf_plates(s, 13, (s.front[2] - .02, s.rear[2] + .02), .155, .02)
    s.dress(520, ruff(s, .95), .105, .032, lift=.4, droop=.6, tint="4a3c22", tip="8a8450", spread=.25)
    s.dress(240, lambda p, n: smooth(.6, .92, n[:, 1]) * (p[:, 1] > s.H) * (p[:, 2] > s.front[2]), .080, .065, lift=.9, droop=.25, kind="frond", tint="4c5a2c", cells=(3,), roll=.8, sway=.3)
    return s.name, s.build(_fawn_coat(s, "3c3218", "c2ae80", "8f9c54"), s.detail)


# --- Frost ---

def _frost_coat(s, back, pale, stripe):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4 / s.H)
        color = ticked(color, p, rng, 5 / s.H, .08)
        color = mix(color, back, smooth(.30, .95, n[:, 1] + .25 * noise) * (p[:, 2] > s.skull[2] + s.R * .4) * .8)
        color = mix(color, pale, smooth(-.05, -.6, n[:, 1] + .2 * noise) * .9)
        q = (p - s.skull) / s.R
        color = mix(color, pale, smooth(-.02, -.24, q[:, 1]) * smooth(.6, .2, q[:, 2]) * .9)
        marks = smooth(.14, .04, np.abs(np.sin(p[:, 2] * 5.2 / s.H * .6 + 1.4 * np.abs(p[:, 0]) / s.chest + noise * .5))) * smooth(-.1, .4, n[:, 1]) * (p[:, 2] > s.front[2] + s.L * .15)
        return mix(color, stripe, marks * .7), fur
    return coat


def _ice_crest(s, count, size, span, slim=.11):
    for i in range(count):
        t = s.rng.random()
        x = s.rng.normal(0, s.chest * .26)
        at = V(x, s.H + s.chest * (1.04 - (x / s.chest) ** 2 * .9) - .02 * s.H, s.front[2] + (span[0] + t * (span[1] - span[0])) * s.L)
        k = s.rng.uniform(.5, 1.0) * (1 - .5 * abs(t - .3))
        s.crystal("spine" if at[2] < 0 else "root", at, V(x / s.chest * 1.1, 1, .5 + s.rng.normal(0, .2)), size * k, size * slim * k + .003, "6fa6d2", "eaf7ff", .22)


def hoarfen(_):
    s = beast("hoarfen", 203, H=.76, L=.84, chest=.215, waist=.165, hips=.182, neck=.14, neck_up=.62, neck_r=.122, head=.142, snout=.105, snout_r=.046, leg=.054, foot=.068,
              coat="a9b9c8", face="c4d1dc", legs="7c8ea0", tail=.62, tail_r=(.055, .115, .050), tail_up=(-.2, -.2, .1, .3), tail_color="d6e0e9", eye=.165, iris="3c8ad0", eye_at=(.57, .13, -.61), look=(.82, .04, -.58),
              slant=.24, open_=.56, lid="232a34", fur=.90, face_fur=.30, leg_fur=.42, nose="2e2a32", cheek=.50, jaw=.66, claw="3c444e", claw_size=1.2,
              ear=(.185, .052, (.34, 1, .20), .72, "8c9eb2", "b49a9e", dict(edge="e8f2fa", blunt=.25)), detail=104)
    s.dress(1250, ruff(s, 1.2), .185, .036, lift=.45, droop=.35, tint="9fb1c2", tip="f4faff", spread=.28)
    s.dress(620, lambda p, n: smooth(s.tail[0][2] + .03, s.tail[1][2], p[:, 2]), .165, .034, lift=.45, droop=.15, tint="b4c3d1", tip="ffffff", spread=.28)
    s.dress(520, lambda p, n: smooth(.2, -.4, n[:, 1]) * (p[:, 1] > s.H * .68) * (np.abs(p[:, 0]) < .16), .110, .030, lift=.25, droop=.7, tint="c4d0da", tip="ffffff", spread=.2)
    _ice_crest(s, 38, .26, (-.05, .85))
    for side in (1, -1):  # Frost has gathered into cheek blades.
        for i in range(4):
            at = s.c(.66, -.25 + i * .14, .16) * V(side, 1, 1)
            s.crystal("head", at, V(side * .9, .1 + i * .18, 1.1), .125 - .015 * i, .012, "7fb2d8", "eef9ff", .22)
    return s.name, s.build(_frost_coat(s, "5f7488", "f0f5f8", "4a6c8c"), s.detail)


def _yak(name, seed, scale, horn, detail, hair, crystals, **more):
    k = scale
    body = dict(H=.94 * k, L=1.06 * k, chest=.330 * k, waist=.305 * k, hips=.285 * k, neck=.10 * k, neck_up=.36, neck_r=.195 * k, head=.188 * k, snout=.130 * k, snout_r=.088 * k, leg=.090 * k, foot=.088 * k,
                coat="63615e", face="4c4a49", legs="35332f", tail=.36 * k, tail_r=(.07 * k, .07 * k, .03 * k), tail_up=(-.8, -1.0, -1.1, -1.2), eye=.165, iris="4aa0e8", eye_at=(.66, .18, -.48), look=(.94, .02, -.34),
                slant=.08, open_=.62, brow=1.05, fur=1.0, face_fur=.40, leg_fur=.8, tail_fur=1.0, nose="2a2628", cheek=.44, jaw=.72, hoof=True, claw="23262b", upright=1.35,
                ear=(.160 * k, .050 * k, (1, .05, .25), .7, "575452", "a58f92"), detail=detail)
    s = beast(name, seed, **{**body, **more})
    r = s.R

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4 / k)
        color = ticked(color, p, rng, 5 / k, .12)
        color = mix(color, "38363a", smooth(.0, -.7, n[:, 1] + .2 * noise) * .6)
        return mix(color, "e4ecf2", smooth(.45, .95, n[:, 1] + .3 * noise) * .85), fur
    side = lambda p, n: smooth(.8, .1, np.abs(n[:, 1])) * (p[:, 1] > s.H * .58) * (p[:, 2] > s.front[2] - .1 * k)
    s.dress(int(1300 * hair), side, .28 * k, .058 * k, lift=.18, droop=.9, tint="4a4847", tip="8f9298", spread=.18, segments=5)
    s.dress(int(700 * hair), lambda p, n: smooth(.2, -.4, n[:, 1]) * (p[:, 1] > s.H * .52) * (p[:, 1] < s.H * 1.05), .26 * k, .055 * k, lift=.15, droop=1.0, tint="3c3a3b", tip="7f8288", segments=5)
    s.dress(int(900 * hair), ruff(s, 1.15), .20 * k, .052 * k, lift=.45, droop=.5, tint="55524f", tip="c2ccd4", spread=.3)
    s.dress(150, ball_mask(s.c(0, .72, -.15), r * .35, r * .75), .15 * k, .032 * k, lift=.5, droop=.7, tint="4a4745", tip="a4aab0", spread=.5, segments=5)
    if horn:
        root = s.c(.56, .55, .06)
        s.horn("head", [root - V(.05, .05, 0) * k, root + V(.17, .05, .05) * k * horn, root + V(.27, .12, -.04) * k * horn, root + V(.25, .30, -.12) * k * horn], .062 * k * (.6 + .4 * horn), "2c3640", "7cc4f4", mirror=True, rings=.04, sides=13, glow=.35)
    if crystals:
        _ice_crest(s, crystals, .24 * k, (.0, .55))
    return s.name, s.build(coat, s.detail)


def snowcalf(_):
    return _yak("snowcalf", 204, .50, .45, 88, .62, 0, head=.118, eye=.205, snout=.048, snout_r=.054, neck_up=.70, slant=0, open_=.74, leg=.052, coat="8d8a86", face="78746f")


def drifthorn(_):
    return _yak("drifthorn", 205, .92, 1.0, 98, 1.0, 26)


ALL = [mossback, sproutfawn, thornkin, hoarfen, snowcalf, drifthorn]


def run(name):
    return globals()[name](0)


if __name__ == "__main__":
    build_all(run, sys.argv[1:] or [f.__name__ for f in ALL])
