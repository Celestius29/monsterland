"""Sculpts every creature, the traveller and the Warden. All designs are original.

Run: python tools/build_creatures.py [name ...]

The engine is in creature_sculpt.py. This file holds anatomy and design: two body
plans (beasts on four legs, birds) that species fill in, and what makes each one
itself. Landmarks such as s.skull let coats, growths and fins find their place.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from creature_sculpt import OUT, Sculpt, V, fbm, rgb, smooth, unit


# --- Coats ---

def mix(color, target, amount):
    return color + (rgb(target) - color) * np.clip(amount, 0, 1)[:, None]


def ticked(color, pos, rng, scale, strength=.10):
    """No real coat is one flat colour."""
    return color * (1 + strength * fbm(pos, rng, scale) + strength * .6 * fbm(pos, rng, scale * 5))[:, None]


# --- Body plans ---

def head_on(s, skull, R, face, snout, snout_r, nose="14100f", nose_size=1.0, jaw=.62, cheek=.48, wide=1.0, brow=1.0, face_fur=.22, mouth=1.0, fangs=1.0,
            eye=.22, iris="c98a2a", pupil=1.0, eye_at=(.52, .12, -.66), look=(.78, .06, -.66), lid="1a120d", open_=.62, slant=.12, ear=None):
    """Puts a head on the bone "head": skull, brows, cheeks, a muzzle, a mouth that opens and
    eyes that move. Places are in head radii. Returns where the muzzle ends."""
    # Skull, brows, cheekbones, muzzle and jaw.
    c = lambda x, y, z: skull + V(x, y, z) * R
    back = (0, -.12, 1)
    s.ball("head", c(0, .04, 0), R * .92, face, face_fur * 1.4, R * .3, (.94 * wide, .90, 1.02), comb=back)
    s.limb("head", c(0, .34, -.62), c(0, .52, .05), R * .36, R * .44, face, face_fur, R * .3, (1.15 * wide, .8, 1), comb=back)
    s.limb("head", c(.34 * wide, .40 * brow, -.74), c(.76 * wide, .34 * brow, -.36), R * .13, R * .11, face, face_fur * .6, R * .16, mirror=True, comb=(0, .1, 1))
    s.limb("head", c(.44 * wide, -.26, -.50), c(.62 * wide, -.22, .02), R * cheek * .62, R * cheek, face, face_fur * 2.2, R * .3, mirror=True, comb=(.35, -.35, 1))
    m0, m1 = c(0, -.16, -.70), c(0, -.30, -.86) + V(0, 0, -snout)
    s.limb("head", m0, m1, R * .46, snout_r, face, face_fur * .45, R * .26, (1.06, .92, 1), comb=back)
    s.limb("head", c(0, .12, -.72), m1 + V(0, snout_r * .42, snout_r * .3), R * .24, snout_r * .62, face, face_fur * .35, R * .2, (.9, .9, 1), comb=back)  # Bridge.
    s.ball("head", m1 + V(snout_r * .42, -snout_r * .22, -snout_r * .05), snout_r * .72, face, face_fur * .3, snout_r * .3, (1, .95, 1.1), True, comb=back)  # Lips.
    s.bone("jaw", c(0, -.34, -.18), "head")
    chin = m1 + V(0, -snout_r * .86, snout_r * .55)
    s.limb("jaw", c(0, -.52, -.34), chin, R * .32, snout_r * jaw, face, face_fur * .5, R * .16, (1.08, .82, 1), comb=back)
    tip = m1 + V(0, snout_r * .34, -snout_r * .86)
    if nose:
        s.ball("head", tip, snout_r * .46 * nose_size, nose, 0, snout_r * .12, (1.12, .78, .74))
        s.cut(tip + V(snout_r * .20, -snout_r * .02, -snout_r * .40) * nose_size, tip + V(snout_r * .40, snout_r * .06, -snout_r * .16) * nose_size, snout_r * .11 * nose_size, snout_r * .07 * nose_size, "050303", mirror=True)
        s.cut(tip + V(0, -snout_r * .16, -snout_r * .42), tip + V(0, -snout_r * .62, -snout_r * .22), snout_r * .035, snout_r * .035, "0c0707")
    # The mouth runs under the nose, along the lip and up a little at the corner.
    low, k = m1[1] - snout_r * .52, np.linspace(0, 1, 10)
    corner = c(.52 * wide, -.36, -.52)
    path = np.stack([snout_r * .03 + corner[0] * k ** .62, low + (corner[1] - low) * k ** 1.5 - np.sin(np.clip(k * 2.2, 0, 1) * np.pi) * snout_r * .16, (m1[2] - snout_r) + (corner[2] - m1[2] + snout_r) * k ** 1.3], 1)
    s.mouth(s.groove(path, max(R * .017, .0016) * mouth, "1d0f0d"), snout_r, fangs)
    s.eye(c(eye_at[0] * wide, eye_at[1], eye_at[2]), R * eye, iris, look, pupil, lid, open_, slant)
    s.refine(c(0, -.1, -.6), R * 1.15 + snout, 2)
    if ear:
        ear_len, ear_w, lean, cup, e_color, e_in = ear[:6]
        base = c(.50 * wide, .58, .10)
        s.bone("ear_l", base, "head"); s.bone("ear_r", base * V(-1, 1, 1), "head")
        s.ear("ear_l", base - unit(V(*lean)) * R * .22, base + unit(V(*lean)) * ear_len, ear_w, cup, e_color, e_in, face_fur * 1.2, facing=(.45, 0, -1), **(ear[6] if len(ear) > 6 else {}))
    return m1


def beast(name, seed, H, L, chest, waist, hips, neck, neck_up, neck_r, head, snout, snout_r, leg, foot, coat, face=None, legs=None,
          tail=.4, tail_r=(.04, .06, .02), tail_up=(.4, .1, -.1, -.2), tail_color=None, eye=.22, iris="c98a2a", pupil=1.0, eye_at=(.52, .12, -.66), look=(.78, .06, -.66),
          fur=.5, face_fur=.22, leg_fur=.25, tail_fur=1.0, nose="14100f", nose_size=1.0, jaw=.62, cheek=.48, toes=4, claw="2a2320", claw_size=1.0, wide=1.0, brow=1.0,
          ear=None, detail=110, material="skin", slant=.12, open_=.62, lid="1a120d", hoof=False, upright=1.0, mouth=1.0, fangs=1.0, sprawl=0.0):
    """A four-legged body. Lengths are in metres, except on the head, where they are in
    head radii. `sprawl` sets the feet further apart than the shoulders, as a lizard's are."""
    s = Sculpt(name, seed)
    s.material = material
    face, legs, tail_color = face or coat, legs or coat, tail_color or coat
    R = head
    front, rear = V(0, H, -L / 2), V(0, H, L / 2)
    s.bone("root", V(0, H, L * .32)); s.bone("spine", V(0, H, -L * .02), "root")
    neck_base = front + V(0, chest * .42, chest * .10)
    d = unit(V(0, neck_up, -1.0))
    skull = neck_base + d * (neck + chest * .5)
    s.bone("neck", neck_base, "spine"); s.bone("head", skull - V(0, R * .25, -R * .25), "neck")
    # Ribcage, tucked waist, pelvis and the muscle over them.
    s.limb("spine", front + V(0, 0, chest * .25), V(0, H + chest * .02, -L * .05), chest * .92, chest * .96, coat, fur, chest * .5, (.80 * wide, 1.08, 1))
    s.limb("spine", V(0, H + chest * .02, -L * .06), V(0, H + (chest - waist) * .62, L * .22), chest * .90, waist, coat, fur, chest * .5, (.84 * wide, 1.02, 1))
    s.limb("root", V(0, H + (chest - waist) * .62, L * .18), rear + V(0, (chest - hips) * .5, -hips * .35), waist, hips * .92, coat, fur, chest * .5, (.88 * wide, 1.0, 1))
    s.limb("spine", front + V(0, -chest * .35, -chest * .02), front + V(0, -chest * .5, chest * .8), chest * .52, chest * .50, coat, fur, chest * .4, (.9, 1, 1))  # Breastbone.
    s.limb("neck", neck_base + V(0, -chest * .18, 0), skull + V(0, -R * .10, R * .30), chest * .70, neck_r, coat, fur, chest * .45, (.86, 1, 1), comb=-d * .7 + V(0, -.4, .5))
    m1 = head_on(s, skull, R, face, snout, snout_r, nose, nose_size, jaw, cheek, wide, brow, face_fur, mouth, fangs * (.4 if hoof else 1),
                 eye, iris, pupil, eye_at, look, lid, open_, slant, ear)
    c = lambda x, y, z: skull + V(x, y, z) * R
    # Legs: shoulder, elbow and wrist in front; hip, knee and hock behind.
    out = chest * .60 * wide
    elbow, sole = out * (1.06 + .95 * sprawl), out * (1.02 + sprawl)
    for bone, joints, girth in (("front", (V(out * .92, H + chest * .12, -L * .40), V(elbow, H * .60, -L * .33), V(sole, H * .235, -L * .37), V(sole, 0, -L * .385)), (1.75, 1.10, .74, .70)),
                                ("back", (V(out * .84, H * 1.02, L * .40), V(out * (1.12 + .95 * sprawl), H * .60, L * .30), V(sole, H * .29 * upright, L * .30 + H * .27), V(sole, 0, L * .30 + H * .19)), (2.3, 1.30, .72, .72))):
        rearward = bone == "back"
        a, b, e, f = joints
        for side in ("l", "r"):
            m = V(1 if side == "l" else -1, 1, 1)
            up, low, end = f"{bone}_{side}_upper", f"{bone}_{side}_lower", f"{bone}_{side}_foot"
            s.bone(up, a * m, "root" if rearward else "spine"); s.bone(low, b * m, up); s.bone(end, e * m, low)
            s.limb(up, a * m, b * m, leg * girth[0], leg * girth[1], coat, fur * .8, leg * 1.3, (.78, 1, 1.12))
            if rearward:
                s.limb(up, (a + V(0, -H * .06, hips * .30)) * m, (b + V(0, H * .06, L * .06)) * m, leg * 1.7, leg * 1.0, coat, fur * .8, leg * 1.2, (.72, 1, 1.1))
                s.limb(low, (b + V(0, 0, leg * .5)) * m, (e + V(0, H * .05, 0)) * m, leg * 1.15, leg * .50, legs, leg_fur, leg * .7, (.85, 1, 1))
            s.limb(low, b * m, e * m, leg * girth[1] * .92, leg * girth[2], legs, leg_fur, leg * .7)
            s.ball(end if not rearward else low, e * m, leg * girth[2] * 1.10, legs, leg_fur * .8, leg * .4, comb=(0, -1, .1))
            ankle = f + V(0, foot * .75, foot * .12)
            s.limb(end, e * m, ankle * m, leg * girth[2], leg * girth[3], legs, leg_fur * .8, leg * .4)
            if hoof:
                s.limb(end, (f + V(0, foot * .95, 0)) * m, (f + V(0, foot * .12, -foot * .35)) * m, foot * .72, foot * .98, claw, 0, .004, (.86, 1, 1.05))
                s.cut((f + V(0, foot * .9, -foot * 1.5)) * m, (f + V(0, -.01, -foot * 1.3)) * m, foot * .16, foot * .30, "0a0806")
                s.refine((f + V(0, foot * .5, 0)) * m, foot * 2, 1)
                continue
            pad = f + V(0, foot * .50, -foot * .35)
            s.limb(end, ankle * m, pad * m, leg * girth[3], foot * .72, legs, leg_fur * .7, foot * .4, (1, .86, 1))
            for i in range(toes):
                k = (i + .5) / toes * 2 - 1
                root = pad + V(k * foot * .62, -foot * .04, -foot * .10)
                toe = pad + V(k * foot * .86, -foot * .20, -foot * (1.02 - .34 * k * k))
                s.limb(end, root * m, toe * m, foot * .36 * (4 / toes) ** .5, foot * .33 * (4 / toes) ** .5, legs, leg_fur * .45, foot * .10, (1, .92, 1), comb=(0, -.3, -1))
                if claw:
                    p = toe + V(0, foot * .10, -foot * .24)
                    s.horn(end, [p * m, (p + V(k * .05, -.02, -.26) * foot * claw_size) * m, (p + V(k * .08, -.26, -.44) * foot * claw_size) * m], foot * .12 * claw_size ** .5, claw, sides=6)
            s.refine((pad - V(0, 0, foot * .5)) * m, foot * 1.7, 1)
    # Tail.
    at, parent = rear + V(0, hips * .52 + (chest - hips) * .5, hips * .20), "root"
    s.tail = [at]
    for i in range(4):
        s.bone(f"tail_{i + 1}", at, parent); parent = f"tail_{i + 1}"
        step = V(0, np.sin(tail_up[i]), np.cos(tail_up[i])) * tail / 4
        r = lambda t: np.interp(t, (0, .55, 1), tail_r)
        s.limb(parent, at, at + step, r(i / 4), r((i + 1) / 4), tail_color, tail_fur * (.6 if i == 0 else 1), max(tail_r) * .8)
        at = at + step
        s.tail.append(at)
    s.skull, s.R, s.front, s.rear, s.H, s.L, s.chest, s.muzzle, s.snout_r, s.d, s.c = skull, R, front, rear, H, L, chest, m1, snout_r, d, c
    s.detail, s.waist, s.hips = detail, waist, hips
    return s


