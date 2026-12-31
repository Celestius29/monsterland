"""The families of Ember that came later: basalt reptiles, and insects with fire in them."""
import numpy as np

from build_creatures import ball_mask, beast, fangs, mix, ruff, ticked
from creature_plans import SIDES, curve, feeler, leg, orb, prism, sail, smile, strand
from creature_sculpt import Sculpt, V, fbm, rgb, smooth, unit


def solflarion(_):
    """Pyremane grown up: heavy in the shoulder, short in the face, with a standing corona for a
    mane, horns of slag and a tail that has split into three."""
    s = beast("solflarion", 210, H=1.16, L=1.18, chest=.350, waist=.225, hips=.255, neck=.25, neck_up=1.20, neck_r=.205, head=.215, snout=.120, snout_r=.080, leg=.086, foot=.100,
              coat="7a4420", face="8a5428", legs="17100d", tail=.95, tail_r=(.065, .085, .05), tail_up=(-.15, -.05, .25, .55), tail_color="6a3a1c",
              eye=.165, iris="ffd23a", pupil=.40, eye_at=(.52, .14, -.70), look=(.58, .02, -.80), slant=.30, open_=.50, brow=1.18, fur=.55, face_fur=.26, leg_fur=.25, tail_fur=.9,
              cheek=.52, jaw=.78, claw="d8863a", claw_size=1.45, ear=(.150, .070, (.62, 1, .20), .55, "1a100c", "9a6a48"), detail=128)
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        color = ticked(color, p, rng, 5)
        q = (p - s.skull) / R
        color = mix(color, "e2b46a", smooth(.15, .9, n[:, 1] + .3 * noise) * (p[:, 2] > s.front[2]) * .75)
        color = mix(color, "f2dcae", smooth(-.10, -.34, q[:, 1]) * smooth(.6, .2, q[:, 2]) * .85)
        color = mix(color, "120c0a", smooth(s.H * .66, s.H * .34, p[:, 1] + .05 * noise))
        # Rays run back from the shoulders, and burn at their edges.
        ray = np.abs(np.sin(6.0 * np.arctan2(p[:, 1] - s.H * .9, p[:, 2] - s.front[2] - .1) + .5 * noise))
        flank = smooth(.18, .26, np.abs(p[:, 0])) * smooth(s.H * .62, s.H * .8, p[:, 1]) * (p[:, 2] > s.front[2])
        rays = smooth(.30, .06, ray) * flank
        color = mix(color, "2a130a", smooth(.62, .30, ray) * flank * .7)
        color = mix(color, "ff8a24", rays)
        a, b = fbm(p, rng, 5.0), fbm(p, rng, 9)
        crack = smooth(.10, .02, np.abs(a + .25 * b)) * smooth(s.H * .74, s.H * .40, p[:, 1]) * smooth(.06, .16, p[:, 1])
        color = mix(color, "ff7a1c", crack)
        s.glow[:] = np.maximum(s.glow, np.maximum(rays * .45, crack * .5))
        return color, fur * (1 - .7 * crack)
    # The corona stands straight out from the neck, like the sun's at an eclipse.
    mane = ruff(s, .95)
    s.dress(1500, lambda p, n: mane(p, n) * smooth(-.5, .1, n[:, 1]), .46, .070, lift=1.0, droop=.02, tint="c2521a", tip="ffd86a", glow=.42, spread=.16, segments=5)
    s.dress(800, lambda p, n: mane(p, n) * smooth(.3, -.4, n[:, 1]), .34, .062, lift=.7, droop=.3, tint="4a1c0e", tip="e0701e", glow=.16, spread=.2, segments=5)
    middle = s.front + V(0, s.chest * .62, -.03)
    axis = unit(V(0, .75, -1.0))
    side = V(1, 0, 0)
    up = np.cross(side, axis)
    up = up if up[1] > 0 else -up
    for i in range(15):  # Long flares between the hair.
        a = np.pi * (-.14 + 1.28 * i / 14)
        out = side * np.cos(a) + up * np.sin(a)
        k = .72 + .28 * np.sin(a) + (.16 if i % 2 == 0 else 0)
        root = middle + out * .22
        for turn in (0, 1.2):  # Two crossed tongues of flame.
            face = unit(np.cos(turn) * V(0, 0, 1) + np.sin(turn) * np.cross(out, V(0, 0, 1)))
            s.card("neck", root, root + out * .60 * k + V(0, .03, .22), .150 * k, .05, face, "a82a08", "ffb02a", "feather", 2, glow=.85, fold=.004, segments=8)
    # Horns of cooled slag, swept back over the crown.
    s.horn("head", [c(.42, .66, -.18), c(.62, 1.05, .10), c(.78, 1.30, .55), c(.72, 1.62, 1.02)], .056, "1b1412", "ff9a3a", mirror=True, glow=.30, rings=.05, sides=12)
    s.horn("head", [c(0, .80, -.42), c(0, 1.12, -.22), c(0, 1.38, .16)], .034, "1b1412", "ffb650", glow=.35, rings=.05, sides=10)
    # Two more tails leave the first where it bends.
    for m in (1, -1):
        at = s.tail[1]
        for k in range(3):
            step = V(m * (.16 - .03 * k), .02 + .05 * k, .23)
            s.limb(f"tail_{k + 2}", at, at + step, .058 - .010 * k, .048 - .012 * k, "5a2e16", .9, .05)
            at = at + step
        s.dress(300, ball_mask(at, .10, .26), .34, .060, lift=.35, droop=-.15, tint="5a2410", tip="ffb040", glow=.45, spread=.3)
    s.dress(420, ball_mask(s.tail[4], .10, .28), .38, .062, lift=.35, droop=-.15, tint="5a2410", tip="ffc85a", glow=.5, spread=.3)
    s.dress(360, lambda p, n: smooth(.10, .03, np.abs(p[:, 0])) * smooth(.4, .8, n[:, 1]) * smooth(s.front[2] + .1, s.front[2] + .3, p[:, 2]) * (p[:, 1] < s.H + s.chest * 1.3), .20, .040, lift=.75, droop=.05, tint="7a2c10", tip="ffb040", glow=.35)
    for m in (1, -1):  # Flames at the elbows, where it is hottest when it runs.
        s.dress(110, ball_mask(V(m * s.chest * .66, s.H * .60, -s.L * .31), .05, .13), .24, .050, lift=.5, droop=-.1, tint="4a1a0c", tip="ff9a30", glow=.4, spread=.2)
    fangs(s, .044, "f0e2c4")
    return s.name, s.build(coat, s.detail)


# --- Basalt: reptiles whose backs harden, crack and at last erupt ---

