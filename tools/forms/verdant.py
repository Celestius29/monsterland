"""Later forms of the Verdant families."""
import numpy as np

from build_creatures import antlers, ball_mask, beast, mix, ruff, ticked
from creature_plans import SIDES, UP, orb, rope, serpent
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


# --- Vine: a serpent that is a plant from end to end ---

def _leaf(s, bone, at, way, size, up=UP, dark="4c6b22", light="93b44c", wide=.6):
    way = unit(np.array(way, float))
    s.card(bone, at, at + way * size, size * wide, size * .12, unit(up - way * (up @ way) + V(1e-3, 0, 1e-3)), dark, light, "leaf", 0, fold=size * .07, segments=6)


def _curl(s, bone, at, way, size, r, color, tip, turns=2.2):
    """A tendril that ends in a spiral, as those of peas do."""
    way = unit(np.array(way, float))
    a = unit(np.cross(way, V(.2, .1, .9))); b = np.cross(a, way)
    t = np.linspace(0, 1, 26)
    k = .30 * (1 - t) ** .8 + .03
    middle = way * .62 + b * .30
    ring = np.outer(np.cos(t * turns * 2 * np.pi) * k, -b) + np.outer(np.sin(t * turns * 2 * np.pi) * k, way) + a * (t * .16)[:, None]
    rope(s, bone, np.concatenate([[at, at + way * size * .34], at + size * (middle + ring)]), r, r * .45, color, tip, count=60)


def _green(s, back, belly, scale=1.0, grain="2f4218", fibre=.35):
    """Stem: pale below, darker above, with fibres that run along it."""
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 1 / s.girth * .5)
        place, _ = s.line.near(p)
        color = ticked(color, p, rng, .8 / s.girth, .10)
        color = mix(color, back, smooth(-.1, .7, n[:, 1] + .3 * noise) * .8)
        color = mix(color, belly, smooth(-.15, -.75, n[:, 1] + .15 * noise) * .85)
        around = np.arctan2(n[:, 1], n[:, 0])
        lines = smooth(.25, .75, np.sin(around * 11 + fbm(p, rng, .3 / s.girth)))
        return mix(color, grain, lines * fibre * (place > .06)), fur * 0
    return coat


def vinelet(_):
    """A bean that has sprouted: its first two leaves are its ears, and it holds on with curls."""
    s = serpent("vinelet", 240, length=.78, girth=.036, rise=.27, head=.062, coat="7da63e", face="93bd52", joints=7, bend=.09, winds=1.5, neck_r=.60,
                snout=.014, snout_r=.030, eye=.285, iris="3a2a10", eye_at=(.55, .10, -.62), look=(.70, .06, -.70), slant=-.05, open_=.78, lid="3c5420", jaw=.80, cheek=.52, fangs=.2)
    base = s.c(.34, .74, .05)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.bone(f"ear_{n}", base * m, "head")
        for k in range(3):  # Seed leaves are thick.
            s.card(f"ear_{n}", (base - V(.008, .012, 0)) * m, (base + V(.150, .062 - .005 * k, .030)) * m, .112, .026 + .004 * k, V(0, 1, -.55), "5c8a2c", "a8cf5c", "leaf", 0, fold=.008, segments=8)
    rope(s, "head", [s.c(0, .80, .1), s.c(0, 1.25, .12), s.c(.10, 1.60, -.12)], .0055, .0035, "6d9636", "b8dc6a")
    for d in (V(.5, .9, -.4), V(-.7, .8, .1), V(.1, .6, .9)):
        _leaf(s, "head", s.c(.10, 1.58, -.12), d, .042, light="bfe06c")
    for i, place in enumerate((.20, .32, .46, .58, .70, .82)):
        at, along, r, bone, left, up = s.line(place)
        side = 1 if i % 2 else -1
        root = at + (left * side * .7 + up * .6) * r * .9
        _leaf(s, bone, root, left * side + up * .8 + along * .3, .115 - .008 * i, up)
        _leaf(s, bone, root, left * side * .5 + up * .7 + along * 1.1, .085 - .006 * i, up, light="a8cf5c")
        if i % 2 == 0:
            _curl(s, bone, at + left * -side * r * .8, left * -side + up * .5 - along * .2, .075, .0030, "7da63e", "b8dc6a")
    at, along, r, bone, left, up = s.line(.985)
    _curl(s, bone, at, along + up * .5, .13, .0055, "7da63e", "b8dc6a", 2.6)
    return s.name, s.build(_green(s, "567f2a", "c4d98c"), 150)