def ball_mask(at, r0, r1):
    return lambda p, n: smooth(r1, r0, np.linalg.norm(p - at, axis=1))


def ruff(s, reach=1.0):
    """1 on the neck and shoulders, fading into the back and the face."""
    a, b = s.skull + V(0, 0, s.R * .45), s.front + V(0, s.chest * .1, s.chest * .55)
    axis = b - a

    def where(p, n):
        h = np.clip(((p - a) @ axis) / (axis @ axis), 0, 1)
        d = np.linalg.norm(p - a - h[:, None] * axis, axis=1)
        return smooth(s.chest * 1.5 * reach, s.chest * .7 * reach, d) * smooth(s.skull[2] - s.R * .25, s.skull[2] + s.R * .15, p[:, 2])
    return where


def antlers(s, size, color, tip, spread=.75, material="horn", bone="head"):
    root = s.skull + V(s.head_r * .42, s.head_r * .78, s.head_r * .1)
    a, b, c = root + V(spread * .45, .55, .20) * size, root + V(spread, 1.05, .05) * size, root + V(spread * .85, 1.6, -.25) * size
    s.horn(bone, [root - V(0, .03, 0), a, b, c], size * .085, color, tip, material, True, rings=.02)
    # Tines start on the beam itself, so follow the same curve that horn() draws.
    knots = np.array([root - V(0, .03, 0), a, b, c])
    fit = np.polyfit(np.linspace(0, 1, 4), knots, 3)
    for at, d in ((.30, V(.05, .45, -.6)), (.55, V(.45, .40, .30)), (.76, V(-.30, .50, .10))):
        p = np.array([np.polyval(fit[:, i], at) for i in range(3)])
        s.horn(bone, [p, p + d * size * .32, p + d * size * .62 + V(0, .06, 0) * size], size * .055 * (1.1 - at * .5), color, tip, material, True)


def cindlet(_):
    s = beast("cindlet", 3, H=.335, L=.37, chest=.098, waist=.074, hips=.084, neck=.085, neck_up=.95, neck_r=.066, head=.092, snout=.052, snout_r=.029, leg=.027, foot=.030,
              coat="87532f", face="8f5a35", legs="1c1412", tail=.42, tail_r=(.026, .060, .030), tail_up=(.35, .15, .25, .5), tail_color="86502c",
              eye=.255, iris="e08a1e", pupil=.62, eye_at=(.48, .10, -.66), look=(.60, .04, -.80), fur=.62, face_fur=.20, leg_fur=.16, tail_fur=1.0, slant=.20,
              ear=(.150, .056, (.34, 1, .10), .55, "2a1a14", "c9a184"))
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 16)
        color = ticked(color, p, rng, 14)
        body = p[:, 2] > s.skull[2] + R * .5
        color = mix(color, "4a2012", smooth(.45, 1.0, n[:, 1] + .2 * noise) * body * .75)
        cream = "d9c4a4"
        color = mix(color, cream, smooth(-.35, -.80, n[:, 1] + .15 * noise) * (p[:, 1] > s.H * .55) * .9)
        q = (p - s.skull) / R
        cheeks = smooth(-.02, -.22, q[:, 1] + .30 * smooth(.5, 0, np.abs(q[:, 0])) + .05 * noise) * smooth(.75, .30, q[:, 2])
        color = mix(color, cream, cheeks * .95)
        bib = smooth(.052, .026, np.abs(p[:, 0]) + .008 * noise) * smooth(.1, -.4, n[:, 2]) * (p[:, 1] > s.H * .7) * (p[:, 1] < s.skull[1] - R * .3)
        color = mix(color, cream, bib)
        color = mix(color, "120d0c", smooth(s.H * .62, s.H * .42, p[:, 1] + .012 * noise))  # Coal stockings.
        # Ember markings: a flame on the brow and three licks along each flank.
        brow = smooth(.16, .07, np.abs(q[:, 0]) + .16 * (q[:, 1] - .55) + .03 * noise) * smooth(.22, .40, q[:, 1]) * smooth(.98, .80, q[:, 1]) * smooth(.1, -.2, q[:, 2])
        flank = np.zeros(len(p))
        for i, z in enumerate((-.10, .02, .14)):
            line = p[:, 2] - (z * s.L * 2.2 + (p[:, 1] - s.H) * .55)
            flank = np.maximum(flank, smooth(.0065, .0025, np.abs(line) + .0018 * noise) * smooth(-.35, .15, n[:, 1]) * smooth(.95, .72, n[:, 1]))
        ember = np.maximum(brow, flank * (p[:, 2] > s.front[2]) * smooth(s.H * .72, s.H * .85, p[:, 1]))
        color = mix(color, "e0641c", ember)
        s.glow[:] = np.maximum(s.glow, ember * .22)
        return color, fur
    mane = ruff(s, .95)
    top = lambda p, n: mane(p, n) * smooth(-.45, .35, n[:, 1] + .5 * n[:, 2])
    s.dress(1054, top, .115, 0.025, lift=.42, droop=.25, tint="2b1710", tip="d06a24", glow=.16, spread=.25)
    s.dress(510, lambda p, n: mane(p, n) * smooth(.3, -.4, n[:, 1]), .085, 0.022, lift=.35, droop=.4, spread=.25)
    s.dress(289, lambda p, n: ball_mask(c(.66, -.30, .10), .02, .055)(p, n) + ball_mask(c(-.66, -.30, .10), .02, .055)(p, n), .050, 0.014, lift=.35, droop=.2)
    root, end = s.tail[1], s.tail[4]
    s.dress(884, lambda p, n: smooth(root[2] - .02, root[2] + .05, p[:, 2]), .095, 0.022, lift=.38, droop=.10, spread=.2)
    s.dress(340, ball_mask(end, .05, .11), .135, 0.025, lift=.35, droop=-.25, tint="331a10", tip="f07c28", glow=.35, spread=.3)
    s.dress(68, ball_mask(c(0, .80, .1), .02, .05), .06, 0.012, lift=.7, droop=.3, tint="2a120c", tip="d06a24", glow=.12)
    return s.name, s.build(coat, s.detail)


