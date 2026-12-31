"""Later forms of the Tide families: a sailed giant, sea serpents, and many-armed reef dwellers."""
import numpy as np

from build_creatures import beast, mix, ticked, webbed
from creature_plans import SIDES, UP, crest, curve, fan, leg, orb, rope, serpent, smile, strand
from creature_sculpt import Sculpt, V, fbm, rgb, smooth, unit


def _coral(s, bone, at, way, size, color, tip, levels=3):
    """Coral that forks and forks again."""
    way = unit(np.array(way, float))
    end = at + way * size
    s.horn(bone, [at - way * size * .1, (at + end) / 2 + s.rng.normal(0, size * .05, 3), end], size * .13, color, color if levels else tip, "horn", sides=7, blunt=.70 if levels else .5)
    if levels:
        a = unit(np.cross(way, s.rng.normal(0, 1, 3)))
        for m in (1, -1):
            _coral(s, bone, end - way * size * .06, way + a * m * s.rng.uniform(.45, .8) + V(0, .15, 0), size * s.rng.uniform(.62, .80), tip if levels == 1 else color, tip, levels - 1)


def _barnacle(s, bone, at, way, r, color="b8b09c"):
    way = unit(np.array(way, float))
    s.horn(bone, [at - way * r * .3, at + way * r * .6, at + way * r * 1.3], r, color, "e4dcc8", "horn", sides=8, blunt=.45, rings=.05)
    orb(s, bone, at + way * r * 1.18, r * .40, "1a1614", detail=5)


def abyssail(_):
    """Torrusk with the sea in charge: a long neck, four tusks, flippers, a fluke, and on its
    back a sail as tall as itself."""
    s = beast("abyssail", 250, H=.98, L=2.05, chest=.560, waist=.590, hips=.460, neck=.78, neck_up=.80, neck_r=.270, head=.285, snout=.170, snout_r=.150, leg=.150, foot=.190,
              coat="25495a", face="2e586a", legs="1a3642", tail=2.10, tail_r=(.34, .19, .050), tail_up=(-.28, -.20, -.02, .12), eye=.105, iris="e8c04a", pupil=.5, eye_at=(.66, .26, -.58), look=(.88, .06, -.48),
              slant=.16, open_=.50, brow=1.25, lid="122a34", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose="16303a", nose_size=.7, cheek=.52, jaw=.90, claw="c9bda0", claw_size=.9, material="wet", detail=140)

    def skin(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.2)
        color = ticked(color, p, rng, 3, .14)
        color = mix(color, "0b1e28", smooth(.0, .8, n[:, 1] + .3 * noise) * .85)
        throat = smooth(-.20, -.65, n[:, 1] + .10 * noise)
        color = mix(color, "b4bfae", throat * .92)
        color = mix(color, "5a6a68", smooth(.55, .9, np.sin(p[:, 0] * 42)) * throat * .8)  # Pleats, as whales have.
        color = mix(color, "8fb4b0", smooth(1.1, 1.4, fbm(p, rng, 6)) * smooth(-.4, .3, n[:, 1]) * .7)
        line = np.abs(p[:, 1] - (s.H + .16 + .07 * np.sin(p[:, 2] * 3)))
        dots = smooth(.034, .018, np.hypot(line, ((p[:, 2] + 4) % .19) - .095)) * (np.abs(n[:, 0]) > .5) * (p[:, 2] > s.front[2] - .1)
        color = mix(color, "6fe0dc", dots)
        s.glow[:] = np.maximum(s.glow, dots * .5)
        return color, fur
    for x, y, size in ((.70, -.42, 1.0), (.98, -.30, .62)):
        root = s.muzzle + V(x * s.snout_r, y * s.snout_r, .02)
        s.horn("head", [root + V(0, .06, .03), root + V(.07, -.16, -.10) * size, root + V(.10, -.38, -.28) * size, root + V(.05, -.46, -.52) * size], .050 * size, "c4b794", "f4ecd8", mirror=True, rings=.015, sides=12)
    n = 33
    k = np.linspace(0, 1, n)
    top = np.array([V(0, s.H + s.chest * (1.02 - .16 * smooth(.3, 1, v)) - .02, (-.44 + .92 * v) * s.L) for v in k])
    lift = 1.42 * np.sin(np.clip(.10 + k * .90, 0, 1) * np.pi) ** .62 * (1 - .05 * (np.arange(n) % 2))

    s.membrane(["spine" if v < s.L * .1 else "root" for v in top[:, 2]], top, top + np.stack([k * 0, lift, lift * .42], 1), "173c4c", "d08a4a", rows=17)
    sail = s.hard[-1]
    out = (sail["pos"][:, 1] - s.H - .4) / 1.4
    bars = smooth(.2, .7, np.sin(out * 24 + np.sin(sail["pos"][:, 2] * 3)))
    sail["color"] = mix(mix(np.array(sail["color"]), "0c222c", bars * .55), "7fe8e0", smooth(.96, 1.0, np.repeat(np.linspace(0, 1, 17), n)) * .8)
    sail["glow"] = smooth(.93, 1.0, np.repeat(np.linspace(0, 1, 17), n)) * .5
    for i in range(0, n, 4):  # The masts of the sail.
        end = top[i] + V(0, lift[i], lift[i] * .42) * 1.05
        s.horn("spine" if top[i][2] < s.L * .1 else "root", [top[i] - V(0, .05, 0), (top[i] + end) / 2, end], .030, "14303c", "c8b48c", sides=8)
    t = np.linspace(0, 1, 17)
    line = np.concatenate([np.linspace(s.tail[i], s.tail[i + 1], 5)[:-1] for i in range(4)] + [s.tail[4][None]])
    names = [f"tail_{min(i // 4 + 1, 4)}" for i in range(17)]
    r = np.interp(t, (0, .55, 1), (.30, .16, .02))
    high = .20 * np.sin(np.clip(t * .9 + .08, 0, 1) * np.pi) ** .6
    s.membrane(names, line + np.stack([t * 0, r * .9, t * 0], 1), line + np.stack([t * 0, r + high, .12 * t], 1), "173c4c", "6fc4c4")
    for m in (1, -1):  # The fluke lies flat, as a whale's does.
        fan(s, "tail_4", s.tail[4] - V(0, 0, .16), V(m * 1, .02, .05), V(m * .08, 0, 1), lambda v: .78 - .36 * v ** .7, "173c4c", "5aa8ac", 8, .05, .05)
        for bone, z, size in (("front", -s.L * .385, 1.0), ("back", s.L * .30 + s.H * .19, .72)):  # Flippers.
            at = V(m * s.chest * .66, .16, z + .02)
            fan(s, f"{bone}_{'l' if m > 0 else 'r'}_foot", at, V(m * .75, -.13, -1), V(m * 1, -.02, .85), lambda v: size * (.42 + .34 * v), "1a3c48", "5aa8ac", 8, .05, .06)
    webbed(s, .190, s.H, s.L, s.chest * .60 * 1.02, "1a3642", "5a9a9c")
    for i in range(26):
        z, a = s.rng.uniform(-.7, .8), s.rng.uniform(.35, 1.1) * s.rng.choice([-1, 1])
        _barnacle(s, "spine" if z < 0 else "root", V(np.sin(a) * s.chest * .80, s.H + np.cos(a) * s.chest * .98, z), V(np.sin(a), np.cos(a), 0), s.rng.uniform(.018, .042))
    return s.name, s.build(skin, s.detail)


