"""The Tempest families: a cat with too much charge in it, a ribbon eel that swims the air, and
a small cloud that grows up to be the weather."""
import numpy as np

from build_creatures import beast, mix, ruff, ticked
from creature_plans import crest, curve, orb, rope, sail, serpent, strand
from creature_sculpt import Sculpt, V, fbm, rgb, smooth, unit

SPARK, WHITE, COPPER = "ffd84a", "fffbe0", "b8703a"


def _bolt(rng, a, b, turns, wild):
    """The crooked way from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    t = np.linspace(0, 1, turns + 1)[:, None]
    jog = rng.normal(0, wild * np.linalg.norm(b - a), (turns + 1, 3)) * np.sin(t * np.pi) ** .5
    return a + (b - a) * t + jog


def _lightning(s, bone, a, b, r, turns=6, wild=.10, glow=.8, color=SPARK, tip=WHITE):
    line = _bolt(s.rng, a, b, turns, wild)
    for i in range(turns):
        s.horn(bone if isinstance(bone, str) else bone[min(i * len(bone) // turns, len(bone) - 1)],
               [line[i], (line[i] + line[i + 1]) / 2, line[i + 1] + (line[i + 1] - line[i]) * .06], r * (1 - .10 * i), color, tip, "glow", sides=6, glow=glow, blunt=.75)


def _charged(p, rng, scale, thin=.05):
    """Thin branching lines, as a spark leaves in glass."""
    a, b = fbm(p, rng, scale), fbm(p, rng, scale * 2.3)
    return smooth(thin, thin * .3, np.abs(a + .35 * b)) * smooth(-.4, .5, fbm(p, rng, scale * .5))


# --- The Voltkit family ---

def _cat(s, back, pale, bolt, scale, dark="1c1a2c"):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4 / s.H)
        color = ticked(color, p, rng, 6 / s.H, .10)
        color = mix(color, back, smooth(.1, .85, n[:, 1] + .3 * noise) * (p[:, 2] > s.skull[2] + s.R * .3) * .75)
        color = mix(color, pale, smooth(-.10, -.6, n[:, 1] + .2 * noise) * .9)
        q = (p - s.skull) / s.R
        color = mix(color, pale, smooth(-.05, -.30, q[:, 1]) * smooth(.4, .0, q[:, 2]) * .9)
        color = mix(color, dark, smooth(.16, .06, np.abs(np.abs(q[:, 0]) - .34 - .25 * q[:, 1])) * smooth(.25, .6, q[:, 1]) * (q[:, 2] < .4) * .8)
        lines = _charged(p, rng, scale / s.H) * smooth(-.4, .1, n[:, 1]) * (p[:, 2] > s.skull[2] + s.R)
        color = mix(color, bolt, lines)
        s.glow[:] = np.maximum(s.glow, lines * .5)
        return color, fur * (1 - lines * .6)
    return coat


def _forked_tail(s, r, long, color, tip):
    """The tail ends in two crooked prongs that spark across the gap."""
    end, way = s.tail[-1], unit(s.tail[-1] - s.tail[-2])
    ends = []
    for side in (1, -1):
        a = end - way * r * 1.5
        b = a + way * long * .45 + V(side * long * .42, long * .12, 0)
        c_ = b + way * long * .10 + V(-side * long * .20, long * .16, 0)
        d = c_ + way * long * .55 + V(side * long * .16, long * .10, 0)
        s.horn("tail_4", [a, (a + b) / 2, b], r * 1.15, color, color, "horn", blunt=.7)
        s.horn("tail_4", [b - (b - a) * .08, (b + c_) / 2, c_], r * .85, color, color, "horn", blunt=.7)
        s.horn("tail_4", [c_ - (c_ - b) * .10, (c_ + d) / 2, d], r * .66, color, tip, "horn", blunt=.05)
        ends.append(d)
    _lightning(s, "tail_4", *ends, r * .28, 6, .16)


def voltkit(_):
    s = beast("voltkit", 300, H=.225, L=.235, chest=.080, waist=.070, hips=.074, neck=.045, neck_up=.8, neck_r=.058, head=.100, snout=.030, snout_r=.036, leg=.024, foot=.034,
              coat="e8c45a", face="f0d070", legs="4a3e5a", tail=.30, tail_r=(.026, .022, .014), tail_up=(.7, .9, .9, .6), eye=.28, iris="6ae0ff", pupil=.55, eye_at=(.46, .08, -.72), look=(.62, .06, -.78),
              slant=.10, open_=.92, lid="2a2030", fur=.62, face_fur=.30, leg_fur=.30, nose="6a3a4a", nose_size=.7, cheek=.55, jaw=.62, claw="3a3040", claw_size=.7, fangs=.4,
              ear=(.215, .080, (.52, 1, .12), .55, "c89c3c", "e8a0a8", dict(edge="4a3e5a", blunt=.05)), detail=104)
    c = s.c
    s.dress(520, ruff(s, 1.1), .062, .015, lift=.6, droop=.05, tint="d8b04a", tip="fff4b8", spread=.45)
    s.dress(340, lambda p, n: smooth(.3, .9, n[:, 1]) * (p[:, 2] > s.front[2]), .042, .010, lift=1.0, droop=0, tint="c89c3c", tip="fff0a0", spread=.5)  # It stands on end.
    for m in (1, -1):
        for i in range(4):
            root = c(m * .40, -.26 - .05 * i, -.80)
            s.horn("head", [root, root + V(m * .055, .012 - .016 * i, -.012), root + V(m * .105, .010 - .034 * i, .012)], .0013, "4a3e5a", "fff4b8", sides=5)
        s.crystal("head", c(m * .60, 1.00, .10) + V(m * .052, .128, .012), V(m * .5, 1, .1), .040, .0065, SPARK, WHITE, .8)
    _forked_tail(s, .0135, .115, "4a3e5a", SPARK)
    return s.name, s.build(_cat(s, "b88a34", "fff2c8", "6ae0ff", 8), s.detail)


def stormlynx(_):
    """Long in the leg, bearded, and wired: the ears carry a pair of masts."""
    s = beast("stormlynx", 301, H=.60, L=.56, chest=.150, waist=.118, hips=.145, neck=.13, neck_up=.85, neck_r=.105, head=.140, snout=.062, snout_r=.054, leg=.046, foot=.064,
              coat="7a7aa0", face="8e8eb0", legs="545478", tail=.24, tail_r=(.050, .045, .036), tail_up=(.5, .7, .8, .8), eye=.18, iris="ffe04a", pupil=.35, eye_at=(.52, .12, -.66), look=(.74, .05, -.66),
              slant=.26, open_=.62, lid="1c1a2c", fur=.72, face_fur=.28, leg_fur=.36, nose="3a2c3c", cheek=.52, jaw=.70, claw="d8c868", claw_size=1.3, fangs=1.1,
              ear=(.190, .066, (.46, 1, .16), .62, "5c5c82", "c0a0b0", dict(edge="22203a", blunt=.0)), detail=112)
    c = s.c
    for m in (1, -1):
        tip = c(m * .52, .80, .08) + V(m * .062, .128, .018)
        path = [tip, tip + V(m * .03, .09, .00), tip + V(m * .075, .17, .04), tip + V(m * .080, .27, .09)]
        rope(s, "head", path, .0065, .0040, "22203a", COPPER, "horn", 7, 20)
        orb(s, "head", path[-1], .0165, COPPER, "ffd890", .25, "wet")
        for i in range(6):  # Tufts under the masts.
            s.card("head", tip - V(0, .02, 0), tip + V(m * .01 + s.rng.normal(0, .02), .10, .02 + s.rng.normal(0, .02)), .020, .01, V(0, 0, 1), "22203a", "4a4878", "hair", i % 4)
        for i in range(12):  # A beard in two points.
            at = c(m * (.52 + .02 * i), -.40 - .015 * i, -.10 + .03 * i)
            s.card("head", at, at + V(m * (.050 + s.rng.normal(0, .012)), -.135 + .006 * i, .02), .036, .012, V(m, 0, 0), "9a9abc", "f4f4ff", "hair", i % 4)
        for i in range(4):
            root = c(m * .40, -.24 - .06 * i, -.80)
            s.horn("head", [root, root + V(m * .085, .015 - .02 * i, -.02), root + V(m * .165, .010 - .05 * i, .02)], .0018, "22203a", WHITE, sides=5)
    _lightning(s, "head", *(c(m * .52, .80, .08) + V(m * .142, .398, .108) for m in (1, -1)), .0055, 9, .07)
    s.dress(900, ruff(s, 1.15), .130, .026, lift=.45, droop=.35, tint="7c7ca4", tip="f0f0ff", spread=.3)
    s.dress(420, lambda p, n: smooth(.35, .9, n[:, 1]) * (p[:, 2] > s.front[2] + .05), .085, .018, lift=1.0, droop=0, tint="3c3a60", tip="ffe88a", spread=.35)
    s.dress(300, lambda p, n: smooth(.17, .11, p[:, 1]) * (p[:, 1] > .05), .070, .018, lift=.4, droop=.5, tint="6a6a90", tip="e8e8ff", spread=.4)
    for i in range(3):  # Copper rings on the stub of a tail.
        a = s.tail[1] + (s.tail[-1] - s.tail[1]) * (.25 + .3 * i)
        orb(s, f"tail_{min(i + 2, 4)}", a, .048 - .004 * i, COPPER, "ffcf80", .1, "horn", (1.05, .28, 1.05))
    s.crystal("tail_4", s.tail[-1], s.tail[-1] - s.tail[-2], .080, .016, SPARK, WHITE, .8)
    return s.name, s.build(_cat(s, "3c3a60", "e4e4f4", "ffe04a", 7), s.detail)


def thundrake(_):
    """The great cat of the line. Lightning rods of bone and copper stand along its spine, and
    the mane has been struck so often that it has stayed that way."""
    s = beast("thundrake", 302, H=.98, L=1.05, chest=.285, waist=.200, hips=.235, neck=.26, neck_up=.62, neck_r=.190, head=.205, snout=.120, snout_r=.090, leg=.078, foot=.104,
              coat="2e2c4c", face="3a385a", legs="22203a", tail=1.25, tail_r=(.070, .052, .040), tail_up=(-.1, .2, .5, .7), eye=.140, iris="7af0ff", pupil=.3, eye_at=(.56, .14, -.62), look=(.78, .05, -.62),
              slant=.30, open_=.52, brow=1.15, lid="0c0a16", fur=.60, face_fur=.22, leg_fur=.32, nose="1c1626", cheek=.50, jaw=.78, claw="c08a4a", claw_size=1.5, fangs=1.7, detail=122)
    c = s.c
    line = curve([s.front + V(0, .30, -.16), s.front + V(0, s.chest + .02, .10), V(0, s.H + .24, .08), s.rear + V(0, s.hips + .02, .02), s.tail[1] + V(0, .055, 0)], 12)
    tall = (.24, .42, .60, .78, .70, .58, .48, .40, .33, .27, .21, .16)
    tops = []
    for i, (at, h) in enumerate(zip(line, tall)):  # The rods.
        bone = "neck" if i < 2 else "spine" if at[2] < 0 else "root"
        way = unit(V(0, 1, .30 + .035 * i))
        s.horn(bone, [at - way * .05, at + way * h * .30, at + way * h * .55], .044 - .0015 * i, "1a1826", "5a5470", "horn", sides=9, blunt=.55, rings=.5)
        rope(s, bone, [at + way * h * .48, at + way * h * .8, at + way * h], .0125, .0060, COPPER, "ffcf80", "horn", 7, 10)
        orb(s, bone, at + way * h, .0225, COPPER, "ffe0a0", .35)
        for j in (.58, .70, .82):
            orb(s, bone, at + way * h * j, .034 * (1.2 - j * .5), "d8e0e8", "ffffff", 0, "wet", (1, .30, 1), 9)  # Glass insulators.
        tops.append(at + way * h)
    for i in range(0, 10):
        _lightning(s, "neck" if i < 1 else "spine" if line[i][2] < 0 else "root", tops[i], tops[i + 1], .0072, 5, .13, .9, "8ae8ff")
    for m in (1, -1):  # Two horns like tuning forks, and small round ears below.
        s.horn("head", [c(m * .42, .66, .10), c(m * .95, 1.25, .30), c(m * 1.00, 2.05, .55), c(m * .72, 2.75, .70)], .044, "1a1826", COPPER, "horn", rings=.35)
        s.horn("head", [c(m * .90, 1.15, .27), c(m * 1.45, 1.50, .30), c(m * 1.55, 2.15, .45)], .026, "1a1826", COPPER, "horn", rings=.3)
        s.ear("head", c(m * .70, .50, .22), c(m * 1.25, .85, .50), .058, .6, "22203a", "7a6a86", mirror=False, edge="8a86b8", blunt=.5)
        for i in range(4):
            root = c(m * .42, -.24 - .05 * i, -.85)
            s.horn("head", [root, root + V(m * .12, .02 - .03 * i, -.02), root + V(m * .24, .01 - .07 * i, .04)], .0024, "8a86b8", WHITE, sides=5)
    s.dress(1500, ruff(s, 1.5), .34, .050, lift=.75, droop=.05, tint="262444", tip="c8b8ff", spread=.4)
    s.dress(420, lambda p, n: smooth(.2, -.4, n[:, 1]) * (p[:, 1] > s.H * .70) * (np.abs(p[:, 0]) < .2) * (p[:, 2] < .2), .24, .040, lift=.2, droop=.8, tint="2c2a4a", tip="9a90d8", spread=.25)
    s.dress(340, lambda p, n: smooth(s.tail[3][2] - .06, s.tail[4][2], p[:, 2] + p[:, 1] - s.tail[3][1]) * (p[:, 2] > s.tail[3][2] - .05), .22, .036, lift=.7, droop=0, tint="262444", tip="8ae8ff", spread=.4)
    return s.name, s.build(_cat(s, "1a182c", "8a86a8", "8ae8ff", 6, "0c0a16"), s.detail)


# --- The Sparkit family ---

def _ribbon_fins(s, high, color, tip, low=.6, start=.10, ray=None):
    """One fin along the back and one along the belly, as on a ribbon eel."""
    wave = lambda k: 1 + .16 * np.sin(k * 26)
    crest(s, start, .995, lambda up, left: up, lambda k: high * np.sin(np.pi * np.clip(k * .92 + .06, 0, 1)) ** .6 * wave(k), color, tip, 56, .55)
    crest(s, start + .12, .995, lambda up, left: -up, lambda k: high * low * np.sin(np.pi * np.clip(k * .92 + .06, 0, 1)) ** .6 * wave(k + .1), color, tip, 50, .55)


def _eel_coat(s, back, belly, paint):
    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 1.2 / s.girth)
        color = ticked(color, p, rng, 3 / s.girth, .06)
        color = mix(color, back, smooth(.0, .8, n[:, 1] + .25 * noise) * .85)
        color = mix(color, belly, smooth(-.1, -.7, n[:, 1] + .2 * noise) * .9)
        return paint(p, n, color, noise, rng), fur * 0
    return coat


def _lamps(s, count, r, color, tip, glow=.35, start=.16, stop=.92, low=.10):
    """A row of light organs down each side."""
    for i in range(count):
        at, along, thick, bone, left, up = s.line(start + (stop - start) * i / (count - 1))
        for side in (1, -1):
            orb(s, bone, at + left * side * thick * .93 - up * thick * low, r * (1 - .5 * i / count), color, tip, glow, "glow", (1, 1, 1), 7)


def sparkit(_):
    s = serpent("sparkit", 303, .78, .034, .10, .058, "3f86b8", joints=7, thick=((0, .25, .7, 1), (.95, 1, .62, .10)), neck_r=.78, floats=.36, bend=.085, winds=1.3, material="wet",
                snout=.040, snout_r=.034, eye=.30, iris="ffd84a", eye_at=(.60, .20, -.52), look=(.84, .14, -.52), slant=.0, open_=.95, lid="14283c", cheek=.42, jaw=.72, fangs=.5)
    c = s.c
    for m in (1, -1):  # Four whiskers, each with a contact on its end.
        for i, (y, long) in enumerate(((-.05, .20), (-.40, .14))):
            root = c(m * .45, y, -.95)
            path = [root, root + V(m * .055, .02 - .03 * i, -.05), root + V(m * long * .8, .035 - .07 * i, -.02), root + V(m * long, .010 - .08 * i, .08)]
            rope(s, "head", path, .0042, .0016, "24608c", SPARK, "wet", 6, 22)
            orb(s, "head", path[-1], .0070, SPARK, WHITE, .25, "glow")
    _ribbon_fins(s, .050, "2c6ea0", "ffe88a")
    _lamps(s, 12, .0075, SPARK, WHITE)
    s.refine(s.skull, s.R * 1.8, 1)

    def paint(p, n, color, noise, rng):
        q = (p - s.skull) / s.R
        return mix(color, "ffe27a", smooth(.10, .03, np.abs(q[:, 1] - .12 - .15 * np.sin(q[:, 2] * 4))) * (np.abs(q[:, 0]) > .5) * (q[:, 2] > -.4) * (q[:, 2] < 2.5) * .8)
    return s.name, s.build(_eel_coat(s, "1e4e7c", "e6eef0", paint), 128)


def arcjaw(_):
    """A moray with its mouth ajar. The gap is there for the arc."""
    s = serpent("arcjaw", 304, 1.55, .078, .20, .120, "5a4a8c", joints=8, thick=((0, .2, .65, 1), (1.05, 1.12, .70, .10)), neck_r=.86, floats=.62, bend=.075, winds=1.25, material="wet",
                snout=.140, snout_r=.066, eye=.150, iris="fff06a", pupil=.6, eye_at=(.62, .34, -.60), look=(.86, .16, -.46), slant=.10, open_=.80, lid="1a1230", cheek=.40, jaw=1.0, fangs=2.2)
    c, R = s.c, s.R
    root = s.muzzle
    for m in (1, -1):  # Two poles that rise from the lower jaw past the upper one.
        a = root + V(m * .064, -.055, .015)
        s.horn("jaw", [a, a + V(m * .040, .030, -.060), a + V(m * .044, .115, -.085), a + V(m * .020, .185, -.070)], .0165, "2a2040", COPPER, "horn", rings=.2)
        orb(s, "jaw", a + V(m * .018, .190, -.069), .0140, COPPER, "ffe0a0", .5)
        for i in range(3):  # Gill slits that glow when it is about to.
            at = c(m * .78, -.10 - .06 * i, .75 + .32 * i)
            rope(s, "neck" if i else "head", [at + V(0, .045, 0), at + V(m * .012, 0, .012), at + V(0, -.050, .004)], .0070, .0040, "8a6aff", "e0d0ff", "glow", 6, 10, .8)
        s.horn("head", [root + V(m * .030, .050, -.030), root + V(m * .045, .085, -.060), root + V(m * .040, .110, -.095)], .0085, "3a2c60", "c8b0ff", sides=7, blunt=.4)
    _lightning(s, "jaw", root + V(.082, .135, -.054), root + V(-.082, .135, -.054), .0058, 7, .11, 1.0, "b89aff")
    _ribbon_fins(s, .125, "3a2c68", "c8a8ff")
    _lamps(s, 15, .0120, "8a6aff", "f0e8ff")
    s.refine(s.skull, R * 1.9, 1)

    def paint(p, n, color, noise, rng):
        spots = smooth(.55, .85, fbm(p, rng, 16) + .2 * noise) * smooth(-.4, .1, n[:, 1])
        color = mix(color, "e8d870", spots * .85)
        return color
    return s.name, s.build(_eel_coat(s, "2a2050", "d8c8e8", paint), 140)


def voltigris(_):
    """Broad and flat, striped down its whole length, with four paddles like wings."""
    s = serpent("voltigris", 305, 2.35, .125, .30, .170, "e09a2e", joints=9, thick=((0, .2, .6, 1), (1.0, 1.15, .72, .08)), neck_r=.80, floats=.88, bend=.085, winds=1.5, flat=1.45, material="wet",
                snout=.120, snout_r=.098, eye=.145, iris="7af0ff", pupil=.35, eye_at=(.60, .24, -.62), look=(.84, .10, -.52), slant=.24, open_=.60, brow=1.1, lid="1a120a", cheek=.48, jaw=.90, fangs=1.8)
    c, R = s.c, s.R
    for m in (1, -1):
        for i in range(3):  # Swept barbels of copper wire.
            a = c(m * (.45 + .10 * i), -.12 - .16 * i, -.75 + .30 * i)
            path = [a, a + V(m * .12, .03, -.03), a + V(m * (.26 + .03 * i), .02 - .06 * i, .14), a + V(m * .30, .08 - .10 * i, .42)]
            rope(s, "head", path, .0085, .0030, COPPER, "ffe0a0", "horn", 7, 26)
        s.horn("head", [c(m * .40, .70, .10), c(m * .70, 1.25, .55), c(m * .72, 1.60, 1.25)], .036, "1a140e", "e8b050", "horn", rings=.3)
        s.horn("head", [c(m * .72, .30, .30), c(m * 1.15, .55, .85), c(m * 1.25, .60, 1.50)], .028, "1a140e", "e8b050", "horn", rings=.3)
    y = .88
    for pair, (z, wide, back) in enumerate(((-.12, .62, .26), (.62, .42, .22)), 1):
        lead = [V(.09, y + .02, z), V(wide * .45, y + .10, z - .02), V(wide, y + .02, z + back * .9)]
        trail = [V(.07, y - .03, z + .30), V(wide * .40, y + .01, z + .34), V(wide * .92, y - .02, z + back * 1.25)]
        sail(s, pair, lead, trail, "d88a24", "2a1a0c", "spine" if pair == 1 else "wave_3", ribs=9, spar=.013, spar_color="1a140e")
    _ribbon_fins(s, .20, "1e160e", "ffd84a")
    _lamps(s, 18, .0150, "5ad8ff", "f0feff")
    s.refine(s.skull, R * 1.9, 1)

    def paint(p, n, color, noise, rng):
        z = p[:, 2] * 15 + 1.2 * noise + 3 * np.abs(p[:, 1] - y)
        bars = smooth(.25, .55, np.sin(z)) * smooth(-.75, -.2, n[:, 1])
        color = mix(color, "17110c", bars * .95)
        edge = smooth(.12, .03, np.abs(np.sin(z) - .38)) * smooth(-.6, -.1, n[:, 1])
        color = mix(color, "8af0ff", edge * .8)
        s.glow[:] = np.maximum(s.glow, edge * .45)
        return color
    return s.name, s.build(_eel_coat(s, "c47a1c", "f8ecd0", paint), 150)


def stormrend(_):
    """A storm that has put on a body. The hood opens like a cobra's, and shows the eye of it."""
    s = serpent("stormrend", 306, 3.7, .205, .85, .230, "46566e", joints=10, thick=((0, .2, .6, 1), (1.0, 1.10, .70, .05)), neck_r=.66, floats=1.25, bend=.080, winds=1.6, flat=1.10, material="wet",
                snout=.190, snout_r=.125, eye=.130, iris="fff27a", pupil=.25, eye_at=(.60, .22, -.62), look=(.82, .06, -.56), slant=.32, open_=.54, brow=1.25, lid="0a1018", cheek=.50, jaw=.95, fangs=2.4)
    c, R = s.c, s.R
    base = s.skull + V(0, -.12, .20)
    dark, light = "202a3a", "9ad8ff"

    def storm(pos, color):  # On the inside of the hood, clouds turn round a clear eye.
        at = s.skull + V(0, -.10, .30)
        d = pos - at
        r, a = np.linalg.norm(d[:, :2], axis=1), np.arctan2(d[:, 1], np.abs(d[:, 0]))
        arms = smooth(.1, .8, np.sin(a * 3 + r * 13))
        color = mix(color, "8ab4d8", arms * .8)
        ring = smooth(.07, .02, np.abs(r - .42))
        return mix(color, "fff6b0", ring), np.maximum(ring * .9, arms * .15)
    lead = [base + V(.10, .22, .02), base + V(.48, .50, .05), base + V(.80, .20, .10), base + V(.72, -.30, .14)]
    trail = [base + V(.08, -.10, .04), base + V(.20, -.42, .10), base + V(.36, -.74, .18), base + V(.50, -.80, .20)]
    sail(s, 1, lead, trail, dark, light, "neck", ribs=11, spar=.020, spar_color="141c28", paint=storm, count=25, rows=15)
    for side in (1, -1):
        for i in range(5):  # Horns round the brow, lightest at the tip.
            a = .35 + i * .42
            q = c(np.sin(a) * .86 * side, np.cos(a) * .82, .30)
            s.horn("head", [q, q + V(np.sin(a) * side * .14, np.cos(a) * .16, .14), q + V(np.sin(a) * side * .20, np.cos(a) * .32 + .04, .34 - .02 * i)], .040 - .004 * i, "141c28", light, "horn", rings=.3)
        a = s.muzzle + V(side * .10, -.05, .02)
        rope(s, "head", [a, a + V(side * .20, .02, -.08), a + V(side * .42, -.10, .06), a + V(side * .50, -.02, .40), a + V(side * .62, -.16, .78)], .017, .004, "2c3a4e", "ffe88a", "wet", 7, 36, .1)
    _ribbon_fins(s, .36, "24303f", light, .55, .22)
    _lamps(s, 22, .0220, "7ad0ff", "ffffff", start=.26)
    for i in range(9):  # Bolts jump along the back fin.
        t = .30 + .068 * i
        a, b = s.line(t), s.line(t + .062)
        _lightning(s, a[3], a[0] + a[5] * (a[2] + .30), b[0] + b[5] * (b[2] + .30), .0095, 5, .16, 1.0)
    s.refine(s.skull, R * 1.9, 1)

    def paint(p, n, color, noise, rng):
        lines = _charged(p, rng, 3.2, .06) * smooth(-.5, .0, n[:, 1])
        color = mix(color, "fff2a0", lines)
        s.glow[:] = np.maximum(s.glow, lines * .7)
        scutes = smooth(.75, .95, np.sin(p[:, 2] * 38)) * smooth(-.4, -.8, n[:, 1])
        return mix(color, "5a6a80", scutes * .6)
    return s.name, s.build(_eel_coat(s, "1a2432", "c0ccd6", paint), 165)