def _basalt_hide(s, seams, belly="6a4a34", dust="8a7c70", strength=.55):
    """Dark hide over something hot. It glows in cracks, where `seams(p, n)` is high."""
    def coat(p, n, color, fur, rng):
        k = 1 / s.chest
        noise = fbm(p, rng, .55 * k)
        color = ticked(color, p, rng, .8 * k, .18)
        color = mix(color, dust, smooth(.5, 1.2, n[:, 1] + .5 * noise) * .45)
        color = mix(color, belly, smooth(-.10, -.65, n[:, 1] + .15 * noise) * .85)
        crack = smooth(.13, .03, np.abs(fbm(p, rng, 2.7 * k) + .35 * fbm(p, rng, 6 * k))) * np.clip(seams(p, n), 0, 1)
        color = mix(mix(color, "1a0d08", np.clip(crack * 3, 0, 1) * .6), "ff6a18", crack)
        s.glow[:] = np.maximum(s.glow, crack * strength)
        return color, fur * 0
    return coat


def _back(s, low=.10, from_z=None):
    """1 on the back, from behind the skull to the root of the tail."""
    start = s.skull[2] + s.R * .9 if from_z is None else from_z
    return lambda p, n: smooth(low, low + .25, n[:, 1]) * smooth(start - .05 * s.L, start + .05 * s.L, p[:, 2]) * (p[:, 1] > s.H * .85)


def _vent(s, bone, at, way, r, tall, lip="2a2320"):
    """A small chimney of slag with fire in its mouth."""
    way = unit(V(*way))
    s.horn(bone, [at - way * tall * .25, at + way * tall * .45, at + way * tall], r * 1.5, "3c332e", lip, "basalt", sides=11, rings=.05, blunt=.52)
    orb(s, bone, at + way * tall * .97, r * .74, "ff4a0c", "ffa030", material="glow", squash=(1, .55, 1))
    for i in range(3):  # It has run over the lip more than once.
        a = s.rng.uniform(0, 2 * np.pi)
        out = V(np.cos(a), 0, np.sin(a)) * r
        s.horn(bone, [at + way * tall + out * .70, at + way * tall * .80 + out * .98, at + way * tall * s.rng.uniform(.25, .55) + out * 1.32], r * .20, "ff5a10", "a82a08", "glow", sides=6, blunt=.4)


def ashclaw(_):
    """A hatchling with a soft back, a blunt face and claws that it has yet to grow into."""
    s = beast("ashclaw", 220, H=.170, L=.34, chest=.112, waist=.124, hips=.100, neck=.012, neck_up=.42, neck_r=.088, head=.108, snout=.034, snout_r=.050, leg=.036, foot=.050,
              coat="443833", face="4e413a", legs="2b2421", tail=.44, tail_r=(.074, .042, .011), tail_up=(-.22, -.20, -.02, .22), eye=.235, iris="ff9e1e", pupil=.40, eye_at=(.58, .24, -.60), look=(.78, .14, -.60),
              slant=.16, open_=.70, brow=1.15, lid="1c1513", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.46, jaw=.84, wide=1.12, claw="e0742a", claw_size=2.7, toes=3, material="hide", sprawl=.55, detail=118)
    R, c = s.R, s.c
    base = _basalt_hide(s, lambda p, n: smooth(.5, .1, np.abs(n[:, 1])) * smooth(s.front[2] - .02, s.front[2] + .05, p[:, 2]) * .9 + smooth(.08, .03, p[:, 1]) * .8, "a8683a")

    def coat(p, n, color, fur, rng):
        color, fur = base(p, n, color, fur, rng)
        soft = _back(s, .25)(p, n) * smooth(s.rear[2] + .06, s.rear[2], p[:, 2])
        color = mix(color, "9a6a48", soft * (.7 + .2 * fbm(p, rng, 18)))  # Not yet armour.
        return color, fur
    armour = lambda p, n: smooth(.05, .30, n[:, 1]) * np.maximum(smooth(s.rear[2] + .02, s.rear[2] + .06, p[:, 2]), smooth(s.skull[2] + R * 1.15, s.skull[2] + R * .85, p[:, 2]) * smooth(s.skull[2] - R * .55, s.skull[2] - R * .25, p[:, 2]) * (p[:, 1] > s.skull[1] + R * .35))
    s.grow("basalt", armour, .011, .044, "5c524a", tilt=.10, gap=.08, vary=.3)
    for m in (1, -1):
        for i, (x, y, z) in enumerate(((.62, .52, .30), (.82, .12, .42), (.78, -.28, .40))):  # Buds of a crest.
            at = c(m * x, y, z)
            s.horn("head", [at, at + V(m * .5, .35 - i * .2, .9) * R * .22, at + V(m * .75, .5 - i * .35, 1.5) * R * .28], R * .13, "3a302b", "f08a34", glow=.25, sides=8)
    for i in range(6):  # A row of soft buttons where the spines will be.
        z = s.front[2] + .10 + i * .052
        orb(s, "spine" if z < 0 else "root", V(0, s.H + s.chest * (1.04 - .03 * abs(i - 2)), z), .0125 + .003 * (i % 2), "b87a4a", "f0a050", .10, "hide")
    s.refine(s.tail[1], .16, 1)
    return s.name, s.build(coat, s.detail)


def scorchfang(_):
    """Long and low now. Two rows of slag blades stand along its back and its fangs do not
    fit in its mouth."""
    s = beast("scorchfang", 221, H=.40, L=.98, chest=.182, waist=.158, hips=.160, neck=.20, neck_up=.62, neck_r=.118, head=.132, snout=.190, snout_r=.058, leg=.056, foot=.078,
              coat="3a302c", face="463933", legs="241e1c", tail=1.15, tail_r=(.115, .062, .014), tail_up=(-.18, -.14, 0, .16), eye=.150, iris="ffb22a", pupil=.30, eye_at=(.56, .34, -.50), look=(.80, .18, -.56),
              slant=.34, open_=.48, brow=1.35, lid="140f0d", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.46, jaw=.80, wide=1.05, claw="d8702a", claw_size=1.9, toes=4, material="hide", sprawl=.55, detail=132, fangs=1.8)
    R, c = s.R, s.c
    throat = lambda p, n: smooth(-.05, -.5, n[:, 1]) * smooth(s.front[2] + .25, s.front[2], p[:, 2]) * (p[:, 1] > s.H * .7)
    coat = _basalt_hide(s, lambda p, n: np.maximum(throat(p, n) * 1.0, smooth(s.H * .5, s.H * .2, p[:, 1])), "7a4c30")
    s.grow("hide", lambda p, n: np.maximum(_back(s, .0, s.skull[2] - R * .2)(p, n), smooth(-.2, .1, n[:, 1]) * (p[:, 2] > s.rear[2])), .012, .060, "4a3e37", tilt=.05, gap=.06, vary=.2)
    s.refine(V(0, s.H + s.chest * .5, 0), s.L * .6, 1)
    line = curve([s.skull + V(0, R * .75, R * .7), s.front + V(0, s.chest * 1.12, .10), V(0, s.H + s.chest * .98, .15), s.tail[0] + V(0, .10, 0), s.tail[2] + V(0, .07, 0)], 15)
    for i, at in enumerate(line):  # Blades in pairs, tallest over the shoulders.
        k = .45 + .75 * np.sin(np.clip((i + 1.2) / 15, 0, 1) * np.pi) ** .8
        bone = "neck" if at[2] < s.front[2] else "spine" if at[2] < s.L * .12 else "root" if at[2] < s.tail[0][2] + .05 else f"tail_{1 + (at[2] > s.tail[1][2])}"
        for m in (1, -1):
            a = at + V(m * .050 * k, -.03, 0)
            s.horn(bone, [a, a + V(m * .045, .105, .040) * k, a + V(m * .050, .185, .130) * k], .044 * k, "2c2420", "8a5a3c", "horn", flat=.36, sides=10, rings=.02)
            s.horn(bone, [a - V(0, .01, .01), a + V(m * .018, .040, .006) * k, a + V(m * .020, .055, .010) * k], .036 * k, "ff6a18", "a82a08", "glow", flat=.45, sides=8, blunt=.3)
    root = s.muzzle + V(s.snout_r * .62, -s.snout_r * .20, s.snout_r * .5)
    s.horn("head", [root + V(0, .02, 0), root + V(.012, -.055, -.012), root + V(.010, -.118, .012)], .0165, "e8d8b8", "ff9a3a", mirror=True, glow=.35, sides=9)
    root = s.muzzle + V(s.snout_r * .55, -s.snout_r * .55, s.snout_r * 1.7)
    s.horn("jaw", [root - V(0, .01, 0), root + V(.022, .040, -.006), root + V(.026, .078, .006)], .0125, "e8d8b8", "ff9a3a", mirror=True, glow=.3, sides=8)
    for m in (1, -1):
        for i in range(3):
            at = c(m * (.70 + .06 * i), .30 - .30 * i, .35)
            s.horn("head", [at, at + V(m * .06, .035 - i * .02, .08), at + V(m * .075, .070 - i * .045, .175)], .022, "2c2420", "b8643a", sides=9, rings=.04)
    return s.name, s.build(coat, s.detail)


