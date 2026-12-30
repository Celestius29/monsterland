"""Cuts the game's own clothes from the shape of the body.

A garment is made of pieces. Every piece can work out its points for any body, so
clothes get the same shapes as the body beneath: the piece is measured on the body at
rest and again on each shaped body, and the difference becomes the garment's shape.
"""
import numpy as np
from scipy import ndimage, sparse

from people.glb import Mesh, shade
from people.rig import SIDES

CLOTH, TRIM, METAL = 0, 1, 2
SURFACES = ["cloth", "trim", "metal"]


class Piece:
    """`place(body points)` gives the piece's points. Faces hold (point, picture point)."""

    def __init__(self, place, faces, picture, weights, surface=CLOTH):
        self.place, self.faces, self.picture, self.weights = place, faces, np.asarray(picture, float), weights
        self.surfaces = [surface] * len(faces) if isinstance(surface, int) else surface


def sew(shop, name, pieces):
    points = shop.frame.points
    base = np.concatenate([piece.place(points) for piece in pieces])
    faces, surfaces, picture, weights, start, spot = [], [], [], [], 0, 0
    for piece in pieces:
        faces += [[(point + start, at + spot) for point, at in face] for face in piece.faces]
        surfaces += piece.surfaces
        picture.append(piece.picture)
        weights.append(piece.weights)
        start, spot = start + len(piece.weights), spot + len(piece.picture)
    shapes = {}
    for key, moved in shop.frame.shapes.items():
        if key in shop.figure_shapes:
            shapes[key] = np.concatenate([piece.place(points + moved) for piece in pieces]) - base
    shop.keep(name, base, faces, np.concatenate(picture), np.concatenate(weights), shapes, surfaces, SURFACES)


# Cloth cut from the body's surface.

class Shell:
    """A stretch of the body's surface, cut clean along any line."""

    def __init__(self, shop, *fields):
        """Keeps where every field is positive. A field has one number for each body point."""
        body = shop.frame.base.groups["body"]
        keep = np.ones(len(fields[0]), bool)
        rows = {index: {index: 1.0} for index in range(len(keep))}
        faces = [[corner[0] for corner in face] for face in body]
        for field in fields:
            faces = self._cut(faces, rows, field)
        used = sorted({point for face in faces for point in face})
        index = {point: place for place, point in enumerate(used)}
        self.faces = [[index[point] for point in face] for face in faces]
        entries = [(place, base, share) for place, point in enumerate(used) for base, share in rows[point].items()]
        self.matrix = sparse.csr_matrix((np.array([entry[2] for entry in entries]), ([entry[0] for entry in entries], [entry[1] for entry in entries])),
            shape=(len(used), len(keep)))
        self.triangles = np.array([(face[0], face[step], face[step + 1]) for face in self.faces for step in range(1, len(face) - 1)])
        self.weights = self.matrix @ shop.weights
        self.skin = self.matrix

    def _cut(self, faces, rows, field):
        value = {}

        def at(point):
            if point not in value:
                value[point] = sum(field[base] * share for base, share in rows[point].items())
            return value[point]

        made, result = {}, []
        for face in faces:
            inside = [at(point) >= 0 for point in face]
            if all(inside):
                result.append(face)
                continue
            if not any(inside):
                continue
            loop = []
            for step, point in enumerate(face):
                after = face[(step + 1) % len(face)]
                if at(point) >= 0:
                    loop.append(point)
                if (at(point) >= 0) != (at(after) >= 0):
                    key = (min(point, after), max(point, after))
                    if key not in made:
                        share = at(key[0]) / (at(key[0]) - at(key[1]))
                        row = {}
                        for end, part in ((key[0], 1 - share), (key[1], share)):
                            for base, amount in rows[end].items():
                                row[base] = row.get(base, 0.0) + amount * part
                        made[key] = len(rows)
                        rows[made[key]] = row
                    loop.append(made[key])
            loop = [point for step, point in enumerate(loop) if point != loop[step - 1]]
            if len(loop) >= 3:
                result.append(loop)
        return result

    def smooth(self, times, amount=0.5):
        """Cloth does not follow every hollow. Hems keep their line."""
        count = self.matrix.shape[0]
        links = {(a, b) for face in self.faces for a, b in zip(face, face[1:] + face[:1])}
        edge = {point for a, b in links if (b, a) not in links for point in (a, b)}
        rows, columns = [], []
        for a, b in links | {(b, a) for a, b in links}:
            if a not in edge or b in edge:
                rows.append(a)
                columns.append(b)
        near = sparse.csr_matrix((np.ones(len(rows)), (rows, columns)), shape=(count, count))
        near = sparse.diags(1.0 / np.maximum(np.asarray(near.sum(axis=1)).ravel(), 1)) @ near
        self.near = near
        step = sparse.identity(count) * (1 - amount) + near * amount
        for _ in range(times):
            self.matrix = step @ self.matrix
        self.matrix = self.matrix.tocsr()
        return self

    def rest(self, points):
        return self.matrix @ points

    def hem(self):
        """The open edges, each running with the cloth on its left."""
        links = {(a, b) for face in self.faces for a, b in zip(face, face[1:] + face[:1])}
        return [(a, b) for a, b in links if (b, a) not in links]

    def piece(self, shop, ease, picture, depth=0.004, surface=CLOTH):
        """Lifts the cloth off the body by `ease` and folds its edges in."""
        ease = np.broadcast_to(np.asarray(ease, float), len(self.weights)).copy()
        edges = self.hem()
        rim = sorted({point for edge in edges for point in edge})
        inner = {point: len(self.weights) + place for place, point in enumerate(rim)}

        def place(points):
            cloth = self.rest(points)
            normals = shade(cloth, self.triangles)
            # Smoothing sinks cloth into round flesh. Lift it back out, and its neighbours too.
            sunk = np.maximum(((self.skin @ points - cloth) * normals).sum(axis=1), 0)
            for _ in range(3):
                sunk = np.maximum(sunk, self.near @ sunk)
            cloth = cloth + normals * (ease + sunk)[:, None]
            return np.concatenate([cloth, cloth[rim] - normals[rim] * depth])

        spots, index, faces = [], {}, []

        def corner(point, at):
            key = (point, round(at[0], 4), round(at[1], 4))
            if key not in index:
                index[key] = len(spots)
                spots.append(at)
            return point, index[key]

        flat = picture(self.rest(shop.frame.points), self.weights)
        for face in self.faces:
            faces.append([corner(point, at) for point, at in zip(face, flat(face))])
        for a, b in edges:
            at = flat([a, b])
            faces.append([corner(b, at[1]), corner(a, at[0]), corner(inner[a], at[0] + [0, 0.01]), corner(inner[b], at[1] + [0, 0.01])])
        return Piece(place, faces, spots, np.concatenate([self.weights, self.weights[rim]]), surface)


