"""Later forms of the Frost families."""
import numpy as np

from build_creatures import ball_mask, beast, mix, ruff, ticked
from creature_plans import SIDES, curve, leg, orb, rope, tube
from creature_sculpt import Sculpt, V, fbm, smooth, unit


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


def glacielle(_):
    """Hoarfen grown up: long-legged and still, with a crown of ice, blades of it for a mantle, and
    five tails that hold the northern lights."""
    s = beast("glacielle", 212, H=1.08, L=.98, chest=.245, waist=.170, hips=.195, neck=.40, neck_up=1.35, neck_r=.120, head=.160, snout=.135, snout_r=.048, leg=.056, foot=.068,
              coat="cfdce8", face="e2eaf2", legs="8fa6bc", tail=1.15, tail_r=(.05, .085, .035), tail_up=(.35, .30, .05, -.25), tail_color="d6e4f0", eye=.165, iris="58d8d0", eye_at=(.57, .13, -.61), look=(.82, .02, -.58),
              slant=.26, open_=.50, lid="2a3644", fur=.80, face_fur=.24, leg_fur=.36, nose="2a2c38", cheek=.46, jaw=.62, claw="7fa0bc", claw_size=1.2,
              ear=(.255, .054, (.30, 1, .30), .74, "a4b8cc", "b8a8b4", dict(edge="f2f9ff", blunt=.15)), detail=118)
    c = s.c
    hues = ("56f0b0", "4ad8e8", "7ab0ff", "a48cff", "5af0c8")
    s.dress(1100, ruff(s, 1.25), .27, .042, lift=.40, droop=.45, tint="b4c8da", tip="f8fdff", spread=.24)
    s.dress(420, lambda p, n: smooth(.2, -.4, n[:, 1]) * (p[:, 1] > s.H * .72) * (np.abs(p[:, 0]) < .18), .17, .036, lift=.2, droop=.8, tint="d0dce6", tip="ffffff", spread=.2)
    # Five tails, spread like a fan. Colour runs out along each.
    for i in range(5):
        lean = (i - 2) / 2
        at = s.tail[0]
        for k in range(4):
            step = V(lean * (.17 - .02 * k), .13 - .055 * k - .05 * abs(lean), .25 - .02 * k)
            if i != 2:
                s.limb(f"tail_{k + 1}", at, at + step, .050 - .008 * k, .046 - .010 * k, "d2e0ec", .9, .04)
            at = at + step
            s.dress(105, ball_mask(at, .08, .22), .30 + .05 * k, .056, lift=.35, droop=.05, tint="bcd0e2", tip=hues[i], glow=.12 + .16 * k, spread=.26, sway=1.6)
    # The crown stands in a half ring behind the ears.
    for i in range(9):
        a = np.pi * (i + .5) / 9
        k = .55 + .45 * np.sin(a) + (.12 if i % 2 == 0 else 0)
        s.crystal("head", c(np.cos(a) * .62, .62 + np.sin(a) * .40, .10), V(np.cos(a) * .85, .45 + np.sin(a), .22), .43 * k, .024, "7ac8e6", "f2fdff", .40)
    for m in (1, -1):  # Blades of ice lie back from the shoulders, like folded wings.
        for i in range(7):
            t = i / 6
            at = V(m * s.chest * (.52 + .20 * t), s.H + s.chest * (.86 - .62 * t), s.front[2] + .10 + .07 * i)
            s.crystal("spine", at, V(m * (.55 + .25 * t), .75 - .50 * t, 1.05), .50 - .040 * i, .026, "6fb6dc", "effbff", .32)
        for i in range(4):
            s.crystal("head", c(m * .66, -.22 + i * .14, .16), V(m * .9, .1 + i * .18, 1.2), .13 - .015 * i, .012, "7fb2d8", "eef9ff", .28)
        for y in (.30, .62):  # Bracelets of frost.
            for i in range(5):
                a = i / 5 * 2 * np.pi
                leg = V(m * s.chest * .61, s.H * y * .72, -s.L * .37)
                s.crystal(f"front_{'l' if m > 0 else 'r'}_{'foot' if y < .5 else 'lower'}", leg + V(np.cos(a), 0, np.sin(a)) * .040, V(np.cos(a), .9, np.sin(a)), .075, .010, "7ac8e6", "f2fdff", .3)
    _ice_crest(s, 22, .20, (.0, .75))
    base = _frost_coat(s, "8fb0cc", "f6fafd", "5a9cc0")

    def coat(p, n, color, fur, rng):
        color, fur = base(p, n, color, fur, rng)
        band = smooth(.16, .03, np.abs(np.sin(p[:, 2] * 7 + 2.2 * p[:, 1] + .6 * fbm(p, rng, 4)))) * smooth(.05, .5, n[:, 1] + .3) * (p[:, 2] > s.front[2] + .1) * (p[:, 1] > s.H * .8)
        color = mix(color, "62e0d0", band * .55)
        s.glow[:] = np.maximum(s.glow, band * .22)
        return color, fur
    return s.name, s.build(coat, s.detail)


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