def volcaro(_):
    """A battering ram: a shield of slag round the neck, horns before it, and a row of
    chimneys down the back."""
    s = beast("volcaro", 222, H=.70, L=1.28, chest=.400, waist=.425, hips=.350, neck=.06, neck_up=.05, neck_r=.27, head=.235, snout=.170, snout_r=.112, leg=.122, foot=.128,
              coat="3c332e", face="4a3f38", legs="2a2320", tail=.92, tail_r=(.20, .11, .030), tail_up=(-.40, -.35, -.12, .10), eye=.110, iris="ffae22", pupil=.45, eye_at=(.68, .16, -.46), look=(.92, .06, -.40),
              slant=.26, open_=.50, brow=1.1, lid="140f0d", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.44, jaw=.78, claw="1c1715", claw_size=1.0, toes=3, material="hide", sprawl=.10, detail=112, fangs=.4)
    R, c = s.R, s.c
    coat = _basalt_hide(s, lambda p, n: np.maximum(smooth(.55, .15, np.abs(n[:, 1])) * (p[:, 2] > s.front[2]), smooth(s.H * .5, s.H * .25, p[:, 1])), "6a4a38")
    s.grow("basalt", lambda p, n: np.maximum(_back(s, .12, s.front[2] - .05)(p, n), smooth(-.1, .2, n[:, 1]) * (p[:, 2] > s.rear[2] + .1)), .040, .150, "5a504a", tilt=.14, gap=.08, vary=.35)
    s.refine(V(0, s.H + s.chest * .6, .05), s.L * .6, 1); s.refine(s.tail[2], .35, 1)
    # The shield fans from behind the jaw, over the neck, to the other side.
    middle = s.skull + V(0, R * .15, R * .85)
    for i in range(13):
        a = np.pi * (-.17 + 1.34 * i / 12)
        out = V(np.cos(a), np.sin(a), 0)
        k = .86 + .20 * np.sin(np.clip(a, 0, np.pi)) - .10 * (i % 2)
        s.horn("head", [middle + out * .13, middle + out * .30 * k + V(0, 0, .035), middle + out * .47 * k + V(0, 0, .13)], .095, "4c423c", "7a685c", "basalt", flat=.26, sides=12, blunt=.42)
        s.horn("head", [middle + out * .43 * k + V(0, 0, .085), middle + out * .50 * k + V(0, 0, .125), middle + out * .60 * k + V(0, 0, .155)], .034, "2a2320", "ff8a2a", glow=.55, sides=8)
    root = c(.50, .62, -.30)
    s.horn("head", [root - V(0, .06, -.05), root + V(.05, .16, -.13), root + V(.10, .26, -.36), root + V(.11, .30, -.60)], .058, "2f2824", "ff9a3a", mirror=True, glow=.38, rings=.03, sides=12)
    root = s.muzzle + V(0, s.snout_r * .75, s.snout_r * .2)
    s.horn("head", [root - V(0, .05, -.03), root + V(0, .13, -.07), root + V(0, .27, -.06)], .066, "2f2824", "ff8a2a", glow=.30, rings=.03, sides=12)
    beak = s.muzzle + V(0, s.snout_r * .10, -s.snout_r * .72)
    s.horn("head", [beak + V(0, .030, .07), beak + V(0, .025, -.035), beak + V(0, -.075, -.060)], .074, "231d1a", "4a3e36", flat=.8, sides=12, blunt=.15)
    for i in range(5):
        z = -.34 + i * .235
        k = (.72, 1.0, 1.18, .95, .66)[i]
        _vent(s, "spine" if z < .1 else "root", V(0, s.H + s.chest * (1.02 - .05 * abs(i - 2)), z), (0, 1, .22), .060 * k, .27 * k)
        if 0 < i < 4:
            for m in (1, -1):
                _vent(s, "spine" if z < .1 else "root", V(m * s.chest * .52, s.H + s.chest * .80, z + .10), (m * .5, 1, .15), .036 * k, .15 * k)
    return s.name, s.build(coat, s.detail)


