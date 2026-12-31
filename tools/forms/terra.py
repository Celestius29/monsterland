"""Later forms of the Terra families: a walking hill, diggers in armour, and living crystal."""
import numpy as np

from build_creatures import beast, mix, ticked
from creature_plans import SIDES, UP, curve, leg, orb, prism, rope, tube
from creature_sculpt import Sculpt, V, fbm, smooth, unit


def _bands(z0, z1, count, depth, over):
    """Overlapping plates across a back: each rises towards its rear edge and drops to the
    next. `over(pos)` says where, from 0 to 1."""
    def carve(p):
        k = (p[:, 2] - z0) / (z1 - z0) * count
        inside = smooth(0, .3, k) * smooth(count, count - .3, k)
        return depth * ((k % 1) ** .8 - .35) * inside * over(p)
    return carve


def _tuft(s, bone, at, way, size, color, tip, count=7, kind="hair"):
    for i in range(count):
        d = unit(np.array(way, float) + s.rng.normal(0, .35, 3))
        s.card(bone, at, at + d * size * s.rng.uniform(.6, 1.1), size * .16, size * .06, unit(np.cross(d, V(.4, .2, .9))), color, tip, kind, i % 4, segments=3)


# --- The Pebblit family ---

def terragorn(_):
    """A hill on four legs. Turf grows on it, an arch of rock stands over its shoulders, and a
    ring of old stones has been put up on its back by somebody."""
    s = beast("terragorn", 280, H=1.18, L=2.05, chest=.690, waist=.740, hips=.640, neck=.05, neck_up=-.02, neck_r=.46, head=.360, snout=.200, snout_r=.215, leg=.255, foot=.245,
              coat="5c5248", face="6a5e50", legs="4a4239", tail=.95, tail_r=(.34, .22, .11), tail_up=(-.55, -.45, -.25, 0), eye=.130, iris="f0b840", pupil=.7, eye_at=(.74, .22, -.54), look=(.93, .05, -.36),
              slant=.24, open_=.46, brow=1.35, lid="1e1813", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.52, jaw=1.0, claw="38322c", claw_size=.9, toes=3, material="hide", detail=128, fangs=.3)
    R, c = s.R, s.c
    top = s.H + s.waist
    s.limb("spine", V(0, s.H + .32, .02), V(0, s.H + .30, .62), .62, .54, "5c5248", 0, .30, (1.08, .92, 1))
    arch = curve([V(-.66, top - .34, -.52), V(-.54, top + .42, -.44), V(0, top + .80, -.40), V(.56, top + .38, -.36), V(.70, top - .32, -.40)], 13)
    for i in range(12):
        k = abs(i - 5.5) / 5.5
        s.limb("spine", arch[i], arch[i + 1], .115 + .10 * k ** 2, .115 + .10 * k ** 2, "766c60", 0, .05)
    for i in range(9):  # Standing stones.
        a = i / 9 * 2 * np.pi + .2
        at = V(np.sin(a) * .40, top + .06, .52 + np.cos(a) * .42)
        tall = s.rng.uniform(.26, .48)
        prism(s, "root" if at[2] > .55 else "spine", at - V(0, .10, 0), V(np.sin(a) * .10 + s.rng.normal(0, .06), 1, np.cos(a) * .10), tall + .10, .072, "6e675d", "948b7c", 5, slant=.5)
    root = s.muzzle + V(0, s.snout_r * .4, s.snout_r * .5)
    for m in (1, -1):  # Tusks of stone, and slabs over the eyes.
        s.horn("jaw", [root + V(m * .17, -.30, -.02), root + V(m * .24, -.14, -.16), root + V(m * .23, .12, -.20)], .080, "5a5148", "a09684", "stone", sides=8, blunt=.25)
        s.horn("head", [c(m * .45, .60, -.10), c(m * .85, .66, -.48), c(m * .95, .52, -.95)], .110, "4e473f", "8a8072", "stone", flat=.6, sides=9, blunt=.35)

    grass = lambda p, n: smooth(.45, .80, n[:, 1]) * smooth(s.H + .28, s.H + .55, p[:, 1]) * (p[:, 1] < top + .35)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 2.4)
        color = ticked(color, p, rng, 3, .18)
        color = mix(color, "8a7c68", smooth(-.2, -.8, n[:, 1] + .2 * noise) * .6)
        layers = smooth(.5, .9, np.sin(p[:, 1] * 24 + 3 * noise)) * smooth(.7, .2, np.abs(n[:, 1]))
        color = mix(color, "3a322b", layers * .45)
        color = mix(color, "44562a", np.clip(grass(p, n) + smooth(.75, 1.2, noise) * smooth(.1, .7, n[:, 1]) * .6, 0, 1) * .85)
        return color, fur * 0
    side = lambda p, n: smooth(s.front[2] - .10, s.front[2] + .15, p[:, 2]) * smooth(s.H * .72, s.H * .90, p[:, 1]) * (1 - grass(p, n)) * (p[:, 1] < top + .15) * smooth(-.35, -.05, n[:, 1])
    s.grow("stone", side, .075, .26, "6e675d", tilt=.18, gap=.08, vary=.4)
    s.dress(2600, grass, .125, .030, lift=1.6, droop=.10, kind="hair", tint="56702e", tip="9aae52", spread=1.2, roll=1.4, segments=3, sway=.9)
    flowers = [V(x, top, z) for x, z in ((.25, .10), (-.30, .28), (.10, .95), (-.12, .55), (.36, .66))]
    for f in flowers:
        for i in range(5):
            at = f + V(*s.rng.normal(0, .07, 3)) * V(1, 0, 1) + V(0, .11, 0)
            orb(s, "spine" if f[2] < .5 else "root", at, .013, "e8d060", "fff4b0", .1, "hide", detail=5)
    s.refine(V(0, top - .2, .1), 1.1, 1); s.refine(c(0, .2, -.4), R * 1.4, 1)
    return s.name, s.build(coat, s.detail)


# --- The Dustram family ---

def _digger(name, seed, y, material="hide"):
    s = Sculpt(name, seed)
    s.material = material
    s.bone("root", V(0, y, 0))
    return s


