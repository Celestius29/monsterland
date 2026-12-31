"""Reads recorded human motion (.bvh) and turns one stride of it into a clip for our skeleton."""
import numpy as np

from .rig import to_matrix, to_quaternion, turn

# Metres to a unit of the recordings.
UNIT = 0.056444
# Ours, then theirs, then the one its bone points to.
BONES = [("pelvis", "Hips", None), ("spine_01", "LowerBack", None), ("spine_02", "Spine", None), ("spine_03", "Spine1", None),
    ("neck_01", "Neck1", None), ("Head", "Head", None)]
for ours, theirs in (("_l", "Left"), ("_r", "Right")):
    BONES += [("clavicle" + ours, theirs + "Shoulder", None), ("upperarm" + ours, theirs + "Arm", theirs + "ForeArm"),
        ("lowerarm" + ours, theirs + "ForeArm", theirs + "Hand"), ("thigh" + ours, theirs + "UpLeg", theirs + "Leg"),
        ("calf" + ours, theirs + "Leg", theirs + "Foot"), ("foot" + ours, theirs + "Foot", None), ("ball" + ours, theirs + "ToeBase", None)]
NEXT = {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}


class Recording:
    def __init__(self, path):
        self.parents, self.offsets, self.channels, self.names = {}, {}, [], []
        with open(path, encoding="ascii", errors="replace") as file:
            lines = file.read().split("\n")
        stack, i = [], 0
        while not lines[i].startswith("MOTION"):
            words = lines[i].split()
            if words and words[0] in ("ROOT", "JOINT", "End"):
                name = words[1] if words[0] != "End" else stack[-1] + "_end"
                self.names.append(name)
                self.parents[name] = stack[-1] if stack else None
                stack.append(name)
            elif words and words[0] == "OFFSET":
                self.offsets[stack[-1]] = np.array([float(w) for w in words[1:4]]) * UNIT
            elif words and words[0] == "CHANNELS":
                self.channels += [(stack[-1], word) for word in words[2:]]
            elif words and words[0] == "}":
                stack.pop()
            i += 1
        self.step = float(lines[i + 2].split()[2])
        rows = np.array([[float(w) for w in line.split()] for line in lines[i + 3:] if line.strip()])
        # The first frame only shows the skeleton with its arms out.
        self._pose(rows[1:])

    def _pose(self, rows):
        count = len(rows)
        turns = {name: np.tile(np.eye(3), (count, 1, 1)) for name in self.names}
        moved = np.zeros((count, 3))
        for column, (name, kind) in enumerate(self.channels):
            values = rows[:, column]
            axis = "XYZ".index(kind[0])
            if kind.endswith("position"):
                moved[:, axis] = values * UNIT
                continue
            angle = np.radians(values)
            a, b = (axis + 1) % 3, (axis + 2) % 3
            spin = np.tile(np.eye(3), (count, 1, 1))
            spin[:, a, a] = spin[:, b, b] = np.cos(angle)
            spin[:, a, b], spin[:, b, a] = -np.sin(angle), np.sin(angle)
            turns[name] = turns[name] @ spin
        self.turned, self.place = {}, {}
        for name in self.names:
            parent = self.parents[name]
            if parent is None:
                self.turned[name], self.place[name] = turns[name], moved
            else:
                self.turned[name] = self.turned[parent] @ turns[name]
                self.place[name] = self.place[parent] + self.turned[parent] @ self.offsets[name]

    def strides(self, foot="LeftFoot"):
        """Every full stride, as (first, last) frame, from one landing of a foot to the next.

        A foot lands about when it is furthest ahead of the hips."""
        hips = self.place["Hips"]
        ahead = smooth(np.gradient(smooth(hips, 41), axis=0) * [1, 0, 1], 41)
        ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-6)
        reach = smooth(((self.place[foot] - hips) * ahead).sum(axis=1)[:, None], 9)[:, 0]
        window = max(int(0.16 / self.step), 3)
        marks = [i for i in range(window, len(reach) - window) if reach[i] == reach[i - window:i + window + 1].max() and reach[i] > 0.12]
        return [(a, b) for a, b in zip(marks, marks[1:]) if 0.4 < (b - a) * self.step < 1.8]

    def describe(self, first, last):
        hips = self.place["Hips"]
        way = (hips[last] - hips[first]) * [1, 0, 1]
        seconds = (last - first) * self.step
        chest = self.place["Neck"][first:last] - hips[first:last]
        lean = np.degrees(np.arctan2(chest @ (way / np.linalg.norm(way)), chest[:, 1])).mean()
        leg = np.linalg.norm(self.offsets["LeftLeg"]) + np.linalg.norm(self.offsets["LeftFoot"])
        return dict(speed=np.linalg.norm(way) / seconds, stride=np.linalg.norm(way), seconds=seconds, lean=lean, leg=leg, gap=self.gap(first, last))

    def gap(self, first, last):
        """How badly the end of a stride fits its start, in radians on average."""
        way = self.heading(first, last)
        total = 0.0
        for _, name, _ in BONES:
            total += np.arccos(np.clip((np.trace(self.turned[name][first].T @ self.turned[name][last]) - 1) / 2, -1, 1))
        return total / len(BONES)

    def heading(self, first, last):
        way = self.place["Hips"][last] - self.place["Hips"][first]
        return np.arctan2(way[0], way[2])