def magmara(_):
    """A small volcano. The crater is its back; it stands on columns and carries a club."""
    s = beast("magmara", 223, H=.90, L=1.62, chest=.640, waist=.720, hips=.600, neck=.10, neck_up=-.05, neck_r=.33, head=.285, snout=.170, snout_r=.160, leg=.200, foot=.190,
              coat="3a322e", face="443a35", legs="2e2724", tail=1.05, tail_r=(.30, .15, .070), tail_up=(-.50, -.42, -.20, .10), eye=.120, iris="ffc030", pupil=.6, eye_at=(.70, .22, -.52), look=(.92, .04, -.42),
              slant=.22, open_=.46, brow=1.3, lid="120d0b", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.50, jaw=.92, claw="1c1715", claw_size=.8, toes=3, material="basalt", detail=116, fangs=.4)
    R, c = s.R, s.c
    heart = V(0, 0, .14)
    top = s.H + 1.36
    s.limb("spine", heart + V(0, s.H + .18, 0), heart + V(0, s.H + .62, 0), .88, .66, "3a322e", 0, .30, (1.0, .86, 1.02))
    s.limb("spine", heart + V(0, s.H + .62, 0), heart + V(0, top - .12, 0), .56, .33, "332b27", 0, .22)
    s.cut(heart + V(0, top + .35, 0), heart + V(0, top - .26, 0), .34, .20, None, .03)
    ways = np.array([.25, 1.15, 2.0, 2.9, 3.75, 4.6, 5.55])

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.2)
        color = ticked(color, p, rng, 3, .16)
        q = p - heart
        angle, out = np.arctan2(q[:, 0], q[:, 2]), np.hypot(q[:, 0], q[:, 2])
        color = mix(color, "7a6e66", smooth(.55, 1.1, n[:, 1] + .3 * noise) * .4)
        # Lava spills over the rim, and wanders and widens on its way down.
        high = smooth(s.H * .55, s.H + .5, p[:, 1])
        lava = np.zeros(len(p))
        for i, way in enumerate(ways):
            off = np.abs((angle - way - .16 * np.sin(p[:, 1] * 5 + i * 2) + np.pi) % (2 * np.pi) - np.pi) * np.maximum(out, .15)
            lava = np.maximum(lava, smooth(.075, .030, off + .025 * noise) * high * (.75 + .25 * (i % 2)))
        lava *= (p[:, 2] > s.front[2] + .15)
        bowl = smooth(.36, .30, out) * smooth(top - .22, top - .10, p[:, 1] + .3 * (out < .30))
        crack = smooth(.12, .03, np.abs(fbm(p, rng, 3.6) + .35 * fbm(p, rng, 8))) * np.maximum(smooth(s.H * .9, s.H * .3, p[:, 1]), smooth(s.front[2] + .1, s.front[2] - .2, p[:, 2]) * .9) * .8
        hot = np.maximum(np.maximum(lava, bowl), crack)
        color = mix(mix(color, "140a07", np.clip(hot * 2.5, 0, 1) * .7), "ff6a16", hot)
        color = mix(color, "ffb440", bowl * .5)
        s.glow[:] = np.maximum(s.glow, hot * .75)
        return color, fur * 0
    for i in range(9):  # What is inside the bowl.
        a = i / 9 * 2 * np.pi
        s.horn("spine", [heart + V(np.cos(a) * .10, top - .34, np.sin(a) * .10), heart + V(np.cos(a) * .13, top - .20, np.sin(a) * .13), heart + V(np.cos(a) * .10, top - .13, np.sin(a) * .10)], .10, "ff5210", "ffc04a", "glow", sides=8, blunt=.5)
    rng = s.rng
    for i in range(120):  # Columns of basalt crowd its shoulders and flanks.
        a = rng.uniform(0, 2 * np.pi)
        ring = rng.uniform(.60, .92)
        at = heart + V(np.sin(a) * ring, 0, np.cos(a) * ring * 1.05)
        if at[2] < s.front[2] + .22 or min(abs((a - way + np.pi) % (2 * np.pi) - np.pi) for way in ways) < .13:
            continue
        tall = (1.0 - (ring - .60) * 1.7) * rng.uniform(.55, .85)
        prism(s, "spine" if at[2] < .3 else "root", at + V(0, s.H + .05, 0), V(at[0] * .22, 1, (at[2] - .14) * .22), tall, rng.uniform(.055, .090), "3c3430", "7a6c62", material="basalt")
    for m in (1, -1):  # Tusks of glass.
        root = s.muzzle + V(m * s.snout_r * .75, -s.snout_r * .50, s.snout_r * .4)
        s.horn("jaw", [root, root + V(m * .10, .02, -.12), root + V(m * .13, .15, -.21), root + V(m * .09, .29, -.22)], .058, "2a2320", "ff9a3a", glow=.45, sides=11, rings=.02)
        for i in range(3):
            at = c(m * (.42 + .20 * i), .72 - .22 * i, .02 + .16 * i)
            s.horn("head", [at, at + V(m * .06, .11, .06), at + V(m * .09, .17, .19)], .055 - .008 * i, "332b27", "8a7466", "basalt", sides=9, blunt=.2)
    end = s.tail[4]
    for i in range(15):
        d = unit(V(rng.normal(0, .8), rng.normal(.1, .7), rng.normal(.4, .6)))
        prism(s, "tail_4", end - d * .02, d, rng.uniform(.14, .27), rng.uniform(.045, .070), "3c3430", "7a6c62", material="basalt")
    s.ball("tail_4", end, .15, "2e2724", 0, .06)
    s.refine(heart + V(0, top - .1, 0), .5, 1); s.refine(c(0, 0, -.3), R * 1.6, 1)
    return s.name, s.build(coat, s.detail)


# --- Pyre: a grub with a lamp in it, and what it hatches into ---

def _insect(name, seed, root, material="skin"):
    s = Sculpt(name, seed)
    s.material = material
    s.bone("root", root)
    return s


def _abdomen(s, points, radii, dark, light, fur=.2, bands=1, parent="root"):
    """Rings from the waist to the tip of the tail, on the four bones of a tail."""
    rings = curve(points, 4 * bands * 2 + 1)
    r = np.interp(np.linspace(0, 1, len(rings)), np.linspace(0, 1, len(radii)), radii)
    s.tail, s.seams = [rings[0]], []
    for i in range(len(rings) - 1):
        k = i * 4 // (len(rings) - 1)
        bone = f"tail_{k + 1}"
        if i % (bands * 2) == 0:
            s.bone(bone, rings[i], parent if k == 0 else f"tail_{k}")
        s.limb(bone, rings[i], rings[i + 1], r[i] * (.90 if i % 2 else 1.0), r[i + 1] * (1.0 if i % 2 else .90), light if i % 2 else dark, fur, r[i] * .10)
        s.tail.append(rings[i + 1])
        if i % 2 == 0 and i:
            s.seams.append(rings[i])
    return rings, r


def _seam_light(s, width, color="ff8a2a", strength=.9):
    """Fire shows between the rings of the abdomen."""
    def light(p, colors):
        d = np.min([np.abs((p - q) @ w) + .6 * np.maximum(np.linalg.norm(p - q, axis=1) - width * 9, 0) for q, w in zip(s.seams, s.ways)], 0)
        seam = smooth(width, width * .25, d)
        s.glow[:] = np.maximum(s.glow, seam * strength)
        return mix(colors, color, seam)
    s.ways = [unit(b - a) for a, b in zip([s.tail[0]] + s.seams, s.seams)]
    return light


def _sun_wing(dark, middle, light, suns, edge, glow=.5):
    """Paints a wing: veined like stained glass, with bright rings where `suns` are, each a
    place, a size and how strongly it burns. `edge(pos)` is 1 along the border."""
    def paint(p, color):
        out = smooth(0, 1, (np.abs(p[:, 0]) - np.abs(p[:, 0]).min()) / np.ptp(p[:, 0]))
        color = mix(mix(np.broadcast_to(rgb(dark), color.shape), middle, smooth(.05, .5, out)), light, smooth(.45, .95, out) * .75)
        shine = .10 * smooth(.3, .9, out) * glow
        rim = edge(p)
        color, shine = mix(color, "160c08", rim * .9), shine * (1 - rim)
        for at, r, burn in suns:
            d = np.linalg.norm((p - at) * V(1, .5, 1), axis=1) / r
            color = mix(color, "1c0d08", smooth(1.08, .96, d))
            color = mix(color, "e8641a", smooth(.86, .74, d))
            color = mix(color, "2a0f08", smooth(.56, .48, d))
            color = mix(color, "ffd878", smooth(.42, .30, d))
            ring = np.maximum(smooth(.42, .25, d), smooth(.86, .74, d) * smooth(.52, .60, d) * .45)
            shine = np.maximum(shine * (d > 1), ring * burn)
        return color, shine
    return paint