def pyremane(_):
    s = beast("pyremane", 4, H=.93, L=.98, chest=.255, waist=.180, hips=.205, neck=.27, neck_up=1.05, neck_r=.155, head=.185, snout=.155, snout_r=.062, leg=.066, foot=.074,
              coat="5a3222", face="664030", legs="120e0d", tail=.98, tail_r=(.06, .135, .06), tail_up=(-.25, -.30, -.05, .3), tail_color="54301f",
              eye=.185, iris="ffb02a", pupil=.45, eye_at=(.50, .16, -.68), look=(.60, .02, -.80), slant=.34, open_=.50, brow=1.12, fur=.75, face_fur=.32, leg_fur=.32, tail_fur=1.0,
              cheek=.50, jaw=.70, claw_size=1.25, ear=(.245, .082, (.38, 1, .16), .5, "160f0d", "8a6a55"), detail=128)
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 6)
        color = ticked(color, p, rng, 6)
        color = mix(color, "1d100c", smooth(.35, .95, n[:, 1] + .25 * noise) * (p[:, 2] > s.skull[2] + R * .4) * .85)
        color = mix(color, "b89a76", smooth(-.45, -.85, n[:, 1] + .15 * noise) * (p[:, 1] > s.H * .6) * .7)
        q = (p - s.skull) / R
        color = mix(color, "c2a27c", smooth(-.10, -.32, q[:, 1] + .30 * smooth(.5, 0, np.abs(q[:, 0])) + .06 * noise) * smooth(.6, .2, q[:, 2]) * .85)
        color = mix(color, "17100e", smooth(.20, .05, np.abs(np.abs(q[:, 0]) - .30) + .06 * noise) * smooth(-.6, -.9, q[:, 2]) * smooth(-.35, -.1, q[:, 1]) * .7)
        color = mix(color, "0e0b0a", smooth(s.H * .70, s.H * .40, p[:, 1] + .04 * noise))
        # Cooling-lava cracks climb the legs and shoulders.
        a, b = fbm(p, rng, 5.5), fbm(p, rng, 9)
        crack = smooth(.10, .02, np.abs(a + .25 * b)) * smooth(s.H * 1.02, s.H * .62, p[:, 1]) * smooth(.08, .2, p[:, 1])
        brow = smooth(.13, .05, np.abs(q[:, 0]) + .14 * (q[:, 1] - .55)) * smooth(.22, .40, q[:, 1]) * smooth(1.0, .80, q[:, 1]) * smooth(.1, -.2, q[:, 2])
        ember = np.maximum(crack, brow)
        color = mix(color, "e05c18", ember)
        s.glow[:] = np.maximum(s.glow, ember * .30)
        return color, fur * (1 - .7 * crack)
    mane = ruff(s, 1.05)
    s.dress(1700, lambda p, n: mane(p, n) * smooth(-.6, .1, n[:, 1] + .5 * n[:, 2]), .36, 0.065, lift=.50, droop=.35, tint="1a100c", tip="d0601e", glow=.18, spread=.25, segments=5)
    s.dress(816, lambda p, n: mane(p, n) * smooth(.2, -.4, n[:, 1]), .27, 0.056, lift=.35, droop=.5, tint="2a130c", tip="8a3c1c", spread=.25)
    s.dress(442, lambda p, n: ball_mask(c(.62, -.34, .12), .05, .13)(p, n) + ball_mask(c(-.62, -.34, .12), .05, .13)(p, n), .13, 0.031, lift=.35, droop=.3)
    s.dress(408, lambda p, n: smooth(.12, .04, np.abs(p[:, 0])) * smooth(.4, .8, n[:, 1]) * smooth(s.front[2], s.front[2] + .2, p[:, 2]) * (p[:, 1] < s.H + s.chest * 1.4), .17, 0.037, lift=.6, droop=.2, tint="140a08", tip="b8501c", glow=.12)
    s.dress(1054, lambda p, n: smooth(s.tail[0][2], s.tail[1][2], p[:, 2]), .25, 0.053, lift=.38, droop=.25, tint="2a130c", tip="7a3318", spread=.2)
    s.dress(476, ball_mask(s.tail[4], .12, .30), .34, 0.062, lift=.35, droop=-.15, tint="24110b", tip="f07a26", glow=.40, spread=.3)
    fangs(s, .034, "e9dfcb")
    return s.name, s.build(coat, s.detail)


def fangs(s, size, color, at=(.62, -.55, -.30)):
    p = s.muzzle + V(*at) * s.snout_r
    s.horn("head", [p + V(0, size * .3, 0), p + V(size * .05, -size * .4, -size * .08), p + V(0, -size, -size * .02)], size * .20, color, mirror=True, sides=7)


def mossling(_):
    s = beast("mossling", 5, H=.255, L=.30, chest=.150, waist=.158, hips=.146, neck=.02, neck_up=.55, neck_r=.110, head=.122, snout=.030, snout_r=.046, leg=.044, foot=.044,
              coat="4b5a26", face="7b6a48", legs="4a3a28", tail=.13, tail_r=(.04, .045, .02), tail_up=(.5, .5, .4, .3), tail_color="55682c",
              eye=.215, iris="5a3a18", eye_at=(.50, .06, -.70), look=(.60, .05, -.80), slant=-.06, open_=.70, fur=.42, face_fur=.16, leg_fur=.10, tail_fur=.5, wide=1.06, cheek=.56, nose="2a1c14", nose_size=1.1, claw="6a5a44", claw_size=.8,
              detail=78)
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 13)
        color = ticked(color, p, rng, 12, .16)
        q = (p - s.skull) / R
        color = mix(color, "a08c62", smooth(-.15, -.7, n[:, 1] + .2 * noise) * .8)
        moss = smooth(-.05, .5, n[:, 1] + .35 * noise) * smooth(-.75, -.2, q[:, 2] + .3 * q[:, 1])
        color = mix(color, "3f5a1c", moss * .9)
        color = mix(color, "8ba046", smooth(.7, 1.3, fbm(p, rng, 24)) * moss * .8)
        return color, fur * (.35 + .9 * moss)
    legs = lambda p, n: smooth(s.H * .66, s.H * .52, p[:, 1] + .02 * np.sin(p[:, 0] * 90)) * (p[:, 1] > .012)
    brow = lambda p, n: ball_mask(c(0, .62, -.52), .040, .072)(p, n)
    s.grow("bark", lambda p, n: np.maximum(legs(p, n), brow(p, n)), .0045, .030, "6b5438", tilt=.12, gap=.10)
    for side in (1, -1):
        for z in (-.33, .30):
            s.refine(V(side * s.chest * .62, s.H * .3, z * s.L), s.H * .42, 1)
    back = lambda p, n: smooth(.15, .75, n[:, 1]) * smooth(s.skull[2] + R * .1, s.skull[2] + R * .7, p[:, 2]) * (p[:, 1] > s.H)
    crown = lambda p, n: smooth(.35, .85, n[:, 1]) * ball_mask(c(0, .75, .25), .06, .13)(p, n)
    s.dress(420, lambda p, n: np.maximum(back(p, n), crown(p, n)), .050, .042, lift=.9, droop=.2, kind="frond", tint="4c5a2c", cells=(3,), roll=.8, sway=.3)
    s.dress(200, lambda p, n: (p[:, 1] > s.H) * smooth(.0, .5, n[:, 1]) * smooth(.9, .4, n[:, 1]) * smooth(s.skull[2] + R * .4, s.skull[2] + R, p[:, 2]), .055, .044, lift=.5, droop=.5, kind="frond", tint="4c5a2c", cells=(3,), roll=.8, sway=.3)
    s.dress(26, lambda p, n: back(p, n) * smooth(.10, .04, np.abs(p[:, 0])), .165, .052, lift=1.1, droop=.75, kind="frond", tint="5a6c34", cells=(0, 1, 2), roll=.3, segments=6)
    s.dress(9, crown, .115, .036, lift=1.4, droop=.5, kind="frond", tint="5a6c34", cells=(0, 1, 2), roll=.3, segments=6)
    base = c(.62, .50, .16)
    s.bone("ear_l", base, "head"); s.bone("ear_r", base * V(-1, 1, 1), "head")
    for side, n in ((1, "l"), (-1, "r")):  # Ears are leaves.
        m = V(side, 1, 1)
        s.card(f"ear_{n}", (base - V(.03, .01, 0)) * m, (base + V(.150, .035, .045)) * m, .092, .022, V(0, 1, -.35), "4c6b22", "8ea844", "leaf", 0, fold=.012, segments=8)
        s.card(f"ear_{n}", (base - V(.02, .0, -.01)) * m, (base + V(.085, .085, .055)) * m, .056, .016, V(0, 1, -.35), "587a28", "9fb84e", "leaf", 0, fold=.008, segments=8)
    for x, z, k in ((.055, .02, 1.0), (.082, .052, .7), (-.060, .10, .85)):  # Small toadstools.
        y = s.H + s.chest * 1.04 - abs(x) * .55
        s.horn("spine", [V(x, y - .03, z), V(x * 1.05, y + .012 * k, z), V(x * 1.1, y + .034 * k, z)], .0065 * k, "d8cbb0", blunt=.9, material="wet")
        s.horn("spine", [V(x * 1.1, y + .026 * k, z), V(x * 1.1, y + .036 * k, z), V(x * 1.1, y + .050 * k, z)], .021 * k, "9a4a2a", "c07a48", material="wet", sides=14)
    return s.name, s.build(coat, s.detail)