def _shovel(s, n, m, shoulder, elbow, wrist, r, size, color, tip, spikes=4):
    """A digging arm: the last joint is a toothed spade."""
    s.bone(f"arm_{n}_upper", shoulder * m, "spine"); s.bone(f"arm_{n}_lower", elbow * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", wrist * m, f"arm_{n}_lower")
    s.limb(f"arm_{n}_upper", shoulder * m, elbow * m, r, r * .95, color, 0, r * .5)
    s.limb(f"arm_{n}_lower", elbow * m, wrist * m, r * 1.05, r * 1.15, color, 0, r * .5)
    d = unit(wrist - elbow + V(0, -.02, -.02))
    s.limb(f"hand_{n}", wrist * m, (wrist + d * size * .45) * m, r * 1.25, r * 1.5, color, 0, r * .5, (1.25, .6, 1))
    across = unit(np.cross(d, UP))
    for i in range(spikes):
        k = (i / (spikes - 1) - .5) * 2
        a = wrist + d * size * .42 + across * k * r * 1.5
        w = unit(d + across * k * .55 - UP * .15)
        s.horn(f"hand_{n}", [a * m, (a + w * size * .35 + UP * r * .15) * m, (a + w * size * (.75 - .15 * abs(k)) - UP * r * .3) * m], r * .48, color, tip, sides=8, flat=.7, blunt=.12)


def dustram(_):
    """A shield with a small face under its rim, two spades, and six quick legs."""
    s = _digger("dustram", 281, .175)
    sand, dark, pale = "a8895c", "4a3826", "d8c094"
    s.bone("spine", V(0, .18, -.05), "root"); s.bone("neck", V(0, .165, -.14), "spine"); s.bone("head", V(0, .16, -.17), "neck")
    s.limb("root", V(0, .165, .19), V(0, .195, .03), .070, .130, sand, 0, .06, (1.25, .80, 1), comb=(0, 0, 1))
    s.limb("spine", V(0, .195, .03), V(0, .195, -.09), .132, .125, sand, 0, .06, (1.30, .80, 1), comb=(0, 0, 1))
    skull, R = V(0, .150, -.215), .070
    s.ball("head", skull, R, dark, 0, .03, (1.15, .85, .95))
    s.limb("head", skull + V(0, .040, .02), skull + V(0, .048, -.035), .062, .050, sand, 0, .02, (1.6, .5, 1))
    s.eye(skull + V(.040, .008, -.045), .0215, "3a2412", (.62, .10, -.78), 1.0, "1c130c", .86, .04, proud=.52)
    s.bone("jaw", skull + V(0, -.030, -.03), "head")
    for m in (1, -1):
        s.horn("jaw", [skull + V(m * .024, -.032, -.050), skull + V(m * .030, -.040, -.082), skull + V(m * .006, -.042, -.096)], .0105, dark, "8a6a44", sides=8)
        s.horn("head", [skull + V(m * .032, .040, -.045), skull + V(m * .075, .075, -.100), skull + V(m * .125, .070, -.120)], .0055, dark, sand, sides=6)
    for side, n in SIDES:
        _shovel(s, n, V(side, 1, 1), V(.105, .140, -.130), V(.175, .125, -.185), V(.165, .070, -.255), .026, .085, "8a6c46", "e0cca0")
    for i, z in enumerate((-.05, .04, .13)):
        leg(s, i + 1, V(.105, .135, z), V(.185, .165, z + .015 * (i - .5)), V(.225, .050, z + .03 * (i - .5)), V(.245, .004, z + .045 * (i - .5)), (.022, .015, .010), "7a5e3e", tip=dark)
    for i in range(3):
        z = .20 + .022 * i
        s.horn("root", [V(0, .19 - .02 * i, z - .02), V(0, .205 - .02 * i, z + .02), V(0, .200 - .02 * i, z + .055)], .022 - .004 * i, sand, dark, sides=8)
    back = lambda p: smooth(.140, .175, p[:, 1]) * (p[:, 2] > -.155)

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 22, .14)
        k = ((p[:, 2] + .15) / .38 * 6) % 1
        color = mix(color, dark, smooth(.86, 1.0, k) * back(p) * .75)
        color = mix(color, pale, smooth(.60, .84, k) * smooth(.9, .86, k) * back(p) * .5)
        color = mix(color, "6e5232", smooth(.028, .012, np.abs(p[:, 0])) * back(p) * .55)
        color = mix(color, pale, smooth(-.2, -.8, n[:, 1]) * .45)
        return color, fur * 0
    s.refine(skull, R * 1.5, 1); s.refine(V(0, .24, 0), .22, 1)
    return s.name, s.build(coat, 118, _bands(-.15, .23, 6, .012, back))