def flarekit(_):
    """A fat grub with a lamp for a tail, three pairs of stumps and the buds of wings."""
    s = _insect("flarekit", 230, V(0, .105, .02))
    brown, tan = "5a3420", "a8743c"
    s.bone("spine", V(0, .105, -.04), "root"); s.bone("neck", V(0, .13, -.10), "spine"); s.bone("head", V(0, .145, -.13), "neck")
    s.ball("spine", V(0, .108, -.055), .073, brown, .35, .010, (1.0, .98, .82))
    s.ball("root", V(0, .108, .035), .082, tan, .35, .010, (1.04, 1.0, .80))
    _abdomen(s, [V(0, .108, .085), V(0, .112, .18), V(0, .150, .27), V(0, .235, .315)], (.082, .080, .070, .050), brown, tan, .35, 1)
    s.seams = [V(0, .108, -.010), V(0, .108, .080)] + s.seams
    tip = s.tail[-1]
    orb(s, "tail_4", tip + V(0, .045, .010), .058, "b83206", "ff9a34", 1, "glow", (1, 1.12, 1), 20)
    for i in range(5):  # A cage of horn holds the lamp.
        a = i / 5 * 2 * np.pi
        d = V(np.cos(a), 0, np.sin(a))
        s.horn("tail_4", [tip + d * .040 - V(0, .012, 0), tip + d * .070 + V(0, .040, .01), tip + d * .034 + V(0, .108, .012)], .0085, "33190f", "7a3a1a", sides=7)
    skull = V(0, .158, -.165)
    s.ball("head", skull, .080, "6e4024", .20, .020, (1.05, .98, .95))
    s.limb("head", skull + V(0, -.030, -.050), skull + V(0, -.036, -.062), .040, .036, "8a5630", .10, .020)
    s.bone("jaw", skull + V(0, -.045, -.035), "head")
    s.limb("jaw", skull + V(0, -.058, -.040), skull + V(0, -.060, -.064), .026, .022, "8a5630", .08, .012)
    smile(s, skull, .080, 1.18, -.58, .46, .55, .16, fangs=.3, depth=.22, line=.020)
    s.eye(skull + V(.050, .012, -.052), .0265, "ffb84a", (.62, .10, -.78), 1.0, "20110a", .82, .05)
    for i, z in enumerate((-.062, .010, .078)):
        leg(s, i + 1, V(.048, .085, z), V(.080, .060, z - .006), V(.092, .030, z - .010), V(.096, 0, z - .014), (.024, .019, .014, .008), "3a2014", parent="spine" if i == 0 else "root", tip="d0702a")
    for i, q in enumerate(s.tail[1:5:2]):  # Soft feet under the tail end.
        for m in (1, -1):
            s.limb(f"tail_{1 + i}", q + V(m * .034, -.050, 0), q + V(m * .040, -q[1] + .018, 0), .021, .017, "7a4a2a", .1, .012)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.bone(f"ear_{n}", (skull + V(.030, .068, -.020)) * m, "head")
        stalk = [skull + V(.030, .062, -.020), skull + V(.055, .125, -.045), skull + V(.095, .150, -.100)]
        s.horn(f"ear_{n}", [q * m for q in stalk], .0085, "33190f", "a85a24", sides=7, blunt=.5)
        orb(s, f"ear_{n}", (stalk[-1] + V(.003, .004, -.008)) * m, .0165, "c84008", "ffa040", 1, "glow")
        root = curve([V(.030, .178, -.010), V(.060, .172, .010), V(.080, .160, .035)], 7) * m  # Wing buds.
        edge = root + V(side * .034, .046, .060) * np.sin(np.linspace(.35, 2.6, 7))[:, None]
        s.membrane(["root"] * 7, root, edge, "7a3416", "ffb04a")

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 22, .12)
        color = mix(color, "d8a86a", smooth(-.2, -.7, n[:, 1]) * .8)
        dots = smooth(.0125, .0085, np.min([np.hypot(np.abs(p[:, 0]) - .060, p[:, 2] - z) + np.abs(p[:, 1] - .135) * .6 for z in (-.055, .035, .125)], 0))
        color = mix(color, "ff8a24", dots)
        s.glow[:] = np.maximum(s.glow, dots * .6)
        return _seam_light(s, .0062, strength=.75)(p, color), fur
    top = lambda p, n: smooth(.1, .7, n[:, 1]) * (p[:, 2] > -.13)
    s.dress(300, top, .046, .010, lift=.9, droop=.05, tint="4a2814", tip="e0a050", spread=.5, segments=3)
    s.dress(70, ball_mask(skull + V(0, .075, .0), .02, .045), .048, .010, lift=.8, droop=.0, tint="4a2814", tip="ffb04a", glow=.2, spread=.4)
    s.refine(skull + V(0, 0, -.03), .085, 1)
    return s.name, s.build(coat, 122)