# --- The Chillbit family: many legs, and more ice in each of them than in the last ---

ICE, RIME, DEEP = "8fc4e6", "f2fbff", "2c6ea8"


def _icicles(s, bone, at, way, count, long, r, spread=.5, color=ICE, glow=.18):
    way = unit(np.array(way, float))
    for i in range(count):
        d = unit(way + s.rng.normal(0, spread, 3) * (i > 0))
        k = 1 if i == 0 else s.rng.uniform(.4, .8)
        s.crystal(bone, at - d * r * .5, d, long * k, r * (.6 + .4 * k), color, RIME, glow)


def chillbit(_):
    """A frozen drop on eight thin legs, all knees, with four eyes that are never all shut."""
    s = Sculpt("chillbit", 290)
    s.material = "wet"
    pale, blue, dark = "b4d2e6", "5d93bd", "1c3850"
    s.bone("root", V(0, .19, .02)); s.bone("spine", V(0, .19, -.02), "root"); s.bone("neck", V(0, .19, -.06), "spine"); s.bone("head", V(0, .19, -.08), "neck")
    s.limb("root", V(0, .205, .09), V(0, .200, .03), .070, .078, pale, 0, .04, (1.05, 1.0, 1))
    skull, R = V(0, .185, -.095), .064
    s.ball("head", skull, R, pale, 0, .035, (1.12, .92, 1.0))
    s.eye(skull + V(.034, .010, -.045), .0215, "3aa8f0", (.52, .10, -.84), 1.0, "16283a", .94, .02, proud=.55)
    s.bone("jaw", skull + V(0, -.03, -.03), "head")
    for m in (1, -1):
        orb(s, "head", skull + V(m * .048, .040, -.022), .0095, "0e2438", "7ad0ff", .1)
        s.crystal("jaw", skull + V(m * .016, -.036, -.046), V(-m * .25, -1, -.35), .034, .0065, ICE, RIME, .2)
    for i, (z, reach) in enumerate(((-.050, -.115), (-.015, -.045), (.020, .040), (.055, .120))):
        hip, knee, ankle, toe = V(.050, .185, z), V(.125, .285 - .012 * i, z + reach * .55), V(.180, .085, z + reach), V(.205, .003, z + reach * 1.15)
        leg(s, i + 1, hip, knee, ankle, toe, (.0165, .0105, .0075), blue, tip=RIME)
        for side, n in SIDES:  # An icicle on every elbow.
            m = V(side, 1, 1)
            s.crystal(f"leg_{i + 1}_{n}_lower", knee * m, V(side * .35, 1, reach), .052, .0085, ICE, RIME, .2)
            s.crystal(f"leg_{i + 1}_{n}_lower", (knee + (ankle - knee) * .5) * m, V(side * .8, -.2, reach), .026, .0055, ICE, RIME, .2)
    for x, z, k in ((0, .05, 1), (.028, .02, .7), (-.030, .035, .75), (.018, .095, .8), (-.020, .100, .6), (0, .125, .7)):
        s.crystal("root", V(x, .262 - abs(x) * .4 - max(z - .06, 0) * .35, z), V(x * 9, 1, .35 + z * 5), .085 * k, .0125 * k + .003, ICE, RIME, .2)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 20)
        color = mix(color, RIME, smooth(.2, .9, n[:, 1] + .3 * noise) * .7 * (p[:, 1] > .15))
        color = mix(color, blue, smooth(-.1, -.8, n[:, 1]) * .7)
        web = smooth(.10, .03, np.abs(noise)) * (p[:, 1] > .13)
        color = mix(color, DEEP, web * .45)
        return color, fur * 0
    s.refine(skull, R * 1.6, 1)
    return s.name, s.build(coat, 135)