def sandmaw(_):
    """An ant lion as long as a man: two toothed sickles on a flat head, and behind them a
    bristling sack of a body that likes to stay under the sand."""
    s = _digger("sandmaw", 282, .30)
    sand, dark, rust = "9a7a4e", "33241a", "6e3e22"
    s.bone("spine", V(0, .30, -.14), "root"); s.bone("neck", V(0, .285, -.32), "spine"); s.bone("head", V(0, .28, -.40), "neck")
    for a, b, ra, rb, squash in ((V(0, .24, .60), V(0, .32, .34), .070, .225, (1.25, .85, 1)), (V(0, .32, .34), V(0, .34, .06), .230, .240, (1.35, .82, 1)), (V(0, .34, .06), V(0, .31, -.12), .225, .120, (1.35, .82, 1))):
        s.limb("root", a, b, ra, rb, sand, .3, .06, squash, comb=(0, .1, 1))
    s.limb("spine", V(0, .305, -.12), V(0, .29, -.30), .125, .100, sand, .2, .05, (1.2, .85, 1), comb=(0, .1, 1))
    s.limb("neck", V(0, .29, -.30), V(0, .28, -.42), .075, .085, dark, 0, .04)
    skull, R = V(0, .285, -.53), .135
    s.ball("head", skull, R, rust, 0, .04, (1.35, .55, 1.05))
    s.eye(skull + V(.150, .035, -.075), .0270, "ffb43a", (.78, .28, -.56), .5, "1a100a", .92, .05, proud=.60)
    s.bone("jaw", skull + V(0, -.040, -.080), "head")
    s.limb("jaw", skull + V(0, -.050, -.070), skull + V(0, -.055, -.150), .050, .035, dark, 0, .02, (1.4, .6, 1))
    for side, n in SIDES:
        m = V(side, 1, 1)
        blade = curve([skull + V(.075, -.005, -.115), skull + V(.215, .015, -.260), skull + V(.230, .030, -.450), skull + V(.085, .025, -.590)], 15)
        rope(s, "head", [q * m for q in blade], .036, .010, dark, "a8683a", "horn", 10, 30, flat=.8)
        for i, size in ((5, .085), (7, .060), (9, .095), (11, .050)):  # Teeth along the inside.
            d = unit(V(-1, 0, -.25))
            s.horn("head", [(blade[i] - d * .01) * m, (blade[i] + d * size * .6) * m, (blade[i] + d * size + V(0, 0, -.015)) * m], .0170, dark, "d8a868", sides=7)
        for i in range(3):
            s.horn("jaw", [(skull + V(.022 * (i + .5), -.055, -.150)) * m, (skull + V(.030 * (i + .8), -.075, -.200)) * m, (skull + V(.030 * (i + .6), -.110, -.215)) * m], .0085, dark, rust, sides=6)
    for i, (z, reach) in enumerate(((-.26, -.20), (-.15, .06), (-.02, .24))):
        leg(s, i + 1, V(.120, .270, z), V(.350, .400, z + reach * .5), V(.500, .150, z + reach), V(.560, .006, z + reach * 1.25), (.042, .028, .018), rust, tip=dark, fur=.2)
    for side in (1, -1):  # Tufts down the flanks.
        for i in range(7):
            z = -.02 + .092 * i
            wide = .30 * np.sin(np.pi * np.clip((i + 1.4) / 8.6, 0, 1))
            _tuft(s, "root", V(side * wide, .31, z), V(side, .25, .35), .115, dark, "c8a470", 9)
    back = lambda p: smooth(.28, .36, p[:, 1]) * (p[:, 2] > -.10)

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 10, .16)
        k = ((p[:, 2] + .10) / .68 * 8) % 1
        color = mix(color, dark, smooth(.82, 1.0, k) * (p[:, 2] > -.10) * .7)
        spots = smooth(.05, .025, np.abs(np.abs(p[:, 0]) - .11)) * smooth(.30, .5, k) * smooth(.75, .6, k) * back(p)
        color = mix(color, rust, spots * .9)
        color = mix(color, "d8c298", smooth(-.1, -.8, n[:, 1]) * .5 * (p[:, 2] > -.3))
        return color, fur * (p[:, 2] > -.3)
    s.dress(1500, lambda p, n: (p[:, 2] > -.28) * smooth(-.5, .1, n[:, 1]), .055, .008, lift=1.2, droop=.1, kind="hair", tint="4a3420", tip="b89868", spread=.6, segments=2, sway=.3)
    s.refine(skull, R * 1.5, 1)
    return s.name, s.build(coat, 150, _bands(-.10, .58, 8, .020, back))


def dunecrusher(_):
    """A beetle the height of a pony. The horn is a third of it, and forks."""
    s = _digger("dunecrusher", 283, .66)
    shell, dark, gold = "7a5428", "20160f", "c89a4c"
    s.bone("spine", V(0, .68, -.20), "root"); s.bone("neck", V(0, .62, -.52), "spine"); s.bone("head", V(0, .57, -.64), "neck")
    s.limb("root", V(0, .66, .58), V(0, .76, .18), .200, .390, shell, 0, .10, (1.12, 1.0, 1), comb=(0, 0, 1))
    s.limb("root", V(0, .76, .18), V(0, .74, -.06), .395, .360, shell, 0, .10, (1.12, 1.0, 1), comb=(0, 0, 1))
    s.limb("spine", V(0, .72, -.22), V(0, .70, -.42), .335, .270, dark, 0, .05, (1.16, .95, 1), comb=(0, 0, 1))
    skull, R = V(0, .545, -.74), .150
    s.ball("head", skull, R, dark, 0, .05, (1.05, .85, 1.1))
    s.eye(skull + V(.125, .020, -.050), .0380, "e89a2a", (.90, .10, -.42), .5, "120c08", .92, .05, proud=.60)
    s.bone("jaw", skull + V(0, -.070, -.060), "head")
    s.limb("jaw", skull + V(0, -.090, -.060), skull + V(0, -.095, -.140), .062, .045, "4a3018", 0, .02, (1.3, .6, 1))
    # The two horns close on each other like tongs.
    rope(s, "head", [skull + V(0, .060, -.060), skull + V(0, .100, -.330), skull + V(0, .330, -.600), skull + V(0, .660, -.680)], .082, .036, dark, gold, "horn", 12, 40)
    tip = skull + V(0, .640, -.678)
    rope(s, "spine", [V(0, .90, -.32), V(0, 1.12, -.52), V(0, 1.22, -.86), V(0, 1.12, -1.16)], .115, .030, dark, gold, "horn", 12, 40)
    for side, n in SIDES:
        m = V(side, 1, 1)
        s.horn("head", [tip * m, (tip + V(.080, .070, -.030)) * m, (tip + V(.170, .080, .030)) * m], .034, "6a4a24", gold, sides=9, blunt=.12)
        s.horn("head", [(skull + V(0, .235, -.480)) * m, (skull + V(.065, .280, -.570)) * m, (skull + V(.090, .350, -.600)) * m], .028, dark, gold, sides=8, blunt=.12)
        s.horn("spine", [V(.250, .80, -.42) * m, V(.360, .87, -.60) * m, V(.350, .90, -.80) * m], .062, dark, gold, sides=10, blunt=.10)
        rope(s, "head", [(skull + V(.095, .050, -.110)) * m, (skull + V(.200, .060, -.200)) * m, (skull + V(.290, .010, -.200)) * m], .010, .014, dark, "8a5a2a", "horn", 6, 16)
        for i in range(3):
            q = skull + V(.290 + .012 * i, .010 - .014 * i, -.200)
            s.horn("head", [q * m, (q + V(.030, .006, -.040)) * m, (q + V(.055, -.004, -.070)) * m], .011, "8a5a2a", gold, flat=.5, sides=6, blunt=.5)
    for i, (z, reach) in enumerate(((-.34, -.22), (.00, .04), (.32, .30))):
        hip, knee, ankle, toe = V(.260, .52, z), V(.560, .68, z + reach * .55), V(.690, .22, z + reach), V(.755, .012, z + reach * 1.25)
        leg(s, i + 1, hip, knee, ankle, toe, (.085, .060, .036), "2e2014", tip=dark)
        for side, n in SIDES:
            m = V(side, 1, 1)
            for j in range(4):
                q = knee + (ankle - knee) * (.25 + .2 * j)
                s.horn(f"leg_{i + 1}_{n}_lower", [q * m, (q + V(.045, -.01, -.03)) * m, (q + V(.075, -.045, -.04)) * m], .016, dark, gold, sides=7)
    wing = lambda p: smooth(.52, .62, p[:, 1]) * smooth(-.15, -.11, p[:, 2])

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        color = ticked(color, p, rng, 8, .10)
        blotch = smooth(.35, .55, noise + .3 * np.sin(p[:, 2] * 13)) * wing(p)
        color = mix(color, dark, blotch * .85)
        color = mix(color, gold, smooth(.012, .004, np.abs(np.abs(p[:, 0]) - .018)) * wing(p) * (n[:, 1] > .1) * .6)
        color = mix(color, "120c08", smooth(.010, .003, np.abs(p[:, 0])) * wing(p) * (n[:, 1] > -.1))
        color = mix(color, "4a3018", smooth(-.2, -.7, n[:, 1]) * .8)
        return color, fur * 0
    grooves = lambda p: -.006 * smooth(.6, 1.0, np.cos(np.arctan2(p[:, 0], p[:, 1] - .60) * 34)) * wing(p) - .022 * smooth(.022, .004, np.abs(p[:, 0])) * wing(p) * (p[:, 1] > .8)
    s.dress(520, lambda p, n: smooth(.55, .48, p[:, 1]) * (p[:, 2] > -.55) * (np.abs(p[:, 0]) < .40), .085, .012, lift=.8, droop=.3, kind="hair", tint="8a5c28", tip="d8a858", segments=3, sway=.4)
    s.material = "wet"
    s.refine(V(0, .95, .15), .55, 1); s.refine(skull, R * 1.4, 1)
    return s.name, s.build(coat, 160, grooves)