def bramblehart(_):
    s = beast("bramblehart", 6, H=1.10, L=.98, chest=.235, waist=.185, hips=.205, neck=.42, neck_up=1.7, neck_r=.105, head=.135, snout=.180, snout_r=.056, leg=.058, foot=.050,
              coat="5e4a2c", face="6a5434", legs="2a2118", tail=.20, tail_r=(.045, .05, .02), tail_up=(-.4, -.7, -.9, -1), eye=.20, iris="3a2410", eye_at=(.62, .14, -.50), look=(.95, .04, -.35),
              slant=.05, fur=.42, face_fur=.16, leg_fur=.12, tail_fur=.7, jaw=.62, cheek=.36, hoof=True, claw="1a1511", upright=1.5,
              ear=(.200, .056, (1, .42, .22), .7, "4c3c24", "a8946c"), detail=124)

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 5)
        color = ticked(color, p, rng, 6)
        body = p[:, 1] > s.H * .62
        color = mix(color, "2e2a14", smooth(.3, .9, n[:, 1] + .2 * noise) * body * .8)
        color = mix(color, "a58f66", smooth(-.4, -.85, n[:, 1] + .15 * noise) * body * .85)
        color = mix(color, "9d8a5c", smooth(.95, 1.25, fbm(p, rng, 9)) * smooth(-.4, .3, n[:, 1]) * body * .7)
        q = (p - s.skull) / s.R
        color = mix(color, "b7a27a", smooth(-.25, -.5, q[:, 1]) * smooth(.4, .1, q[:, 2]) * .7)
        return color, fur
    mane = ruff(s, 1.0)
    top = lambda p, n: mane(p, n) * smooth(-.3, .4, n[:, 1] + .7 * n[:, 2])
    s.dress(1054, top, .17, 0.046, lift=.5, droop=.5, tint="2f2a16", tip="6d6a34", spread=.25)
    s.dress(714, lambda p, n: mane(p, n) * smooth(.1, -.5, n[:, 1] + .3 * n[:, 2]), .20, 0.046, lift=.25, droop=.8, tint="4a3a22", tip="8a7a52")
    moss = lambda p, n: smooth(.55, .9, n[:, 1]) * smooth(s.front[2] - .05, s.front[2] + .15, p[:, 2]) * (p[:, 1] > s.H)
    s.dress(520, moss, .085, .075, lift=.9, droop=.25, kind="frond", tint="4c5a2c", cells=(3,), roll=.8, sway=.3)
    s.dress(60, lambda p, n: np.maximum(moss(p, n), top(p, n)), .26, .075, lift=.8, droop=.7, kind="frond", tint="5a6c34", cells=(0, 1, 2), roll=.3, segments=6)
    s.dress(102, ball_mask(s.tail[4], .05, .16), .16, 0.031, lift=.3, droop=.4)
    s.head_r = s.R
    antlers(s, .60, "4a3a24", "8a7a50")
    root = s.skull + V(s.R * .42, s.R * .78, s.R * .1)
    for i in range(46):  # New leaves and hanging moss along the beams.
        side = s.rng.choice([-1, 1])
        t = s.rng.uniform(.15, .95)
        at = root + V(.45 * np.sin(t * 1.9) + .06, .25 + .75 * t, .14 * np.sin(t * 3) - .06) * .60 * V(1, 1, 1) + s.rng.normal(0, .025, 3)
        end = at + V(s.rng.normal(0, .5), s.rng.uniform(-.9, .6), s.rng.normal(0, .5)) * .085
        s.card("head", at * V(side, 1, 1), end * V(side, 1, 1), .055, .010, unit(V(s.rng.normal(), 1, s.rng.normal())), "4c6b22", "93ad48", "leaf", 0, fold=.006)
    return s.name, s.build(coat, s.detail)


def webbed(s, foot, H, L, out, color, tip):
    """Skin stretched between the toes."""
    for bone, z in (("front", -L * .385), ("back", L * .30 + H * .19)):
        for side, n in ((1, "l"), (-1, "r")):
            k = np.linspace(-1, 1, 9)
            root = np.stack([side * (out + k * foot * .30), np.full(9, foot * .42), np.full(9, z - foot * .40)], 1)
            edge = np.stack([side * (out + k * foot * 1.02), np.full(9, foot * .16), z - foot * (1.62 - .50 * k * k - .16 * np.cos(k * np.pi * 4))], 1)
            s.membrane([f"{bone}_{n}_foot"] * 9, root, edge, color, tip)


def rillet(_):
    s = beast("rillet", 7, H=.205, L=.44, chest=.098, waist=.094, hips=.086, neck=.045, neck_up=.60, neck_r=.080, head=.100, snout=.022, snout_r=.046, leg=.031, foot=.040,
              coat="3a5a5c", face="456668", legs="2c4548", tail=.52, tail_r=(.058, .034, .010), tail_up=(-.10, -.05, .10, .25), eye=.235, iris="16343c", eye_at=(.62, .22, -.52), look=(.86, .16, -.48),
              slant=0, open_=.74, lid="1c3a42", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose=None, cheek=.50, jaw=.74, wide=1.06, claw=None, material="wet", detail=120)
    R, c = s.R, s.c

    def skin(p, n, color, fur, rng):
        noise = fbm(p, rng, 14)
        color = ticked(color, p, rng, 13, .12)
        color = mix(color, "123039", smooth(.2, .9, n[:, 1] + .25 * noise) * .8)
        color = mix(color, "c9d3bf", smooth(-.05, -.6, n[:, 1] + .12 * noise) * .95)
        # Lit dots along the lateral line, like a deep-water fish.
        line = np.abs(p[:, 1] - (s.H + .022 + .012 * np.sin(p[:, 2] * 14)))
        dots = smooth(.0068, .0034, np.hypot(line, ((p[:, 2] + 1) % .036) - .018)) * (np.abs(n[:, 0]) > .5) * (p[:, 2] > s.front[2] - .02)
        color = mix(color, "14282e", smooth(.75, 1.1, fbm(p, rng, 20)) * smooth(-.1, .4, n[:, 1]) * .55)
        color = mix(color, "7fe8e0", dots)
        s.glow[:] = np.maximum(s.glow, dots * .5)
        return color, fur
    for side, n in ((1, "l"), (-1, "r")):  # Feathery outer gills.
        m = V(side, 1, 1)
        for i, (y, z, up) in enumerate(((.42, .42, .62), (.08, .52, .20), (-.24, .46, -.18))):
            a = c(.66, y, z)
            d = unit(V(.72, up, .62))
            tip = a + d * R * (1.15 - .12 * i)
            parent = s.bone(f"ear_{n}", a * m, "head") if i == 0 else f"ear_{n}"
            s.horn(parent, [(a - d * R * .2) * m, (a + d * R * .55 + V(0, .012, 0)) * m, tip * m], R * .085, "3a6a72", "a85c62", material="wet", sides=8)
            for k in range(26):
                t = .16 + .84 * k / 25
                at = a + (tip - a) * t + V(0, .012 * np.sin(t * np.pi), 0)
                for s2 in (1, -1):
                    out = unit(np.cross(d, V(0, 0, 1)) * s2 + d * .55 + V(0, -.12, .2))
                    s.card(parent, at * m, (at + out * R * .34 * np.sin(t * 2.4 + .5)) * m, R * .13, .004, V(0, .3, 1) * m, "93484f", "d88a86", "hair", k % 4, segments=3)
    n = 15
    top = np.array([V(0, s.H + s.chest * (1.05 - .12 * smooth(0, .5, k)) - .004, k * s.L) for k in np.linspace(-.12, .50, n)])
    lift = .060 * np.sin(np.linspace(.15, 1, n) * np.pi) ** .7
    s.membrane(["spine" if v < s.L * .1 else "root" for v in top[:, 2]], top, top + np.stack([lift * 0, lift, lift * .7], 1), "2c6874", "8fd8d2")
    spine = np.concatenate([np.linspace(s.tail[i], s.tail[i + 1], 5)[:-1] for i in range(4)] + [s.tail[4][None]])
    names = [f"tail_{min(i // 4 + 1, 4)}" for i in range(17)]
    t = np.linspace(0, 1, 17)
    high = .085 * np.sin(np.clip(t * .92 + .06, 0, 1) * np.pi) ** .6
    r = np.interp(t, (0, .55, 1), (.050, .030, .004))
    s.membrane(names, spine + np.stack([t * 0, r, t * 0], 1), spine + np.stack([t * 0, r + high, .05 * t], 1), "2c6874", "8fd8d2")
    s.membrane(names, spine - np.stack([t * 0, r, t * 0], 1), spine + np.stack([t * 0, -r - high * .7, .05 * t], 1), "2c6874", "8fd8d2")
    webbed(s, .040, s.H, s.L, s.chest * .60 * 1.06 * 1.02, "2c5a64", "6fb0b2")
    return s.name, s.build(skin, s.detail)