def smooth(values, width):
    if len(values) < width:
        return values
    kernel = np.hanning(width + 2)[1:-1]
    kernel /= kernel.sum()
    padded = np.pad(values, ((width // 2, width // 2), (0, 0)), mode="edge")
    return np.stack([np.convolve(padded[:, k], kernel, mode="valid") for k in range(values.shape[1])], axis=1)


class Stride:
    """One stride of a recording as an endless loop: how every bone is turned, and the hips' way."""

    def __init__(self, recording, first, last, steps=40):
        flat = _about_up(-recording.heading(first, last))
        at = np.linspace(first, last, steps + 1)
        low, share = np.floor(at).astype(int), (at % 1.0)[:, None, None]
        self.steps = steps
        # Which way each bone lies while the recorded skeleton is not turned at all, and the length of a leg.
        self.reference = recording.offsets
        self.leg = np.linalg.norm(recording.offsets["LeftLeg"]) + np.linalg.norm(recording.offsets["LeftFoot"])
        self.turned = {}
        for name in recording.names:
            rows = flat @ recording.turned[name]
            between = _nearest(rows[low] * (1 - share) + rows[np.minimum(low + 1, len(rows) - 1)] * share)
            self.turned[name] = _close(between)
        hips = recording.place["Hips"] @ flat.T
        way = hips[low] * (1 - share[:, :, 0]) + hips[np.minimum(low + 1, len(hips) - 1)] * share[:, :, 0]
        # On the spot: only what goes beyond an even pace is kept.
        way = way - way[0] - np.linspace(0, 1, steps + 1)[:, None] * (way[-1] - way[0])
        self.hips = way[:-1] - way[:-1].mean(axis=0)
        self._even_out()

    def _even_out(self):
        """People favour one side. Half of the other side, mirrored, makes both steps alike."""
        mirror, half = np.diag([-1.0, 1.0, 1.0]), self.steps // 2
        evened = {}
        for name in self.turned:
            other = name.replace("Left", "@").replace("Right", "Left").replace("@", "Right")
            other = {"LHipJoint": "RHipJoint", "RHipJoint": "LHipJoint", "LThumb": "RThumb", "RThumb": "LThumb",
                "LThumb_end": "RThumb_end", "RThumb_end": "LThumb_end"}.get(other, other)
            evened[name] = _nearest(self.turned[name] + mirror @ np.roll(self.turned[other], -half, axis=0) @ mirror)
        self.turned = evened
        self.hips = (self.hips + np.roll(self.hips, -half, axis=0) * [-1, 1, 1]) / 2


def carry(stride, library, straighten=0.0, reach=1.0, swing=1.0):
    """How our bones are turned over the stride, and where the hips go.

    `straighten` takes degrees off the lean, `reach` widens the swing of the legs and `swing` that of the arms."""
    turned = {}
    leg = sum(np.linalg.norm(library.place[a] - library.place[b]) for a, b in (("thigh_l", "calf_l"), ("calf_l", "foot_l")))
    for ours, theirs, onward in BONES:
        rows = stride.turned[theirs]
        if ours == "neck_01" or ours == "Head":
            # Looks straight ahead, whatever the actor looked at.
            ahead = _nearest(rows.sum(axis=0)[None])[0] @ np.array([0.0, 0.0, 1.0])
            level = _about_side(np.arctan2(ahead[1], np.hypot(ahead[0], ahead[2])))
            rows = level @ rows
        elif straighten and (ours.startswith("spine") or ours == "pelvis"):
            rows = _about_side(-np.radians(straighten) * (0.4 if ours == "pelvis" else 1.0)) @ rows
        for part, factor in (("thigh", reach), ("upperarm", swing)):
            if ours.startswith(part) and factor != 1.0:
                middle = _nearest(rows.sum(axis=0)[None])[0]
                rows = np.stack([middle @ _part(middle.T @ row, factor) for row in rows])
        rest = library.rest[ours]
        if onward:
            next_ = NEXT[ours[:-2]] + ours[-2:]
            along = library.place[next_] - library.place[ours]
            rest = turn(along, stride.reference[onward]) @ rest
        turned[ours] = rows @ rest
    return turned, stride.hips * leg / stride.leg


def settle(turned, hips, library):
    """Puts the lower foot on the ground. Returns the hips' place, both ankles', and how far a stride goes."""
    chain = {"l": ("thigh_l", "calf_l", "foot_l", "ball_l"), "r": ("thigh_r", "calf_r", "foot_r", "ball_r")}
    place = library.place["pelvis"] + hips
    lows, ankles = [], {}
    for side, bones in chain.items():
        at, above = place, "pelvis"
        for bone in bones:
            offset = library.rest[above].T @ (library.place[bone] - library.place[above])
            at = at + turned[above] @ offset
            above = bone
            if bone.startswith("foot") or bone.startswith("ball"):
                lows.append(at[:, 1] - library.place[bone][1])
            if bone.startswith("foot"):
                ankles[side] = at.copy()
    lowest = np.min(lows, axis=0)
    place = place - [0, lowest.min(), 0]
    lowest = lowest - lowest.min()
    # While a foot stands, it goes back under the hips as fast as the body goes ahead.
    paces = []
    for k, side in enumerate("lr"):
        low = np.minimum(lows[2 * k], lows[2 * k + 1])
        low = low - low.min()
        speed = -np.gradient(np.concatenate([ankles[side][:, 2]] * 3))[len(low):2 * len(low)] * len(low)
        paces.append(np.percentile(speed[(low < 0.03) & (speed > 0)], 75))
    return place, ankles, lowest, float(np.mean(paces))


def _about_up(angle):
    c, s = np.cos(angle), np.sin(angle)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def _about_side(angle):
    c, s = np.cos(angle), np.sin(angle)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def _nearest(rows):
    """The rotations nearest to these matrices, as after averaging."""
    u, _, v = np.linalg.svd(rows)
    u = u.copy()
    u[:, :, 2] *= np.sign(np.linalg.det(u @ v))[:, None]
    return u @ v


def _part(row, share):
    """A share of a rotation, or more than all of it."""
    q = to_quaternion(row)
    q = q if q[3] >= 0 else -q
    angle = 2 * np.arccos(np.clip(q[3], -1, 1))
    if angle < 1e-6:
        return np.eye(3)
    axis = q[:3] / np.sin(angle / 2)
    return to_matrix(np.append(axis * np.sin(angle * share / 2), np.cos(angle * share / 2)))


def _close(rows):
    """Spreads what is missing at the end over the whole loop, and drops the repeated last frame."""
    missing = rows[-1].T @ rows[0]
    count = len(rows) - 1
    return np.stack([rows[k] @ _part(missing, k / count) for k in range(count)])