def bastionmaw(_):
    """A crab that is also a fort: towers and battlements on a wall of a shell, a gate of a
    mouth, one claw to hold the door and a bigger one to answer it."""
    s = _digger("bastionmaw", 284, .98)
    stone, dark, sand, red = "a08660", "3e3022", "cdb288", "8e4a2c"
    s.bone("spine", V(0, 1.02, -.10), "root"); s.bone("neck", V(0, .92, -.52), "spine"); s.bone("head", V(0, .88, -.62), "neck")
    s.limb("root", V(0, 1.02, .42), V(0, 1.08, .02), .400, .560, stone, 0, .18, (1.35, .72, 1), comb=(0, 0, 1))
    s.limb("spine", V(0, 1.08, .02), V(0, 1.02, -.34), .560, .420, stone, 0, .18, (1.40, .72, 1), comb=(0, 0, 1))
    skull, R = V(0, .88, -.70), .250
    s.ball("head", skull, R, red, 0, .10, (1.45, .75, .80))
    s.bone("jaw", skull + V(0, -.05, -.05), "head")
    s.cut(skull + V(-.16, -.055, -.30), skull + V(.16, -.055, -.30), .085, .085, "240f0a", .02)
    for side, n in SIDES:
        m = V(side, 1, 1)
        for i in range(5):  # The bars of the gate.
            x = .025 + .048 * i
            s.horn("head", [(skull + V(x, .050, -.225 + .02 * i)) * m, (skull + V(x * 1.02, -.020, -.265 + .02 * i)) * m, (skull + V(x * .95, -.085, -.255 + .02 * i)) * m], .021, "6a4028", "ecd8ac", sides=8, blunt=.15)
            s.horn("jaw", [(skull + V(x + .022, -.150, -.215 + .02 * i)) * m, (skull + V(x + .022, -.095, -.255 + .02 * i)) * m, (skull + V(x + .018, -.035, -.245 + .02 * i)) * m], .019, "6a4028", "ecd8ac", sides=8, blunt=.15)
        s.limb("head", (skull + V(.130, .120, -.060)) * m, (skull + V(.170, .270, -.130)) * m, .040, .032, red, 0, .03)
        for i in range(2):  # Whips between the eyes.
            rope(s, "head", [(skull + V(.050 + .03 * i, .090, -.170)) * m, (skull + V(.110 + .10 * i, .230, -.400)) * m, (skull + V(.260 + .22 * i, .260, -.560)) * m, (skull + V(.420 + .26 * i, .140, -.660)) * m], .013, .003, red, "e8b878", "horn", 6, 30)
    s.limb("jaw", skull + V(-.13, -.150, -.130), skull + V(.13, -.150, -.130), .070, .070, red, 0, .03)
    s.eye(skull + V(.172, .295, -.150), .0560, "f0b43a", (.55, .12, -.82), .5, "1c1008", .86, .10, proud=.60)
    for side, n in SIDES:  # Claws. The left one is the gatekeeper's.
        m, big = V(side, 1, 1), 1.0 if side == 1 else .70
        a, b, w = V(.46, .92, -.46), V(.86, .82, -.72), V(.72, .72, -1.10)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", w * m, f"arm_{n}_lower")
        s.limb(f"arm_{n}_upper", a * m, b * m, .110, .130 * big + .02, red, 0, .05)
        s.limb(f"arm_{n}_lower", b * m, w * m, .130 * big + .02, .120 * big + .01, red, 0, .05)
        palm = w + V(-.06, .02, -.20 * big)
        s.limb(f"hand_{n}", w * m, palm * m, .150 * big, .220 * big, stone, 0, .06, (.80, 1.15, 1))
        for up, reach, thick in ((1, .46, .105), (-1, .40, .085)):
            p0, p1, p2 = palm + V(0, .11 * up * big, -.10 * big), palm + V(-.03, .20 * up * big, -(reach * .55 + .08) * big), palm + V(-.10, .035 * up * big, -(reach + .10) * big)
            s.horn(f"hand_{n}", [p0 * m, p1 * m, p2 * m], thick * big * 1.35, stone, dark, "horn", sides=12, flat=.75, blunt=.12)
            for j in range(4):
                q = p0 + (p1 - p0) * (.35 + .2 * j) - V(0, up * .055 * big, 0)
                s.horn(f"hand_{n}", [q * m, (q - V(0, up * .035, 0) * big) * m, (q - V(0, up * .062, .012) * big) * m], .026 * big, dark, "ecd8ac", sides=7, blunt=.3)
        for j in range(5):
            q = w + (palm - w) * (j / 4) + V(.05, .13 + .045 * j, 0) * big
            s.horn(f"hand_{n}", [q * m, (q + V(.02, .05, .01) * big) * m, (q + V(.03, .10, .02) * big) * m], .034 * big, stone, sand, sides=7, blunt=.2)
    for i, (z, reach) in enumerate(((-.30, -.34), (-.05, -.08), (.20, .20), (.42, .46))):
        leg(s, i + 1, V(.52, .90, z), V(1.02, 1.12, z + reach * .55), V(1.22, .40, z + reach), V(1.33, .014, z + reach * 1.2), (.125, .092, .055), red, tip=dark)
    # Towers, walls between them, and crenels.
    towers = [(-.44, -.16, .30, .120), (.46, -.12, .38, .130), (-.40, .34, .42, .125), (.40, .38, .28, .115), (.02, .12, .62, .165)]
    roof = lambda x, z: 1.085 + .40 * np.sqrt(max(1 - (x / .80) ** 2 - ((z - .02) / .75) ** 2, 0))
    for x, z, tall, r in towers:
        at, bone = V(x, roof(x, z) - .10, z), "spine" if z < .15 else "root"
        out = unit(V(x * .22, 1, (z - .1) * .16))
        prism(s, bone, at, out, tall + .10, r, "8a7250", "c0a478", 9, slant=.02)
        prism(s, bone, at + out * (tall + .07), out, .055, r * 1.22, "7a6446", "c8ae84", 9, slant=.02)
        for j in range(7):
            a = j / 7 * 2 * np.pi
            prism(s, bone, at + out * (tall + .11) + V(np.sin(a), 0, np.cos(a)) * r * 1.00, out, .085, r * .27, "8a7250", "d4bc92", 4, slant=.05)
        for j in range(2):
            a = .6 + j * 2.4
            orb(s, bone, at + out * tall * .72 + V(np.sin(a), 0, -np.cos(a)) * r * .93, .020, "2a1a0e", "ffb84a", .5, detail=6)
    ring = [0, 1, 3, 2, 0]
    for a, b in zip(ring, ring[1:]):
        for t in np.linspace(.16, .84, 6):
            x, z = towers[a][0] + (towers[b][0] - towers[a][0]) * t, towers[a][1] + (towers[b][1] - towers[a][1]) * t
            prism(s, "spine" if z < .15 else "root", V(x, roof(x, z) - .08, z), UP, .20 + .06 * (int(t * 100) % 2), .058, "8a7250", "c0a478", 4, slant=.06)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 3)
        color = ticked(color, p, rng, 5, .16)
        color = mix(color, sand, smooth(.5, 1.0, n[:, 1] + .3 * noise) * .55 * (p[:, 1] > .9))
        color = mix(color, "d8b088", smooth(-.3, -.8, n[:, 1]) * .5)
        color = mix(color, dark, smooth(.8, 1.2, noise) * .4)
        return color, fur * 0
    over = lambda p, n: smooth(.02, .22, n[:, 1]) * (p[:, 1] > 1.02) * (np.abs(p[:, 0]) < .82) * (p[:, 2] > -.58)
    s.grow("stone", over, .045, .19, "94805e", tilt=.12, gap=.09, vary=.35)
    s.refine(V(0, 1.2, .05), .85, 1); s.refine(skull, R * 1.6, 1)
    return s.name, s.build(coat, 170)