# --- Sea serpents ---

def _sea(s, back, belly, bands=None, lights=None, tone="0c1c28"):
    """Wet skin, dark above. `bands` are a colour, how many and how sharp; `lights` a colour,
    how many and how strong, in a row down each side."""
    def skin(p, n, color, fur, rng):
        k = 1 / s.girth
        noise = fbm(p, rng, .5 * k)
        place, away = s.line.near(p)
        body = smooth(.0, .05, place)
        color = ticked(color, p, rng, .7 * k, .12)
        color = mix(color, back, smooth(-.05, .75, n[:, 1] + .3 * noise) * .85)
        color = mix(color, belly, smooth(-.10, -.6, n[:, 1] + .12 * noise) * .92)
        if bands:
            wave = np.sin(place * bands[1] * 2 * np.pi + .7 * noise)
            color = mix(color, bands[0], smooth(.5 - bands[2], .5 + bands[2], wave) * smooth(-.75, -.2, n[:, 1]) * (.25 + .75 * body))
        color = mix(color, tone, smooth(.9, 1.3, fbm(p, rng, 1.2 * k)) * .45)
        if lights:
            count = lights[1]
            step = s.line.length / count
            slope = np.interp(place, s.line.places[:-1], np.abs(np.diff(s.line.points[:, 1])) / np.linalg.norm(np.diff(s.line.points, axis=0), axis=1))
            rise = n[:, 1] * (1 - slope) + n[:, 2] * slope  # Which way is up along the raised neck.
            off = np.hypot((np.abs((place * count) % 1 - .5)) * step, (rise - .10) * s.girth * .9)
            dots = smooth(s.girth * .20, s.girth * .10, off) * (np.abs(n[:, 0]) > .5) * body
            color = mix(color, lights[0], dots)
            s.glow[:] = np.maximum(s.glow, dots * lights[2])
        return color, fur * 0
    return skin


def _sweep(a, b):
    return lambda k: a + (b - a) * np.sin(np.clip(k * 1.1 + .05, 0, 1) * np.pi) ** .6


def marivex(_):
    """A ribbon of an eel: one fin from the back of its head round the tail, and eyes for the dark."""
    s = serpent("marivex", 251, length=1.02, girth=.050, rise=.36, head=.072, coat="2f7480", face="357f8a", joints=8, bend=.10, winds=1.8, neck_r=.70, flat=1.15, material="wet",
                snout=.050, snout_r=.032, eye=.260, iris="f4d03a", eye_at=(.60, .22, -.56), look=(.84, .10, -.54), slant=.0, open_=.80, lid="123a44", jaw=.80, cheek=.44, fangs=.8)
    crest(s, .10, .985, lambda up, left: up, _sweep(.015, .105), "e89a3a", "ffe08a", 41, .5)
    crest(s, s.start + .02, .985, lambda up, left: left + up * .25, _sweep(.010, .055), "2f7480", "ffd27a", 33, .7)
    crest(s, s.start + .02, .985, lambda up, left: -left + up * .25, _sweep(.010, .055), "2f7480", "ffd27a", 33, .7)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.bone(f"ear_{n}", s.c(.72, -.15, .45) * m, "head")
        fan(s, f"ear_{n}", s.c(.66, -.20, .40) * m, V(side * .8, 1.0, .5), V(side * .8, -.8, .7), lambda k: .070 + .022 * np.sin(k * np.pi), "e89a3a", "ffe08a", 6, .006, .15)
        rope(s, "head", [s.muzzle + V(side * .016, .012, -.018), s.muzzle + V(side * .040, .034, -.050), s.muzzle + V(side * .060, .020, -.085)], .0035, .0014, "357f8a", "ffe08a", count=14, material="wet")
    return s.name, s.build(_sea(s, "123c4c", "f0e4b8", ("f0b040", 17, .10), ("8ff4e4", 26, .5)), 150)