def emberlynx(_):
    """The first wings: one round pair on a small furry body, with the ruff, the tufted ears
    and the short tail that gave it its name."""
    s = _insect("emberlynx", 231, V(0, .52, .02))
    dark, amber = "3a2016", "b0702e"
    s.bone("spine", V(0, .535, -.05), "root"); s.bone("neck", V(0, .555, -.12), "spine"); s.bone("head", V(0, .575, -.145), "neck")
    s.ball("spine", V(0, .535, -.040), .098, amber, .9, .03, (.98, 1.0, 1.08))
    _abdomen(s, [V(0, .520, .040), V(0, .485, .115), V(0, .425, .170), V(0, .360, .185)], (.066, .082, .070, .034), dark, amber, .35, 1)
    orb(s, "tail_4", s.tail[-1] + V(0, -.012, .002), .030, "ff7a1a", "ffd47a", .9, "glow")
    skull = V(0, .590, -.195)
    s.ball("head", skull, .083, "8a5226", .55, .02, (1.06, .94, .94), comb=(0, .1, 1))
    s.limb("head", skull + V(0, -.026, -.050), skull + V(0, -.034, -.074), .036, .028, "d8a868", .15, .02)
    s.ball("head", skull + V(0, -.014, -.098), .0105, "20110c", 0, .004)
    s.bone("jaw", skull + V(0, -.048, -.035), "head")
    s.limb("jaw", skull + V(0, -.058, -.036), skull + V(0, -.060, -.070), .024, .018, "d8a868", .12, .010)
    smile(s, skull, .083, 1.20, -.56, .46, .50, .10, fangs=1.0, depth=.24, line=.020)
    s.eye(skull + V(.050, .012, -.050), .0285, "ffb030", (.66, .10, -.74), .45, "20110a", .80, .22)
    for side, n in SIDES:  # Ears with long tufts, which it hears the heat with.
        m = V(side, 1, 1)
        base = skull + V(.046, .062, .005)
        s.bone(f"ear_{n}", base * m, "head")
        if side > 0:
            s.ear("ear_l", base - V(.006, .016, 0), base + V(.040, .100, .012), .036, .6, "3a2016", "e0a060", .3, facing=(.4, 0, -1))
        for i in range(16):
            at = (base + V(.040, .096, .012) + s.rng.normal(0, .004, 3)) * m
            d = unit(V(side * .35, 1, .15) + s.rng.normal(0, .14, 3))
            s.card(f"ear_{n}", at, at + d * s.rng.uniform(.055, .095), .010, .006, V(0, 0, 1), "20110a", "ff9a3a", "hair", i % 4, glow=.30, segments=4)
    lead = [V(.050, .590, -.060), V(.200, .690, -.150), V(.360, .700, -.120), V(.440, .650, -.010)]
    trail = [V(.045, .555, .020), V(.140, .570, .120), V(.300, .585, .150), V(.440, .645, .000)]
    suns = [(V(.300, .640, -.005), .062, .8)]
    sail(s, 1, lead, trail, "5a2410", "ffa040", spar=.0085, ribs=7, count=45, rows=25, paint=_sun_wing("4a1c0c", "c04a14", "ffb04a", suns, lambda p: smooth(.375, .425, p[:, 0])))
    for side, n in SIDES:  # Under them, two small ones that only steer.
        m = V(side, 1, 1)
        s.bone(f"buzz_{n}2", V(.045, .545, .030) * m, "spine")
        t = np.linspace(0, 1, 9)
        root = V(.045, .545, .030) + np.outer(t * .115, unit(V(1, .18, .55)))
        s.membrane([f"buzz_{n}2"] * 9, root * m, (root + np.stack([t * 0, -t * .010, .052 * np.sin(t * np.pi * .94 + .1)], 1)) * m, "8a3a14", "ffc070")
        s.bone(f"buzz_{n}1", V(.045, .550, .0) * m, "spine")
    number = 1
    for z, reach in ((-.090, -.030), (-.050, .010), (-.010, .060)):
        for side in (1, -1):
            m = V(side, 1, 1)
            strand(s, number, [V(.050, .480, z) * m, V(.090, .415, z + reach * .3) * m, V(.080, .345, z + reach) * m], .0125, .0055, "2a1710", joints=2, parent="spine")
            number += 1
    coat_light = _seam_light(s, .0070)

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 20, .14)
        q = (p - skull) / .083
        color = mix(color, "f0cc92", smooth(-.10, -.40, q[:, 1]) * ball_mask(skull, .08, .11)(p, n) * .9)
        color = mix(color, "241209", smooth(.16, .06, np.abs(np.abs(q[:, 0]) - .30 - .2 * q[:, 1])) * smooth(.1, .4, q[:, 1]) * smooth(.3, -.1, q[:, 2]) * .8)
        return coat_light(p, color), fur
    s.dress(620, ball_mask(V(0, .535, -.030), .095, .13), .075, .015, lift=.55, droop=.15, tint="8a4a1e", tip="ffc67a", spread=.4)
    s.dress(300, lambda p, n: ball_mask(skull + V(.080, -.030, .030), .02, .06)(p, n) + ball_mask(skull + V(-.080, -.030, .030), .02, .06)(p, n), .080, .013, lift=.45, droop=.55, tint="a86430", tip="fff0d0", spread=.3)
    s.refine(skull + V(0, 0, -.03), .10, 1)
    return s.name, s.build(coat, 128)


def ignivara(_):
    """A dragonfly with a furnace in its chest: all eyes in front and needle behind."""
    s = _insect("ignivara", 232, V(0, .92, .04), "wet")
    dark, rust = "24130e", "8a3a16"
    s.bone("spine", V(0, .935, -.08), "root"); s.bone("neck", V(0, .955, -.20), "spine"); s.bone("head", V(0, .955, -.235), "neck")
    s.limb("spine", V(0, .945, -.12), V(0, .950, .050), .105, .080, dark, .15, .03, (.92, 1.12, 1))
    s.limb("spine", V(0, 1.010, -.07), V(0, 1.000, .030), .062, .045, rust, .1, .03)
    rings, r = _abdomen(s, [V(0, .925, .070), V(0, .930, .40), V(0, .905, .78), V(0, .930, 1.12)], (.050, .036, .030, .034, .046), dark, rust, 0, 2)
    skull = V(0, .955, -.290)
    s.ball("head", skull, .074, "4a2412", 0, .015, (1.15, .92, .82))
    s.eye(skull + V(.056, .022, -.020), .0610, "c0440e", (.80, .30, -.55), 1.0, "160b07", 1.0, 0, proud=.55)
    s.bone("jaw", skull + V(0, -.046, -.030), "head")
    for m in (1, -1):
        s.horn("jaw", [skull + V(m * .030, -.045, -.030), skull + V(m * .044, -.075, -.068), skull + V(m * .010, -.088, -.092)], .0145, "1c0f0a", "ff9a3a", glow=.4, sides=8)
        s.horn("head", [skull + V(m * .016, .055, -.050), skull + V(m * .026, .095, -.090), skull + V(m * .052, .100, -.150)], .0055, "24130e", "c0622a", sides=6)
    long = [V(.050, 1.020, -.070), V(.32, 1.090, -.150), V(.62, 1.110, -.130), V(.88, 1.085, -.030)]
    back = [V(.050, 1.005, .000), V(.32, 1.055, .040), V(.62, 1.080, .060), V(.88, 1.082, -.010)]
    glass = lambda at: _sun_wing("2a1410", "7a3414", "e08a34", [(at, .050, .95)], lambda p: smooth(.84, .88, p[:, 0]) * .6, .35)
    sail(s, 1, long, back, "3a1a10", "e08a34", spar=.0100, ribs=13, count=61, rows=17, paint=glass(V(.760, 1.095, -.055)))
    drop = V(0, -.022, .115)
    sail(s, 2, [q + drop + V(-.0, -.02 * i, .035 * i) for i, q in enumerate(long)], [q + drop + V(-.02, -.02 * i, .055 + .030 * i) for i, q in enumerate(back)], "3a1a10", "e08a34", spar=.0095, ribs=13, count=61, rows=17, paint=glass(V(.750, 1.02, .130)))
    number = 1
    for z in (-.150, -.105, -.060):  # Legs held together in front like a basket.
        for side in (1, -1):
            m = V(side, 1, 1)
            strand(s, number, [V(.050, .860, z) * m, V(.115, .800, z - .050) * m, V(.075, .735, z - .110) * m, V(.030, .705, z - .150) * m], .0150, .0050, "1c0f0a", joints=3, parent="spine")
            number += 1
    end, way = rings[-1], unit(rings[-1] - rings[-2])
    for i in range(9):  # A flower of flame at the tip.
        a = i / 9 * 2 * np.pi
        d = unit(way * 1.1 + V(np.cos(a), np.sin(a), 0) * .75)
        s.card("tail_4", end + d * .02, end + d * (.15 + .05 * (i % 2)), .060, .020, unit(np.cross(d, V(-np.sin(a), np.cos(a), 0))), "a8300c", "ffc050", "feather", 2, glow=.7, fold=.004)
    orb(s, "tail_4", end + way * .02, .040, "ff6a14", "ffc860", .9, "glow")
    core = V(0, .900, -.150)
    lit = _seam_light(s, .0085)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 14)
        color = ticked(color, p, rng, 18, .14)
        stripe = smooth(.018, .010, np.abs(np.abs(p[:, 0]) - .058 - .3 * (p[:, 1] - .95))) * (p[:, 2] > -.20) * (p[:, 2] < .07) * (np.abs(n[:, 1]) < .8)
        color = mix(color, "ff9a34", stripe)
        chest = smooth(.085, .035, np.linalg.norm(p - core, axis=1) + .012 * noise)
        color = mix(color, "ffa030", chest)
        s.glow[:] = np.maximum(s.glow, np.maximum(stripe * .5, chest * .9))
        return lit(p, color), fur
    s.refine(skull, .13, 1); s.refine(V(0, .95, -.05), .16, 1)
    return s.name, s.build(coat, 168)