# --- The Nimbuspry family ---

def _cloud(s, bone, at, wide, high, deep, lumps, r, color, melt=.06):
    """A heap of round lumps, flat below, as a fair-weather cloud is."""
    for i in range(lumps):
        a, k = i * 2.4, np.sqrt((i + .5) / lumps)
        q = np.array(at, float) + V(np.cos(a) * k * wide, (1 - k * k) * high * s.rng.uniform(.6, 1.0), np.sin(a) * k * deep)
        s.ball(bone, q, r * s.rng.uniform(.75, 1.15) * (1.15 - .35 * k), color, .5, melt)


def _wisps(s, count, where, long, tint, tip, spread=.9):
    s.dress(int(count * 1.7), where, long * .85, long * .26, lift=.65, droop=.1, kind="hair", tint=mix(rgb(tip)[None], tint, np.array([.45]))[0], tip=tip, spread=spread, roll=1.2, segments=3, sway=.6)


def _drifting(name, seed, y, head_y, head_z):
    s = Sculpt(name, seed)
    s.material = "slime"
    s.bone("root", V(0, y, .02)); s.bone("spine", V(0, y, 0), "root"); s.bone("neck", V(0, head_y, head_z + .06), "spine"); s.bone("head", V(0, head_y, head_z + .03), "neck")
    return s