def _thorn(s, bone, at, way, along, size, color="6a4630", tip="e0c08c"):
    s.horn(bone, [at - way * size * .15, at + way * size * .50 + along * size * .10, at + way * size * .90 + along * size * .55], size * .20, color, tip, sides=7)


def briarox(_):
    """A bramble as thick as an arm. The head sits in a bud whose scales have teeth."""
    s = serpent("briarox", 241, length=2.05, girth=.088, rise=.72, head=.118, coat="5f6434", face="6f7a3a", joints=9, bend=.085, winds=1.8, neck_r=.66,
                snout=.075, snout_r=.050, eye=.175, iris="e0b03a", pupil=.35, eye_at=(.56, .20, -.62), look=(.76, .08, -.64), slant=.34, open_=.50, lid="2c3416", brow=1.2, jaw=.74, cheek=.46, fangs=1.5)
    rng = s.rng
    for i in range(46):  # Thorns, hooked backwards.
        place = .05 + .90 * i / 45
        at, along, r, bone, left, up = s.line(place)
        a = (i * 2.399) % (2 * np.pi)
        way = left * np.cos(a) + up * np.sin(a)
        if place > s.start and way @ UP < -.25:
            way = way - up * 2 * (way @ up)
        _thorn(s, bone, at + way * r * .92, way, along, (.050 + .055 * np.sin(np.clip(place * 1.15, 0, 1) * np.pi)) * rng.uniform(.8, 1.15))
    for i in range(17):  # Leaves in threes, and hips.
        at, along, r, bone, left, up = s.line(.16 + .80 * i / 17)
        side = 1 if i % 2 else -1
        root = at + (left * side * .6 + up * .75) * r * .9
        stalk = root + (left * side * .8 + up * .7) * .065
        s.horn(bone, [root, (root + stalk) / 2 + up * .008, stalk], .007, "5f6434", blunt=.6, sides=6)
        for turn in (-1, 0, 1):
            _leaf(s, bone, stalk, left * side * (1 - .3 * abs(turn)) + up * .35 + along * turn * .9, .115 if turn == 0 else .092, up, "3f5a20", "7f9c40" if i % 3 else "b0642c")
        if i % 3 == 0:
            for k in range(3):
                at2 = root + left * -side * (.03 + .02 * k) + up * (.05 - .008 * k) + along * (.02 * k - .02)
                s.horn(bone, [root, at2], .0045, "5f6434", blunt=.7, sides=5)
                orb(s, bone, at2, .0165, "8c1c12", "d8442a", squash=(1, 1.15, 1))
    # The bud: three rings of scales with teeth along their edges.
    back = unit(V(0, -.30, 1)); heart = s.c(0, -.10, .60)
    a, b = V(1, 0, 0), unit(np.cross(back, V(1, 0, 0)))
    for ring, (count, size, spread) in enumerate(((7, .235, .95), (6, .200, 1.5), (5, .15, 2.4))):
        for i in range(count):
            k = (i + .5 * ring) / count * 2 * np.pi
            out = a * np.cos(k) + b * np.sin(k)
            root, d = heart + out * .066 + back * .022 * ring, unit(out * spread - back * (.75 - .45 * ring))
            s.horn("head", [root, root + d * size * .55 + out * .03, root + d * size], size * .34, "4a5a28", "a8743c", "hide", flat=.20, sides=12, blunt=.05)
            across = unit(np.cross(d, out))
            for t in (.30, .50, .70):
                for m in (1, -1):
                    edge = root + d * size * t + out * .030 * np.sin(t * np.pi) + across * m * size * .30 * (1 - t ** 2)
                    s.horn("head", [edge, edge + across * m * .016 + d * .012], .0055, "a8743c", "f0d8a4", sides=6)
    at, along, r, bone, left, up = s.line(.97)
    for i in range(7):
        w = left * np.cos(i * .9) + up * np.sin(i * .9)
        _thorn(s, bone, at + w * r * .6, w, along, .085)
    s.refine(s.c(0, 0, 0), .16, 1)
    return s.name, s.build(_green(s, "44502a", "8f8a54", grain="3a3018"), 165)