def cryowolf(_):
    """Low, long and furred, with six feet for a sheet of ice and a fringe of icicles."""
    s = Sculpt("cryowolf", 291)
    grey, white, dark = "93a9bc", "e8f0f6", "46586a"
    H = .47
    s.bone("root", V(0, H, .10)); s.bone("spine", V(0, H, -.12), "root"); s.bone("neck", V(0, H + .02, -.34), "spine"); s.bone("head", V(0, H + .02, -.46), "neck")
    line = [V(0, H - .02, .42), V(0, H + .03, .20), V(0, H + .02, -.02), V(0, H + .02, -.22), V(0, H + .02, -.38)]
    radii = [.095, .150, .125, .165, .120]
    tube(s, line, radii, ["root", "root", "spine", "spine"], grey, .8, .5, (1.08, .92, 1))
    s.limb("neck", V(0, H + .02, -.36), V(0, H + .01, -.48), .115, .095, grey, .9, .05)
    skull, R = V(0, H + .020, -.545), .112
    s.ball("head", skull, R, grey, .4, .05, (1.22, .78, 1.0))  # Broad and flat, like a pike's.
    s.limb("head", skull + V(0, -.018, -.06), skull + V(0, -.030, -.165), .066, .050, white, .2, .03, (1.30, .66, 1))
    s.eye(skull + V(.082, .034, -.062), .0230, "8ae4ff", (.78, .30, -.55), .4, "1c2630", .72, .24, proud=.50)
    s.bone("jaw", skull + V(0, -.042, -.02), "head")
    s.limb("jaw", skull + V(0, -.052, -.05), skull + V(0, -.060, -.155), .046, .034, white, .2, .012, (1.4, .55, 1))
    for m in (1, -1):
        orb(s, "head", skull + V(m * .108, .030, -.005), .0110, "10222e", "8ae4ff", .15)
        orb(s, "head", skull + V(m * .046, .058, -.085), .0080, "10222e", "8ae4ff", .15)
        for i in range(3):  # Teeth of ice, shut like a trap.
            s.crystal("head", skull + V(m * (.022 + .024 * i), -.050 + .004 * i, -.200 + .022 * i), V(m * .1, -1, -.1), .052 - .008 * i, .0085, ICE, RIME, .15)
        s.ear("head", skull + V(m * .070, .060, .030), skull + V(m * .155, .125, .135), .032, .6, dark, "b0bcc8", mirror=False, edge="f4faff")
    orb(s, "head", skull + V(0, -.010, -.212), .0150, "20262e", "48525e", 0, squash=(1.3, .8, 1))
    for i, (z, reach) in enumerate(((-.27, -.16), (-.02, .00), (.25, .16))):
        leg(s, i + 1, V(.105, H - .02, z), V(.245, H + .115, z + reach * .55), V(.300, .135, z + reach), V(.325, .008, z + reach * 1.15 - .045), (.056, .031, .019), "6f8598", "root" if z > 0 else "spine", tip="b8dcf0", fur=.45, claw=1.0)
        for side, n in SIDES:
            m = V(side, 1, 1)
            knee, ankle = V(.245, H + .115, z + reach * .55), V(.300, .135, z + reach)
            _icicles(s, f"leg_{i + 1}_{n}_lower", (knee + V(.02, .01, .01)) * m, V(side * .3, 1, reach * 2 + .2), 4, .125, .016)
            for j in range(3):
                q = ankle + (V(.325, .008, z + reach * 1.15 - .045) - ankle) * .55
                s.horn(f"leg_{i + 1}_{n}_foot", [q * m, (q + V(.018 * (j - 1) + .01, -.02, -.055)) * m, (q + V(.030 * (j - 1) + .012, -.062, -.080)) * m], .0100, "6a8296", RIME, sides=6)
    # A whip of a tail, sheathed in ice.
    at, parent = V(0, H - .01, .46), "root"
    pts = curve([at, V(0, H + .06, .62), V(0, H + .19, .78), V(0, H + .36, .84)], 13)
    for i in range(3):
        s.bone(f"tail_{i + 1}", pts[i * 4], parent); parent = f"tail_{i + 1}"
    tube(s, pts, np.linspace(.075, .018, 13), [f"tail_{i // 4 + 1}" for i in range(12)], grey, .7, .4)
    for i in range(3, 13):
        _icicles(s, f"tail_{min((i - 1) // 4 + 1, 3)}", pts[i], unit(pts[min(i + 1, 12)] - pts[i - 1]) + V(0, .35, .25), 3, .10 + .012 * i, .013, .55)
    for i in range(26):
        z = s.rng.uniform(-.30, .30)
        x = s.rng.normal(0, .045)
        s.crystal("spine" if z < 0 else "root", V(x, H + .135 - x * x * 5, z), V(x * 9, 1, .8), s.rng.uniform(.05, .12), .0105, ICE, RIME, .18)
    s.dress(900, lambda p, n: smooth(.35, -.2, n[:, 1]) * (np.abs(p[:, 0]) < .19) * (p[:, 1] > H - .20) * (p[:, 2] > -.42), .13, .030, lift=.2, droop=.9, tint="b9cad8", tip="ffffff", spread=.3)
    s.dress(1000, lambda p, n: smooth(.19, .23, np.abs(p[:, 0])) * smooth(.10, .16, p[:, 1]), .060, .016, lift=.30, droop=.5, tint="6d8396", tip="e4eef6", spread=.3)
    s.dress(1300, lambda p, n: (np.abs(p[:, 0]) < .19) * smooth(-.2, .2, n[:, 1]) * (p[:, 2] > -.50), .085, .024, lift=.35, droop=.2, tint="7d94a8", tip="f4faff", spread=.3)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 7)
        color = ticked(color, p, rng, 12, .12)
        color = mix(color, dark, smooth(.45, .95, n[:, 1] + .3 * noise) * (np.abs(p[:, 0]) < .20) * .6)
        color = mix(color, white, smooth(0, -.6, n[:, 1]) * (np.abs(p[:, 0]) < .20) * .9)
        q = (p - skull) / R
        color = mix(color, "2a3846", smooth(.42, .20, np.linalg.norm((np.abs(q) - V(.75, .30, .55)) * V(.8, 1.3, .6), axis=1)) * .7)
        return color, fur
    s.refine(skull, R * 1.8, 1)
    return s.name, s.build(coat, 150)