def wrap_picture(shop):
    """Lays the picture around the trunk and along each limb, in metres."""
    names, place = shop.rig.names, shop.rig.place
    limbs = []
    for side, _ in SIDES:
        for first, last, bones in (("upperarm", "hand", ("upperarm", "lowerarm", "hand")), ("thigh", "foot", ("thigh", "calf", "foot"))):
            start, along = place[first + side], place[last + side] - place[first + side]
            along = along / np.linalg.norm(along)
            across = np.cross(along, [0, 0, 1.0])
            across /= np.linalg.norm(across)
            limbs.append((start, along, across, np.cross(across, along), [names.index(bone + side) for bone in bones], 0.055 if first == "upperarm" else 0.085))

    def picture(points, weights):
        def flat(face):
            spots, shares = points[face], weights[face].mean(axis=0)
            limb = max(limbs, key=lambda entry: shares[entry[4]].sum())
            if shares[limb[4]].sum() > 0.5:
                away = spots - limb[0]
                angle, height, radius = np.arctan2(away @ limb[2], away @ limb[3]), away @ limb[1], limb[5]
            else:
                angle, height, radius = np.arctan2(spots[:, 0], spots[:, 2]), -spots[:, 1], 0.155
            angle = np.where(angle - angle[0] > np.pi, angle - 2 * np.pi, np.where(angle - angle[0] < -np.pi, angle + 2 * np.pi, angle))
            return np.stack([angle * radius, height], axis=1)
        return flat
    return picture


# Cloth that hangs, and things worn around the body.

class Trunk:
    """Measures the body's outline at any height, without the arms."""

    def __init__(self, shop, bones):
        columns = [shop.rig.names.index(name) for name in bones]
        self.points = np.flatnonzero((shop.weights[:13380][:, columns].sum(axis=1) > 0.6))

    def outline(self, points, height, angles, band=0.022):
        """The tightest smooth loop around the body at this height."""
        body = points[self.points]
        body = body[np.abs(body[:, 1] - height) < band]
        if len(body) < 4:
            body = points[self.points][np.argsort(np.abs(points[self.points][:, 1] - height))[:12]]
        fine = np.linspace(0, 2 * np.pi, 180, endpoint=False)
        ways = np.stack([np.sin(fine), np.cos(fine)], axis=1)
        reach = ndimage.gaussian_filter1d((body[:, [0, 2]] @ ways.T).max(axis=0), 5, mode="wrap")
        slope = np.gradient(np.concatenate([reach[-1:], reach, reach[:1]]))[1:-1] / (fine[1] - fine[0])
        loop = reach[:, None] * ways + slope[:, None] * np.stack([ways[:, 1], -ways[:, 0]], axis=1)
        turn = np.mod(np.arctan2(loop[:, 0], loop[:, 1]), 2 * np.pi)
        order = np.argsort(turn)
        away = np.linalg.norm(loop, axis=1)[order]
        return np.interp(np.mod(angles, 2 * np.pi), turn[order], away, period=2 * np.pi)


def grid(rows, columns, closed, u, v, flip=False):
    """Faces of a sheet with this many rows and columns of points."""
    faces, spots = [], []
    wide = columns + 1 if closed else columns
    for row in range(rows):
        for column in range(wide):
            spots.append((u[row, column] if np.ndim(u) == 2 else u[column], v[row, column] if np.ndim(v) == 2 else v[row]))
    for row in range(rows - 1):
        for column in range(wide - 1):
            after = (column + 1) % columns
            face = [(row * columns + column, row * wide + column), ((row + 1) * columns + column, (row + 1) * wide + column),
                ((row + 1) * columns + after, (row + 1) * wide + column + 1), (row * columns + after, row * wide + column + 1)]
            faces.append(face[::-1] if flip else face)
    return faces, spots


def skirt(shop, trunk, top, bottom, ease, flare, folds, seed, gap=None, rows=12, columns=72, surface=CLOTH):
    """Cloth that hangs from the waist. `gap(share)` is half the width of a front opening, in radians."""
    random = np.random.default_rng(seed)
    is_open = gap is not None
    if is_open:
        spread = np.linspace(0, 1, columns)
        angles = np.stack([gap(row / (rows - 1)) + spread * (2 * np.pi - 2 * gap(row / (rows - 1))) for row in range(rows)])
    else:
        angles = np.tile(np.linspace(0, 2 * np.pi, columns, endpoint=False), (rows, 1))
    share = np.linspace(0, 1, rows)
    waves = sum(random.uniform(0.5, 1.0) * np.sin(angles * k + random.uniform(0, 6.3)) for k in (5, 8, 11, 15)) / 2.0
    inches = shop.frame.points[:13380, 1].max() / 1.75

    def place(points):
        scale = points[:13380, 1].max() / shop.frame.points[:13380, 1].max()
        result, last = [], np.zeros(columns)
        for row in range(rows):
            height = (top + (bottom - top) * share[row]) * scale
            away = trunk.outline(points, height, angles[row]) + ease
            away = np.maximum(away, last - 0.002 + flare * (bottom - top) / (bottom - top - 1e-9) * abs(top - bottom) / (rows - 1))
            last = away
            away = away + waves[row] * folds * share[row] ** 1.2 * inches
            result.append(np.stack([np.sin(angles[row]) * away, np.full(columns, height), np.cos(angles[row]) * away + 0.0], axis=1))
        return np.concatenate(result)

    names = shop.rig.names
    weights = np.zeros((rows * columns, len(names)))
    for row in range(rows):
        side = np.sin(angles[row])
        left = np.clip(0.5 + side * 1.6, 0, 1)
        legs = 0.72 * np.clip(share[row] * 1.25, 0, 1)
        start = row * columns
        weights[start:start + columns, names.index("thigh_l")] = legs * left
        weights[start:start + columns, names.index("thigh_r")] = legs * (1 - left)
        weights[start:start + columns, names.index("pelvis")] = 1 - legs
    wide = angles if is_open else np.concatenate([angles, np.full((rows, 1), 2 * np.pi)], axis=1)
    faces, spots = grid(rows, columns, not is_open, wide * 0.17, share * abs(top - bottom))
    return Piece(place, faces, spots, weights, surface)