def pelagorn(_):
    """Armed with a twisted horn, rowing with pairs of paddles, and grown over with coral."""
    s = serpent("pelagorn", 252, length=2.45, girth=.112, rise=.80, head=.142, coat="6a6250", face="766c58", joints=9, bend=.09, winds=1.7, neck_r=.72, material="wet",
                snout=.110, snout_r=.062, eye=.150, iris="4ae0c8", pupil=.45, eye_at=(.60, .24, -.56), look=(.84, .08, -.54), slant=.22, open_=.54, lid="2a2620", brow=1.15, jaw=.76, cheek=.46, fangs=1.2)
    rng = s.rng
    base, tip = s.c(0, .62, -.62), s.c(0, 3.1, -4.4)
    t = np.linspace(0, 1, 90)
    axis = unit(tip - base); a = V(1, 0, 0); b = np.cross(axis, a)
    for turn in (0, 2.094, 4.189):  # Three strands wound together.
        w = t * 34 + turn
        r = .0155 * (1 - t)
        rope(s, "head", base + (tip - base) * t[:, None] + (np.cos(w) * r)[:, None] * a + (np.sin(w) * r)[:, None] * b, .021, .0022, "a89468", "fff4dc", "horn", count=120)
    for i in range(17):  # Coral in three colours, thickest in the middle.
        place = .16 + .76 * i / 16
        at, along, r, bone, left, up = s.line(place)
        x = rng.uniform(-.75, .75)
        way = up * np.cos(x) + left * np.sin(x)
        color, light = (("c03a3a", "ff9a80"), ("d8742a", "ffd090"), ("8a3a86", "e0a0dc"))[i % 3]
        _coral(s, bone, at + way * r * .92, way + along * .25, (.050 + .050 * np.sin(place * np.pi)) * rng.uniform(.8, 1.25), color, light, 2 if i % 4 == 1 else 3)
    for i in range(6):  # Paddles.
        at, along, r, bone, left, up = s.line(s.start + .04 + .13 * i)
        k = 1 - .11 * i
        for m in (1, -1):
            fan(s, bone, at + left * m * r * .8, left * m * 1.0 + along * .15 - up * .10, left * m * .35 + along * 1.0 - up * .16, lambda v: k * (.25 + .05 * np.sin(v * np.pi)), "4a5a56", "c8d8a8", 6, .02, .06, ("6a6250", "d8c8a0"))
    for i in range(34):
        at, along, r, bone, left, up = s.line(rng.uniform(.10, .95))
        x = rng.uniform(-1.5, 1.5)
        way = up * np.cos(x) + left * np.sin(x)
        _barnacle(s, bone, at + way * r * .95, way, rng.uniform(.007, .017))
    crest(s, .82, .995, lambda up, left: up, _sweep(.02, .16), "4a5a56", "c8d8a8", 17, .5)
    for side, n in SIDES:
        s.bone(f"ear_{n}", s.c(.72 * side, -.15, .45), "head")
        fan(s, f"ear_{n}", s.c(.66 * side, -.15, .38), V(side * .8, 1.0, .5), V(side * .8, -.7, .7), lambda k: .16 + .03 * np.sin(k * np.pi), "4a5a56", "e8a060", 6, .012, .14, ("6a6250", "e8d8b0"))
    return s.name, s.build(_sea(s, "33403e", "d8ceb0", ("8a7448", 11, .35), ("7ff0dc", 24, .45)), 165)


def thalassor(_):
    """A lionfish drawn out to twenty feet: fans of banded spines that open when it is ready."""
    s = serpent("thalassor", 253, length=3.70, girth=.165, rise=1.42, head=.200, coat="8c2f2a", face="98382f", joints=11, bend=.085, winds=2.1, neck_r=.62, flat=1.05, material="wet",
                snout=.190, snout_r=.078, eye=.140, iris="ffe070", pupil=.35, eye_at=(.60, .26, -.56), look=(.84, .06, -.52), slant=.30, open_=.52, lid="2c0e10", brow=1.25, jaw=.70, cheek=.42, fangs=1.4)
    ray = ("3a1216", "f8e8d0")
    for i in range(15):  # Free spines along the neck and back, each with a strip of skin.
        place = .06 + .055 * i
        at, along, r, bone, left, up = s.line(place)
        tall = .62 * np.sin(np.clip((i + 1.5) / 16, 0, 1) * np.pi) ** .7
        root, way = at + up * r * .85, unit(up + along * .55)
        end = root + way * tall
        s.horn(bone, [root - up * .03, (root + end) / 2 - along * tall * .05, end], .015, *ray, sides=7)
        k = np.linspace(0, 1, 9)
        inner = root + (end - root) * k[:, None]
        s.membrane([bone] * 9, inner, inner + along * (tall * .22 * np.sin(k * np.pi * .95 + .1))[:, None], "8c2f2a", "f0c8a0", rows=4)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.bone(f"ear_{n}", s.c(.60, -.10, .55) * m, "head")
        fan(s, f"ear_{n}", s.c(.56, -.05, .50) * m, V(side * .55, 1.0, .35), V(side * .9, -.75, .55), lambda k: .62 - .12 * abs(k - .4), "7c2430", "f8dcb8", 10, .04, .30, ray, rows=13)
        fin = s.hard[-1 - 10]
        d = np.linalg.norm(fin["pos"] - s.c(.56, -.05, .50) * m, axis=1)
        fin["color"] = mix(np.array(fin["color"]), "2a1020", smooth(.1, .6, np.sin(d * 62)) * .85)
        for i, place in enumerate((s.start + .03, s.start + .20, s.start + .38)):
            at, along, r, bone, left, up = s.line(place)
            size = (.72, .52, .36)[i]
            fan(s, bone, at + left * side * r * .8, left * side + up * .75 - along * .1, left * side * .55 + along * 1.0 - up * .02, lambda k: size * (1 - .25 * k), "7c2430", "f8dcb8", 9, .04, .28, ray, rows=13)
            fin = s.hard[-1 - 9]
            d = np.linalg.norm(fin["pos"] - (at + left * side * r * .8), axis=1)
            fin["color"] = mix(np.array(fin["color"]), "2a1020", smooth(.1, .6, np.sin(d * 55)) * .85)
        for i in range(3):  # Horns of soft skin over the eyes, and a beard.
            a = s.c(.40 * side, .62, -.45) if i == 0 else s.c(.30 * side * i, -.70, -.75 + .25 * i)
            d = V(side * .3, 1.2, .2) if i == 0 else V(side * .4, -.9, -.1)
            s.card("head", a, a + unit(d) * .20, .05, .02, V(0, 0, -1), "8c2f2a", "f8dcb8", "feather", 2, segments=6)
    crest(s, .80, .998, lambda up, left: up, _sweep(.04, .36), "7c2430", "f8dcb8", 19, .6)
    crest(s, .80, .998, lambda up, left: -up * .2 + left, _sweep(.03, .22), "7c2430", "f8dcb8", 19, .6)
    crest(s, .80, .998, lambda up, left: -up * .2 - left, _sweep(.03, .22), "7c2430", "f8dcb8", 19, .6)
    return s.name, s.build(_sea(s, "4a1218", "f0dcc0", ("f4e6d0", 21, .16), None, "1c0a10"), 165)