def nimbuspry(_):
    s = _drifting("nimbuspry", 307, .40, .41, -.10)
    white, grey = "e8edf4", "8a98b0"
    _cloud(s, "root", V(0, .385, .035), .110, .100, .085, 13, .062, white)
    skull = V(0, .405, -.075)
    s.ball("head", skull, .088, white, .3, .05, (1.08, .95, .95))
    s.ball("head", skull + V(0, .085, .010), .040, white, .4, .04)
    s.eye(skull + V(.037, .012, -.066), .0250, "4a7ae0", (.42, .06, -.90), 1.0, "56627a", .94, .0, proud=.52)
    s.bone("jaw", skull + V(0, -.03, -.05), "head")
    s.groove([skull + V(0, -.026, -.09), skull + V(.012, -.030, -.09), skull + V(.022, -.024, -.085)], .0024, "4a5468")
    for m in (1, -1):  # Two paws, held under it.
        s.limb("spine", V(m * .055, .345, -.075), V(m * .058, .322, -.105), .022, .020, white, .3, .02)
    for i in range(9):  # It rains a little.
        a = i * 2.4
        q = V(np.cos(a) * .022 * i ** .5 * 1.6, .285 - .035 * (i % 3), .03 + np.sin(a) * .020 * i ** .5 * 1.6)
        orb(s, "root", q, .0062, "5a9ad8", "d8f0ff", .1, "wet", (.75, 1.6, .75), 7)
    _lightning(s, "root", V(.02, .335, .11), V(.075, .205, .15), .0062, 4, .13)
    _wisps(s, 900, lambda p, n: smooth(.02, .07, np.linalg.norm(p - skull - V(0, 0, -.07), axis=1) - .04), .050, "d0d8e4", "ffffff")
    s.refine(skull, .13, 1)

    def coat(p, n, color, fur, rng):
        color = mix(color, grey, smooth(.0, -.8, n[:, 1]) * smooth(.40, .33, p[:, 1]) * .9)
        q = np.abs(p[:, 0])
        color = mix(color, "f0a8b0", smooth(.022, .008, np.linalg.norm(np.stack([q - .062, (p[:, 1] - skull[1] + .018), (p[:, 2] - skull[2] + .066) * .6], 1), axis=1)) * .6)
        return color, fur
    return s.name, s.build(coat, 118)


