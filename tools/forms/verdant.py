"""Later forms of the Verdant families."""
import numpy as np

from build_creatures import antlers, ball_mask, beast, mix, ruff, ticked
from creature_sculpt import V, fbm, smooth, unit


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


def _blossom(s, bone, at, way, size, color, tip, petals=5, heart="f0c040", cup=.55):
    """A flower: petals round a heart, opening along `way`. A low `cup` lays it flat."""
    way = unit(np.array(way, float))
    a = unit(np.cross(way, V(.31, .22, .93))); b = np.cross(way, a)
    turn = s.rng.uniform(0, 2 * np.pi)
    for i in range(petals):
        k = turn + i / petals * 2 * np.pi
        out = a * np.cos(k) + b * np.sin(k)
        s.card(bone, at, at + unit(out + way * cup) * size, size * 2.6 / petals ** .5 * .62, size * .14, way, color, tip, "feather", 2, fold=-size * .07, segments=4)
    s.horn(bone, [at - way * size * .1, at + way * size * .16], size * .17, heart, "b86a1c", sides=7, blunt=.7, material="wet")


def elderbloom(_):
    """Mossback grown old: a domed back that carries a whole flowering tree, a long neck, a beard of
    moss and legs like stumps."""
    s = beast("elderbloom", 211, H=1.12, L=1.55, chest=.600, waist=.620, hips=.560, neck=.46, neck_up=.95, neck_r=.235, head=.270, snout=.170, snout_r=.130, leg=.185, foot=.185,
              coat="4a4a2c", face="6a5c40", legs="43352a", tail=.55, tail_r=(.16, .12, .04), tail_up=(-.2, -.4, -.6, -.7), tail_color="4e5a2c", eye=.115, iris="8a6a22", eye_at=(.62, .16, -.56), look=(.84, .02, -.52),
              slant=-.08, open_=.48, brow=1.25, fur=.40, face_fur=.14, leg_fur=.10, tail_fur=.6, wide=1.12, cheek=.50, jaw=.80, nose="2a2018", nose_size=1.1, toes=3, claw="7a6a50", claw_size=.9, detail=96)
    R, c = s.R, s.c
    top = s.H + s.chest
    s.limb("spine", V(0, s.H + .20, -.30), V(0, s.H + .24, .42), .66, .58, "4c5a2a", .5, .25, (1.10, .92, 1))  # The dome.

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 3)
        color = ticked(color, p, rng, 3, .16)
        q = (p - s.skull) / R
        color = mix(color, "8d7a54", smooth(-.15, -.7, n[:, 1] + .2 * noise) * .7)
        moss = smooth(-.05, .45, n[:, 1] + .35 * noise) * smooth(-.6, -.1, q[:, 2] + .3 * q[:, 1])
        color = mix(color, "38501c", moss * .9)
        color = mix(color, "8a9c44", smooth(.7, 1.3, fbm(p, rng, 6)) * moss * .8)
        return color, fur * (.35 + .9 * moss)
    legs = lambda p, n: smooth(s.H * .66, s.H * .50, p[:, 1] + .04 * np.sin(p[:, 0] * 20)) * (p[:, 1] > .05)
    flank = lambda p, n: smooth(.65, .30, np.abs(n[:, 1] - .10)) * smooth(s.front[2] - .1, s.front[2] + .3, p[:, 2]) * (p[:, 1] > s.H * .72) * smooth(.34, .50, np.abs(p[:, 0]))
    neck = lambda p, n: smooth(.45, .75, n[:, 1]) * smooth(s.front[2] + .1, s.front[2] - .2, p[:, 2]) * (p[:, 1] > s.H)
    s.grow("bark", lambda p, n: np.maximum(np.maximum(legs(p, n), flank(p, n)), neck(p, n)), .034, .200, "5a4632", tilt=.14, gap=.09)
    back = lambda p, n: smooth(.30, .80, n[:, 1]) * smooth(s.skull[2] + R, s.skull[2] + R * 2, p[:, 2]) * (p[:, 1] > s.H + .1)
    s.dress(900, back, .19, .150, lift=.9, droop=.25, kind="frond", tint="4a5c2a", cells=(3,), roll=.8, sway=.3)
    s.dress(150, back, .52, .150, lift=1.1, droop=.7, kind="frond", tint="567034", cells=(0, 1, 2), roll=.3, segments=6)
    s.dress(420, lambda p, n: smooth(.3, -.2, n[:, 1]) * (p[:, 1] > s.H * .55) * (p[:, 1] < s.H * 1.1) * (np.abs(p[:, 0]) > .2), .46, .075, lift=.12, droop=1.0, tint="46502a", tip="8b9654", segments=6)
    s.dress(120, lambda p, n: smooth(-.2, -.7, n[:, 1]) * ball_mask(c(0, -.55, -.45), R * .5, R * 1.1)(p, n), .42, .050, lift=.05, droop=1.0, tint="56602e", tip="a8b06a", segments=6)  # A beard.
    # The tree: a trunk with roots that hold the dome, boughs, and blossom.
    foot = V(.02, top + .10, .10)
    trunk = [foot, foot + V(-.06, .40, .03), foot + V(.05, .78, -.04), foot + V(.02, 1.10, .02)]
    s.horn("spine", trunk, .150, "54412e", "6a553c", material="bark", sides=13, blunt=.6)
    for i in range(7):
        a = i / 7 * 2 * np.pi
        out = V(np.cos(a), 0, np.sin(a))
        s.horn("spine", [foot + V(0, .16, 0), foot + out * .20 + V(0, .06, 0), foot + out * .46 + V(0, -.05, 0), foot + out * .66 + V(0, -.24, 0)], .060, "54412e", material="bark", sides=8, blunt=.3)
    for i in range(9):
        a = i / 9 * 2 * np.pi + .3
        start = trunk[2] + (trunk[3] - trunk[2]) * (i % 3) / 2 - V(0, .12 * (i % 2), 0)
        out = V(np.cos(a), 0, np.sin(a))
        reach = .62 + .22 * (i % 3) / 2
        end = start + out * reach + V(0, .30 + .16 * (i % 3), 0)
        s.horn("spine", [start, start + out * reach * .45 + V(0, .10, 0), end], .052, "54412e", "74603f", material="bark", sides=8, blunt=.3)
        for k in range(90):
            t = s.rng.uniform(.40, 1.12)
            at = start + (end - start) * t + s.rng.normal(0, .115, 3)
            d = unit(s.rng.normal(0, 1, 3) + V(0, .35, 0))
            if k % 5:
                s.card("spine", at, at + d * s.rng.uniform(.11, .19), .105, .018, unit(np.cross(d, V(.3, 1, .2))), "4a6e24", "93b44c", "leaf", 0, fold=.012, segments=4)
            else:
                _blossom(s, "spine", at + d * .06, d, s.rng.uniform(.040, .062), "e89ab0", "fff2ee")
    for m in (1, -1):  # Boughs for ears.
        s.horn("head", [c(m * .60, .55, .05), c(m * .98, .92, .10), c(m * 1.45, 1.05, .30)], .034, "54412e", "74603f", material="bark", sides=8)
        for k in range(16):
            at = c(m * s.rng.uniform(.85, 1.5), s.rng.uniform(.80, 1.15), s.rng.uniform(.05, .35))
            d = unit(V(m * .8, s.rng.normal(.2, .5), s.rng.normal(.2, .5)))
            s.card("head", at, at + d * .15, .085, .015, unit(np.cross(d, V(.2, 1, .3))), "4f7428", "9cbc54", "leaf", 0, fold=.01, segments=4)
    for i in range(16):  # Toadstools climb the shady side.
        m, z = s.rng.choice([-1, 1]), s.rng.uniform(-.45, .60)
        k = s.rng.uniform(1.2, 2.8)
        at = V(m * s.chest * .98, s.H + s.chest * s.rng.uniform(.25, .55), z)
        s.horn("spine", [at, at + V(m * .03, .02, 0) * k, at + V(m * .045, .055, 0) * k], .013 * k, "d8cbb0", blunt=.9, material="wet")
        s.horn("spine", [at + V(m * .045, .045, 0) * k, at + V(m * .046, .060, 0) * k, at + V(m * .046, .080, 0) * k], .040 * k, "9a4a2a", "c07a48", material="wet", sides=14)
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


FORMS = [mossback, elderbloom, sproutfawn, thornkin]