def deepmaw(_):
    """Mostly mouth. It comes from where there is no light and brings its own as bait."""
    s = serpent("deepmaw", 254, length=5.4, girth=.400, rise=2.00, head=.430, coat="141a28", face="18202e", joints=11, bend=.09, winds=1.9, neck_r=.88, lean=.55, material="wet",
                thick=((0, .18, .5, 1), (.95, 1, .52, .03)), snout=.420, snout_r=.245, eye=.075, iris="d8f4f0", eye_at=(.72, .34, -.62), look=(.88, .16, -.44), slant=.20, open_=.66, lid="0a0e16", brow=.9,
                jaw=1.22, cheek=.56, wide=1.18, fangs=2.7, mouth=1.4)
    rng, R, c = s.rng, s.R, s.c
    glow = ("28d8c8", "c8fff4")
    lure = [c(0, .85, -.45), c(0, 2.1, -.35), c(.10, 2.75, -1.6), c(0, 2.0, -2.9), c(0, 1.35, -3.1)]
    rope(s, "head", lure, .034, .011, "18202e", "3a5a68", "wet", count=50)
    orb(s, "head", lure[-1] - V(0, .06, 0), .098, *glow, 1, "glow", (1, 1.25, 1), 18)
    for i in range(7):
        a = i / 7 * 2 * np.pi
        rope(s, "head", [lure[-1] + V(np.cos(a), -.4, np.sin(a)) * .07, lure[-1] + V(np.cos(a) * .15, -.22, np.sin(a) * .15), lure[-1] + V(np.cos(a) * .11, -.46, np.sin(a) * .11)], .010, .003, "3a8a90", "c8fff4", "glow", count=14, glow=.7)
    for m in (1, -1):
        for i in range(4):  # Barbels under the jaw, with a light on each.
            root = c(m * (.18 + .20 * i), -1.0, -1.35 + .32 * i)
            end = root + V(m * .10, -.52 - .10 * (i % 2), -.02 + .12 * i)
            rope(s, "jaw", [root + V(0, .06, 0), root + V(m * .06, -.22, -.06), end], .017, .006, "18202e", "3a5a68", "wet", count=16)
            orb(s, "jaw", end, .032, *glow, 1, "glow", detail=8)
        for i in range(5):  # Teeth that do not fit inside.
            k = i / 4
            up = s.muzzle + V(m * s.snout_r * (.42 + .50 * k), -s.snout_r * .34, -s.snout_r * .75 + k * .52)
            tall = .30 * (1 - .45 * k)
            s.horn("head", [up + V(0, .05, 0), up + V(m * .035, -tall * .55, -.03), up + V(m * .02, -tall, .03)], .026, "b8c4b8", "eef8f0", sides=8)
            low = up + V(-m * .03, -s.snout_r * .62, .06)
            s.horn("jaw", [low - V(0, .05, 0), low + V(m * .045, tall * .60, -.03), low + V(m * .035, tall * 1.05, .02)], .024, "b8c4b8", "eef8f0", sides=8)
    ragged = lambda a, b, seed: (lambda k: (a + (b - a) * np.sin(np.clip(k * 1.05 + .05, 0, 1) * np.pi) ** .7) * (1 - .35 * abs(np.sin(k * 41 + seed)) ** 3))
    crest(s, .20, .995, lambda up, left: up, ragged(.05, .62, 0), "10202c", "2a8a90", 61, .9, rows=9)
    crest(s, .55, .995, lambda up, left: left - up * .1, ragged(.03, .36, 1), "10202c", "2a8a90", 41, .9)
    crest(s, .55, .995, lambda up, left: -left - up * .1, ragged(.03, .36, 1), "10202c", "2a8a90", 41, .9)
    for side, n in SIDES:
        s.bone(f"ear_{n}", c(.80 * side, -.25, .75), "head")
        fan(s, f"ear_{n}", c(.80 * side, -.25, .75), V(side * .9, 1.0, .5), V(side * .9, -.8, .8), lambda k: .62 + .12 * np.sin(k * 9), "10202c", "2a8a90", 9, .05, .30, ("0c121c", "4ab0b0"))
        at, along, r, bone, left, up = s.line(s.start + .10)
        fan(s, bone, at + left * side * r * .8, left * side + up * .1 - along * .2, left * side * .4 + along - up * .1, lambda k: .85 - .2 * k, "10202c", "2a8a90", 9, .06, .25, ("0c121c", "4ab0b0"))
    s.refine(c(0, 0, -.6), 1.0, 1)
    return s.name, s.build(_sea(s, "080c14", "4a5a68", None, ("5af4e0", 30, .9), "05070c"), 160)