MONTHS = (("f4f8f4", "ffffff", 3, .9), ("7a4cc0", "c8a4f0", 6, 1.1), ("f0c020", "ffe878", 6, .5), ("4a68d8", "a0b8ff", 5, .9), ("f0a8c0", "fff0f4", 5, .4), ("c01c24", "f05848", 7, .45),
          ("f07820", "ffc060", 6, .6), ("f0b010", "ffe040", 13, .08), ("8a5cd0", "d0b4ff", 15, .10), ("8c1438", "d84870", 12, .5), ("b85a18", "f0a040", 16, .25), ("c8dcb0", "f8fff0", 5, .35))


def verdantyr(_):
    """In full flower: a garden of the twelve months down its back and a ruff of petals."""
    s = serpent("verdantyr", 242, length=3.35, girth=.150, rise=1.28, head=.170, coat="4c6a2c", face="66863c", joints=11, bend=.075, winds=2.0, neck_r=.58,
                snout=.135, snout_r=.066, eye=.160, iris="f0c84a", pupil=.45, eye_at=(.56, .18, -.62), look=(.78, .04, -.62), slant=.26, open_=.52, lid="24361a", brow=1.05, jaw=.66, cheek=.40, fangs=.8)
    rng = s.rng
    count = 40
    for i in range(count):
        k = i / (count - 1)
        place = .13 + .83 * k
        at, along, r, bone, left, up = s.line(place)
        color, tip, petals, cup = MONTHS[min(int(k * 12), 11)]
        x = .75 * np.sin(i * 2.1)
        way = unit(up * np.cos(x) + left * np.sin(x))
        size = (.060 + .085 * np.sin(np.clip(k * 1.1 + .15, 0, 1) * np.pi)) * rng.uniform(.85, 1.15)
        root = at + way * r * .9
        head = root + way * size * .5
        rope(s, bone, [root, root + way * size * .3, head], .009, .007, "5a7a30", count=6)
        _blossom(s, bone, head, way + along * .15, size, color, tip, petals, "f0c040" if i % 5 else "4a2a10", cup)
        for m in (1, -1):
            _leaf(s, bone, root + left * m * r * .2, left * m * 1.0 + way * .55 + along * rng.normal(.3, .4), size * rng.uniform(1.2, 1.7), up)
    for i in range(60):  # Ground ivy closes the gaps.
        at, along, r, bone, left, up = s.line(rng.uniform(.10, .97))
        a = rng.uniform(-1.3, 1.3)
        way = up * np.cos(a) + left * np.sin(a)
        _leaf(s, bone, at + way * r * .95, along + way * .35 + left * rng.normal(0, .5), rng.uniform(.10, .17), way, "3a5a1e", "7c9e40", .75)
    # The ruff: three rings of petals behind the head, and a small crown.
    back = unit(V(0, -.28, 1)); heart = s.c(0, -.12, .55)
    a, b = V(1, 0, 0), unit(np.cross(back, V(1, 0, 0)))
    for ring, (petals, size, lean, color, tip) in enumerate(((13, .42, .10, "a8285c", "f0a0bc"), (11, .33, -.25, "c84878", "f8c4d4"), (9, .22, -.6, "e07aa0", "fff0f4"))):
        for i in range(petals):
            k = (i + .5 * ring) / petals * 2 * np.pi
            out = a * np.cos(k) + b * np.sin(k)
            root = heart + out * .085 - back * .022 * ring
            s.card("head", root + back * .03 * (2 - ring), root + unit(out + back * lean) * size * (.92 + .08 * np.sin(k)), size * .46, size * .10, -back, color, tip, "feather", 2, fold=-size * .05, segments=7)
    for m in (1, -1):
        rope(s, "head", [s.c(.30 * m, .75, -.1), s.c(.55 * m, 1.35, -.05), s.c(.95 * m, 1.80, .15), s.c(1.20 * m, 1.75, -.25)], .013, .006, "4c6a2c", "a8cf5c")
        _blossom(s, "head", s.c(1.20 * m, 1.74, -.27), V(.2 * m, -.1, -1), .062, "f0a8c0", "fff0f4", 6, cup=.7)
        for i in range(3):
            _leaf(s, "head", s.c((.42 + .2 * i) * m, 1.05 + .3 * i, -.05), V(m, .5, .2 - .5 * (i % 2)), .11)
    at, along, r, bone, left, up = s.line(.99)
    _blossom(s, bone, at + along * .03, along + up * .5, .13, "f4f8f4", "ffffff", 8, cup=1.0)
    s.refine(s.c(0, 0, -.2), .26, 1)
    return s.name, s.build(_green(s, "33501e", "a8b870"), 165)