def strap(shop, path, width, thick, weights, surface=TRIM, closed=True):
    """A flat band along a path. `path(points)` gives centres, outward and upward directions."""
    count = len(weights)
    corners = [(-0.5, 0), (-0.5, 1), (0.5, 1), (0.5, 0)]

    def place(points):
        centre, out, up = path(points)
        return np.concatenate([centre + up * (width * rise) + out * (thick * lift) for rise, lift in corners])

    faces, spots = [], []
    length = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path(shop.frame.points)[0], axis=0), axis=1))])
    last = count if closed else count - 1
    for ring in range(4):
        after = (ring + 1) % 4
        for step in range(last):
            following = (step + 1) % count
            along = length[step], length[step] + (length[1] - length[0])
            base = len(spots)
            wide = (0.0, 0.004, width + 0.004, width + 0.008, width + 0.012)
            spots += [(wide[ring], along[0]), (wide[ring + 1], along[0]), (wide[ring + 1], along[1]), (wide[ring], along[1])]
            faces.append([(ring * count + step, base), (after * count + step, base + 1), (after * count + following, base + 2), (ring * count + following, base + 3)][::-1])
    return Piece(place, faces, spots, np.tile(weights, (4, 1)), surface)


def block(shop, anchor, size, weights, surface=TRIM, round_=0.3, bulge=0.0, resolution=5):
    """A rounded box: pouches, buckles and studs. `anchor(points)` gives its centre and axes."""
    steps = np.linspace(-1, 1, resolution)
    points_, index, faces, spots = [], {}, [], []
    for axis in range(3):
        for sign in (-1, 1):
            for row in range(resolution - 1):
                for column in range(resolution - 1):
                    face = []
                    for a, b in ((row, column), (row, column + 1), (row + 1, column + 1), (row + 1, column)):
                        spot = np.zeros(3)
                        spot[axis], spot[(axis + 1) % 3], spot[(axis + 2) % 3] = sign, steps[a], steps[b]
                        key = tuple(np.round(spot, 4))
                        if key not in index:
                            index[key] = len(points_)
                            points_.append(spot)
                        face.append((index[key], len(spots)))
                        spots.append((spot[(axis + 2) % 3] * size[(axis + 2) % 3] / 2, spot[(axis + 1) % 3] * size[(axis + 1) % 3] / 2))
                    faces.append(face if sign < 0 else face[::-1])
    cube = np.array(points_)
    ball = cube / np.linalg.norm(cube, axis=1, keepdims=True)
    form = cube * (1 - round_) + ball * round_ * 1.15
    form[:, 2] += bulge * (1 - cube[:, 0] ** 2) * (1 - cube[:, 1] ** 2) * (cube[:, 2] > 0)
    form = form * np.array(size) / 2

    def place(points):
        centre, axes = anchor(points)
        return centre + form @ axes

    return Piece(place, faces, spots, np.tile(weights, (len(form), 1)), surface)


def ring(shop, anchor, radius, thick, weights, squash=1.0, surface=METAL, steps=20, sides=6):
    """A torus: buckles, earrings, clasps."""
    around, about = np.linspace(0, 2 * np.pi, steps, endpoint=False), np.linspace(0, 2 * np.pi, sides, endpoint=False)
    form = np.array([[(radius + thick * np.cos(b)) * np.cos(a), (radius * squash + thick * np.cos(b)) * np.sin(a), thick * np.sin(b)] for a in around for b in about])

    def place(points):
        centre, axes = anchor(points)
        return centre + form @ axes

    faces = [[(s * sides + k, 0), (((s + 1) % steps) * sides + k, 0), (((s + 1) % steps) * sides + (k + 1) % sides, 0), (s * sides + (k + 1) % sides, 0)] for s in range(steps) for k in range(sides)]
    return Piece(place, faces, [(0.0, 0.0)], np.tile(weights, (len(form), 1)), surface)


def cord(shop, path, thick, weights, surface=TRIM, sides=5):
    """A round string along a path of points. `weights` is for each step."""
    count = len(weights)
    about = np.linspace(0, 2 * np.pi, sides, endpoint=False)

    def place(points):
        centre = path(points)
        along = np.gradient(centre, axis=0)
        along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-9)
        side = np.cross(along, [0.0, 0.0, 1.0])
        side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-6)
        up = np.cross(side, along)
        return np.concatenate([centre + thick * (np.cos(angle) * side + np.sin(angle) * up) for angle in about])

    faces = [[(k * count + s, 0), (k * count + s + 1, 0), (((k + 1) % sides) * count + s + 1, 0), (((k + 1) % sides) * count + s, 0)] for k in range(sides) for s in range(count - 1)]
    return Piece(place, faces, [(0.0, 0.0)], np.tile(weights, (sides, 1)), surface)