# --- Reef: a drop with arms, that ends as a harbour ---

def _suckers(s, line, count, size, color="d8c0b0", down=None):
    """Two rows under an arm."""
    for i in range(count):
        at, along, r, bone, left, up = line(.18 + .78 * i / count)
        under = down(at) if down else -up
        for m in (1, -1):
            d = unit(under + left * m * .5)
            orb(s, bone, at + d * r * .90, max(r * size, .0015), color, squash=(1, 1, 1), detail=5)


def _soft_head(s, at, R, eye, iris, look, eye_at, pupil=.4, lid="2a1a24", open_=.74, mouth=True):
    """A head without a snout: two eyes and a small mouth on something round."""
    if mouth:
        s.bone("jaw", at + V(0, -.52, -.55) * R, "head")
        s.limb("jaw", at + V(0, -.60, -.55) * R, at + V(0, -.60, -.78) * R, R * .26, R * .20, s.tone, 0, R * .12)
        smile(s, at, R, 1.12, -.50, .34, .62, .10, fangs=.2, depth=.22, line=.022)
    s.eye(at + V(*eye_at) * R, eye, iris, look, pupil, lid, open_, .02, proud=.52)
    s.refine(at + V(0, 0, -.5) * R, R * 1.0, 1)


def droplet(_):
    """A drop of water that has grown eyes, and eight stubs that will be arms."""
    s = Sculpt("droplet", 255)
    s.material, s.tone = "slime", "3a8ab0"
    y, R = .36, .125
    s.bone("root", V(0, y, 0)); s.bone("spine", V(0, y + .01, 0), "root"); s.bone("neck", V(0, y + .02, 0), "spine"); s.bone("head", V(0, y + .02, -.01), "neck"); s.bone("bell", V(0, y + .06, .02), "head")
    at = V(0, y + .02, 0)
    s.ball("head", at, R, "3f94b8", 0, .03, (1.0, .92, .96))
    s.limb("bell", at + V(0, .06, .03), at + V(0, .19, .07), .088, .030, "5ab4d0", 0, .06)
    s.limb("bell", at + V(0, .19, .07), at + V(0, .245, .045), .030, .012, "8fd8e8", 0, .03)
    orb(s, "head", at + V(0, .02, .035), .040, "e8a050", "ffe0a0", .5, "wet", (1, 1.1, 1))  # What it is thinking with.
    for i in range(3):
        orb(s, "head", at + V((-.045, .05, .01)[i], (.05, .065, -.04)[i], (.05, .02, .07)[i]), .010, "c8f0f8", "ffffff", .2, detail=8)
    for i in range(8):
        a = (i + .5) / 8 * 2 * np.pi
        out = V(np.sin(a), 0, -np.cos(a))
        k = 1 + .25 * (i % 2)
        strand(s, i + 1, [at + out * .070 - V(0, .070, 0), at + out * .105 - V(0, .125, 0), at + out * .110 - V(0, .18 * k, 0), at + out * .150 - V(0, .225 * k, 0)], .030, .010, "3f94b8", 3, "root")
    _soft_head(s, at, R, .034, "1c3a4a", (.52, .06, -.86), (.42, .06, -.80), 1.0, "1a5a74", .90, False)
    s.bone("jaw", at + V(0, -.07, -.06), "head")

    def skin(p, n, color, fur, rng):
        color = ticked(color, p, rng, 14, .08)
        color = mix(color, "a8ecf4", smooth(.2, .9, n[:, 1]) * .5)
        color = mix(color, "1c4a78", smooth(.05, -.6, n[:, 1]) * .55)
        spots = smooth(.95, 1.25, fbm(p, rng, 24)) * smooth(-.3, .3, n[:, 1])
        color = mix(color, "d0fbff", spots * .7)
        s.glow[:] = np.maximum(s.glow, spots * .25)
        return color, fur * 0
    return s.name, s.build(skin, 120)