def tempestrel(_):
    """A thunderhead in the shape of a bell, with a ring of copper feelers below it."""
    s = _drifting("tempestrel", 308, .66, .66, -.12)
    pale, slate = "b8c4d8", "4a5672"
    s.bone("bell", V(0, .70, 0), "root")
    _cloud(s, "root", V(0, .72, .0), .150, .170, .150, 17, .088, pale, .08)
    for i in range(16):  # The rim.
        a = i / 16 * 2 * np.pi
        s.ball("bell", V(np.sin(a) * .205, .640 + .012 * (i % 2), np.cos(a) * .200), .058, slate, .5, .06)
    skull = V(0, .700, -.185)
    s.ball("head", skull, .100, pale, .2, .06, (1.15, .85, .8))
    s.eye(skull + V(.052, .008, -.064), .0300, "ffd84a", (.50, .02, -.86), .6, "2c3448", .74, .22, proud=.50)
    s.bone("jaw", skull + V(0, -.04, -.05), "head")
    for i in range(8):
        a = i / 8 * 2 * np.pi + .39
        out = V(np.sin(a), 0, np.cos(a))
        strand(s, i + 1, [V(0, .60, 0) + out * .15, V(0, .46, 0) + out * .20, V(0, .30, .02) + out * .15, V(0, .12, .06) + out * .21], .0150, .0050, COPPER, 4, "bell")
        for k in range(1, 4):  # Coils wound on each, and a contact at the end.
            q = V(0, .60 - .125 * k, .01 * k) + out * (.185 - .012 * k)
            orb(s, f"strand_{i + 1}_{min(k + 1, 4)}", q, .0185, "e8a860", "ffe0b0", .08, "horn", (1, .45, 1), 8)
        orb(s, f"strand_{i + 1}_4", V(0, .115, .06) + out * .21, .0165, SPARK, WHITE, .3, "glow")
    for i in range(3):
        a = i * 2.1 + .4
        _lightning(s, "root", V(np.sin(a) * .06, .60, np.cos(a) * .06), V(np.sin(a + 1) * .10, .36, np.cos(a + 1) * .10), .0070, 5, .14)
    _wisps(s, 1500, lambda p, n: smooth(.03, .10, np.linalg.norm(p - skull - V(0, 0, -.09), axis=1) - .05) * (p[:, 1] > .60), .085, "a4b2ca", "f4f8ff")
    s.refine(skull, .15, 1)

    def coat(p, n, color, fur, rng):
        color = mix(color, "2c364c", smooth(.70, .60, p[:, 1]) * .6)
        lit = smooth(.8, 1.3, fbm(p, rng, 9)) * (p[:, 1] < .78)
        color = mix(color, "ffe9a0", lit * .7); s.glow[:] = np.maximum(s.glow, lit * .35)
        return color, fur
    return s.name, s.build(coat, 135)