# --- The Shardlet family ---

def _cluster(s, bone, at, way, count, long, r, color, tip, spread=.6, glow=.35):
    way = unit(np.array(way, float))
    for i in range(count):
        d = unit(way + s.rng.normal(0, spread, 3) * (0 if i == 0 else 1))
        k = 1 if i == 0 else s.rng.uniform(.35, .75)
        s.crystal(bone, at + (d - way) * r * 1.2 - d * r * .6, d, long * k, r * (.55 + .45 * k), color, tip, glow)


def _boulder(s, bone, at, r, color):
    """A rough, weathered lump: three balls run together."""
    s.ball(bone, at, r, color, 0, r * .3, tuple(s.rng.uniform(.75, 1.05, 3)))
    for _ in range(2):
        s.ball(bone, at + s.rng.normal(0, .42, 3) * r, r * s.rng.uniform(.5, .72), color, 0, r * .3)


def shardlet(_):
    """A geode that has cracked open to see who is there."""
    s = _digger("shardlet", 285, .25, "stone")
    rock, dark, violet, pink = "a89c8a", "6a6054", "6a3ac0", "e0b0ff"
    s.bone("spine", V(0, .26, 0), "root"); s.bone("neck", V(0, .27, -.02), "spine"); s.bone("head", V(0, .27, -.04), "neck")
    at = V(0, .27, 0)
    s.ball("head", at, .165, rock, 0, .02, (1.0, 1.02, .95))
    s.limb("head", at + V(.05, .08, .06), at + V(-.04, -.06, .07), .110, .115, rock, 0, .04)
    s.cut(at + V(-.075, .060, -.165), at + V(.080, .020, -.165), .070, .062, violet, .010)
    s.cut(at + V(-.02, .06, -.150), at + V(-.060, .185, -.045), .042, .020, violet, .010)
    s.cut(at + V(.05, .02, -.155), at + V(.125, -.055, -.105), .034, .012, violet, .010)
    for i in range(46):  # What grows inside.
        x, y = s.rng.uniform(-.115, .120), s.rng.uniform(-.045, .105)
        if abs(x) < .062 and -.01 < y < .062:
            continue
        s.crystal("head", at + V(x, y, -.105 - .015 * s.rng.random()), V(x * 1.5, y * .8, -1) + s.rng.normal(0, .25, 3), s.rng.uniform(.026, .050), .0085, violet, pink, .5)
    s.eye(at + V(.040, .034, -.118), .0300, "ffb84a", (.34, .06, -.94), .8, "1a0c2c", .92, .06, proud=.62)
    s.bone("jaw", at + V(0, -.02, -.08), "head")
    _cluster(s, "head", at + V(-.060, .150, .015), V(-.35, 1, .10), 9, .170, .026, violet, pink, .5)
    _cluster(s, "root", at + V(.085, .110, .085), V(.7, .8, .6), 6, .110, .021, violet, pink, .5)
    for i, z in enumerate((-.055, .075)):  # Feet of rock.
        leg(s, i + 1, V(.085, .165, z), V(.125, .125, z * 1.3), V(.120, .050, z * 1.4), V(.125, .006, z * 1.4 - .035), (.046, .040, .040), dark, tip="5a5046", claw=1.0)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 14)
        color = ticked(color, p, rng, 16, .20)
        color = mix(color, "b0a690", smooth(.6, 1.1, noise) * .6)
        color = mix(color, dark, smooth(-.5, -1.1, noise) * .6)
        return color, fur * 0
    lumps = lambda p: .006 * np.sin(p[:, 0] * 61 + 2 * np.sin(p[:, 1] * 47)) * np.sin(p[:, 1] * 53 + 1) * np.sin(p[:, 2] * 57)
    s.refine(at + V(0, .03, -.1), .16, 1)
    return s.name, s.build(coat, 118, lumps)