def brookfin(_):
    """A cuttlefish out of water: a long mantle with a skirt that ripples, on eight arms."""
    s = Sculpt("brookfin", 256)
    s.material, s.tone = "wet", "7a5a78"
    y = .52
    s.bone("root", V(0, y, .08)); s.bone("spine", V(0, y, -.02), "root"); s.bone("neck", V(0, y - .02, -.13), "spine"); s.bone("head", V(0, y - .02, -.17), "neck")
    spine = curve([V(0, y - .01, -.13), V(0, y + .035, .05), V(0, y + .075, .26), V(0, y + .10, .47)], 9)
    wide = (.105, .135, .150, .152, .145, .128, .100, .064, .022)
    for i in range(4):
        s.bone(f"tail_{i + 1}", spine[i * 2 + 1], "root" if i == 0 else f"tail_{i}")
    for i in range(8):
        s.limb("root" if i < 1 else f"tail_{(i + 1) // 2}", spine[i], spine[i + 1], wide[i], wide[i + 1], "8a6a84", 0, .05, (1, .74, 1))
    head = V(0, y - .02, -.225)
    s.ball("head", head, .115, "7a5a78", 0, .04, (1.06, .84, 1.0))
    s.limb("neck", V(0, y - .01, -.13), head, .100, .100, "7a5a78", 0, .04, (1, .8, 1))
    n = 27  # The skirt runs from shoulder to shoulder round the tip.
    t = np.linspace(0, 1, n)
    for side, name in SIDES:
        inner = s.bone(f"sail_{name}1", V(side * .10, y + .02, .10), "root"); outer = s.bone(f"sail_{name}1_tip", V(side * .10, y + .07, .30), inner)
        at = np.stack([np.interp(t, np.linspace(0, 1, 9), spine[:, i]) for i in range(3)], 1)
        r = np.interp(t, np.linspace(0, 1, 9), wide)
        root = at + np.stack([side * r * .92, 0 * r, 0 * r], 1)
        frill = .105 * np.sin(np.clip(t * .94 + .06, 0, 1) * np.pi) ** .5
        edge = root + np.stack([side * frill, .028 * np.sin(t * 34), .05 * t], 1)
        s.membrane([inner if v < .5 else outer for v in t], root, edge, "8a5aa0", "a8f0e8")
    for i in range(8):
        a = (i + .5) / 8 * 2 * np.pi
        out = V(np.sin(a), 0, -np.cos(a) * .85)
        root = head + V(out[0] * .060, -.050, -.055 + out[2] * .045)
        reach = .27 + .05 * (i % 2)
        foot = V(root[0], 0, root[2]) + out * reach
        line = strand(s, i + 1, [root, root + out * .10 - V(0, .05, 0), root + out * .20 - V(0, .26, 0), foot + V(0, .030, 0), foot + out * .10 + V(0, .018, 0)], .034, .008, "7a5a78", 4, "head")
        _suckers(s, line, 11, .32, "e8d0d8", lambda p: V(-out[0], -.4, -out[2]))
    for m in (1, -1):  # Two long ones, with paddles, for catching.
        root = head + V(m * .035, -.02, -.095)
        line = strand(s, 9 if m > 0 else 10, [root, root + V(m * .05, .02, -.12), root + V(m * .10, -.08, -.26), root + V(m * .09, -.22, -.33), root + V(m * .06, -.30, -.41)], .015, .010, "b08aa8", 4, "head")
        end = line(1)[0]
        s.limb(line.bones[-1], end + V(0, .03, .04), end + V(0, -.03, -.05), .017, .022, "c8a0b8", 0, .01, (1.4, 1, 1))
    _soft_head(s, head, .115, .036, "ffd84a", (.92, .10, -.36), (.86, .16, -.30), .32, "3a2238", .72, False)
    s.bone("jaw", head + V(0, -.06, -.08), "head")

    def skin(p, n, color, fur, rng):
        noise = fbm(p, rng, 9)
        color = ticked(color, p, rng, 12, .10)
        top = smooth(-.1, .5, n[:, 1])
        zebra = smooth(.0, .45, np.sin(p[:, 2] * 46 + 3.2 * noise + 9 * np.abs(p[:, 0])))
        color = mix(color, "2c1636", zebra * top * .9 * (p[:, 1] > y - .14))
        color = mix(color, "f0e0d8", smooth(-.1, -.6, n[:, 1]) * .8)
        edge = smooth(.90, 1.2, fbm(p, rng, 16)) * top
        color = mix(color, "68e8d8", edge * .6)
        s.glow[:] = np.maximum(s.glow, edge * .22)
        return color, fur * 0
    return s.name, s.build(skin, 160)


def _sponge(s, bone, at, way, size, color, tip):
    way = unit(np.array(way, float))
    s.horn(bone, [at - way * size * .1, at + way * size * .5, at + way * size], size * .20, color, tip, "horn", sides=9, blunt=.82, rings=.08)
    orb(s, bone, at + way * size * .97, size * .145, "1c1014", detail=6)


def _anemone(s, bone, at, way, size, color, tip, glow=.25):
    way = unit(np.array(way, float))
    a = unit(np.cross(way, V(.3, .2, .9))); b = np.cross(way, a)
    s.horn(bone, [at - way * size * .1, at + way * size * .2, at + way * size * .42], size * .28, color, color, "wet", sides=9, blunt=.9)
    for i in range(18):
        k, out = i * 2.399, .10 + .16 * (i / 18) ** .5
        d = a * np.cos(k) + b * np.sin(k)
        root = at + way * size * .40 + d * size * out * .8
        s.horn(bone, [root, root + (way * .35 + d * out * 1.6) * size, root + (way * .55 + d * out * 3.0) * size], size * .035, color, tip, "wet", sides=5, blunt=.5, glow=glow)