def _sapling(s, bone, foot, tall, lean=(0, 0), leaves=70, boughs=5, bark="54412e", light="93b44c", bloom=None):
    """A young tree with its roots in the back of something."""
    rng = s.rng
    top = foot + V(lean[0], tall, lean[1])
    s.horn(bone, [foot - V(0, tall * .10, 0), foot + (top - foot) * .4 + V(-lean[0] * .3, 0, 0), top], tall * .070, bark, "74603f", material="bark", sides=9, blunt=.35)
    for i in range(boughs):
        a = i / boughs * 2 * np.pi + rng.uniform(0, 1)
        start = foot + (top - foot) * rng.uniform(.45, .92)
        end = start + V(np.cos(a), rng.uniform(.3, .9), np.sin(a)) * tall * rng.uniform(.24, .38)
        s.horn(bone, [start, (start + end) / 2 + V(0, tall * .02, 0), end], tall * .026, bark, "74603f", material="bark", sides=6, blunt=.3)
        for k in range(leaves // boughs):
            at = start + (end - start) * rng.uniform(.35, 1.15) + rng.normal(0, tall * .055, 3)
            d = unit(rng.normal(0, 1, 3) + V(0, .35, 0))
            if bloom and k % 6 == 0:
                _blossom(s, bone, at, d, tall * .05, *bloom)
            else:
                _leaf(s, bone, at, d, tall * rng.uniform(.12, .20), unit(np.cross(d, V(.3, 1, .2))), "46691f", light, .7)


def grovefather(_):
    """No longer a vine: a fallen trunk that moves, with a wood growing on it."""
    s = serpent("grovefather", 243, length=5.6, girth=.400, rise=2.05, head=.360, coat="5a4a34", face="6a5840", joints=11, bend=.085, winds=1.6, neck_r=.72, lean=.46,
                thick=((0, .22, .6, 1), (.86, 1, .74, .12)), snout=.270, snout_r=.170, eye=.105, iris="c8e05a", eye_at=(.62, .20, -.60), look=(.84, .02, -.52), slant=.10, open_=.46, lid="241c12", brow=1.45, jaw=.80, cheek=.50, fangs=.3)
    rng, R, c = s.rng, s.R, s.c
    behind = lambda p: smooth(R * .35, R * .75, p[:, 2] - s.skull[2] + .35 * (s.skull[1] - p[:, 1]))
    s.grow("bark", lambda p, n: smooth(-.45, -.1, n[:, 1]) * behind(p), .050, .260, "5a4632", tilt=.10, gap=.10, vary=.45)
    for place, tall, x, leaves in ((.36, 1.05, .15, 110), (.47, 1.55, -.10, 170), (.57, .80, .30, 80), (.66, 1.20, .0, 120), (.77, .70, -.12, 70), (.87, .45, .05, 50)):
        at, along, r, bone, left, up = s.line(place)
        _sapling(s, bone, at + (up + left * x) * r * .95, tall, (x * .5, rng.uniform(-.1, .15)), leaves, 6, light="b0b84c" if tall < .9 else "8fb048", bloom=("f4f0e8", "ffffff", 5) if tall > 1.4 else None)
    top = lambda p, n: smooth(.25, .75, n[:, 1]) * behind(p)
    s.dress(1100, top, .20, .150, lift=.9, droop=.25, kind="frond", tint="4a5c2a", cells=(3,), roll=.8, sway=.3)
    s.dress(170, top, .50, .140, lift=1.0, droop=.7, kind="frond", tint="567034", cells=(0, 1, 2), roll=.3, segments=6)
    s.dress(430, lambda p, n: smooth(.35, -.1, n[:, 1]) * smooth(-.8, -.4, n[:, 1]) * (p[:, 1] > .42) * (p[:, 2] < .3), .55, .070, lift=.10, droop=1.0, tint="56602e", tip="a0a860", segments=6)
    s.dress(300, lambda p, n: smooth(-.1, -.6, n[:, 1]) * ball_mask(c(0, -.55, -.60), R * .55, R * 1.15)(p, n), .75, .070, lift=.05, droop=1.0, tint="68703a", tip="c0c488", segments=7)  # A beard.
    for m in (1, -1):
        # Boughs for antlers.
        for points, r in (([c(.45, .60, .0), c(.95, 1.30, .25), c(1.55, 1.95, .15), c(1.75, 2.75, .50)], .085), ([c(.95, 1.30, .25), c(1.05, 1.95, -.15), c(.85, 2.55, -.25)], .050), ([c(1.50, 1.90, .15), c(2.05, 2.15, .0), c(2.45, 2.60, .20)], .045), ([c(.70, .95, .1), c(1.25, 1.05, .55), c(1.65, 1.25, .95)], .045)):
            s.horn("head", [p * V(m, 1, 1) + s.skull * V(0, 0, 0) for p in points], r, "54412e", "74603f", material="bark", sides=9, blunt=.2)
            end = points[-1] * V(m, 1, 1)
            for k in range(26):
                d = unit(rng.normal(0, 1, 3) + V(0, .3, 0))
                at = end + (points[-2] * V(m, 1, 1) - end) * rng.uniform(0, .55) + rng.normal(0, .05, 3)
                _leaf(s, "head", at, d, rng.uniform(.13, .20), unit(np.cross(d, V(.3, 1, .2))), "46691f", "9cb850", .7)
        for i in range(3):  # Roots for whiskers.
            root = s.muzzle + V(m * s.snout_r * .80, -s.snout_r * (.1 + .25 * i), s.snout_r * (.1 + .5 * i))
            rope(s, "head", [root, root + V(m * .16, -.08, -.10 + .05 * i), root + V(m * .24, -.38, -.08 + .08 * i), root + V(m * .34, -.70 - .1 * i, -.18 + .12 * i)], .030 - .004 * i, .008, "6a5840", "a89468", "bark")
    for i in range(18):  # Brackets on the trunk.
        at, along, r, bone, left, up = s.line(rng.uniform(.14, .85))
        m = rng.choice([-1, 1]); k = rng.uniform(.10, .19)
        root = at + (left * m + up * rng.uniform(-.1, .6)) * r * .95
        s.horn(bone, [root - V(0, k * .16, 0), root + V(0, 0, 0), root + V(0, k * .14, 0)], k, "8a4a24", "e0b070", flat=1.0, material="wet", sides=14, blunt=.35)
    for i in range(12):  # It still puts down roots where it rests.
        at, along, r, bone, left, up = s.line(rng.uniform(s.start + .02, .92))
        m = 1 if i % 2 else -1
        start = at + left * m * r * .75 - V(0, r * .3, 0)
        rope(s, bone, [start, start + left * m * r * .5 - V(0, r * .25, 0), V(start[0], .02, start[2]) + left * m * r * .9 + along * .12, V(start[0], .015, start[2]) + left * m * r * 1.4 + along * .3], .055, .012, "5a4632", "74603f", "bark", count=20)
    s.dress(160, ball_mask(c(0, .95, .15), R * .35, R * .8), .24, .15, lift=.9, droop=.25, kind="frond", tint="4a5c2a", cells=(3,), roll=.8, sway=.3)
    for m in (1, -1):  # Brows of moss.
        s.dress(60, ball_mask(c(.62 * m, .50, -.55), R * .16, R * .34), .26, .045, lift=.35, droop=.8, tint="68703a", tip="c0c488")
    s.refine(c(0, 0, -.3), .60, 1)
    return s.name, s.build(_green(s, "46502a", "7a6848", grain="33281a"), 150)


FORMS = [mossback, elderbloom, sproutfawn, thornkin, vinelet, briarox, verdantyr, grovefather]