def fulgarion(_):
    """Three copper rings turning round a ball of glass with weather in it."""
    s = _drifting("fulgarion", 309, 1.0, 1.0, -.16)
    at = V(0, 1.0, 0)
    slate, copper = "39435e", "c07c40"
    s.ball("root", at, .235, slate, 0, .03)
    s.ball("head", at + V(0, .01, -.150), .155, slate, 0, .08, (1.25, .95, .85))
    skull = at + V(0, .010, -.200)
    s.eye(skull + V(.082, .022, -.052), .0420, "ffe66a", (.52, .06, -.85), .4, "10162a", .66, .28, proud=.48)
    s.bone("jaw", skull + V(0, -.05, -.05), "head")
    s.groove([skull + V(0, -.060, -.10), skull + V(.040, -.066, -.09), skull + V(.078, -.050, -.07)], .0050, "ffe9a0")
    turn = lambda v, ax, an: v * np.cos(an) + np.cross(ax, v) * np.sin(an) + ax * (v @ ax) * (1 - np.cos(an))
    for ring, (R, lean, axis, r) in enumerate(((.42, .38, V(0, 0, 1), .026), (.54, -.55, V(1, 0, 0), .023), (.67, .18, unit(V(1, 0, 1)), .028)), 1):
        s.bone(f"orbit_{ring}", at, "root")
        path = np.array([at + turn(V(np.sin(a), 0, np.cos(a)) * R, axis, lean) for a in np.linspace(0, 2 * np.pi, 61)])
        rope(s, f"orbit_{ring}", path, r, r, copper, copper, "horn", 8, 90, 0, .6)
        for i in range(ring * 2 + 2):  # Coils and contacts on it.
            j = int(i * 60 / (ring * 2 + 2))
            q, way = path[j], unit(path[j + 1] - path[j])
            rope(s, f"orbit_{ring}", [q - way * .055, q, q + way * .055], r * 1.75, r * 1.75, "7a4420", "e8a860", "horn", 9, 8)
            out = unit(q - at)
            s.horn(f"orbit_{ring}", [q + out * r, q + out * (r + .05), q + out * (r + .10)], .013, "7a4420", "ffd890", "horn", blunt=.3)
            orb(s, f"orbit_{ring}", q + out * (r + .110), .019, SPARK, WHITE, .3, "glow")
    for i in range(7):
        d = unit(s.rng.normal(0, 1, 3) + V(0, .0, .45))
        _lightning(s, "root", at + d * .225, at + d * .405, .0085, 4, .17, 1.0, "a8d8ff")
    for i in range(6):  # Cloud hangs below it, and small arms of wire.
        a = i / 6 * 2 * np.pi + .3
        out = V(np.sin(a), 0, np.cos(a))
        strand(s, i + 1, [at + out * .13 + V(0, -.18, 0), at + out * .20 + V(0, -.34, .02), at + out * .13 + V(0, -.52, .05), at + out * .20 + V(0, -.72, .10)], .024, .006, "2c3650", 4, "root")
        orb(s, f"strand_{i + 1}_4", at + out * .20 + V(0, -.725, .10), .0210, SPARK, WHITE, .3, "glow")
    s.refine(skull, .20, 1)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        swirl = smooth(.1, .9, np.sin((p[:, 1] - 1) * 24 + 4 * noise + 2 * np.arctan2(p[:, 0], p[:, 2])))
        color = mix(color, "8a9cc0", swirl * .55 * (p[:, 1] > .76))
        lines = _charged(p, rng, 5, .06) * (p[:, 1] > .74)
        color = mix(color, "e0f4ff", lines); s.glow[:] = np.maximum(s.glow, lines * .9)
        return color, fur * 0
    return s.name, s.build(coat, 165)