def torrusk(_):
    s = beast("torrusk", 8, H=.66, L=1.22, chest=.345, waist=.350, hips=.290, neck=.12, neck_up=.55, neck_r=.265, head=.235, snout=.090, snout_r=.118, leg=.098, foot=.118,
              coat="28505c", face="2f5c68", legs="1d3c46", tail=1.05, tail_r=(.20, .12, .035), tail_up=(-.25, -.20, -.02, .15), eye=.135, iris="d8a83a", pupil=.5, eye_at=(.62, .30, -.60), look=(.84, .10, -.52),
              slant=.22, open_=.52, brow=1.15, lid="16303a", fur=0, face_fur=0, leg_fur=0, tail_fur=0, nose="1a3038", nose_size=.8, cheek=.52, jaw=.86, claw="c9bda0", claw_size=1.1, material="wet", detail=130)

    def skin(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        color = ticked(color, p, rng, 5, .14)
        color = mix(color, "0f262e", smooth(.1, .8, n[:, 1] + .3 * noise) * .85)
        color = mix(color, "a9b7a6", smooth(-.25, -.75, n[:, 1] + .12 * noise) * .9)
        band = smooth(.35, .75, np.sin(p[:, 2] * 13 + noise * 1.4)) * smooth(-.2, .4, n[:, 1])
        color = mix(color, "10272f", band * .65)
        line = np.abs(p[:, 1] - (s.H + .10 + .04 * np.sin(p[:, 2] * 5)))
        dots = smooth(.020, .010, np.hypot(line, ((p[:, 2] + 2) % .105) - .052)) * (np.abs(n[:, 0]) > .5) * (p[:, 2] > s.front[2] - .05)
        color = mix(color, "6fe0dc", dots)
        s.glow[:] = np.maximum(s.glow, dots * .45)
        return color, fur
    root = s.muzzle + V(.085, -.050, .01)
    s.horn("head", [root + V(0, .05, .02), root + V(.045, -.10, -.05), root + V(.050, -.21, -.13), root + V(.015, -.26, -.25)], .032, "cbbf9f", "f4ecd8", mirror=True, rings=.015)
    n = 19
    top = np.array([V(0, s.H + s.chest * (1.06 - .10 * smooth(0, .5, k)) - .01, k * s.L) for k in np.linspace(-.30, .52, n)])
    lift = .24 * np.sin(np.linspace(.12, 1, n) * np.pi) ** .7
    s.membrane(["spine" if v < s.L * .1 else "root" for v in top[:, 2]], top, top + np.stack([lift * 0, lift, lift * .75], 1), "1d4a56", "6fc4c4")
    spine = np.concatenate([np.linspace(s.tail[i], s.tail[i + 1], 5)[:-1] for i in range(4)] + [s.tail[4][None]])
    t = np.linspace(0, 1, 17)
    names = [f"tail_{min(i // 4 + 1, 4)}" for i in range(17)]
    r, high = np.interp(t, (0, .55, 1), (.18, .10, .01)), .22 * np.sin(np.clip(t * .92 + .06, 0, 1) * np.pi) ** .6
    s.membrane(names, spine + np.stack([t * 0, r, t * 0], 1), spine + np.stack([t * 0, r + high, .12 * t], 1), "1d4a56", "6fc4c4")
    for side, nm in ((1, "l"), (-1, "r")):  # A frill that fans from the jaw.
        a = np.linspace(-.9, 1.0, 11)
        base = np.stack([side * np.full(11, s.R * .86), s.skull[1] + a * s.R * .62, s.skull[2] + s.R * (.30 + .18 * np.abs(a))], 1)
        edge = base + np.stack([side * (.13 - .03 * a ** 2), a * .10, .17 - .05 * a ** 2 + .02 * (np.arange(11) % 2)], 1)
        s.bone(f"ear_{nm}", base[5], "head")
        s.membrane([f"ear_{nm}"] * 11, base, edge, "235662", "c98a5a")
    webbed(s, .118, s.H, s.L, s.chest * .60 * 1.02, "1d3c46", "5a9a9c")
    return s.name, s.build(skin, s.detail)


def pebblit(_):
    s = beast("pebblit", 9, H=.205, L=.34, chest=.128, waist=.134, hips=.122, neck=.01, neck_up=.35, neck_r=.080, head=.088, snout=.058, snout_r=.031, leg=.040, foot=.038,
              coat="6e6052", face="7f705e", legs="5b4f44", tail=.24, tail_r=(.055, .036, .012), tail_up=(-.35, -.3, -.1, .1), eye=.215, iris="3a2414", eye_at=(.54, .14, -.60), look=(.80, .08, -.60),
              fur=.10, face_fur=.10, leg_fur=.08, tail_fur=.05, nose="2a201b", nose_size=1.25, claw="8a7c68", claw_size=1.8, cheek=.42, detail=92,
              ear=(.055, .030, (.55, 1, .2), .6, "5c5046", "a58c78", dict(blunt=1.0)))
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 14)
        color = ticked(color, p, rng, 14, .14)
        color = mix(color, "a8957a", smooth(-.1, -.7, n[:, 1] + .2 * noise) * .8)
        return color, fur
    shell = lambda p, n: smooth(.02, .20, n[:, 1] + .10 * np.sin(p[:, 2] * 40) - .02) * smooth(s.skull[2] + R * .55, s.skull[2] + R * .85, p[:, 2]) * (p[:, 1] > s.H * .85)
    tail = lambda p, n: smooth(s.rear[2] + .06, s.rear[2] + .09, p[:, 2]) * smooth(-.35, -.1, n[:, 1])
    helmet = lambda p, n: smooth(.35, .60, n[:, 1]) * ball_mask(c(0, .62, -.02), .052, .080)(p, n)
    s.grow("stone", lambda p, n: np.maximum(np.maximum(shell(p, n), tail(p, n)), helmet(p, n)), .012, .064, "7d776c", tilt=.09, gap=.07, vary=.35)
    s.refine(V(0, s.H + s.chest * .6, s.L * .05), s.L * .62, 1); s.refine(s.tail[2], .17, 1); s.refine(c(0, .6, 0), R, 1)
    return s.name, s.build(coat, s.detail)


def cragback(_):
    s = beast("cragback", 10, H=.74, L=1.22, chest=.415, waist=.425, hips=.385, neck=.05, neck_up=.15, neck_r=.27, head=.245, snout=.200, snout_r=.112, leg=.132, foot=.138,
              coat="574c41", face="655848", legs="463d35", tail=.72, tail_r=(.17, .10, .035), tail_up=(-.5, -.45, -.25, 0), eye=.115, iris="d8862a", eye_at=(.66, .20, -.52), look=(.92, .08, -.40),
              slant=.25, open_=.50, brow=1.1, fur=.06, face_fur=.05, leg_fur=.04, tail_fur=0, nose="241d19", cheek=.44, jaw=.80, claw="2f2a26", claw_size=1.3, toes=3, material="hide", detail=92,
              ear=(.13, .055, (.7, 1, .3), .6, "40382f", "8c7462", dict(blunt=.6)))
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 3)
        color = ticked(color, p, rng, 4, .16)
        color = mix(color, "8f7e68", smooth(-.2, -.8, n[:, 1] + .2 * noise) * .7)
        color = mix(color, "3c4a22", smooth(.6, 1.2, noise) * smooth(0, .6, n[:, 1]) * .5)
        return color, fur
    shell = lambda p, n: smooth(-.05, .18, n[:, 1] + .10 * np.sin(p[:, 2] * 11)) * smooth(s.skull[2] + R * .75, s.skull[2] + R * 1.05, p[:, 2]) * (p[:, 1] > s.H * .80)
    tail = lambda p, n: smooth(s.rear[2] + .16, s.rear[2] + .24, p[:, 2]) * smooth(-.35, -.1, n[:, 1])
    helmet = lambda p, n: smooth(.25, .5, n[:, 1]) * ball_mask(c(0, .55, -.25), .17, .26)(p, n)
    s.grow("stone", lambda p, n: np.maximum(np.maximum(shell(p, n), tail(p, n)), helmet(p, n)), .050, .165, "6e6a62", tilt=.16, gap=.09, vary=.35)
    s.refine(V(0, s.H + s.chest * .6, s.L * .05), s.L * .62, 1); s.refine(s.tail[2], .4, 1); s.refine(c(0, .6, -.2), R * 1.2, 1)
    root = s.muzzle + V(0, s.snout_r * .75, s.snout_r * .3)
    s.horn("head", [root - V(0, .05, 0), root + V(0, .15, -.09), root + V(0, .38, -.08)], .078, "3a3632", "8d857a", rings=.03, sides=12)
    root = s.muzzle + V(0, s.snout_r * 1.0, s.snout_r * 2.1)
    s.horn("head", [root - V(0, .05, 0), root + V(0, .08, -.03), root + V(0, .17, -.02)], .060, "3a3632", "8d857a", rings=.03, sides=12)
    return s.name, s.build(coat, s.detail)


def frostuft(_):
    s = beast("frostuft", 11, H=.300, L=.31, chest=.118, waist=.112, hips=.126, neck=.035, neck_up=1.0, neck_r=.088, head=.104, snout=.030, snout_r=.034, leg=.034, foot=.042,
              coat="b4c2d0", face="ccd8e2", legs="8b9cae", tail=.20, tail_r=(.04, .068, .045), tail_up=(.9, .9, .8, .7), tail_color="dbe4ec", eye=.225, iris="2f72b8", eye_at=(.56, .10, -.60), look=(.84, .06, -.54),
              slant=.04, open_=.70, lid="232a34", fur=.90, face_fur=.34, leg_fur=.45, tail_fur=1.0, nose="4a4048", nose_size=.85, claw="4a5058", cheek=.52,
              ear=(.215, .044, (.30, 1, .22), .75, "9fb0c2", "b99a9e", dict(edge="e8f2fa", blunt=.5)), detail=92)
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 13)
        color = ticked(color, p, rng, 13, .08)
        color = mix(color, "6f8296", smooth(.35, .95, n[:, 1] + .25 * noise) * (p[:, 2] > s.skull[2] + R * .4) * .75)
        color = mix(color, "eef3f6", smooth(-.1, -.6, n[:, 1] + .2 * noise) * .9)
        q = (p - s.skull) / R
        color = mix(color, "f0f4f7", smooth(-.02, -.22, q[:, 1]) * smooth(.6, .2, q[:, 2]) * .9)
        return color, fur
    mane = ruff(s, .95)
    s.dress(1054, mane, .080, 0.021, lift=.45, droop=.3, tip="f4faff", spread=.3)
    s.dress(884, lambda p, n: smooth(s.front[2], s.front[2] + .08, p[:, 2]) * smooth(-.6, .1, n[:, 1]) * (p[:, 1] > s.H * .8), .070, 0.020, lift=.35, droop=.3, tip="eaf4fc", spread=.25)
    s.dress(510, lambda p, n: smooth(s.tail[0][2], s.tail[1][2], p[:, 2]) * (p[:, 1] > s.H), .075, 0.020, lift=.6, droop=0, tip="ffffff", spread=.3)
    for i in range(34):  # Ice grows through the coat along the spine and shoulders.
        t = s.rng.random()
        x = s.rng.normal(0, .034)
        at = V(x, s.H + s.chest * (1.02 - (x / s.chest) ** 2 * .9) - .012, -s.L * .36 + t * s.L * .72)
        k = s.rng.uniform(.5, 1.0) * (1 - .45 * abs(t - .35))
        s.crystal("spine" if t < .5 else "root", at, V(x * 9, 1, .35 + s.rng.normal(0, .22)), .115 * k, .0125 * k + .003, "7fb2d8", "eef9ff", .22)
    for side, n in ((1, "l"), (-1, "r")):
        for i in range(5):
            at = c(.50, .58, .10) * V(side, 1, 1)
            s.crystal("head", at + V(s.rng.normal(0, .012), 0, .02 + s.rng.normal(0, .010)), V(side * .3 + s.rng.normal(0, .2), 1, .5), s.rng.uniform(.03, .055), .0065, "7fb2d8", "eef9ff", .22)
    return s.name, s.build(coat, s.detail)