def pyrosage(_):
    """It stands upright in the air with its forelegs folded and its wings about it like a
    robe. Two long feelers hang from its chin."""
    s = _insect("pyrosage", 233, V(0, .92, .06), "hide")
    dark, wine, gold = "2a1512", "6a2418", "c8862e"
    s.bone("spine", V(0, 1.02, .02), "root"); s.bone("neck", V(0, 1.50, -.10), "spine"); s.bone("head", V(0, 1.565, -.13), "neck")
    s.limb("spine", V(0, 1.00, .03), V(0, 1.24, -.02), .092, .062, wine, 0, .04)
    s.limb("spine", V(0, 1.24, -.02), V(0, 1.44, -.075), .058, .072, wine, 0, .04, (1.15, 1, .9))
    s.limb("neck", V(0, 1.46, -.08), V(0, 1.555, -.12), .048, .034, dark, 0, .02)
    rings, r = _abdomen(s, [V(0, .97, .06), V(0, .78, .18), V(0, .56, .34), V(0, .43, .58)], (.080, .118, .110, .080, .030), dark, wine, 0, 1)
    skull = V(0, 1.625, -.170)
    s.limb("head", skull + V(0, .012, 0), skull + V(0, -.075, -.050), .078, .034, "8a3a1e", 0, .02, (1.25, 1, .85))
    s.limb("head", skull + V(0, .020, -.010), skull + V(.082, .050, .0), .050, .038, "8a3a1e", 0, .02, mirror=True)
    s.eye(skull + V(.098, .048, -.018), .0470, "ffc23a", (.72, .16, -.68), .55, "1a0c0a", .92, .12, proud=.55)
    s.bone("jaw", skull + V(0, -.080, -.045), "head")
    for m in (1, -1):
        s.horn("jaw", [skull + V(m * .020, -.092, -.050), skull + V(m * .032, -.120, -.075), skull + V(m * .006, -.140, -.088)], .0130, "1c0e0a", "d08a3a", sides=8)
        s.horn("head", [skull + V(m * .022, .085, -.020), skull + V(m * .060, .115, .010), skull + V(m * .100, .080, .040)], .0145, "3a1a12", "d08a3a", sides=8)
        for i in range(3):  # A crown of low spires.
            at = skull + V(m * .024 * (i + .3), .085 - .004 * i, .012)
            s.horn("head", [at, at + V(m * .010 * i, .050, .010), at + V(m * .020 * i, .115 - .022 * i, .050)], .0125, "3a1a12", "ffa83a", glow=.5, sides=8)
    feeler(s, "head", [skull + V(.030, .088, -.040), skull + V(.090, .245, -.110), skull + V(.200, .330, -.030), skull + V(.290, .290, .120)], .0060, "3a1a12", "ffb040", .030, 26, .010, "8a3a1e", .35)
    number = 1
    for side in (1, -1):  # The two feelers of its beard.
        m = V(side, 1, 1)
        strand(s, number, [skull + V(.022, -.095, -.060) * m, skull + V(.048, -.190, -.105) * m, skull + V(.040, -.330, -.090) * m, skull + V(.060, -.470, -.115) * m], .0095, .0030, "c8862e", joints=4, parent="head")
        number += 1
    for side, n in SIDES:  # Raptor's arms, folded as if in thought.
        m = V(side, 1, 1)
        a, b, c, d = V(.070, 1.395, -.090), V(.155, 1.150, -.250), V(.085, 1.420, -.365), V(.050, 1.205, -.400)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", c * m, f"arm_{n}_lower")
        s.limb(f"arm_{n}_upper", a * m, b * m, .036, .028, wine, 0, .02)
        s.limb(f"arm_{n}_lower", b * m, c * m, .040, .027, "8a3a1e", 0, .012, (.62, 1, 1.25))
        s.horn(f"hand_{n}", [(c + V(0, .012, .012)) * m, (c + V(-.010, -.085, -.050)) * m, d * m], .026, "3a1a12", "ffa030", glow=.7, sides=9, flat=.6)
        for i in range(7):
            t = (i + .6) / 7
            q = b + (c - b) * t
            s.horn(f"arm_{n}_lower", [q * m, (q + V(-.010, .000, -.030)) * m, (q + V(-.014, -.018, -.056)) * m], .0085, "3a1a12", "ffb050", glow=.4, sides=6)
        for z, foot in ((.0, V(.120, .56, .02)), (.05, V(.150, .50, .22))):
            strand(s, number, [V(.055, 1.02, z) * m, V(.160, .86, z - .03) * m, (foot + V(0, .10, 0)) * m, foot * m], .0170, .0060, dark, joints=3, parent="root")
            number += 1
    hem = lambda p: smooth(.62, .50, p[:, 1]) * .8
    robe = _sun_wing("3a120c", "8a2c14", "e07a24", [(V(.56, .92, .30), .120, .55)], hem, .4)
    sail(s, 1, [V(.055, 1.36, .000), V(.330, 1.30, .080), V(.620, 1.05, .250), V(.700, .640, .420)], [V(.030, 1.05, .120), V(.130, .82, .260), V(.300, .56, .400), V(.690, .600, .430)], "4a160e", "e08a34", spar=.0130, ribs=9, count=49, rows=31, paint=robe)
    under = _sun_wing("5a1a0e", "d0561a", "ffc050", [(V(.50, .70, .52), .140, 1.0)], lambda p: smooth(.50, .40, p[:, 1]) * .7, .6)
    sail(s, 2, [V(.050, 1.24, .060), V(.400, 1.12, .240), V(.720, .82, .480), V(.760, .400, .740)], [V(.030, .98, .160), V(.110, .68, .380), V(.260, .38, .640), V(.740, .360, .760)], "5a1a0e", "ffb040", spar=.0125, ribs=9, count=49, rows=31, paint=under)
    lit = _seam_light(s, .0120)

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 12, .16)
        color = mix(color, gold, smooth(.040, .015, np.abs(p[:, 0])) * smooth(-.2, -.7, n[:, 2]) * (p[:, 1] > .98) * (p[:, 1] < 1.46) * .8)
        q = p - skull
        mark = smooth(.016, .008, np.abs(q[:, 0]) + .25 * np.abs(q[:, 1] - .02)) * (q[:, 2] < -.02) * (np.linalg.norm(q, axis=1) < .15)
        color = mix(color, "ffb040", mark)
        s.glow[:] = np.maximum(s.glow, mark * .8)
        return lit(p, color), fur * 0
    s.refine(skull, .17, 1); s.refine(V(0, 1.3, -.05), .20, 1)
    return s.name, s.build(coat, 176)