def borealisk(_):
    """An eight-legged basilisk of clear ice. The dark river inside it still runs, and lights
    move over it at night."""
    s = Sculpt("borealisk", 292)
    s.material = "wet"
    ice, dark = "7fb6d6", "173a58"
    hues = ("58f0a8", "48d8e0", "7a9cff", "b078ff")
    pts = curve([V(0, .60, -.62), V(0, .50, -.36), V(0, .46, .0), V(0, .46, .42), V(0, .34, .86), V(0, .16, 1.34), V(0, .07, 1.86)], 25)
    k = np.linspace(0, 1, 25)
    radii = np.interp(k, (0, .16, .36, .52, 1), (.095, .165, .190, .150, .016))
    s.bone("root", pts[9]); s.bone("spine", pts[6], "root"); s.bone("neck", pts[3], "spine"); s.bone("head", pts[1], "neck")
    parent = "root"
    for i in range(3):
        s.bone(f"tail_{i + 1}", pts[13 + 4 * i], parent); parent = f"tail_{i + 1}"
    names = ["neck"] * 3 + ["spine"] * 5 + ["root"] * 5 + ["tail_1"] * 4 + ["tail_2"] * 4 + ["tail_3"] * 3
    body = tube(s, pts, radii, names, ice, 0, .6, (1.18, .92, 1))
    skull, R = V(0, .635, -.745), .118
    s.ball("head", skull, R, ice, 0, .06, (1.05, .85, 1.15))
    s.limb("head", skull + V(0, -.004, -.07), skull + V(0, -.028, -.235), .080, .046, ice, 0, .04, (1.15, .75, 1))
    s.eye(skull + V(.078, .034, -.062), .0290, "ffe06a", (.80, .16, -.56), .3, "12283c", .70, .26, proud=.46)
    s.bone("jaw", skull + V(0, -.050, .0), "head")
    s.limb("jaw", skull + V(0, -.062, -.02), skull + V(0, -.070, -.215), .056, .034, "a8cfe4", 0, .012, (1.2, .55, 1))
    for m in (1, -1):
        for i in range(4):
            s.crystal("head" if i % 2 else "jaw", skull + V(m * (.050 - .006 * i), -.052, -.215 + .045 * i), V(m * .15, -1 if i % 2 else 1, -.1), .034, .0060, ICE, RIME, .1)
    # A crown of blades: a basilisk is a king.
    for i in range(9):
        a = (i - 4) / 4 * 1.25
        s.crystal("head", skull + V(np.sin(a) * .080, .062 + np.cos(a) * .022, .040), V(np.sin(a) * 1.0, .95 + .2 * np.cos(a), .75), .27 - .10 * abs(a), .0190, "5aa6d8", RIME, .25)
    for i, (z, reach) in enumerate(((-.36, -.22), (-.08, -.06), (.20, .10), (.46, .24))):
        hip, knee, ankle, toe = V(.130, .38, z), V(.390, .56, z + reach * .55), V(.500, .150, z + reach), V(.535, .010, z + reach * 1.1 - .06)
        leg(s, i + 1, hip, knee, ankle, toe, (.062, .042, .028), "6aa4c8", "spine" if z < .1 else "root", tip=RIME, claw=1.0)
        for side, n in SIDES:
            m = V(side, 1, 1)
            _icicles(s, f"leg_{i + 1}_{n}_lower", knee * m, V(side * .5, 1, .5), 4, .17, .020)
            for j in (-1, 0, 1):
                q = ankle + (toe - ankle) * .7
                s.crystal(f"leg_{i + 1}_{n}_foot", q * m, V(side * (.4 + j * .5), -.45, -1), .115, .0125, ICE, RIME, .1)
    for i in range(34):  # Northern lights stand along its back.
        t = .06 + .90 * i / 34
        at, along, r, bone, left, up = body(t)
        size = .30 * np.sin(np.pi * min(t * 1.05, 1)) ** .7 + .03
        s.crystal(bone, at + up * r * .72, up + along * .9 * (1 if along[2] > 0 else -1) + left * .25 * (-1) ** i, size, .024 * (.5 + size * 2), hues[i % 4], "e8fff8", .32)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        # The river, seen through the flank: dark water with light on it.
        t = p[:, 2] * 5 + 1.6 * noise
        middle = np.interp(p[:, 2], pts[:, 2], pts[:, 1])
        river = smooth(.62, .34, np.abs((p[:, 1] - middle) / np.interp(p[:, 2], pts[:, 2], radii) - .30 - .16 * np.sin(t))) * (np.abs(p[:, 0]) < .24) * (p[:, 2] > -.55)
        color = mix(color, dark, river * .85)
        gleam = river * smooth(.80, .97, np.sin(p[:, 2] * 34 + 6 * noise + p[:, 1] * 30))
        color = mix(color, "7af0e0", gleam)
        color = mix(color, RIME, smooth(.35, .95, n[:, 1] + .25 * noise) * .75)
        crack = smooth(.05, .015, np.abs(fbm(p, rng, 9))) * (1 - river)
        color = mix(color, RIME, crack * .6)
        s.glow[:] = np.maximum(s.glow, gleam * .5)
        return color, fur * 0
    s.refine(skull, R * 1.9, 1)
    return s.name, s.build(coat, 175)


