"""Later forms of the Frost families."""
import numpy as np

from build_creatures import ball_mask, beast, mix, ruff, ticked
from creature_sculpt import V, fbm, smooth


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


FORMS = [hoarfen, glacielle, snowcalf, drifthorn]