def squallrend(_):
    """The leading edge of bad weather: a long wedge of cloud, low in front, with a roll of
    white under its brow and torn sheets of rain behind."""
    s = _drifting("squallrend", 310, 1.40, 1.30, -.80)
    top, base = "8c98b0", "2a3246"
    for i in range(34):  # An arrowhead, seen from above.
        k = i / 33
        side = (-1) ** i
        x = side * (.05 + 1.02 * k ** 1.1) * (1 if i > 3 else .4)
        z = -.62 + 1.02 * k + s.rng.normal(0, .05)
        s.ball("root" if z > -.1 else "spine", V(x, 1.40 + .16 * (1 - k) + s.rng.normal(0, .03), z), .235 - .115 * k, base, .5, .10, (1.15, .72, 1.25))
    for i in range(20):  # Towers behind the brow.
        a, k = i * 2.4, np.sqrt((i + .5) / 20)
        s.ball("spine", V(np.cos(a) * k * .36, 1.58 + .46 * (1 - k * k), -.10 + np.sin(a) * k * .34), .175 * (1.2 - .5 * k), top, .5, .09)
    skull = V(0, 1.36, -.80)
    s.ball("head", skull, .200, base, .1, .09, (1.40, .75, 1.10))
    s.limb("head", skull + V(-.27, .100, -.06), skull + V(.27, .100, -.06), .082, .082, "c8d0de", .4, .04)  # The roll of white.
    s.eye(skull + V(.128, .012, -.158), .0430, "9af4ff", (.55, -.02, -.83), .28, "0c101c", .56, .34, proud=.50)
    s.bone("jaw", skull + V(0, -.05, -.05), "head")
    s.limb("jaw", skull + V(0, -.125, -.04), skull + V(0, -.120, -.17), .110, .080, base, .1, .015, (1.6, .5, 1))
    s.groove([skull + V(0, -.075, -.24), skull + V(.09, -.070, -.22), skull + V(.20, -.045, -.12)], .0080, "c8f8ff")
    for pair, z in ((1, -.30), (2, .28)):  # Blades of driven rain for wings.
        lead = [V(.50 + .20 * (pair - 1), 1.40, z), V(.95 + .10 * pair, 1.44, z + .16), V(1.50 - .05 * pair, 1.34, z + .62)]
        trail = [V(.42 + .20 * (pair - 1), 1.30, z + .42), V(.85 + .10 * pair, 1.26, z + .60), V(1.36 - .05 * pair, 1.20, z + .92)]
        sail(s, pair, lead, trail, "39465e", "b8d4ec", "root", ribs=8, spar=.020, spar_color="1c2232")
    for i in range(8):  # Rain hangs out behind, in ropes.
        x = (i - 3.5) * .20
        z = .10 + .34 * abs(x)
        strand(s, i + 1, [V(x, 1.28, z), V(x * 1.05, 1.02, z + .12), V(x * 1.12, .70, z + .34), V(x * 1.2, .34, z + .66)], .050, .008, "46546e", 4, "root", .3, bulge=.3)
        if i % 2:
            _lightning(s, "root", V(x, 1.24, z - .15), V(x * 1.2, .52, z + .05), .0130, 7, .09, 1.0, "a8e0ff")
    face = lambda p: smooth(.03, .14, np.linalg.norm((p - skull - V(0, -.03, -.20)) * V(.65, 1, 1), axis=1) - .10)
    _wisps(s, 2300, lambda p, n: (p[:, 1] > 1.14) * face(p) * (np.abs(p[:, 0]) < 1.15), .19, "78849e", "e4ecf8")
    s.refine(skull, .32, 1)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.4)
        color = mix(color, "a8b4c8", smooth(1.5, 1.95, p[:, 1] + .1 * noise) * .7)
        lit = smooth(.9, 1.4, fbm(p, rng, 3.2)) * (p[:, 1] < 1.62) * (p[:, 1] > 1.1)
        color = mix(color, "d8f0ff", lit * .7); s.glow[:] = np.maximum(s.glow, lit * .4)
        return color, fur
    return s.name, s.build(coat, 140)