def quartzorn(_):
    """A boulder on four stilts of stone, under a crown of clear quartz that sings."""
    s = _digger("quartzorn", 286, .62, "stone")
    rock, dark, clear, rose = "8a8886", "4c4a4e", "8fb4c8", "ffffff"
    s.bone("spine", V(0, .64, -.06), "root"); s.bone("neck", V(0, .66, -.16), "spine"); s.bone("head", V(0, .66, -.20), "neck")
    s.limb("root", V(0, .62, .17), V(0, .66, -.02), .125, .190, rock, 0, .05, (1.05, .92, 1))
    s.limb("spine", V(0, .66, -.02), V(0, .66, -.12), .190, .165, rock, 0, .05, (1.05, .92, 1))
    skull, R = V(0, .650, -.225), .130
    s.limb("head", skull + V(0, .015, .02), skull + V(0, -.055, -.040), R, R * .70, rock, 0, .03, (1.05, .95, 1))
    s.limb("head", skull + V(.030, .055, -.110), skull + V(.115, .050, -.045), .026, .024, dark, 0, .02, mirror=True)
    s.eye(skull + V(.062, .012, -.092), .0300, "58b8e0", (.58, .04, -.80), .8, "15181e", .78, .16, proud=.50)
    s.bone("jaw", skull + V(0, -.075, -.060), "head")
    s.limb("jaw", skull + V(0, -.110, -.050), skull + V(0, -.112, -.095), .050, .036, dark, 0, .012)
    for i in range(15):  # The crown: tall in the middle, low at the brow.
        a = i / 15 * 2 * np.pi
        ring = .4 + .6 * (i % 2)
        at = V(np.sin(a) * .095 * ring, .800, -.055 - np.cos(a) * .105 * ring)
        d = V(np.sin(a) * .55 * ring, 1, -np.cos(a) * .45 * ring + .08)
        s.crystal("head" if at[2] < -.10 else "spine", at - unit(d) * .05, d, s.rng.uniform(.18, .30) + .16 * (1 - ring), .026 + .012 * (1 - ring), clear, rose, .22)
    s.crystal("spine", V(0, .78, -.04), V(0, 1, .06), .50, .050, clear, rose, .22)
    for side in (1, -1):
        s.crystal("head", skull + V(side * .100, .060, .0), V(side * 1.0, .55, .10), .20, .022, clear, rose, .22)
        for z in (.02, .12):
            _cluster(s, "root", V(side * .170, .66, z), V(side, .35, .3), 4, .085, .016, clear, rose, .4, .2)
    for i, (z, out) in enumerate(((-.11, -.06), (.15, .08))):  # Long legs, a stone for each stretch.
        hip, knee, ankle, toe = V(.130, .56, z), V(.215, .40, z + out), V(.190, .12, z + out * .8), V(.200, .010, z + out * .8 - .05)
        leg(s, i + 1, hip, knee, ankle, toe, (.060, .036, .026), rock, tip=dark, claw=1.5)
        for side, n in SIDES:
            m = V(side, 1, 1)
            s.crystal(f"leg_{i + 1}_{n}_lower", (knee + V(.0, .01, .01)) * m, V(side * .5, .8, .35), .085, .018, clear, rose, .2)
            s.limb(f"leg_{i + 1}_{n}_foot", (ankle + V(0, .01, 0)) * m, (toe + V(0, .030, .035)) * m, .034, .062, dark, 0, .02, (1, .9, 1.15))

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = ticked(color, p, rng, 8, .16)
        vein = smooth(.07, .02, np.abs(noise)) * (p[:, 1] > .45)
        color = mix(color, "dfe9ee", vein * .8)
        s.glow[:] = np.maximum(s.glow, vein * .12)
        return color, fur * 0
    s.grow("stone", lambda p, n: smooth(-.2, .1, n[:, 1]) * (p[:, 1] > .60) * (p[:, 2] > -.13), .018, .085, "76736f", tilt=.20, gap=.07, vary=.4)
    s.refine(skull, R * 1.5, 1); s.refine(V(0, .7, .05), .24, 1)
    return s.name, s.build(coat, 150)