def rimehorn(_):
    s = beast("rimehorn", 12, H=.94, L=1.06, chest=.335, waist=.305, hips=.290, neck=.12, neck_up=.42, neck_r=.200, head=.190, snout=.150, snout_r=.088, leg=.090, foot=.090,
              coat="7f90a0", face="5f6c7a", legs="3c4650", tail=.34, tail_r=(.07, .07, .03), tail_up=(-.8, -1.0, -1.1, -1.2), eye=.150, iris="4aa0e8", eye_at=(.66, .18, -.48), look=(.94, .02, -.34), slant=.20, open_=.55, brow=1.1,
              fur=1.0, face_fur=.38, leg_fur=.8, tail_fur=1.0, nose="262a30", cheek=.42, jaw=.72, hoof=True, claw="23262b", upright=1.35, ear=(.155, .050, (1, .10, .25), .7, "6d7c8b", "a58f92"), detail=104)
    R, c = s.R, s.c

    def coat(p, n, color, fur, rng):
        noise = fbm(p, rng, 4)
        color = ticked(color, p, rng, 5, .10)
        color = mix(color, "4d5c6c", smooth(.0, -.7, n[:, 1] + .2 * noise) * .7)
        color = mix(color, "dfe9f0", smooth(.25, .85, n[:, 1] + .3 * noise) * .85)
        return color, fur
    side = lambda p, n: smooth(.75, .1, np.abs(n[:, 1])) * (p[:, 1] > s.H * .62) * (p[:, 2] > s.front[2] - .1)
    s.dress(1530, side, .30, 0.059, lift=.18, droop=.9, tint="5f7080", tip="c4d3de", spread=.15, segments=5)
    s.dress(884, lambda p, n: smooth(.2, -.4, n[:, 1]) * (p[:, 1] > s.H * .55) * (p[:, 1] < s.H * 1.05), .28, 0.056, lift=.15, droop=1.0, tint="4a5866", tip="a9bccb", segments=5)
    s.dress(1156, ruff(s, 1.1), .24, 0.053, lift=.45, droop=.5, tint="7f90a0", tip="f2f8fc", spread=.3)
    s.dress(187, ball_mask(c(0, -.75, -.45), .06, .15), .22, 0.037, lift=.1, droop=1.0, tint="5f7080", tip="e8f2f8", segments=5)
    root = c(.52, .58, .06)
    s.horn("head", [root - V(.05, .05, 0), root + V(.22, .10, .10), root + V(.40, -.04, .04), root + V(.42, -.18, -.22)], .078, "39444f", "cfe6f4", mirror=True, rings=.045, sides=14)
    for i in range(44):
        t = s.rng.random()
        x = s.rng.normal(0, .10)
        at = V(x, s.H + s.chest * (1.06 - (x / s.chest) ** 2 * .8) - .03, -s.L * .42 + t * s.L * .80)
        k = s.rng.uniform(.45, 1.0) * (1.15 - .75 * t)
        s.crystal("spine" if t < .5 else "root", at, V(x * 3.5, 1, .45 + s.rng.normal(0, .22)), .34 * k, .036 * k + .006, "6fa6cf", "eaf7ff", .22)
    return s.name, s.build(coat, s.detail)


def bird(name, seed, H, body, neck, head, beak, span, leg, tail, main, belly, dark, accent, tip, iris, crest, eye, feather, hook=.35, extra=None, detail=118,
         eye_at=(.60, .16, -.46), look=(.88, .05, -.46), open_=.66, slant=.10, masked=True):
    """A bird, sculpted with its wings held out. BodyAnimator folds them. `extra(s, core, skull)`
    adds what one species has of its own."""
    s = Sculpt(name, seed)
    core = V(0, H, 0)
    chest = core + V(0, body * .30, -body * .62)
    skull = chest + V(0, neck + body * .25, -neck * .45)
    s.bone("root", core); s.bone("spine", core + V(0, .1 * body, -body * .3), "root")
    s.bone("neck", chest, "spine"); s.bone("head", skull - V(0, head * .4, -head * .2), "neck")
    s.limb("root", core + V(0, body * .10, body * .95), core, body * .30, body * .74, main, 0, body * .5, comb=(0, -.1, 1))
    s.limb("spine", core, chest, body * .78, body * .66, main, 0, body * .5, comb=(0, -.35, 1))
    s.limb("neck", chest, skull, body * .56, head * .78, main, 0, body * .45, comb=(0, -1, .5))
    s.ball("head", skull, head * .92, main, 0, head * .3, (.90, .92, 1.08), comb=(0, -.2, 1))
    s.limb("head", skull + V(head * .30, head * .42, -head * .72), skull + V(head * .74, head * .34, -head * .28), head * .13, head * .10, main, 0, head * .16, mirror=True, comb=(0, 0, 1))
    b = skull + V(0, -head * .10, -head * .72)
    s.horn("head", [b + V(0, head * .06, head * .25), b + V(0, head * .10, -beak * .45), b + V(0, -beak * .02, -beak * .88), b + V(0, -beak * hook, -beak)], head * .40, "2b2622", "6a5a48", flat=.82, sides=14)
    s.bone("jaw", b + V(0, -head * .18, head * .3), "head")
    s.horn("jaw", [b + V(0, -head * .20, head * .25), b + V(0, -head * .26, -beak * .30), b + V(0, -beak * .16 - head * .10, -beak * .72)], head * .27, "3a322b", "6a5a48", flat=.6, sides=12)
    s.eye(skull + V(*eye_at) * head, eye, iris, look, 1.0, dark, open_, slant)
    s.refine(skull, head * 1.4, 1)
    # Wings: upper arm, forearm and hand, with quills on bones of their own so they can close like a fan.
    a, e, w = body * .50 * V(1, 0, 0) + core + V(0, body * .46, -body * .42), None, None
    e = a + V(.92, 0, .39) * span * .21; w = e + V(.93, 0, -.37) * span * .27; f = w + V(.99, 0, .12) * span * .17
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.bone(f"wing_{n}", a * m, "spine"); s.bone(f"wing_{n}_fore", e * m, f"wing_{n}"); s.bone(f"wing_{n}_hand", w * m, f"wing_{n}_fore")
        s.limb(f"wing_{n}", (a - V(body * .1, 0, 0)) * m, e * m, body * .24, body * .15, main, 0, body * .25, (1, .62, 1), comb=(side * .3, 0, 1))
        s.limb(f"wing_{n}_fore", e * m, w * m, body * .15, body * .11, main, 0, body * .12, (1, .62, 1), comb=(side * .2, 0, 1))
        s.limb(f"wing_{n}_hand", w * m, f * m, body * .11, body * .05, main, 0, body * .10, (1, .62, 1), comb=(side * .6, 0, 1))
        for i in range(10):  # Secondaries along the forearm.
            t = i / 9
            bone = f"wing_{n}_sec{1 if t < .5 else 2}"
            at = e + (w - e) * t
            if i in (0, 5):
                s.bone(bone, at * m, f"wing_{n}_fore")
            d = unit(V(.10 + .16 * t, 0, 1))
            size = span * (.34 + .04 * t)
            s.card(bone, (at - d * .02 * span) * m, (at + d * size) * m, span * .088, -span * .012, V(0, 1, 0), mixed(main, dark, .55), dark if i % 2 else mixed(dark, main, .25), "feather", 2, fold=span * .004)
            s.hard[-1]["pos"][:, 1] += -span * .0016 * i
            s.card(bone, (at - d * .02 * span) * m, (at + d * size * .52) * m, span * .080, span * .010, V(0, 1, 0), main, accent, "feather", 1, fold=span * .004)
            s.hard[-1]["pos"][:, 1] += span * (.010 - .0012 * i)
        for i in range(9):  # Primaries fan from the hand.
            t = i / 8
            bone = f"wing_{n}_pri{1 + min(i // 3, 2)}"
            at = w + (f - w) * t
            if i % 3 == 0:
                s.bone(bone, at * m, f"wing_{n}_hand")
            d = unit(V(.30 + 1.9 * t ** 1.3, 0, 1 - .42 * t))
            size = span * (.40 + .10 * np.sin(t * 2.4))
            s.card(bone, (at - d * .02 * span) * m, (at + d * size) * m, span * .072, -span * .014, V(0, 1, 0), mixed(main, dark, .5), dark, "feather", 2, fold=span * .004)
            s.hard[-1]["pos"][:, 1] += -span * .0016 * (10 + i)
            s.card(bone, (at - d * .02 * span) * m, (at + d * size * .42) * m, span * .066, span * .008, V(0, 1, 0), main, accent, "feather", 1, fold=span * .004)
            s.hard[-1]["pos"][:, 1] += span * (-.002 - .0012 * i)
        hip, knee = core + V(body * .40, -body * .30, body * .10), V(body * .46, H * .50, -body * .06)
        ankle, foot = V(body * .44, H * .27, body * .30), V(body * .44, leg * .9, body * .04)
        s.bone(f"back_{n}_upper", hip * m, "root"); s.bone(f"back_{n}_lower", knee * m, f"back_{n}_upper"); s.bone(f"back_{n}_foot", ankle * m, f"back_{n}_lower")
        s.limb(f"back_{n}_upper", hip * m, knee * m, body * .40, leg * 2.6, main, 0, body * .3, comb=(0, -1, .3))
        s.limb(f"back_{n}_lower", knee * m, ankle * m, leg * 2.0, leg * .95, main, 0, leg)
        s.limb(f"back_{n}_foot", ankle * m, foot * m, leg * .95, leg * .90, "5a4a34", 0, leg * .4)
        for k in (-.55, 0, .55, np.pi):
            d = V(np.sin(k), 0, -np.cos(k))
            size = leg * (5.6 if k < 3 else 3.4)
            mid, end = foot + d * size * .55 + V(0, leg * .25, 0), foot + d * size + V(0, -leg * .25, 0)
            s.limb(f"back_{n}_foot", foot * m, mid * m, leg * .78, leg * .60, "5a4a34", 0, leg * .3)
            s.limb(f"back_{n}_foot", mid * m, end * m, leg * .60, leg * .48, "5a4a34", 0, leg * .3)
            s.horn(f"back_{n}_foot", [end * m, (end + d * leg * 1.0 + V(0, leg * .2, 0)) * m, (end + d * leg * 1.8 - V(0, leg * .5, 0)) * m], leg * .42, "1e1a17", sides=7)
        s.refine(foot * m, leg * 7, 1)
    parent, at = "root", core + V(0, body * .12, body * 1.10)
    for i in range(3):
        s.bone(f"tail_{i + 1}", at, parent); parent = f"tail_{i + 1}"; at = at + V(0, .0, tail / 6)
    for i in range(11):
        k = (i - 5) / 5
        p = core + V(k * body * .20, body * .12 - abs(k) * .02 * body, body * .85)
        d = unit(V(k * .42, -.06, 1))
        s.card("tail_1", p, p + d * tail * (1 - .12 * abs(k)), tail * .19, tail * .015, V(0, 1, 0), mixed(main, dark, .4), dark if i % 2 else accent, "feather", 3, tip_bone="tail_3", fold=tail * .010, segments=8)
        s.hard[-1]["pos"][:, 1] -= abs(k) * tail * .03
    for i in range(crest):
        k = (i / max(crest - 1, 1)) - .5
        p = skull + V(k * head * .5, head * .74, -head * .20 + abs(k) * head * .3)
        s.card("head", p, p + V(k * head * .8, head * (1.25 - .3 * abs(k)), head * (1.5 + .3 * abs(k))), head * .34, head * .25, V(0, 1, -.6), mixed(main, accent, .5), tip, "feather", 3, fold=head * .04)

    if extra:
        extra(s, core, skull)

    def plumage(p, n, color, fur, rng):
        noise = fbm(p, rng, 3 / body)
        color = ticked(color, p, rng, 3 / body, .08)
        under = smooth(.05, -.55, n[:, 1] + .6 * n[:, 2] + .15 * noise) * (np.abs(p[:, 0]) < body * .9) * (p[:, 1] < skull[1] - head * .4)
        color = mix(color, belly, under * .95)
        color = mix(color, dark, smooth(.4, .95, n[:, 1] + .2 * noise) * .7 * (p[:, 1] < skull[1]))
        q = (p - skull) / head
        color = mix(color, belly, smooth(-.10, -.40, q[:, 1]) * (q[:, 1] > -1.2) * smooth(.3, -.1, q[:, 2]))
        color = mix(color, dark, smooth(.34, .16, np.abs(q[:, 1] - .12 - .10 * q[:, 2])) * smooth(-.2, .1, q[:, 2]) * (np.abs(q[:, 1]) < .8) * (np.abs(q[:, 0]) > .2) * .85 * masked)
        return color, fur * 0
    torso = lambda p, n: (np.abs(p[:, 0]) < body * .95) * (p[:, 1] > H * .47) * (np.linalg.norm(p - skull, axis=1) > head * .85)
    face = lambda p, n: (np.linalg.norm(p - skull, axis=1) < head * 1.35) * smooth(-head * .80, -head * .62, p[:, 2] - skull[2])
    eyes = lambda p, n: smooth(eye * 1.25, eye * 1.7, np.min([np.linalg.norm(p - at, axis=1) for at, _ in s.eyes], 0))
    arms = lambda p, n: (np.abs(p[:, 0]) >= body * .70) * (p[:, 1] > H)
    size = lambda v: feather * v
    s.dress(1250, torso, size(1.0), size(.72), lift=.16, droop=.05, kind="feather", cells=(0, 0, 1), roll=.10, segments=3, even=True, sway=.25)
    s.dress(620, lambda p, n: face(p, n) * eyes(p, n), size(.42), size(.34), lift=.10, droop=.0, kind="feather", cells=(0,), roll=.10, segments=2, even=True, sway=.1)
    s.dress(460, arms, size(.95), size(.60), lift=.08, droop=0, kind="feather", cells=(1,), roll=.06, segments=2, even=True, sway=.1)
    return name, s.build(plumage, detail)