def reefstrider(_):
    """An octopus under a boulder it has worn so long that a reef has grown on it."""
    s = Sculpt("reefstrider", 257)
    s.material, s.tone = "wet", "a85a34"
    rng, y = s.rng, .78
    s.bone("root", V(0, y, .10)); s.bone("spine", V(0, y + .05, .05), "root"); s.bone("neck", V(0, y - .02, -.28), "spine"); s.bone("head", V(0, y - .02, -.36), "neck")
    s.ball("root", V(0, y - .02, .08), .36, "a85a34", 0, .10, (1.05, .62, 1.05))
    head = V(0, y - .03, -.46)
    s.ball("head", head, .195, "b0623a", 0, .10, (1.12, .84, 1.0))
    s.limb("neck", V(0, y - .02, -.20), head + V(0, 0, .05), .26, .18, "a85a34", 0, .10, (1.1, .75, 1))
    # The shell, and what lives on it.
    top = V(0, y + .16, .12)
    s.ball("spine", top, .54, "8a7a68", 0, .03, (1.06, .74, 1.10))
    shell = lambda p, n: smooth(.02, .06, p[:, 1] - (y + .05 + .03 * np.sin(6 * np.arctan2(p[:, 0], p[:, 2])))) * (np.linalg.norm((p - top) / V(1.06, .74, 1.10), axis=1) > .50)
    s.grow("stone", shell, .034, .150, "9a8a74", tilt=.16, gap=.07, vary=.5)

    def on(a, k):
        """A place on the shell: the way round, and how far down from the top (0 to 1)."""
        d = V(np.sin(a) * np.sin(k * 1.45), np.cos(k * 1.45), np.cos(a) * np.sin(k * 1.45))
        return top + d * .55 * V(1.06, .74, 1.10), unit(d / V(1.06, .74, 1.10))
    for i in range(46):
        at, way = on(i * 2.399, (i / 46) ** .5 * .98)
        kind = i % 6
        if kind in (0, 3):
            color, tip = (("c83a4a", "ffa0a0"), ("e07a2a", "ffd890"), ("a03a90", "f0a8e0"))[i % 3]
            _coral(s, "spine", at, way + V(0, .4, 0), rng.uniform(.075, .125), color, tip, 3 if kind == 0 else 2)
        elif kind == 1:
            _sponge(s, "spine", at, way + V(0, .5, 0), rng.uniform(.10, .19), "d8a83a", "f8e080")
            _sponge(s, "spine", at + V(.05, -.01, .02), way + V(.3, .5, 0), rng.uniform(.07, .12), "d8a83a", "f8e080")
        elif kind == 2:
            _anemone(s, "spine", at, way, rng.uniform(.10, .15), "3a8a7a", "a8fff0" if i % 4 else "ff9ad8")
        elif kind == 4:
            fan(s, "spine", at, way + V(.9, .4, .1), way + V(-.9, .4, -.1), lambda k: .15 + .05 * np.sin(k * 7), "8a3a7a", "e890d0", 7, .01, .10)
        else:
            for k in range(3):
                _barnacle(s, "spine", at + rng.normal(0, .025, 3) * V(1, .3, 1), way, rng.uniform(.012, .026))
    for i in range(9):  # Weed hangs from the rim.
        a = i / 9 * 2 * np.pi + .3
        at, way = on(a, 1.02)
        s.card("spine", at, at + way * .06 - V(0, rng.uniform(.18, .30), 0), .06, .03, way, "3f5a24", "9aa84a", "feather", 2, segments=6)
    for i in range(8):
        a = (i + .5) / 8 * 2 * np.pi
        out = V(np.sin(a), 0, -np.cos(a))
        root = V(0, y - .10, .06) + out * V(.24, 1, .26)
        foot = V(root[0], 0, root[2]) + out * (.52 + .06 * (i % 2))
        bend = np.cross(UP, out) * (.10 if i % 2 else -.10)
        line = strand(s, i + 1, [root, root + out * .24 + V(0, .05, 0), root + out * .44 - V(0, .28, 0) + bend, foot + V(0, .055, 0) + bend, foot + out * .24 + V(0, .030, 0)], .105, .020, "a85a34", 4, "root")
        _suckers(s, line, 14, .30, "f0d8c0", lambda p: V(-out[0], -.5, -out[2]))
    _soft_head(s, head, .195, .050, "ffcf4a", (.84, .30, -.46), (.74, .52, -.40), .25, "5a2c18", .66, False)
    s.bone("jaw", head + V(0, -.11, -.14), "head")

    def skin(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        color = ticked(color, p, rng, 7, .16)
        color = mix(color, "5a2414", smooth(.1, .9, n[:, 1] + .4 * noise) * .7)
        color = mix(color, "f0d0a8", smooth(-.15, -.7, n[:, 1]) * .85)
        d = fbm(p, rng, 11)  # Rings of blue, which it shows before it is angry.
        ring = smooth(.10, .03, np.abs(d - 1.0)) * smooth(-.4, .2, n[:, 1])
        color = mix(mix(color, "1c0c10", smooth(.25, .10, np.abs(d - 1.0)) * smooth(-.4, .2, n[:, 1]) * .8), "4ab0ff", ring)
        s.glow[:] = np.maximum(s.glow, ring * .35)
        return color, fur * 0
    return s.name, s.build(skin, 170)


def leviathide(_):
    """The shell is the size of a chapel and still winding. Lamps have been lit in some of the
    chambers; nobody knows by whom."""
    s = Sculpt("leviathide", 258)
    s.material, s.tone = "wet", "2f4a58"
    rng, y = s.rng, 1.05
    s.bone("root", V(0, y, .20)); s.bone("spine", V(0, y + .15, .10), "root"); s.bone("neck", V(0, y, -.45), "spine"); s.bone("head", V(0, y + .02, -.62), "neck")
    s.ball("root", V(0, y, .10), .62, "2f4a58", 0, .15, (1.05, .68, 1.0))
    head = V(0, y + .06, -.80)
    s.ball("head", head, .36, "365464", 0, .15, (1.08, .92, .95))
    s.limb("neck", V(0, y, -.30), head + V(0, 0, .1), .50, .34, "2f4a58", 0, .15, (1, .85, 1))
    # The shell: a tube that winds twice and widens to its mouth.
    t = np.linspace(0, 1, 60)
    turn = 1.05 + t * 2.15 * 2 * np.pi
    wide = .86 * np.exp(-1.9 * t)
    middle = V(0, y + 1.08, .42)
    squash = V(.82, 1, 1)
    line = middle + np.stack([0 * t, np.sin(turn) * -wide, np.cos(turn) * -wide * 1.02], 1)
    shell = rope(s, "spine", line, .66, .05, "c8b48c", "8a5a3a", "horn", sides=28, count=130)
    part = s.hard[-1]
    far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))])
    far /= far[-1]  # The tube is measured by its length, not by how far it has turned.
    k = np.repeat(np.linspace(0, 1, 130), 29)
    p = part["pos"]
    flame = smooth(.0, .5, np.sin(k * 95 + 2.4 * np.sin(np.abs(p[:, 0]) * 7)))
    part["color"] = mix(mix(np.array(part["color"]), "7a3420", flame * .85 * smooth(.05, .3, np.abs(p[:, 0]) + .15)), "e8dcc0", smooth(.10, .0, k) * .9)
    rib = 1 + .035 * np.abs(np.sin(k * 60))  # Growth lines.
    centre = np.repeat(shell, 29, 0)
    thick = np.interp(k, far, wide * .98) / (.66 + (.05 - .66) * k)
    part["pos"] = centre + (p - centre) * squash * (rib * thick)[:, None]
    girth = lambda q: np.interp(q, far, wide * .98)
    # Chambers opened to the weather, each a harbour with a light in it.
    for i in range(13):
        q = .10 + .042 * i
        at = np.array([np.interp(q, np.linspace(0, 1, 130), shell[:, j]) for j in range(3)])
        r = girth(q)
        out = unit(at - middle)
        for m in (1, -1):
            way = unit(V(m * 1.0, 0, 0) + out * (.35 if i % 2 else -.10))
            hole = at + way * squash * r * .985
            if hole[1] < y + .62:
                continue
            s.horn("spine", [hole - way * .05, hole + way * .015, hole + way * .05], r * .24, "8a7a64", "c8b48c", "stone", sides=12, blunt=.72)
            orb(s, "spine", hole + way * .018, r * .170, "06141a", "0e3038", .0, "wet", detail=10)
            orb(s, "spine", hole + way * .060 + V(0, r * .05, 0), r * .050, "ffb040", "ffe8a0", 1, "glow", detail=7)
    for i in range(90):  # A crust of coral, sponges and barnacles along the crown.
        q = rng.uniform(.0, .42)
        at = np.array([np.interp(q, np.linspace(0, 1, 130), shell[:, j]) for j in range(3)])
        r = girth(q)
        out = unit(at - middle)
        x = rng.uniform(-1.0, 1.0)
        way = unit(out * np.cos(x) + V(np.sin(x), 0, 0))
        spot = at + way * squash * r
        if spot[1] < y + .9 or np.linalg.norm(at - middle) < .30:
            continue
        kind = i % 5
        if kind == 0:
            color, tip = (("c83a4a", "ffa0a0"), ("e07a2a", "ffd890"), ("a03a90", "f0a8e0"))[i % 3]
            _coral(s, "spine", spot, way, rng.uniform(.10, .18), color, tip, 3)
        elif kind == 1:
            _sponge(s, "spine", spot, way + V(0, .3, 0), rng.uniform(.16, .30), "d8a83a", "f8e080")
        elif kind == 2:
            s.card("spine", spot, spot + way * .30 + V(0, .1, 0), .09, .05, V(0, 0, 1), "3f5a24", "9aa84a", "feather", 2, segments=6)
        else:
            for _ in range(3):
                _barnacle(s, "spine", spot + rng.normal(0, .04, 3), way, rng.uniform(.018, .045))
    for i in range(10):
        a = (i + .5) / 10 * 2 * np.pi
        out = V(np.sin(a), 0, -np.cos(a))
        root = V(0, y - .18, -.05) + out * V(.44, 1, .46)
        long = .95 + .20 * (i % 2)
        foot = V(root[0], 0, root[2]) + out * long
        bend = np.cross(UP, out) * (.22 if i % 2 else -.22)
        line = strand(s, i + 1, [root, root + out * .42 + V(0, .16, 0), root + out * .80 - V(0, .36, 0) + bend, foot + V(0, .10, 0) + bend, foot + out * .46 + V(0, .055, 0) - bend * .5], .185, .030, "2f4a58", 5, "root")
        _suckers(s, line, 17, .30, "c8d4c8", lambda p: V(-out[0], -.5, -out[2]))
    for i in range(9):  # A beard of feelers.
        m = (i - 4) / 4
        root = head + V(m * .22, -.22, -.24 + .10 * abs(m))
        rope(s, "head", [root + V(0, .05, .03), root + V(m * .06, -.18, -.10), root + V(m * .12, -.44, -.04), root + V(m * .10, -.62 + .1 * abs(m), -.16)], .034, .009, "365464", "8fc8c0", "wet", count=22)
    _soft_head(s, head, .36, .080, "ffb83a", (.88, .16, -.42), (.86, .30, -.40), .25, "12222c", .56, False)
    s.bone("jaw", head + V(0, -.20, -.25), "head")

    def skin(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.6)
        color = ticked(color, p, rng, 4, .16)
        color = mix(color, "0e1c26", smooth(.0, .9, n[:, 1] + .4 * noise) * .8)
        color = mix(color, "b0b8a0", smooth(-.2, -.7, n[:, 1]) * .8)
        dots = smooth(1.15, 1.35, fbm(p, rng, 6)) * smooth(-.4, .2, n[:, 1])
        color = mix(color, "6ff0e0", dots)
        s.glow[:] = np.maximum(s.glow, dots * .5)
        return color, fur * 0
    return s.name, s.build(skin, 175)


FORMS = [abyssail, marivex, pelagorn, thalassor, deepmaw, droplet, brookfin, reefstrider, leviathide]