def geolithar(_):
    """Mostly shoulders. The boulders it is made of are held together by goodwill, and some
    of them have gone for a walk round its head."""
    s = _digger("geolithar", 287, .78, "stone")
    rock, dark, amber, light = "8e8070", "544a40", "c87a1e", "ffe08a"
    s.bone("spine", V(0, .95, 0), "root"); s.bone("neck", V(0, 1.22, -.10), "spine"); s.bone("head", V(0, 1.24, -.16), "neck")
    s.limb("root", V(0, .66, .02), V(0, .78, .02), .170, .200, dark, 0, .05, (1.15, 1, .9))
    s.limb("spine", V(0, 1.02, .02), V(0, 1.22, .05), .290, .330, rock, 0, .08, (1.35, .90, .88))
    s.crystal("spine", V(0, .74, .02), UP, .34, .085, amber, light, .55)  # The waist is a gap with light in it.
    skull, R = V(0, 1.240, -.255), .150
    s.limb("head", skull + V(0, .010, .02), skull + V(0, -.070, -.030), R, R * .85, rock, 0, .03, (1.15, .85, .95))
    s.limb("head", skull + V(.000, .062, -.120), skull + V(.140, .070, -.060), .036, .034, dark, 0, .02, mirror=True)
    s.eye(skull + V(.072, .012, -.115), .0300, "ffc84a", (.50, .02, -.86), .6, "1c120a", .58, .18, proud=.44)
    s.bone("jaw", skull + V(0, -.080, -.060), "head")
    s.limb("jaw", skull + V(-.045, -.150, -.070), skull + V(.045, -.150, -.070), .062, .062, dark, 0, .010)
    for side, n in SIDES:
        m = V(side, 1, 1)
        a, b, w = V(.52, 1.24, .0), V(.70, .82, -.06), V(.66, .38, -.18)
        s.bone(f"arm_{n}_upper", a * m, "spine"); s.bone(f"arm_{n}_lower", b * m, f"arm_{n}_upper"); s.bone(f"hand_{n}", w * m, f"arm_{n}_lower")
        s.ball(f"arm_{n}_upper", a * m, .185, rock, 0, .01, (1, .95, 1)); s.limb(f"arm_{n}_upper", (a + V(.05, -.20, -.01)) * m, (b + V(-.02, .14, .01)) * m, .098, .090, dark, 0, .01)
        s.limb(f"arm_{n}_lower", (b + V(0, -.02, 0)) * m, (w + V(.01, .16, .03)) * m, .120, .160, rock, 0, .01)
        s.limb(f"hand_{n}", (w + V(0, -.04, 0)) * m, (w + V(-.02, -.14, -.05)) * m, .150, .135, dark, 0, .02, (1, 1, 1.1))
        for p0, p1 in ((a, b), (b, w)):  # Light in the joints.
            q = p0 + (p1 - p0) * (.46 if p0 is a else .74)
            s.crystal(f"arm_{n}_upper" if p0 is a else f"arm_{n}_lower", (q + V(0, .09, 0)) * m, (p1 - p0) * m, .20, .045, amber, light, .6)
        for i in range(4):
            q = w + V(-.09 + .06 * i, -.18, -.14)
            prism(s, f"hand_{n}", (q + V(0, .05, .05)) * m, V(side * .05, -.8, -.6), .14, .036, dark, "8a7e6c", 5, slant=.2)
        _cluster(s, f"arm_{n}_upper", (a + V(.06, .13, .02)) * m, V(side * .6, 1, .15), 7, .26, .036, amber, light, .42, .4)
        leg(s, 1, V(.150, .64, .03), V(.215, .42, -.04), V(.200, .15, .04), V(.205, .012, -.08), (.115, .100, .092), rock, "root", tip=dark, claw=1.2) if side == 1 else None
    for i in range(6):
        _cluster(s, "spine", V(-.28 + .11 * i, 1.44 + .03 * (i % 2), .14), V((-.28 + .11 * i) * .9, 1, .55), 4, .20 + .05 * (i % 3), .032, amber, light, .35, .4)
    s.bone("orbit_1", V(0, 1.86, -.02), "spine"); s.bone("orbit_2", V(0, 1.40, .0), "spine")
    for i in range(6):
        a = i / 6 * 2 * np.pi
        big = .060 + .030 * (i % 3)
        at = V(np.sin(a) * .52, 1.86 + .07 * np.sin(i * 2.3), -.02 - np.cos(a) * .46)
        _boulder(s, "orbit_1", at, big * 1.15, rock)
        s.crystal("orbit_1", at, V(np.sin(a), .4, -np.cos(a)), big * 1.6, .020, amber, light, .6)
    for i in range(4):
        a = i / 4 * 2 * np.pi + .4
        at = V(np.sin(a) * 1.06, .98 + .22 * (i % 2), -np.cos(a) * 1.02)
        _boulder(s, "orbit_2", at, .075, rock)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        color = ticked(color, p, rng, 6, .18)
        crack = smooth(.055, .015, np.abs(noise + .3 * fbm(p, rng, 11)))
        color = mix(color, "ffb040", crack * .75)
        s.glow[:] = np.maximum(s.glow, crack * .55)
        color = mix(color, "56603a", smooth(.75, 1.2, noise) * smooth(.3, .8, n[:, 1]) * .7)
        return color, fur * 0
    rough = lambda where: s.grow("stone", lambda p, n: where(p) * (p[:, 1] < 1.52) * 1.0, .032, .150, "8a7d6a", tilt=.18, gap=.07, vary=.4)
    rough(lambda p: (p[:, 1] > .98) * (p[:, 2] > -.24) * (np.abs(p[:, 0]) <= .40))
    for side in (1, -1):  # One arm at a time, or they share too few plates between them.
        rough(lambda p, side=side: (p[:, 0] * side > .40) * (np.abs(p[:, 0]) < .90) * (np.abs(p[:, 2]) < .60))
    s.refine(skull, R * 1.5, 1); s.refine(V(0, 1.2, .0), .5, 1); s.refine(V(.6, .9, 0), .5, 1); s.refine(V(-.6, .9, 0), .5, 1)
    return s.name, s.build(coat, 150)