def stormborn(_):
    """The whole storm at once: an anvil of cloud, a waist that turns, a face in the dark under
    it, and six long arms with lightning at the ends of them."""
    s = _drifting("stormborn", 311, 1.75, 1.95, -.42)
    white, slate, dark = "aeb8cc", "3a4560", "171d2e"
    for i in range(30):  # The anvil, spread flat against the roof of the sky.
        a, k = i * 2.4, np.sqrt((i + .5) / 30)
        s.ball("spine", V(np.cos(a) * k * .98, 2.62 + .10 * (1 - k), .10 + np.sin(a) * k * .78), .215 * (1.15 - .45 * k), white, .5, .10, (1.25, .62, 1.25))
    for i in range(15):  # The tower.
        a, k = i * 2.4, i / 14
        s.ball("spine", V(np.cos(a) * .24, 2.02 + .46 * k, .08 + np.sin(a) * .22), .235, slate, .5, .10)
    s.limb("root", V(0, 1.95, .06), V(0, 1.30, .08), .360, .175, dark, .2, .10)
    s.limb("root", V(0, 1.30, .08), V(0, .62, .16), .175, .060, dark, .2, .10)  # And the funnel.
    skull = V(0, 1.98, -.30)
    s.ball("head", skull, .265, dark, .1, .10, (1.15, .95, .90))
    s.limb("head", skull + V(-.24, .150, -.14), skull + V(.24, .150, -.14), .080, .080, slate, .3, .05)
    s.eye(skull + V(.115, .035, -.195), .0560, "fff6b0", (.46, -.04, -.88), .3, "05070e", .60, .30, proud=.46)
    s.bone("jaw", skull + V(0, -.06, -.05), "head")
    s.groove([skull + V(0, -.110, -.28), skull + V(.075, -.120, -.26), skull + V(.150, -.075, -.21)], .0120, "fff2a0")
    for i in range(6):  # Arms, in three pairs.
        side, row = (1, -1)[i % 2], i // 2
        root = V(side * .30, 2.02 - .20 * row, .04 + .10 * row)
        path = [root, root + V(side * .42, .10 - .16 * row, -.14 + .10 * row), root + V(side * .86, -.12 - .16 * row, -.34 + .24 * row), root + V(side * 1.10, .22 - .30 * row, -.62 + .42 * row)]
        strand(s, i + 1, path, .125, .040, slate, 4, "spine", .3, .5, bulge=.15)
        end, bone = np.array(path[-1]), f"strand_{i + 1}_4"
        for j in range(4):  # Fingers of lightning.
            way = unit((end - path[-2]) + V(*s.rng.normal(0, .22, 3)) + V(0, .12 * (j - 1.5), .10 * (j - 1.5)))
            _lightning(s, bone, end - way * .03, end + way * s.rng.uniform(.24, .36), .0125, 4, .15, 1.0, "9ae0ff")
        for j in (2, 3):
            q = np.array(path[j - 1]) * .5 + np.array(path[j]) * .5
            orb(s, f"strand_{i + 1}_{j}", q, .105 - .018 * j, COPPER, "ffd8a0", .08, "horn", (.55, 1.1, 1.1), 12)
    s.bone("orbit_1", V(0, 1.42, .08), "root"); s.bone("orbit_2", V(0, 2.42, .10), "spine")
    for i in range(16):  # What the wind has picked up goes round its waist.
        a = i / 16 * 2 * np.pi
        s.crystal("orbit_1", V(np.sin(a) * (.46 + .08 * (i % 3)), 1.30 + .30 * np.sin(i * 2.1), .08 + np.cos(a) * (.46 + .08 * (i % 3))), V(np.cos(a), .2, -np.sin(a)), .13, .020, "7ab8e8", "f0faff", .5)
    rope(s, "orbit_2", [V(np.sin(a) * .80, 2.42 + .05 * np.sin(a * 3), .10 + np.cos(a) * .66) for a in np.linspace(0, 2 * np.pi, 41)], .020, .020, SPARK, WHITE, "glow", 6, 110, .9)
    for i in range(5):
        a = i * 1.3
        _lightning(s, "spine", V(np.sin(a) * .55, 2.50, .1 + np.cos(a) * .45), V(np.sin(a + .4) * .34, 1.80, .1 + np.cos(a + .4) * .34), .0130, 6, .11, 1.0)
    face = lambda p: smooth(.04, .16, np.linalg.norm((p - skull - V(0, -.02, -.20)) * V(.8, 1, 1), axis=1) - .16)
    _wisps(s, 2600, lambda p, n: (p[:, 1] > 1.75) * face(p) * ((p[:, 1] > 2.32) + (np.abs(p[:, 0]) < .55)), .24, "8c98b2", "f0f4fc")
    s.refine(skull, .40, 1)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 2)
        color = mix(color, "dfe6f0", smooth(2.62, 2.85, p[:, 1]) * .7)
        spin = smooth(.2, .9, np.sin(p[:, 1] * 16 + 2 * np.arctan2(p[:, 0], p[:, 2] - .08) + 2 * noise)) * smooth(1.85, 1.6, p[:, 1])
        color = mix(color, "6a7a98", spin * .7)
        lit = smooth(.8, 1.3, fbm(p, rng, 2.6)) * (p[:, 1] > 1.8) * (p[:, 1] < 2.6) * face(p)
        color = mix(color, "fff0b0", lit * .8); s.glow[:] = np.maximum(s.glow, lit * .5)
        return color, fur
    return s.name, s.build(coat, 150)


FORMS = [voltkit, stormlynx, thundrake, sparkit, arcjaw, voltigris, stormrend, nimbuspry, tempestrel, fulgarion, squallrend, stormborn]