def infernox(_):
    """A moth as wide as a cart is long, with suns on its wings and a comet's tails behind."""
    s = _insect("infernox", 234, V(0, 1.42, .06))
    dark, rust, cream = "2c1510", "8a3c18", "e8b878"
    s.bone("spine", V(0, 1.46, -.06), "root"); s.bone("neck", V(0, 1.52, -.24), "spine"); s.bone("head", V(0, 1.54, -.29), "neck")
    s.limb("spine", V(0, 1.47, -.16), V(0, 1.47, .080), .215, .185, rust, 1.0, .08, (1.02, 1, 1))
    rings, r = _abdomen(s, [V(0, 1.44, .14), V(0, 1.33, .46), V(0, 1.12, .78), V(0, .88, .98)], (.165, .190, .160, .105, .035), dark, rust, .7, 1)
    skull = V(0, 1.565, -.405)
    s.ball("head", skull, .135, "a85a28", .55, .03, (1.05, .96, .95), comb=(0, .1, 1))
    s.limb("head", skull + V(0, -.050, -.080), skull + V(0, -.066, -.112), .056, .044, cream, .25, .03)
    s.bone("jaw", skull + V(0, -.080, -.050), "head")
    s.limb("jaw", skull + V(0, -.094, -.055), skull + V(0, -.098, -.105), .038, .030, cream, .2, .016)
    smile(s, skull, .135, 1.10, -.60, .44, .45, .10, fangs=1.2, depth=.22, line=.018)
    s.eye(skull + V(.088, .010, -.060), .0560, "ff8a1e", (.72, .10, -.68), .8, "1a0c08", .84, .20)
    feeler(s, "head", [skull + V(.045, .105, -.050), skull + V(.180, .300, -.190), skull + V(.400, .420, -.170), skull + V(.580, .400, -.020)], .0120, "3a1a10", "ffb040", .115, 40, .024, "c0662a", .40)
    front = [V(.120, 1.60, -.160), V(.70, 1.90, -.500), V(1.40, 2.00, -.420), V(1.86, 1.86, -.060)]
    behind = [V(.110, 1.52, .080), V(.60, 1.60, .380), V(1.20, 1.72, .420), V(1.86, 1.85, -.040)]
    edge = lambda p: np.maximum(smooth(1.60, 1.80, p[:, 0]), smooth(.18, .34, p[:, 2]) * smooth(.5, .9, p[:, 0]) * .8)
    sail(s, 1, front, behind, "4a1a0c", "ffb04a", spar=.028, ribs=11, count=71, rows=43, split=.45,
         paint=_sun_wing("3a120a", "b0400f", "f08a2a", [(V(1.02, 1.80, -.060), .245, 1.0), (V(1.52, 1.90, -.140), .085, .8)], edge, .55))
    front = [V(.110, 1.50, .060), V(.62, 1.52, .300), V(1.02, 1.36, .640), V(1.10, 1.02, 1.20)]
    behind = [V(.080, 1.40, .200), V(.22, 1.20, .640), V(.46, .96, 1.10), V(.92, .60, 1.90)]
    sail(s, 2, front, behind, "4a1a0c", "ffb04a", spar=.022, ribs=9, count=61, rows=43,
         paint=_sun_wing("4a160a", "d0561a", "ffa83a", [(V(.66, 1.20, .760), .205, 1.0)], lambda p: smooth(.85, .70, p[:, 1]) * .8, .7))
    number = 1
    for side in (1, -1):  # Streamers trail from the hind wings' root.
        m = V(side, 1, 1)
        line = strand(s, number, [V(.120, 1.30, .30) * m, V(.260, 1.02, .82) * m, V(.200, .74, 1.36) * m, V(.340, .52, 1.95) * m], .026, .006, "8a3010", joints=5, parent="root")
        for i in range(26):
            at, d, rr, bone, left, up = line(.10 + .90 * i / 25)
            for k in (1, -1):
                out = unit(left * k + d * 1.1)
                s.card(bone, at, at + out * (.075 + .085 * i / 25), .040, .012, up, "a8380c", "ffc050", "feather", i % 3, glow=.30 + .4 * i / 25, fold=.003, segments=4)
        number += 1
    for i, z in enumerate((-.20, -.11, -.02)):
        for side in (1, -1):
            m = V(side, 1, 1)
            strand(s, number, [V(.110, 1.32, z) * m, V(.215, 1.19, z - .05) * m, V(.165, 1.03, z - .02 + .04 * i) * m, V(.185, .95, z - .06 + .04 * i) * m], .030, .010, dark, joints=3, parent="spine")
            number += 1
    lit = _seam_light(s, .020)

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 7, .16)
        q = (p - skull) / .135
        near = ball_mask(skull, .13, .18)(p, n)
        color = mix(color, cream, smooth(-.15, -.45, q[:, 1]) * near * .9)
        color = mix(color, "2a120a", smooth(.20, .08, np.abs(q[:, 0])) * smooth(.15, .45, q[:, 1]) * near * .8)
        return lit(p, color), fur
    collar = lambda p, n: ball_mask(V(0, 1.49, -.20), .20, .30)(p, n) * smooth(skull[2] + .02, skull[2] + .10, p[:, 2])
    s.dress(1250, collar, .200, .034, lift=.60, droop=.20, tint="c0662a", tip="fff0d0", spread=.35, segments=5)
    s.dress(620, ball_mask(V(0, 1.48, .06), .18, .27), .130, .028, lift=.5, droop=.25, tint="6a2c12", tip="f0a050", spread=.35)
    s.dress(420, lambda p, n: smooth(.40, .60, p[:, 2]) * smooth(-.3, .2, n[:, 1]), .110, .024, lift=.45, droop=.2, tint="4a1c0e", tip="ff9a3a", glow=.15, spread=.3)
    s.refine(skull + V(0, 0, -.04), .17, 1)
    return s.name, s.build(coat, 150)


FORMS = [solflarion, ashclaw, scorchfang, volcaro, magmara, flarekit, emberlynx, ignivara, pyrosage, infernox]