def obsidrake(_):
    """Splinters of black glass that have agreed on a shape. The wings do not touch the body,
    and there is a furnace somewhere behind the ribs."""
    s = beast("obsidrake", 288, H=1.12, L=1.55, chest=.330, waist=.215, hips=.260, neck=.62, neck_up=1.0, neck_r=.150, head=.170, snout=.215, snout_r=.070, leg=.075, foot=.095,
              coat="17151c", face="1c1a22", legs="121016", tail=1.75, tail_r=(.17, .09, .020), tail_up=(-.20, -.12, .02, .16), eye=.120, iris="ff7a2a", pupil=.35, eye_at=(.62, .16, -.54), look=(.88, .06, -.46),
              slant=.34, open_=.54, brow=1.2, lid="08070a", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.38, jaw=.62, claw="2a2430", claw_size=1.7, toes=3, material="wet", detail=130, fangs=1.2)
    R, c, rng = s.R, s.c, s.rng
    glass, edge, hot = "0c0a12", "463a58", "ff8a3a"

    def shard(bone, at, way, long, r, tip=edge, glow=0.0):
        s.crystal(bone, at, way, long, r, glass, tip, glow, "wet")
    for i in range(230):  # Plates laid back over the trunk, like slates.
        z = rng.uniform(s.front[2] - .05, s.rear[2] + .05)
        a = rng.uniform(-1.75, 1.75)
        k = (z - s.front[2]) / s.L
        r = np.interp(k, (0, .5, 1), (s.chest, s.waist, s.hips))
        at = V(np.sin(a) * r * .92, s.H + np.cos(a) * r * .92, z)
        shard("spine" if z < 0 else "root", at, V(np.sin(a) * .42, np.cos(a) * .42, 1), rng.uniform(.20, .34), rng.uniform(.045, .075))
    base, skull = s.front + V(0, s.chest * .42, s.chest * .10), s.skull
    for i in range(90):  # The neck.
        k = i / 89
        a = i * 2.4
        at = base + (skull - base) * k
        out = V(np.cos(a), .35 * np.sin(a), .75 * np.sin(a))
        shard("neck" if k < .8 else "head", at + unit(out) * (.130 - .045 * k), out * .40 + V(0, -.75, .60), .23 - .07 * k, .048 - .012 * k)
    tail = curve(s.tail, 40)
    names = [b[0] for b in s.bones if b[0].startswith("tail")]
    for i in range(38):
        k = i / 38
        for a in (-1.1, 0, 1.1):
            shard(names[min(int(k * len(names)), len(names) - 1)], tail[i] + V(np.sin(a), np.cos(a), 0) * (.13 * (1 - k) + .012), V(np.sin(a) * .5, np.cos(a) * .55, 1), .20 * (1 - k * .55), .032 * (1 - k * .5))
    end = tail[-1]
    for a in (-.7, -.25, .25, .7):
        shard(names[-1], end - V(0, 0, .06), V(np.sin(a), .10, np.cos(a)), .34 - .10 * abs(a), .040, "6e5c88")
    for i in range(9):  # A ridge of blades.
        z = s.front[2] + .06 + i * s.L / 9
        shard("spine" if z < 0 else "root", V(0, s.H + np.interp(i / 9, (0, .5, 1), (s.chest, s.waist, s.hips)) * .85, z), V(rng.normal(0, .06), 1, .55), .30 + .12 * np.sin(i * .5), .046, "6e5c88")
    for m in (1, -1):  # Horns swept back, and a broken crown.
        for x, y, z, long, r in ((.42, .55, .20, .46, .040), (.70, .25, .25, .30, .032), (.80, -.10, .20, .20, .026)):
            shard("head", c(m * x, y, z - .2), V(m * x * .55, y * .9, 1), long, r, "6e5c88")
        shard("jaw", c(m * .30, -.75, -.60), V(m * .15, -.6, .6), .12, .020)
    for side, n in SIDES:  # Wings of loose splinters, held in place by nothing.
        m = V(side, 1, 1)
        root = V(.26, s.H + .34, -.34)
        s.bone(f"sail_{n}1", root * m, "spine"); s.bone(f"sail_{n}1_tip", (root + V(.72, .40, .04)) * m, f"sail_{n}1")
        spar = curve([root, root + V(.40, .30, -.08), root + V(.86, .44, .02), root + V(1.50, .34, .34)], 12)
        for i in range(11):
            bone = f"sail_{n}1" if i < 6 else f"sail_{n}1_tip"
            d = spar[i + 1] - spar[i]
            s.crystal(bone, spar[i] * m, d * m, np.linalg.norm(d) * .92, .034 - .0015 * i, glass, edge, 0, "wet")
            way = unit(V(.10 + .085 * i, -.16, 1 - .03 * i))
            for j in range(3):
                gap, long = .03 + .27 * j, .40 - .03 * abs(j - 1)
                s.crystal(bone, (spar[i] + d * .5 + way * gap) * m, way * m, long * (1 - .035 * abs(i - 5)), .084 - .010 * j, glass, ("463a58", "5e4c78", "8a72a8")[j], .03 * j, "wet")

    def coat(p, n, color, fur, rng):
        color = ticked(color, p, rng, 6, .10)
        noise = fbm(p, rng, 5)
        heart = smooth(.42, .12, np.linalg.norm((p - V(0, s.H, s.front[2] + .12)) * V(1, 1, .8), axis=1) - .10)
        crack = smooth(.10, .03, np.abs(noise)) * np.maximum(heart, smooth(.30, .10, np.linalg.norm(p - base, axis=1)) * .8)
        color = mix(color, hot, crack)
        s.glow[:] = np.maximum(s.glow, crack * .9)
        return color, fur * 0
    s.refine(s.skull, R * 1.5, 1)
    return s.name, s.build(coat, s.detail)


FORMS = [terragorn, dustram, sandmaw, dunecrusher, bastionmaw, shardlet, quartzorn, geolithar, obsidrake]