class Measures:
    """Heights and lines on one body, for cutting by."""

    def __init__(self, shop):
        self.shop, place, points = shop, shop.rig.place, shop.frame.points
        names, weights = shop.rig.names, shop.weights
        self.points = points
        self.waist, self.hips = place["spine_02"][1] - 0.035, place["pelvis"][1]
        self.crotch = place["thigh_l"][1] - 0.10
        self.neck = place["neck_01"]
        self.shoulder = place["upperarm_l"][1]
        arm = np.zeros(len(points))
        for side, _ in SIDES:
            arm += weights[:, [names.index(bone + side) for bone in names_of_arm(names, side)]].sum(axis=1)
        self.arm = arm
        self.along_arm, self.along_shin = np.full(len(points), -1.0), points[:, 1]
        for side, _ in SIDES:
            start, end = place["upperarm" + side], place["hand" + side]
            way = (end - start) / np.linalg.norm(end - start)
            mine = np.sign(points[:, 0]) == np.sign(start[0])
            self.along_arm = np.where(mine, (points - start) @ way / np.linalg.norm(end - start), self.along_arm)
        self.reach = np.linalg.norm(place["hand_l"] - place["upperarm_l"])
        self.is_arm = arm > 0.5
        self.trunk = Trunk(shop, ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r", "calf_l", "calf_r", "clavicle_l", "clavicle_r"])
        self.picture = wrap_picture(shop)

    def bone(self, **shares):
        row = np.zeros(len(self.shop.rig.names))
        for name, share in shares.items():
            row[self.shop.rig.names.index(name)] = share
        return row

    def neckline(self, front, back, width):
        """Positive below a rounded neckline: how far it dips in front and behind, from the base of the neck."""
        away = self.points - self.neck
        dip = np.where(away[:, 2] > 0, front, back)
        return np.maximum(np.hypot(away[:, 0] / width, np.minimum(away[:, 1], 0) / dip) - 1.0, -1.0) * 0.05 - np.maximum(away[:, 1] - 0.012, 0) * 6

    def sleeve(self, share):
        """Positive above this share of the arm's length."""
        return np.where(self.arm > 0.02, (share - self.along_arm) * self.reach, 0.5)

    def above(self, height):
        return np.where(self.arm > 0.3, 0.5, self.points[:, 1] - height)


def names_of_arm(names, side):
    return [name[:-2] for name in names if name.endswith(side) and name.split("_")[0] in ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")]


def make(shop):
    m = Measures(shop)
    make_shirt(shop, m)
    make_trousers(shop, m)
    make_tunic(shop, m)
    make_jerkin(shop, m)
    make_coat(shop, m)
    make_bracers(shop, m)
    make_cloak(shop, m)
    make_belts(shop, m)
    make_jewellery(shop, m)
    make_beard(shop, m)


def lace(shop, m, edge, heights, out, weights, thick=0.0016):
    """Crossed cords between two edges. `edge(height)` is half the gap there."""
    pieces = []
    for step in range(len(heights) - 1):
        for side in (-1, 1):
            low, high = heights[step], heights[step + 1]

            def path(points, side=side, low=low, high=high):
                scale = points[:13380, 1].max() / shop.frame.points[:13380, 1].max()
                share = np.linspace(0, 1, 5)
                height = low + (high - low) * share
                x = side * (edge(low) + 0.008 + (-(edge(low) + edge(high)) - 0.016) * share)
                z = np.array([surface_z(points, m, x_, y_ * scale) for x_, y_ in zip(x, height)])
                return np.stack([x, height * scale, z + out + 0.003 * np.sin(share * np.pi)], axis=1)

            pieces.append(cord(shop, path, thick, np.tile(weights, (5, 1))))
    return pieces


def surface_z(points, m, x, y, front=True):
    """How far forward the body is at this place."""
    body = points[m.trunk.points]
    body = body[(body[:, 2] > 0) == front] if front else body[body[:, 2] <= 0.03]
    away = np.hypot(body[:, 0] - x, body[:, 1] - y)
    near = np.argsort(away)[:5]
    share = 1.0 / (away[near] + 0.004)
    return (body[near, 2] * share).sum() / share.sum()


def make_shirt(shop, m):
    slit = np.where((m.points[:, 2] > 0) & (m.arm < 0.5), np.abs(m.points[:, 0]) - 0.020 * np.clip((m.points[:, 1] - (m.neck[1] - 0.17)) / 0.10, 0, 1), 0.5)
    shell = Shell(shop, m.neckline(0.075, 0.03, 0.082), slit, m.sleeve(0.985), m.above(m.hips - 0.02)).smooth(6)
    along = shell.matrix @ m.along_arm
    arm = shell.weights[:, [shop.rig.names.index(bone + side) for side, _ in SIDES for bone in names_of_arm(shop.rig.names, side)]].sum(axis=1)
    full = np.where(arm > 0.5, 0.008 + 0.012 * np.clip(np.sin(np.clip(along, 0, 1) * np.pi), 0, 1) ** 0.7 + 0.008 * np.exp(-((along - 0.82) / 0.12) ** 2), 0.009)
    sew(shop, "linen_shirt", [shell.piece(shop, full, m.picture)]
        + lace(shop, m, lambda y: 0.020 * np.clip((y - (m.neck[1] - 0.17)) / 0.10, 0, 1), np.linspace(m.neck[1] - 0.15, m.neck[1] - 0.075, 4), 0.012, m.bone(spine_03=1.0)))


def make_trousers(shop, m):
    ankle = shop.rig.place["foot_l"][1] + 0.035
    shell = Shell(shop, np.where(m.arm > 0.3, -1.0, m.waist - 0.015 - m.points[:, 1]), np.where(m.arm > 0.3, -1.0, m.points[:, 1] - ankle)).smooth(5)
    height = shell.rest(m.points)[:, 1]
    knee = shop.rig.place["calf_l"][1]
    ease = 0.005 + 0.004 * np.exp(-((height - knee) / 0.10) ** 2) + 0.005 * np.exp(-((height - ankle) / 0.06) ** 2)
    pieces = [shell.piece(shop, ease, m.picture)]
    patch = Shell(shop, np.where((m.arm < 0.3) & (m.points[:, 2] > shop.rig.place["calf_l"][2] - 0.012), 0.075 - np.abs(m.points[:, 1] - knee - 0.01), -0.05)).smooth(3)
    pieces.append(patch.piece(shop, 0.0125, m.picture, 0.006, TRIM))
    sew(shop, "leather_trousers", pieces)


def make_tunic(shop, m):
    top = Shell(shop, m.neckline(0.085, 0.035, 0.092), m.sleeve(0.42), m.above(m.waist - 0.03)).smooth(9)
    along = top.matrix @ m.along_arm
    ease = 0.021 + 0.010 * np.clip(along, 0, 0.5)
    band = Shell(shop, m.neckline(0.085, 0.035, 0.092), -m.neckline(0.125, 0.065, 0.112), m.sleeve(0.0)).smooth(6)
    cuff = Shell(shop, m.sleeve(0.425), -m.sleeve(0.36)).smooth(6)
    bottom = m.waist - 0.43 * m.waist / 1.06
    pieces = [top.piece(shop, ease, m.picture), band.piece(shop, 0.0245, m.picture, 0.004, TRIM), cuff.piece(shop, 0.0275, m.picture, 0.004, TRIM),
        skirt(shop, m.trunk, m.waist, bottom, 0.020, 0.34, 0.016, 3), skirt(shop, m.trunk, bottom + 0.035, bottom - 0.004, 0.044, 0.30, 0.016, 3, rows=3, surface=TRIM)]
    # The trim hangs on the cloth itself, a hair outside it.
    pieces[-1] = follow(shop, pieces[-2], 9, 12, 72, 0.003)
    sew(shop, "tunic", pieces)


def follow(shop, sheet, first, last, columns, lift, surface=TRIM):
    """A band laid over some rows of a hanging sheet."""
    rows = last - first
    chosen = np.arange(first * columns, last * columns)

    def place(points):
        spots = sheet.place(points)[chosen]
        out = spots * [1, 0, 1]
        return spots + out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6) * lift

    faces = [[(a - first * columns, t - 0) for a, t in face] for face in sheet.faces if all(first * columns <= a < last * columns for a, _ in face)]
    return Piece(place, faces, sheet.picture, sheet.weights[chosen], surface)


def make_jerkin(shop, m):
    def gap(height):
        return 0.010 + 0.022 * np.clip((height - m.waist) / (m.neck[1] - m.waist), 0, 1)

    opening = np.where((m.points[:, 2] > 0) & (m.arm < 0.5), np.abs(m.points[:, 0]) - gap(m.points[:, 1]), 0.5)
    neck, holes = m.neckline(0.075, 0.03, 0.090), m.sleeve(0.055)
    shell = Shell(shop, neck, opening, holes, m.above(m.waist - 0.03)).smooth(9)
    pieces = [shell.piece(shop, 0.021, m.picture, 0.007)]
    for field in ((0.026 - (np.abs(m.points[:, 0]) - gap(m.points[:, 1]))), -m.sleeve(-0.045)):
        limit = np.where((m.points[:, 2] > 0) & (m.arm < 0.5), field, -0.05) if field is not None and field[0] != -m.sleeve(-0.045)[0] else field
        pieces.append(Shell(shop, neck, opening, holes, limit, m.above(m.waist - 0.03)).smooth(9).piece(shop, 0.0235, m.picture, 0.005, TRIM))
    pieces.append(skirt(shop, m.trunk, m.waist, m.waist - 0.17, 0.021, 0.30, 0.005, 5, gap=lambda share: 0.06 + 0.10 * share, rows=6))
    pieces += lace(shop, m, gap, np.linspace(m.waist + 0.02, m.neck[1] - 0.10, 7), 0.027, m.bone(spine_03=0.5, spine_02=0.5), 0.0021)
    sew(shop, "jerkin", pieces)


def make_coat(shop, m):
    opening = np.where((m.points[:, 2] > 0) & (m.arm < 0.5), np.abs(m.points[:, 0]) - 0.016, 0.5)
    neck = m.neckline(0.06, 0.025, 0.088)
    top = Shell(shop, neck, opening, m.sleeve(0.94), m.above(m.waist - 0.03)).smooth(10)
    along = top.matrix @ m.along_arm
    edge = np.where((m.points[:, 2] > 0) & (m.arm < 0.5), 0.034 - np.abs(m.points[:, 0]), -0.05)
    bottom = m.waist - 0.66 * m.waist / 1.06
    tail = skirt(shop, m.trunk, m.waist, bottom, 0.025, 0.24, 0.018, 8, gap=lambda share: 0.09 + 0.16 * share, rows=14)
    pieces = [top.piece(shop, 0.023 + 0.014 * np.clip(along, 0, 1), m.picture, 0.006), Shell(shop, neck, opening, edge, m.above(m.waist - 0.03)).smooth(8).piece(shop, 0.0265, m.picture, 0.004, TRIM),
        Shell(shop, m.sleeve(0.945), -m.sleeve(0.86)).smooth(8).piece(shop, 0.0395, m.picture, 0.005, TRIM), tail, follow(shop, tail, 12, 14, 72, 0.003)]
    collar = Shell(shop, m.neckline(0.052, 0.018, 0.075), -m.neckline(0.10, 0.055, 0.108), opening).smooth(8)
    pieces.append(collar.piece(shop, 0.029, m.picture, 0.006, TRIM))
    for height in np.linspace(m.waist + 0.03, m.neck[1] - 0.09, 5):
        for side in (-1, 1):
            pieces.append(block(shop, front_anchor(shop, m, side * 0.026, height, 0.030), (0.013, 0.013, 0.007), m.bone(spine_03=0.6, spine_02=0.4), METAL, 0.9, resolution=4))
    sew(shop, "long_coat", pieces)


def front_anchor(shop, m, x, height, out):
    def anchor(points):
        scale = points[:13380, 1].max() / shop.frame.points[:13380, 1].max()
        return np.array([x, height * scale, surface_z(points, m, x, height * scale) + out]), np.eye(3)
    return anchor


def make_bracers(shop, m):
    pieces = [Shell(shop, m.sleeve(0.955), -m.sleeve(0.60)).smooth(5).piece(shop, 0.0225, m.picture, 0.006)]
    for low, high in ((0.64, 0.675), (0.77, 0.805), (0.90, 0.935)):
        pieces.append(Shell(shop, m.sleeve(high), -m.sleeve(low)).smooth(5).piece(shop, 0.0255, m.picture, 0.005, TRIM))
    names = shop.rig.names
    for side, _ in SIDES:
        for share in (0.657, 0.787, 0.917):
            def anchor(points, side=side, share=share):
                place = shop.rig.measure(points)
                start, end = place["upperarm" + side], place["hand" + side]
                along = (end - start) / np.linalg.norm(end - start)
                out = np.cross(along, [0, 0, 1.0]) * (1 if start[0] < 0 else -1)
                out = out / np.linalg.norm(out)
                spot = start + (end - start) * share
                arm = points[:13380][(m.is_arm[:13380]) & (np.sign(points[:13380, 0]) == np.sign(start[0]))]
                near = arm[np.abs((arm - spot) @ along) < 0.02]
                return spot + out * (((near - spot) @ out).max() + 0.019), np.stack([along, np.cross(out, along), out])
            row = np.zeros(len(names))
            row[names.index("lowerarm" + side)] = 1.0
            pieces.append(ring(shop, anchor, 0.0115, 0.0018, row, 0.8, steps=14, sides=5))
    sew(shop, "bracers", pieces)


def make_cloak(shop, m):
    rows, columns = 18, 56
    share = np.linspace(0, 1, rows)
    top, bottom = m.shoulder + 0.055, shop.rig.place["calf_l"][1] - 0.22
    random = np.random.default_rng(12)
    names = shop.rig.names
    shoulders = Trunk(shop, ["spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01", "upperarm_l", "upperarm_r"])
    # The opening at the front widens, so the arms stay free. Zero is straight behind.
    half = np.interp(share, [0, 0.10, 0.22, 0.45, 1.0], [2.75, 2.45, 1.95, 1.62, 1.50])
    angles = np.stack([np.linspace(-limit, limit, columns) + np.pi for limit in half])
    waves = sum(random.uniform(0.5, 1) * np.sin(angles * k + random.uniform(0, 6.3)) for k in (7, 11, 16, 23)) / 2.0

    def place(points):
        scale = points[:13380, 1].max() / shop.frame.points[:13380, 1].max()
        neck, width = shop.rig.measure(points)["neck_01"], abs(shop.rig.measure(points)["upperarm_l"][0])
        result, last = [], np.zeros(columns)
        for row in range(rows):
            height = (top + (bottom - top) * share[row]) * scale
            if row <= 3:
                # Over the shoulders: from a ring round the neck out to the shoulder points.
                out = row / 3.0
                away = np.hypot(np.sin(angles[row]) * (0.080 + (width + 0.012) * out), np.cos(angles[row]) * (0.080 + 0.075 * out))
                away = np.maximum(away, last)
                sag = 0.030 * out + 0.075 * out ** 2 * np.abs(np.sin(angles[row])) ** 2
                height = np.full(columns, (neck[1] + 0.030) if row == 0 else 0) + (0 if row == 0 else 1) * (neck[1] + 0.034 - sag)
                centre = neck[2] - 0.012
            else:
                away = np.maximum(shoulders.outline(points, max(height, m.shoulder * scale - 0.18), angles[row]) * np.where(np.abs(np.sin(angles[row])) > 0.7, 0.92, 1.0) + 0.030, last * 0.996)
                height, centre = np.full(columns, height), neck[2] * max(0, 1 - (row - 3) / 4.0) - 0.012
            last = away
            away = away + waves[row] * 0.022 * np.clip((share[row] - 0.12) * 1.6, 0, 1)
            result.append(np.stack([np.sin(angles[row]) * away, height, np.cos(angles[row]) * away + centre], axis=1))
        return np.concatenate(result)

    weights = np.zeros((rows * columns, len(names)))
    spots = place(shop.frame.points)
    for index, spot in enumerate(spots):
        row = index // columns
        if row <= 4:
            side = np.clip(abs(spot[0]) / 0.17, 0, 1) * (0.55 if row >= 2 else 0.25)
            weights[index, names.index("clavicle_l" if spot[0] > 0 else "clavicle_r")] = side
            weights[index, names.index("spine_03")] = 1 - side
        else:
            # Down the chain of cloak bones by height.
            link = np.clip((shop.rig.place["cape_0"][1] - spot[1]) / (shop.rig.place["cape_0"][1] - shop.rig.place["cape_1"][1]), 0, 3)
            low = int(min(link, 2))
            fade = np.clip((row - 4) / 3.0, 0, 1)
            weights[index, names.index(f"cape_{low}")] = (1 - (link - low)) * fade
            weights[index, names.index(f"cape_{low + 1}")] = (link - low) * fade
            weights[index, names.index("spine_03")] += 1 - fade
    faces, flat = grid(rows, columns, False, angles * 0.22, share * (top - bottom))
    sheet = Piece(place, faces, flat, weights)
    pieces = [sheet, follow(shop, sheet, rows - 2, rows, columns, 0.003)]

    # A lowered hood: a soft roll of cloth behind the neck.
    turn, around = np.linspace(-2.45, 2.45, 34), np.linspace(0, 2 * np.pi, 13)[:-1]

    def hood(points):
        neck, result = shop.rig.measure(points)["neck_01"], []
        for angle in turn:
            back = np.cos(angle) * 0.5 + 0.5
            thick = 0.017 + 0.034 * back
            way = np.array([np.sin(angle), 0, -np.cos(angle)])
            centre = neck + way * (0.092 + 0.022 * back) + [0, 0.032 + 0.010 * back - 0.026 * (1 - back), -0.010]
            for step in around:
                ripple = 1 + 0.10 * np.sin(step * 3 + angle * 5) * back
                result.append(centre + (way * np.cos(step) * thick * 1.15 + np.array([0, 1, 0]) * np.sin(step) * thick * 0.85) * ripple)
        return np.array(result)

    faces, flat = grid(len(turn), len(around), True, np.linspace(0, 0.22, len(around) + 1), turn * 0.11, True)
    pieces.append(Piece(hood, faces, flat, np.tile(m.bone(spine_03=0.8, neck_01=0.2), (len(turn) * len(around), 1))))
    for side in (-1, 1):
        def clasp(points, side=side):
            neck = shop.rig.measure(points)["neck_01"]
            x, y = side * 0.042, neck[1] - 0.030
            return np.array([x, y, max(surface_z(points, m, x, y), neck[2] + 0.055) + 0.034]), np.eye(3)
        pieces.append(block(shop, clasp, (0.034, 0.034, 0.010), m.bone(spine_03=1.0), METAL, 0.95, 0.12))
    def chain(points):
        neck = shop.rig.measure(points)["neck_01"]
        share_ = np.linspace(-1, 1, 11)
        return np.stack([share_ * 0.040, neck[1] - 0.030 - 0.016 * (1 - share_ ** 2), np.array([max(surface_z(points, m, x * 0.04, neck[1] - 0.035), neck[2] + 0.055) for x in share_]) + 0.037], axis=1)
    pieces.append(cord(shop, chain, 0.0022, np.tile(m.bone(spine_03=1.0), (11, 1)), METAL))
    sew(shop, "cloak", pieces)


def waist_path(shop, m, height, ease, columns=64, tilt=0.0):
    angles = np.linspace(0, 2 * np.pi, columns, endpoint=False)

    def path(points):
        scale = points[:13380, 1].max() / shop.frame.points[:13380, 1].max()
        away = m.trunk.outline(points, height * scale, angles, 0.03) + ease
        out = np.stack([np.sin(angles), np.zeros(columns), np.cos(angles)], axis=1)
        centre = out * away[:, None] + [0, height * scale, 0]
        centre[:, 1] += tilt * np.sin(angles)
        return centre, out, np.tile([0.0, 1.0, 0.0], (columns, 1))
    return path


def on_belt(path, angle, out, down=0.0, columns=64):
    index = int(round(angle / (2 * np.pi) * columns)) % columns

    def anchor(points):
        centre, away, up = path(points)
        side = np.cross(up[index], away[index])
        return centre[index] + away[index] * out - up[index] * down, np.stack([side, up[index], away[index]])
    return anchor


def make_belts(shop, m):
    row = m.bone(pelvis=0.65, spine_01=0.35)
    height = m.waist - 0.012

    def belt(ease=0.027):
        path = waist_path(shop, m, height, ease)
        return path, [strap(shop, path, 0.042, 0.005, np.tile(row, (64, 1)), CLOTH),
            ring(shop, on_belt(path, 0.0, 0.009), 0.024, 0.0032, row, 1.05, steps=24),
            block(shop, on_belt(path, 0.0, 0.010), (0.004, 0.046, 0.004), row, METAL, 0.5, resolution=3),
            block(shop, on_belt(path, 0.42, 0.007), (0.016, 0.050, 0.008), row, TRIM, 0.4, resolution=3)]

    def pouch(path, angle, size, legs):
        share = row * (1 - legs) + m.bone(**{"thigh_l" if np.sin(angle) > 0 else "thigh_r": legs})
        return [block(shop, on_belt(path, angle, 0.012 + size[2] / 2, size[1] * 0.42), size, share, TRIM, 0.42, 0.18, 7),
            block(shop, on_belt(path, angle, 0.017 + size[2] / 2, size[1] * 0.16), (size[0] * 1.04, size[1] * 0.56, size[2] * 1.02), share, CLOTH, 0.36, 0.16, 7),
            block(shop, on_belt(path, angle, 0.030 + size[2] * 1.02, size[1] * 0.34), (0.012, 0.012, 0.006), share, METAL, 0.9, resolution=4)]

    path, plain = belt()
    sew(shop, "belt_plain", plain)
    path, pieces = belt()
    for angle, size in ((1.15, (0.085, 0.095, 0.042)), (1.75, (0.060, 0.075, 0.036)), (5.0, (0.075, 0.105, 0.040))):
        pieces += pouch(path, angle, size, 0.12)
    sew(shop, "belt_pouches", pieces)

    # A satchel on a strap from the right shoulder to the left hip.
    count = 60
    turn = np.linspace(0, 2 * np.pi, count, endpoint=False)

    def sling(points):
        place = shop.rig.measure(points)
        high = np.array([-abs(place["upperarm_l"][0]) * 0.52, place["upperarm_l"][1] + 0.055, place["neck_01"][2]])
        low = np.array([m.trunk.outline(points, place["pelvis"][1] + 0.03, np.array([np.pi / 2]))[0] + 0.035, place["pelvis"][1] + 0.02, 0.0])
        middle, half = (high + low) / 2, (high - low) / 2
        centre = np.array([middle + half * np.cos(angle) for angle in turn])
        front = np.sin(turn) >= 0
        for index, spot in enumerate(centre):
            face = surface_z(points, m, spot[0], spot[1], bool(front[index]))
            ends = np.abs(np.sin(turn[index]))
            z = face + (0.030 if front[index] else -0.032)
            centre[index, 2] = z * min(1, ends * 2.2) + spot[2] * (1 - min(1, ends * 2.2))
            centre[index, 1] += 0.016 * np.exp(-(np.angle(np.exp(1j * turn[index])) / 0.35) ** 2)
        centre = ndimage.gaussian_filter1d(centre, 1.6, axis=0, mode="wrap")
        along = np.roll(centre, -1, axis=0) - np.roll(centre, 1, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True)
        out = centre - middle * [1, 1, 0]
        out = out * [0.35, 0.35, 1.0] + np.array([[-0.05, 0.1, 0]]) * np.clip(np.cos(turn), 0, 1)[:, None] + np.array([[0.1, 0, 0]]) * np.clip(-np.cos(turn), 0, 1)[:, None]
        out -= along * (out * along).sum(axis=1, keepdims=True)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        return centre, out, np.cross(out, along)

    follow_ = np.array([m.bone(spine_03=1.0) * share + m.bone(pelvis=1.0) * (1 - share) for share in np.clip(0.5 + 0.75 * np.cos(turn), 0, 1)])
    path, pieces = belt()
    pieces.append(strap(shop, sling, 0.032, 0.005, follow_, CLOTH))
    hip = m.bone(pelvis=0.86, thigh_l=0.14)

    def bag(points, out=0.0, down=0.0):
        place = shop.rig.measure(points)
        x = m.trunk.outline(points, place["pelvis"][1] - 0.04, np.array([np.pi / 2 + 0.25]))[0] + 0.062
        return np.array([x + out, place["pelvis"][1] - 0.055 - down, -0.035]), np.array([[0, 0, -1.0], [0, 1, 0], [1.0, 0, 0]])
    pieces += [block(shop, bag, (0.215, 0.175, 0.066), hip, CLOTH, 0.30, 0.22, 9),
        block(shop, lambda points: bag(points, 0.011, -0.030), (0.222, 0.118, 0.070), hip, TRIM, 0.26, 0.20, 9)]
    for z in (-0.05, 0.05):
        def buckle(points, z=z):
            centre, axes = bag(points, 0.054, 0.018)
            return centre + [0, 0, z], axes
        pieces += [block(shop, buckle, (0.014, 0.062, 0.006), hip, CLOTH, 0.3, resolution=3), ring(shop, lambda points, b=buckle: (b(points)[0] + [0.004, -0.008, 0], b(points)[1]), 0.0095, 0.0016, hip, steps=14, sides=5)]
    sew(shop, "satchel", pieces)


def make_jewellery(shop, m):
    chest = m.bone(spine_03=1.0)
    steps = np.linspace(-np.pi, np.pi, 41)

    def string(points):
        neck = shop.rig.measure(points)["neck_01"]
        spots = []
        for angle in steps:
            front = np.cos(angle) * 0.5 + 0.5
            x, y = np.sin(angle) * 0.076, neck[1] + 0.012 - 0.085 * front ** 1.6
            z = max(surface_z(points, m, x, y), neck[2] + 0.030) + 0.016 if front > 0.45 else neck[2] + np.cos(angle) * 0.078
            spots.append([x, y, z])
        return ndimage.gaussian_filter1d(np.array(spots), 1.5, axis=0, mode="nearest")

    def charm(points):
        return string(points)[20] + [0, -0.017, 0.003], np.eye(3)
    sew(shop, "pendant", [cord(shop, string, 0.0014, np.tile(chest, (41, 1)), TRIM), ring(shop, charm, 0.0115, 0.0021, chest, 1.25, steps=20),
        block(shop, charm, (0.013, 0.019, 0.007), chest, CLOTH, 0.8, resolution=5)])

    head = m.bone(Head=1.0)
    skull = Trunk(shop, ["Head"])
    columns = 64
    angles = np.linspace(0, 2 * np.pi, columns, endpoint=False)

    def brow(points):
        eye = shop.rig.measure(points)["eye_l"]
        away = skull.outline(points - [0, 0, 0.02], eye[1] + 0.052, angles, 0.012) + 0.007
        out = np.stack([np.sin(angles), np.zeros(columns), np.cos(angles)], axis=1)
        return out * away[:, None] + np.stack([np.zeros(columns), eye[1] + 0.046 + 0.010 * np.cos(angles), np.full(columns, 0.02)], axis=1), out, np.tile([0, 1.0, 0], (columns, 1))
    sew(shop, "circlet", [strap(shop, brow, 0.008, 0.0026, np.tile(head, (columns, 1)), METAL),
        block(shop, on_belt(brow, 0.0, 0.003), (0.012, 0.017, 0.009), head, CLOTH, 0.85, resolution=5)])
    sew(shop, "headband", [strap(shop, brow, 0.026, 0.0030, np.tile(head, (columns, 1)), CLOTH)])

    # Earlobes: the lowest points at the sides of the head, level with the nose.
    pieces = []
    for side in (-1, 1):
        def lobe(points, side=side):
            eye = shop.rig.measure(points)["eye_l"]
            body = points[:13380]
            near = np.flatnonzero((shop.frame.points[:13380, 0] * side > shop.frame.points[:13380][shop.frame.points[:13380, 1] > shop.rig.place["eye_l"][1] - 0.05][:, 0].max() - 0.012)
                & (np.abs(shop.frame.points[:13380, 1] - shop.rig.place["eye_l"][1]) < 0.06))
            spot = body[near][body[near][:, 1].argmin()]
            return np.array([spot[0], spot[1] - 0.004, spot[2]]), np.array([[0, 0, 1.0], [0, 1, 0], [1, 0, 0]])
        pieces.append(ring(shop, lobe, 0.0075, 0.0011, head, steps=18, sides=5))
    sew(shop, "earrings", pieces)


def make_beard(shop, m):
    """Short curved strips of hair, planted over the jaw."""
    points, eye = shop.frame.points, shop.rig.place["eye_l"]
    mouth = shop.rig.place["jaw"]
    zone = shop.beard_zone
    if zone is None:
        return
    faces = [[corner[0] for corner in face] for face in shop.frame.base.groups["body"]]
    chosen = [face for face in faces if zone[face].min() > 0.25]
    random = np.random.default_rng(21)
    size = np.array([np.linalg.norm(np.cross(points[f[1]] - points[f[0]], points[f[3]] - points[f[0]])) if len(f) == 4 else 0 for f in chosen])
    picks = random.choice(len(chosen), 1500, p=size / size.sum())
    normals_of = np.array([(*chosen[p][:4],) for p in picks])
    share = random.random((len(picks), 2))
    corner_share = np.stack([(1 - share[:, 0]) * (1 - share[:, 1]), share[:, 0] * (1 - share[:, 1]), share[:, 0] * share[:, 1], (1 - share[:, 0]) * share[:, 1]], axis=1)
    triangles = np.array([(f[0], f[s], f[s + 1]) for f in faces for s in range(1, len(f) - 1)])
    long_ = random.uniform(0.016, 0.027, len(picks)) * (0.55 + 0.45 * (corner_share * zone[normals_of]).sum(axis=1))
    twist, lift = random.uniform(-0.5, 0.5, len(picks)), random.uniform(0.25, 0.55, len(picks))

    def place(body):
        normals = shade(body, triangles)
        root = (body[normals_of] * corner_share[..., None]).sum(axis=1)
        out = (normals[normals_of] * corner_share[..., None]).sum(axis=1)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        down = np.array([0, -1.0, 0]) - out * -out[:, 1:2]
        down /= np.maximum(np.linalg.norm(down, axis=1, keepdims=True), 1e-6)
        side = np.cross(down, out)
        way = down * np.cos(twist)[:, None] + side * np.sin(twist)[:, None]
        across = np.cross(way, out) * 0.0042
        rows = []
        for step in (0.0, 0.5, 1.0):
            spot = root - out * 0.001 + way * (long_ * step)[:, None] + out * (long_ * lift * (step - 0.75 * step ** 2))[:, None]
            rows += [spot - across, spot + across]
        return np.concatenate(rows)

    count = len(picks)
    faces_, spots = [], []
    for index in range(count):
        left = random.integers(0, 8) / 8.0
        base = len(spots)
        spots += [(left + dx / 8.0, 1 - v) for v in (0.02, 0.5, 0.98) for dx in (0.04, 0.96)]
        for row in (0, 1):
            a, b, c, d = row * 2, row * 2 + 1, row * 2 + 3, row * 2 + 2
            faces_.append([(a * count + index, base + a), (b * count + index, base + b), (c * count + index, base + c), (d * count + index, base + d)])
    weights = (shop.weights[normals_of] * corner_share[..., None]).sum(axis=1)
    piece = Piece(place, faces_, spots, np.tile(weights, (6, 1)))
    base_points = place(points)
    shapes = {key: place(points + moved) - base_points for key, moved in shop.frame.shapes.items()}
    shop.keep("beard_short", base_points, piece.faces, piece.picture, piece.weights, shapes)