def winterfang(_):
    """It walks on four legs and carries two scythes of ice folded in front of it, like
    something that is praying. The fangs reach below the chin."""
    s = Sculpt("winterfang", 293)
    white, blue, dark = "dce8f0", "7494b0", "26323e"
    y = .86
    s.bone("root", V(0, y, .30)); s.bone("spine", V(0, y + .02, .02), "root"); s.bone("neck", V(0, y + .28, -.30), "spine"); s.bone("head", V(0, y + .48, -.42), "neck")
    tube(s, [V(0, y - .10, .98), V(0, y - .03, .62), V(0, y - .02, .28), V(0, y + .06, -.02), V(0, y + .24, -.24), V(0, y + .44, -.38)], [.075, .200, .205, .185, .205, .130], ["root", "root", "spine", "spine", "neck"], white, .7, .5, (1.0, .95, 1))
    skull, R = V(0, y + .535, -.485), .160
    s.ball("head", skull, R, white, .35, .06, (1.05, .92, 1.05))
    s.limb("head", skull + V(0, -.020, -.09), skull + V(0, -.050, -.260), .100, .072, white, .2, .04, (1.15, .85, 1))
    s.eye(skull + V(.096, .038, -.108), .0340, "4ac0ff", (.66, .10, -.74), .35, "18222c", .64, .30, proud=.46)
    s.bone("jaw", skull + V(0, -.080, -.01), "head")
    s.limb("jaw", skull + V(0, -.100, -.05), skull + V(0, -.125, -.225), .066, .046, white, .2, .012, (1.15, .6, 1))
    orb(s, "head", skull + V(0, -.012, -.328), .0230, "222a34", "4c5866", 0, squash=(1.35, .8, 1))
    for m in (1, -1):
        s.crystal("head", skull + V(m * .056, -.075, -.262), V(m * .12, -1, -.05), .300, .0240, "a4d4ee", RIME, .15)  # The fangs.
        s.crystal("head", skull + V(m * .026, -.090, -.305), V(m * .04, -1, -.10), .075, .0120, ICE, RIME, .15)
        s.horn("head", [skull + V(m * .100, .100, .02), skull + V(m * .235, .230, .10), skull + V(m * .230, .420, .16), skull + V(m * .140, .560, .10)], .0380, "5a7890", RIME, "horn", rings=.3)
        for i in range(5):  # A ruff of blades behind the jaw.
            s.crystal("neck", skull + V(m * .130, -.020 - .060 * i, .100), V(m * 1.0, .45 - .28 * i, .75), .24 - .015 * i, .0200, ICE, RIME, .2)
        s.ear("head", skull + V(m * .125, .070, .055), skull + V(m * .290, .085, .180), .044, .6, blue, "c8d4de", mirror=False, edge="ffffff")
    for side, n in SIDES:  # The scythes.
        m = V(side, 1, 1)
        a, b, w = V(.185, y + .22, -.26), V(.330, y + .42, -.62), V(.300, y - .10, -.86)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", w * m, f"arm_{n}_lower")
        s.limb(f"arm_{n}_upper", a * m, b * m, .088, .050, white, .6, .05)
        s.limb(f"arm_{n}_lower", b * m, w * m, .052, .050, "93adc4", .3, .03)
        _icicles(s, f"arm_{n}_lower", b * m, V(side * .3, 1, -.3), 5, .22, .024, .4)
        blade = curve([w + V(0, .06, -.02), w + V(.02, .10, -.30), w + V(-.02, -.10, -.62), w + V(-.10, -.52, -.76)], 16)
        t = np.linspace(0, 1, 16)
        inner = blade + np.stack([0 * t, -.150 * np.sin(np.pi * (t * .92 + .08)) - .02, .115 * np.sin(np.pi * (t * .92 + .08))], 1)
        rope(s, f"hand_{n}", [q * m for q in blade], .036, .008, "6fb0da", RIME, "crystal", 6, 26, .12, .7)
        s.membrane([f"hand_{n}"] * 16, blade * m, inner * m, "7cbce2", "f4fcff", "crystal")
        for i in range(2, 14, 2):
            s.crystal(f"hand_{n}", inner[i] * m, unit(inner[i] - blade[i]) * m, .055, .011, ICE, RIME, .2)
    for i, (z, reach) in enumerate(((.10, -.12), (.62, .22))):
        hip, knee, ankle, toe = V(.150, y - .06, z), V(.340, y + .02, z + reach * .5), V(.370, .270, z + reach + .06), V(.395, .012, z + reach - .06)
        leg(s, i + 1, hip, knee, ankle, toe, (.105, .054, .032), "93adc4", "root", tip=RIME, fur=.5, claw=1.0)
        for side, n in SIDES:
            m = V(side, 1, 1)
            _icicles(s, f"leg_{i + 1}_{n}_lower", knee * m, V(side * .5, 1, .6), 4, .20, .024)
            for j in (-1, 0, 1):
                q = ankle + (toe - ankle) * .82
                s.crystal(f"leg_{i + 1}_{n}_foot", q * m, V(side * (.15 + j * .55), -.30, -1), .155, .0180, ICE, RIME, .1)
    at, parent = V(0, y - .08, .96), "root"
    pts = curve([at, V(0, y - .14, 1.22), V(0, y - .02, 1.52), V(0, y + .24, 1.70)], 13)
    for i in range(3):
        s.bone(f"tail_{i + 1}", pts[i * 4], parent); parent = f"tail_{i + 1}"
    tube(s, pts, np.linspace(.080, .030, 13), [f"tail_{i // 4 + 1}" for i in range(12)], white, .7, .4)
    for i in range(1, 13):
        _icicles(s, f"tail_{min((i - 1) // 4 + 1, 3)}", pts[i], V(0, 1, .5), 3, .13 + .016 * i, .018, .4)
    for i in range(15):
        z = -.18 + i * .072
        s.crystal("spine" if z < .15 else "root", V(.05 * (-1) ** i, np.interp(z, (-.2, .1, .3, .8), (y + .36, y + .22, y + .16, y + .13)) - .02, z), V(.25 * (-1) ** i, 1, .8), .26 - .010 * i, .0230, ICE, RIME, .2)
    trunk = lambda p: (np.abs(p[:, 0]) < .23) * (p[:, 1] > y - .30) * (p[:, 2] > -.40)
    s.dress(1500, lambda p, n: trunk(p) * smooth(-.6, 0, n[:, 1]), .15, .032, lift=.4, droop=.35, tint="b4c6d4", tip="ffffff", spread=.25)
    s.dress(1300, lambda p, n: smooth(.22, .27, np.abs(p[:, 0])) * smooth(.20, .32, p[:, 1]), .095, .022, lift=.30, droop=.55, tint="8aa2b8", tip="f2f8fc", spread=.3)
    s.dress(700, lambda p, n: trunk(p) * smooth(.1, -.4, n[:, 1]), .26, .040, lift=.2, droop=.9, tint="c4d2de", tip="ffffff", spread=.2)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        color = ticked(color, p, rng, 8, .10)
        bars = smooth(.55, .85, np.sin(p[:, 2] * 15 + 1.5 * noise)) * smooth(-.1, .4, n[:, 1]) * trunk(p)
        color = mix(color, dark, bars * .75)
        q = (p - skull) / R
        color = mix(color, dark, smooth(.40, .16, np.linalg.norm((np.abs(q) - V(.62, .22, .70)) * V(.8, 1.4, .7), axis=1)) * .75)
        color = mix(color, dark, smooth(.18, .06, np.abs(q[:, 0])) * smooth(.3, .8, q[:, 1]) * (q[:, 2] < .8) * (q[:, 1] < 1.4) * .6)
        return color, fur
    s.refine(skull, R * 2.0, 1)
    return s.name, s.build(coat, 165)