def mixed(a, b, t):
    return rgb(a) + (rgb(b) - rgb(a)) * t


def zephkin(_):
    return bird("zephkin", 13, .335, .098, .060, .072, .058, .46, .0095, .25, "5c7288", "d8cdb8", "2c3a4a", "b8893a", "e6cd8c", "d88a1c", 5, .0185, .042)


def galecrest(_):
    return bird("galecrest", 14, .98, .270, .30, .150, .175, 1.75, .026, .82, "475c74", "cfc2a4", "1d2836", "a87a30", "e8cd84", "f0a820", 7, .027, .115, hook=.50)



def gloamwisp(_):
    s = Sculpt("gloamwisp", 15)
    s.bone("root", V(0, .95, 0)); s.bone("spine", V(0, 1.0, 0), "root"); s.bone("neck", V(0, 1.08, -.02), "spine"); s.bone("head", V(0, 1.12, -.05), "neck")
    s.limb("spine", V(0, 1.10, .0), V(0, .84, .05), .150, .095, "15112a", .6, .1, comb=(0, -1, .2))
    s.ball("head", V(0, 1.18, -.07), .150, "1c1734", .35, .06, (1.0, .92, 1.02), comb=(0, -.3, 1))
    s.limb("head", V(.045, 1.265, -.175), V(.115, 1.235, -.115), .024, .020, "1c1734", .2, .03, mirror=True)
    s.bone("jaw", V(0, 1.11, -.10), "head")
    s.cut(V(0, 1.105, -.225), V(.045, 1.115, -.200), .006, .003, "5fd8ff", mirror=True)
    for i in range(9):  # A hem of drifting tatters instead of legs.
        a = i / 9 * 2 * np.pi
        p, parent = V(np.cos(a) * .075, .82, .05 + np.sin(a) * .075), "root"
        length = s.rng.uniform(.10, .17)
        for k in range(3):
            q = p + V(np.cos(a) * .030, -length, np.sin(a) * .030 + .03)
            if k == 0 and i < 4:
                parent = s.bone(f"tail_{i + 1}", p, "root")
            s.limb(parent, p, q, .040 * (1 - .3 * k), .040 * (.7 - .3 * k), "15112a", .8, .04)
            p = q
    s.eye(V(.066, 1.205, -.180), .034, "7fe6f6", (.50, .02, -1), .35, "0a0818", .56, .22)
    s.refine(V(0, 1.18, -.12), .17, 2)
    s.horn("head", [V(.070, 1.29, -.04), V(.150, 1.42, .02), V(.120, 1.57, .12)], .026, "1d1936", "79d8ec", mirror=True, glow=.5, rings=.02)
    s.horn("head", [V(.100, 1.40, .0), V(.175, 1.46, -.02), V(.185, 1.53, -.01)], .012, "1d1936", "79d8ec", mirror=True, glow=.5)
    for i in range(7):  # Shards of the Warden's light circle its chest.
        a = i / 7 * 2 * np.pi
        c = V(np.cos(a) * .30, 1.00 + .08 * np.sin(a * 2), .02 + np.sin(a) * .30)
        s.crystal("spine", c - V(0, .035, 0), V(.2 * np.cos(a * 3), 1, .2), .075, .011, "3f9fc4", "e6fdff", 1.0)

    def shade(p, n, color, fur, rng):
        noise = fbm(p, rng, 9)
        color = ticked(color, p, rng, 9, .14)
        stars = smooth(1.55, 1.9, fbm(p, rng, 30)) * (p[:, 1] < 1.10)
        color = mix(color, "4a3f8c", smooth(.4, 1.2, noise) * .5)
        color = mix(color, "8fe8ff", stars)
        s.glow[:] = np.maximum(s.glow, stars * .8)
        return color, fur
    low = lambda p, n: smooth(1.12, .98, p[:, 1])
    s.dress(1190, low, .22, 0.037, lift=.30, droop=.55, tint="120e24", tip="3d3478", spread=.3, segments=5, sway=2.0)
    s.dress(442, ball_mask(V(0, 1.16, .02), .10, .18), .15, 0.028, lift=.35, droop=.35, tint="15112a", tip="4d43a0", spread=.35, sway=1.6)
    return "gloamwisp", s.build(shade, 92)


def humanoid(name, seed, scale, build):
    s = Sculpt(name, seed)
    u = lambda *a: V(*a) * scale
    s.bone("root", u(0, .95, 0)); s.bone("spine", u(0, 1.12, 0), "root"); s.bone("neck", u(0, 1.46, 0), "spine"); s.bone("head", u(0, 1.54, 0), "neck")
    for side, n in ((1, "l"), (-1, "r")):
        s.bone(f"arm_{n}_upper", u(side * .19, 1.40, 0), "spine"); s.bone(f"arm_{n}_lower", u(side * .25, 1.13, .01), f"arm_{n}_upper")
        s.bone(f"hand_{n}", u(side * .265, .88, -.03), f"arm_{n}_lower")
        s.bone(f"back_{n}_upper", u(side * .095, .93, 0), "root"); s.bone(f"back_{n}_lower", u(side * .105, .50, -.01), f"back_{n}_upper")
        s.bone(f"back_{n}_foot", u(side * .105, .10, .02), f"back_{n}_lower")
    return name, build(s, u, scale)


def traveller_body(s, u, k):
    coat_c, trim, hide, dark, skin = "3b4a3c", "8f7448", "54402c", "241d19", "b98262"
    limb = lambda bone, a, b, ra, rb, c, fur=0, melt=.03, squash=(1, 1, 1), mirror=False: s.limb(bone, a, b, ra, rb, c, fur, melt, squash, mirror)
    # Long coat over trousers, belted at the waist.
    limb("spine", u(0, 1.36, 0), u(0, 1.10, 0), .155, .128, coat_c, 0, .05, (1.12, 1, .74))
    limb("root", u(0, 1.10, 0), u(0, .92, 0), .130, .152, coat_c, 0, .04, (1.08, 1, .80))
    limb("root", u(0, 1.075, 0), u(0, 1.045, 0), .137, .137, hide, 0, .006, (1.10, 1, .84))
    s.ball("root", u(0, 1.06, -.112), .026, trim, 0, .004, (1.2, 1, .5))
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        limb(f"arm_{n}_upper", u(.125, 1.395, 0) * m, u(.225, 1.33, 0) * m, .078, .070, coat_c, 0, .05)
        limb(f"arm_{n}_upper", u(.21, 1.35, 0) * m, u(.25, 1.13, .01) * m, .066, .053, coat_c)
        limb(f"arm_{n}_lower", u(.25, 1.13, .01) * m, u(.265, .95, -.02) * m, .053, .046, coat_c)
        limb(f"arm_{n}_lower", u(.259, 1.03, -.006) * m, u(.265, .935, -.02) * m, .052, .046, hide, 0, .006)
        limb(f"hand_{n}", u(.266, .905, -.025) * m, u(.262, .835, -.045) * m, .038, .032, hide, 0, .02, (.72, 1, 1))
        limb(f"hand_{n}", u(.262, .825, -.045) * m, u(.255, .775, -.065) * m, .030, .020, hide, 0, .015, (.75, 1, 1.25))
        limb(f"hand_{n}", u(.245, .885, -.05) * m, u(.225, .835, -.08) * m, .015, .012, hide, 0, .012)
        limb(f"back_{n}_upper", u(.09, .97, 0) * m, u(.115, .72, .005) * m, .118, .122, coat_c, 0, .04, (.92, 1, .95))
        limb(f"back_{n}_upper", u(.09, .90, 0) * m, u(.105, .50, -.01) * m, .088, .062, "3b352d")
        limb(f"back_{n}_lower", u(.105, .50, -.01) * m, u(.105, .36, .005) * m, .062, .062, "3b352d")
        limb(f"back_{n}_lower", u(.105, .40, .0) * m, u(.105, .12, .02) * m, .072, .055, hide, 0, .008)
        limb(f"back_{n}_lower", u(.105, .405, .0) * m, u(.105, .385, .0) * m, .076, .076, trim, 0, .004)
        limb(f"back_{n}_foot", u(.105, .10, .03) * m, u(.108, .055, -.12) * m, .056, .046, hide, 0, .02, (.95, .95, 1))
        limb(f"back_{n}_foot", u(.105, .022, .03) * m, u(.108, .022, -.13) * m, .050, .048, dark, 0, .006, (1, .45, 1))
        s.ball(f"arm_{n}_upper", u(.19, 1.43, 0) * m, .062, hide, 0, .010, (1.15, .55, 1.1))
    # Hood, scarf and a face in shadow.
    limb("neck", u(0, 1.42, 0), u(0, 1.52, -.01), .062, .056, skin)
    s.ball("head", u(0, 1.655, -.012), .098, skin, 0, .02, (.86, 1.12, .98))
    limb("head", u(0, 1.595, -.055), u(0, 1.60, -.07), .046, .040, skin, 0, .03, (1, .9, 1))
    limb("head", u(0, 1.655, -.098), u(0, 1.632, -.118), .010, .015, skin, 0, .015)
    limb("head", u(0, 1.70, .032), u(0, 1.62, .045), .132, .124, coat_c, 0, .008, (.94, 1.06, .95))
    limb("head", u(0, 1.765, .02), u(0, 1.75, .135), .085, .030, coat_c, 0, .06)
    for side in (1, -1):
        limb("head", u(side * .088, 1.74, -.065), u(side * .094, 1.60, -.055), .024, .026, trim, 0, .012)
    limb("head", u(.05, 1.795, -.068), u(-.05, 1.795, -.068), .024, .024, trim, 0, .012)
    limb("neck", u(-.075, 1.50, -.045), u(.075, 1.49, -.05), .052, .052, "6a3b2c", 0, .03, (1, .85, 1))
    limb("head", u(-.030, 1.595, -.082), u(.030, 1.590, -.082), .056, .056, "6a3b2c", 0, .02, (1, 1.05, .82))
    limb("neck", u(-.05, 1.545, -.055), u(.05, 1.54, -.055), .056, .056, "6a3b2c", 0, .03)
    limb("neck", u(-.08, 1.49, .06), u(.08, 1.49, .06), .054, .054, "6a3b2c", 0, .03, (1, .85, 1))
    limb("spine", u(.055, 1.45, -.105), u(.075, 1.24, -.135), .034, .026, "6a3b2c", 0, .012, (1.25, 1, .5))
    s.eye(u(.034, 1.668, -.094), .0125, "4c7a5a", (.15, 0, -1))
    # Pack with a bedroll.
    limb("spine", u(0, 1.34, .155), u(0, 1.14, .16), .105, .112, hide, 0, .012, (1.18, 1, .78))
    limb("spine", u(0, 1.19, .245), u(0, 1.13, .245), .052, .054, "6b4a31", 0, .012, (1.25, 1, .7))
    limb("spine", u(-.16, 1.475, .165), u(.16, 1.475, .165), .058, .058, "7b7a5c", 0, .006)
    for side in (1, -1):
        limb("spine", u(side * .10, 1.445, .05), u(side * .115, 1.25, -.118), .018, .018, dark, 0, .006)
        limb("spine", u(side * .10, 1.445, .05), u(side * .10, 1.40, .14), .018, .018, dark, 0, .006)
        s.limb("spine", u(side * .10, 1.475, .165), u(side * .115, 1.475, .165), .063, .063, dark, 0, .003)
    s.material, s.edge = "cloth", .22
    folds = lambda p: .0045 * np.sin(p[:, 1] * 34 + 5 * np.sin(p[:, 0] * 13 + p[:, 2] * 9) + p[:, 2] * 22) * (p[:, 1] < 1.44) * (p[:, 1] > .42)
    return s.build(lambda p, n, c, f, r: (c * (1 + .07 * fbm(p, r, 9))[:, None], f), 205, folds)


def warden_body(s, u, k):
    stone, dark, moss = "5a5c62", "2c2d33", "4c5a30"
    r = lambda v: v * k
    s.limb("spine", u(0, 1.36, .03), u(0, 1.12, .02), r(.25), r(.17), stone, 0, r(.06), (1.25, 1, .85))
    s.limb("root", u(0, 1.08, .01), u(0, .95, 0), r(.15), r(.15), dark, 0, r(.05), (1.2, 1, .9))
    s.limb("neck", u(0, 1.45, -.04), u(0, 1.55, -.12), r(.10), r(.09), dark, 0, r(.05))
    s.limb("head", u(0, 1.60, -.14), u(0, 1.55, -.26), r(.115), r(.075), stone, 0, r(.03), (.9, 1, 1))
    s.limb("head", u(0, 1.50, -.18), u(0, 1.47, -.27), r(.06), r(.045), dark, 0, r(.02))
    for side, n in ((1, "l"), (-1, "r")):
        m = V(side, 1, 1)
        s.ball(f"arm_{n}_upper", u(.30, 1.46, .02) * m, r(.155), stone, 0, r(.04), (1.1, .9, 1))
        s.limb(f"arm_{n}_upper", u(.28, 1.40, 0) * m, u(.36, 1.08, .02) * m, r(.105), r(.085), dark, 0, r(.04))
        s.limb(f"arm_{n}_lower", u(.36, 1.08, .02) * m, u(.38, .74, -.06) * m, r(.11), r(.135), stone, 0, r(.03))
        s.ball(f"hand_{n}", u(.38, .66, -.08) * m, r(.12), dark, 0, r(.03), (.9, 1, 1.1))
        for f in (-.06, 0, .06):
            s.limb(f"hand_{n}", (u(.38, .60, -.12 + f) + u(f * .3, 0, 0)) * m, (u(.36, .50, -.15 + f)) * m, r(.040), r(.026), stone, 0, r(.02))
        s.limb(f"back_{n}_upper", u(.12, .93, 0) * m, u(.15, .52, -.03) * m, r(.125), r(.09), dark, 0, r(.04))
        s.limb(f"back_{n}_lower", u(.15, .52, -.03) * m, u(.15, .12, .02) * m, r(.10), r(.12), stone, 0, r(.03))
        s.limb(f"back_{n}_foot", u(.15, .06, .04) * m, u(.16, .05, -.13) * m, r(.10), r(.085), stone, 0, r(.03), (1.1, .6, 1))
    s.head_r, s.skull = r(.10), u(0, 1.60, -.15)
    antlers(s, k * .42, "23222a", "79e4ff", .85)
    s.eye(u(.055, 1.605, -.245), r(.022), "8af2ff", (.3, 0, -1))
    core = u(0, 1.30, -.215)
    for i in range(6):
        a = i / 6 * 2 * np.pi
        d = V(np.cos(a), np.sin(a), -.25) * k
        s.horn("spine", [core + d * .02, core + d * .10], r(.022), "49cfff", "eaffff", "glow", sides=5)
    s.horn("spine", [core + u(0, 0, .05), core + u(0, 0, -.07)], r(.06), "49cfff", "f4ffff", "glow", sides=6)

    def weathered(p, n, c, f, rng):
        noise = fbm(p / k, rng, 7)
        green = smooth(.2, .9, n[:, 1] + .35 * noise)[:, None]
        crack = smooth(.045, .0, chips(p)[1])[:, None]
        c = (c * (1 + .28 * noise)[:, None]) * (1 - green * .75) + rgb(moss) * green * .75
        return c * (1 - .75 * crack), f * 0

    sites = s.rng.uniform([-1.4, 0, -1], [1.4, 5, 1], (900, 3))
    offsets = s.rng.uniform(-1, 1, 900)

    def chips(p):
        """Splits the body into broken slabs: slab height, and distance to a crack."""
        order, dist = [], []
        for part in np.array_split(p, 40):
            d = np.linalg.norm(part[:, None] - sites[None], axis=-1)
            i = np.argpartition(d, 2, 1)[:, :2]
            dd = np.take_along_axis(d, i, 1)
            swap = dd[:, 0] > dd[:, 1]
            i[swap], dd[swap] = i[swap][:, ::-1], dd[swap][:, ::-1]
            order.append(i[:, 0]); dist.append(dd[:, 1] - dd[:, 0])
        return offsets[np.concatenate(order)], np.concatenate(dist)

    def carve(p):
        slab, edge = chips(p)
        return .045 * slab * smooth(0, .09, edge) - .05 * smooth(.05, 0, edge)
    s.material = "stone"
    return s.build(weathered, 190, carve)


def traveller(_):
    return humanoid("traveller", 16, 1.0, traveller_body)


def hollow_warden(_):
    return humanoid("hollow_warden", 17, 2.7, warden_body)


ALL = [cindlet, pyremane, mossling, bramblehart, rillet, torrusk, pebblit, cragback, frostuft, rimehorn, zephkin, galecrest, gloamwisp, traveller, hollow_warden]


def run(name):
    return globals()[name](0)


def build_all(run_one, names):
    """Builds several bodies at once, one per process."""
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(8) as pool:
        for name, triangles in pool.map(run_one, names):
            print(name, triangles)


if __name__ == "__main__":
    build_all(run, sys.argv[1:] or [f.__name__ for f in ALL])