def nullglacier(_):
    """An iceberg that has got up. Eight pillars, a cliff for a face, and a cave for a mouth
    with something blue a long way down in it."""
    s = Sculpt("nullglacier", 294)
    s.material = "wet"
    ice, dark, deep = "9cc8e0", "2a5a80", "0e2c48"
    y = 1.05
    s.bone("root", V(0, y, .30)); s.bone("spine", V(0, y, -.20), "root"); s.bone("neck", V(0, y + .05, -.72), "spine"); s.bone("head", V(0, y + .05, -.82), "neck")
    s.limb("root", V(0, y, .95), V(0, y + .12, .40), .32, .52, ice, 0, .15, (1.10, .85, 1))
    s.limb("spine", V(0, y + .12, .40), V(0, y + .12, -.40), .54, .50, ice, 0, .15, (1.12, .90, 1))
    s.limb("head", V(0, y + .08, -.52), V(0, y + .02, -1.02), .44, .30, ice, 0, .14, (1.12, .95, 1))
    skull, R = V(0, y + .05, -.98), .32
    s.cut(skull + V(-.17, -.105, -.34), skull + V(.17, -.105, -.34), .070, .070, deep, .015)
    s.cut(skull + V(0, -.110, -.38), skull + V(0, -.08, -.02), .125, .060, "0a5a8c", .02, (1.5, .75, 1))
    s.bone("jaw", skull + V(0, -.12, .02), "head")
    s.limb("jaw", skull + V(0, -.240, -.02), skull + V(0, -.250, -.27), .150, .100, ice, 0, .02, (1.55, .60, 1))
    s.crystal("head", skull + V(0, -.10, .0), V(0, .1, -1), .13, .070, "1a8ad8", "9ae8ff", .9)  # The light down there.
    for side, n in SIDES:
        m = V(side, 1, 1)
        for i in range(5):
            x = .045 + .058 * i
            s.crystal("head", (skull + V(x, -.030, -.325 + .030 * i)) * m, V(0, -1, -.05), .115 + .05 * (i % 2), .021, ICE, RIME, .1)
            s.crystal("jaw", (skull + V(x + .02, -.215, -.300 + .032 * i)) * m, V(0, 1, -.05), .085 + .04 * ((i + 1) % 2), .019, ICE, RIME, .1)
        s.crystal("head", (skull + V(.13, .150, -.235)) * m, V(side * .9, .28, -.25), .28, .055, "5e9cc4", RIME, .05)  # A shelf of a brow.
        s.crystal("head", (skull + V(.235, -.04, -.16)) * m, V(side * 1, -.25, .65), .42, .065, ICE, RIME, .12)
    s.eye(skull + V(.170, .070, -.245), .0480, "8af4ff", (.58, .02, -.82), .5, "143248", .60, .22, proud=.40)
    for i, (z, reach) in enumerate(((-.42, -.18), (-.08, -.02), (.26, .08), (.62, .24))):
        hip, knee, ankle, toe = V(.42, y - .10, z), V(.66, y - .22, z + reach * .6), V(.70, .30, z + reach), V(.71, .015, z + reach - .03)
        leg(s, i + 1, hip, knee, ankle, toe, (.190, .165, .150), "86b8d4", "spine" if z < .1 else "root", tip=RIME, claw=.5)
        for side, n in SIDES:
            m = V(side, 1, 1)
            s.limb(f"leg_{i + 1}_{n}_foot", (ankle + V(0, -.08, 0)) * m, (toe + V(0, .085, 0)) * m, .150, .185, "86b8d4", 0, .05, (1, .8, 1))
            _icicles(s, f"leg_{i + 1}_{n}_upper", (knee + V(.06, .08, 0)) * m, V(side * .8, .9, reach), 5, .30, .045, .35)
            for j in range(5):  # A skirt of icicles round every pillar.
                a = j / 5 * np.pi - .2
                s.crystal(f"leg_{i + 1}_{n}_lower", (knee + V(np.sin(a) * .145, -.16, -np.cos(a) * .145)) * m, V(side * np.sin(a) * .12, -1, -np.cos(a) * .12), .22 + .08 * (j % 2), .026, ICE, RIME, .1)
    # The berg itself: peaks that lean together, tallest in the middle.
    for i in range(58):
        x, z = s.rng.normal(0, .26), s.rng.uniform(-.62, 1.05)
        high = np.sqrt(max(1 - (x / .60) ** 2, .02)) * np.interp(z, (-.7, -.2, .4, 1.05), (.38, .46, .46, .22))
        tall = (.72 * np.exp(-((z - .05) / .42) ** 2 - (x / .24) ** 2) + .20) * s.rng.uniform(.65, 1.15)
        s.crystal("spine" if z < .1 else "root", V(x, y + .10 + high - .08, z), V(x * 1.4, 1, (z - .05) * .55), tall + .06, .055 + .085 * tall, ("6aa6cc", "4a8cba", "8cc4e2")[i % 3], RIME, .10)
    s.bone("orbit_1", V(0, y + 1.05, .05), "spine")
    for i in range(12):  # Snow that never lands.
        a = i / 12 * 2 * np.pi
        s.crystal("orbit_1", V(np.sin(a) * (.72 + .1 * (i % 3)), y + .85 + .22 * np.sin(i * 1.9), .05 - np.cos(a) * (.72 + .1 * (i % 3))), V(*s.rng.normal(0, 1, 3)), .10 + .03 * (i % 3), .028, ICE, RIME, .35)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.4)
        layers = smooth(.45, .9, np.sin(p[:, 1] * 26 + p[:, 2] * 5 + 3 * noise)) * smooth(.8, .3, np.abs(n[:, 1]))
        color = mix(color, dark, layers * .55)
        color = mix(color, "4a90be", smooth(.0, -.8, n[:, 1]) * .7)
        color = mix(color, "f4fbff", smooth(.35, .8, n[:, 1] + .3 * noise) * .9)
        crack = smooth(.045, .012, np.abs(fbm(p, rng, 5)))
        color = mix(color, "38b0f0", crack * .8)
        s.glow[:] = np.maximum(s.glow, crack * .30)
        return color, fur * 0
    s.grow("crystal", lambda p, n: smooth(-.45, -.15, n[:, 1]) * (p[:, 1] > y - .18) * (p[:, 2] > -.70) * (np.abs(p[:, 0]) < .66), .060, .30, None, tilt=.32, gap=.05, vary=.5)
    s.refine(skull, R * 1.6, 1); s.refine(V(0, y + .2, .1), .85, 1)
    return s.name, s.build(coat, 160)


FORMS = [hoarfen, glacielle, snowcalf, drifthorn, chillbit, cryowolf, borealisk, winterfang, nullglacier]
