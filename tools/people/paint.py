"""Prepares the pictures people wear: skin, eyes, hair, fabric, scars and markings.

Hair and cloth are stored without colour, so the game can dye them any shade.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 2048
KINS = {"a": "african", "b": "asian", "c": "caucasian"}
FABRICS = {"linen": "rough_linen", "leather": "brown_leather", "wool": "wool_boucle", "herringbone": "poly_wool_herringbone",
    "canvas": "hessian_230", "knit": "knitted_fleece"}


def make(shop, source, root, wanted=()):
    """`wanted` picks some of: skins, zones, wear, fabrics."""
    everything = not wanted or "paint" in wanted
    out = os.path.join(root, "assets/textures/people")
    os.makedirs(out, exist_ok=True)
    if everything or {"skins", "zones"} & set(wanted):
        places, inside = spread(shop, SIZE)
        if everything or "skins" in wanted:
            make_skins(shop, source, out, places, inside)
        if shop.name == "broad" and (everything or "zones" in wanted):
            make_zones(shop, out, places, inside)
    if shop.name == "broad" and (everything or "wear" in wanted):
        make_wear(shop, out)
    if shop.name == "broad" and (everything or "fabrics" in wanted):
        make_fabrics(source, out)


def spread(shop, size):
    """Which point of the body each picture point lies on."""
    body = shop.meshes["body"]
    spots = body.picture * [size, -size] + [0, size]
    places, inside = np.zeros((size, size, 3), np.float32), np.zeros((size, size), bool)
    for corners in body.triangles:
        (ax, ay), (bx, by), (cx, cy) = spots[corners]
        left, right = int(max(min(ax, bx, cx) - 1, 0)), int(min(max(ax, bx, cx) + 2, size))
        top, bottom = int(max(min(ay, by, cy) - 1, 0)), int(min(max(ay, by, cy) + 2, size))
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-9 or left >= right or top >= bottom:
            continue
        y, x = np.mgrid[top:bottom, left:right] + 0.5
        v = ((x - ax) * (cy - ay) - (cx - ax) * (y - ay)) / area
        w = ((bx - ax) * (y - ay) - (x - ax) * (by - ay)) / area
        u = 1 - v - w
        hit = (u > -0.02) & (v > -0.02) & (w > -0.02)
        spot = u[..., None] * body.points[corners[0]] + v[..., None] * body.points[corners[1]] + w[..., None] * body.points[corners[2]]
        places[top:bottom, left:right][hit] = spot[hit]
        inside[top:bottom, left:right] |= hit
    # Carry the edges outwards, so nothing bleeds in at the seams.
    nearest = ndimage.distance_transform_edt(~inside, return_distances=False, return_indices=True)
    return places[tuple(nearest)], inside


def ramp(value, low, high):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def make_skins(shop, source, out, places, inside):
    folder = os.path.join(source, "mhp/makehuman_system_assets/x/skins")
    gender = "male" if shop.name == "broad" else "female"
    linen = np.asarray(Image.open(os.path.join(source, "fabric/rough_linen_albedo.jpg")).convert("RGB").resize((256, 256)), float)
    linen = np.tile(linen, (SIZE // 256, SIZE // 256, 1)) / linen.mean() * np.array([176.0, 166.0, 148.0])
    under = underwear(shop, places)[..., None]
    for age in ("young", "old"):
        for kin, race in KINS.items():
            path = os.path.join(folder, f"{age}_{race}_{gender}")
            picture = next(name for name in sorted(os.listdir(path)) if name.endswith(".png"))
            skin = np.asarray(Image.open(os.path.join(path, picture)).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS), float)
            save(skin * (1 - under) + linen * under, os.path.join(out, f"skin_{shop.name}_{kin}_{age}.jpg"), 90)
            if kin == "c":
                save(relief(skin.mean(axis=2), under[..., 0]), os.path.join(out, f"skin_{shop.name}_{age}_normal.jpg"), 92)


def underwear(shop, places):
    """People always wear at least this, whatever else is taken off."""
    x, y = np.abs(places[..., 0]), places[..., 1]
    hips, chest = shop.rig.place["pelvis"][1], shop.rig.place["upperarm_l"][1]
    width = shop.rig.place["upperarm_l"][0]
    cover = ramp(y, hips - 0.16, hips - 0.155) * ramp(-y, -hips - 0.13, -hips - 0.125) * (x < 0.26)
    if shop.name == "slight":
        band = ramp(y, chest - 0.235, chest - 0.23) * ramp(-y, -chest + 0.02, -chest + 0.025) * (x < width + 0.02)
        cover = np.maximum(cover, band)
    return cover


def relief(grey, flat):
    """Pores and creases, taken from the fine shading of the skin itself."""
    fine = ndimage.gaussian_filter(grey, 0.7) - ndimage.gaussian_filter(grey, 5)
    wide = ndimage.gaussian_filter(grey, 2) - ndimage.gaussian_filter(grey, 14)
    noise = ndimage.gaussian_filter(np.random.default_rng(4).normal(size=grey.shape), 1.1) * 7.0
    height = (np.clip(fine, -14, 14) * 0.55 + np.clip(wide, -18, 18) * 0.5 + noise * 0.5) * (1 - flat)
    return to_normal(height, 0.055)


def to_normal(height, strength):
    dy, dx = np.gradient(height)
    normal = np.stack([-dx * strength, dy * strength, np.ones_like(height)], axis=-1)
    return (normal / np.linalg.norm(normal, axis=-1, keepdims=True) * 0.5 + 0.5) * 255


def measure_face(shop):
    """Heights of the features, found from the middle line of the face."""
    points, eye = shop.frame.points[:13380], shop.rig.place["eye_l"]
    nose = points[(np.abs(points[:, 0]) < 0.01) & (points[:, 1] > eye[1] - 0.07) & (points[:, 1] < eye[1])]
    tip = nose[nose[:, 2].argmax()]
    chin = eye[1] - (points[:, 1].max() - eye[1]) * 0.98
    return eye, tip, chin, tip[1] - (tip[1] - chin) * 0.44


def find_beard(shop, places):
    """From 0 to 1, how much of a beard grows at each place."""
    eye, tip, chin_y, mouth_y = measure_face(shop)
    head = shop.rig.place["Head"]
    x, y, z = places[..., 0], places[..., 1], places[..., 2]
    side = np.abs(x)
    lips = ramp(1 - np.hypot(side / 0.027, (y - mouth_y) / 0.0115), 0.0, 0.25) * (z > tip[2] - 0.05)
    # The upper edge runs from the ear to the corner of the mouth, then under the nose.
    edge = np.where(side < 0.03, tip[1] - 0.012, np.interp(side, [0.03, 0.045, 0.062, 0.075], [mouth_y + 0.012, mouth_y + 0.018, mouth_y + 0.045, eye[1] - 0.012]))
    return ramp(edge - y, -0.003, 0.007) * ramp(y, chin_y - 0.04, chin_y - 0.015) * ramp(z, head[2] - 0.005, head[2] + 0.02) * (1 - lips) * (y > chin_y - 0.045)


def make_zones(shop, out, places, inside):
    """Where beards and hair grow, and where scars and markings lie, by place on the face.

    Both bodies share one layout, so both share these.
    """
    head, points = shop.rig.place["Head"], shop.meshes["body"].points
    eye, tip, chin_y, mouth_y = measure_face(shop)
    x, y, z = places[..., 0], places[..., 1], places[..., 2]
    side = np.abs(x)
    is_head = y > chin_y - 0.045
    lips = ramp(1 - np.hypot(side / 0.027, (y - mouth_y) / 0.0115), 0.0, 0.25) * (z > tip[2] - 0.05)
    beard = find_beard(shop, places)
    # Hair starts above the forehead, in front of the ear, and at the nape.
    crown = points[:, 1].max()
    hairline = np.interp(z - head[2], [-0.09, -0.02, 0.03, 0.07, 0.11], [eye[1] - 0.07, eye[1] - 0.045, eye[1] + 0.03, eye[1] + 0.062, eye[1] + 0.066])
    scalp = ramp(y - hairline, -0.004, 0.012) * is_head
    zones = np.stack([beard, scalp, lips], axis=-1)
    save(blur(zones, 1.0) * 255, os.path.join(out, "face_zones.png"))

    wobble = ndimage.gaussian_filter(np.random.default_rng(9).normal(size=x.shape), 9) * 9 * 0.0011
    def stroke(x0, y0, x1, y1, width, left=None):
        across = x if left is None else np.abs(x)
        along = np.clip(((across - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1)
        away = np.hypot(across - x0 - along * (x1 - x0), y - y0 - along * (y1 - y0)) + wobble
        narrow = width * (0.35 + 0.65 * np.sin(np.pi * np.clip(along, 0.02, 0.98)))
        return ramp(narrow - away, -0.0007, 0.0007) * (z > head[2] + 0.02) * is_head

    ex, ey = eye[0], eye[1]
    scars = np.stack([
        np.maximum(stroke(ex + 0.006, ey + 0.036, ex - 0.001, ey + 0.014, 0.0021), stroke(ex - 0.002, ey - 0.012, ex + 0.006, ey - 0.048, 0.0023)),
        np.maximum.reduce([stroke(-ex - 0.024, ey - 0.020 - step * 0.011, -ex + 0.016, ey - 0.034 - step * 0.011, 0.0017) for step in range(3)]),
        np.maximum(stroke(-0.016, ey - 0.018, 0.020, ey - 0.024, 0.0020), stroke(-0.012, mouth_y + 0.010, -0.019, mouth_y - 0.022, 0.0017)),
    ], axis=-1)
    save(blur(scars, 0.8) * 255, os.path.join(out, "face_scars.png"))

    def dot(cx, cy, size):
        return ramp(size - np.hypot(np.abs(x) - cx, y - cy) + wobble, -0.0006, 0.0006) * (z > head[2] + 0.02) * is_head

    bars = np.maximum(stroke(ex - 0.012, ey - 0.022, ex + 0.030, ey - 0.026, 0.0034, 1), stroke(ex - 0.008, ey - 0.032, ex + 0.026, ey - 0.036, 0.0026, 1))
    path = np.maximum.reduce([stroke(0, ey + 0.058, 0, ey + 0.012, 0.0030, 1), stroke(0, mouth_y - 0.013, 0, chin_y - 0.004, 0.0032, 1)]
        + [dot(0.013 + step * 0.011, ey + 0.036 - step * step * 0.0012, 0.0021) for step in range(4)])
    mask = ramp(0.019 - np.abs(y - ey - 0.001 - wobble * 2), -0.001, 0.001) * (z > head[2] + 0.02) * is_head * ramp(0.075 - side, 0, 0.01)
    stars = np.maximum.reduce([dot(ex + 0.020 - step * 0.006, ey - 0.020 - step * 0.009, 0.0024 - step * 0.0003) for step in range(4)]
        + [stroke(ex + 0.012, ey + 0.030, ex + 0.030, ey + 0.012, 0.0016, 1)])
    save(blur(np.stack([bars, path, mask, stars], axis=-1), 0.8) * 255, os.path.join(out, "face_markings.png"))


def blur(layers, amount):
    return np.stack([ndimage.gaussian_filter(layers[..., index].astype(float), amount) for index in range(layers.shape[-1])], axis=-1)


def make_wear(shop, out):
    import build_people as plan
    for name, folder in {**plan.FEATURES, **plan.HAIR, **plan.WEAR}.items():
        folder = os.path.join(shop.source, folder)
        pictures = [file for file in sorted(os.listdir(folder)) if file.lower().endswith((".png", ".jpg"))]
        if name == "eyes":
            folder = os.path.join(shop.source, "makehuman_system_assets/x/eyes/materials")
            pictures = ["grey_eye.png"]
        bumps = [file for file in pictures if "nrm" in file.lower() or "norm" in file.lower()]
        plain = [file for file in pictures if file not in bumps and "spec" not in file.lower() and "bump" not in file.lower()]
        picture = Image.open(os.path.join(folder, plain[0])).convert("RGBA")
        size = min(1024, picture.width)
        if name in ("teeth", "tongue", "eyes"):
            picture.convert("RGB").resize((min(size, 512), min(size, 512)), Image.LANCZOS).save(os.path.join(out, name + ".jpg"), quality=92)
            continue
        pixels = np.asarray(picture.resize((size, size * picture.height // picture.width), Image.LANCZOS), float)
        grey, alpha = pixels[..., :3] @ [0.3, 0.59, 0.11], pixels[..., 3]
        is_hair = name in plan.HAIR or name in plan.FEATURES
        solid = alpha > 100
        level = grey[solid].mean() if solid.any() else grey.mean()
        spread_ = max(grey[solid].std(), 4.0)
        grey = np.clip(128 + (grey - level) * (min(34 / spread_, 4.0) if is_hair else min(110 / max(level, 20), 2.4)), 8, 250)
        if is_hair:
            grey = np.where(solid, grey, 128)
            Image.fromarray(np.stack([grey, alpha], axis=-1).astype(np.uint8), "LA").save(os.path.join(out, name + ".png"), optimize=True)
        else:
            Image.fromarray(grey.astype(np.uint8), "L").save(os.path.join(out, name + ".jpg"), quality=90)
            normal = os.path.join(out, name + "_normal.jpg")
            if bumps and name != "sweater":
                Image.open(os.path.join(folder, bumps[0])).convert("RGB").resize((size, size), Image.LANCZOS).save(normal, quality=92)
            else:
                save(to_normal(ndimage.gaussian_filter(grey, 1.0), 0.05), normal, 92)


def make_strands(out):
    """Eight tufts of short hair for beards."""
    size, random = 512, np.random.default_rng(7)
    grey, alpha = np.full((size, size), 110.0), np.zeros((size, size))
    row = np.arange(size) / size
    for tuft in range(8):
        left = tuft * size / 8
        for _ in range(26):
            root, tip, length = random.uniform(6, 58), random.uniform(6, 58), random.uniform(0.62, 0.99)
            middle = left + root + (tip - root) * row ** 1.6 + np.sin(row * random.uniform(2, 5) + random.uniform(0, 6)) * 2.5
            wide, shade_ = random.uniform(1.0, 1.9) * np.clip(1.15 - row / length, 0, 1), random.uniform(70, 215)
            for step in range(int(size * length)):
                a, b = int(max(middle[step] - wide[step], left)), int(min(middle[step] + wide[step] + 1, left + 63))
                grey[step, a:b], alpha[step, a:b] = shade_, 255
    pixels = np.stack([grey, ndimage.gaussian_filter(alpha, 0.5)], axis=-1)
    Image.fromarray(pixels.astype(np.uint8), "LA").save(os.path.join(out, "beard_short.png"), optimize=True)


def make_creases(out):
    """Long soft folds, tiled over the clothes the game cuts itself."""
    size, random = 1024, np.random.default_rng(31)
    height = np.zeros((size, size))
    for wide, tall, amount in ((60, 190, 1.0), (28, 110, 0.55), (13, 60, 0.22)):
        layer = ndimage.gaussian_filter(random.normal(size=(size, size)), (tall, wide), mode="wrap")
        layer /= np.abs(layer).max()
        height += amount * (1 - np.abs(layer) * 2.2) ** 3
    height = ndimage.gaussian_filter((height - height.min()) / (height.max() - height.min()), 2, mode="wrap")
    save(np.repeat((108 + height * 40)[..., None], 3, axis=2), os.path.join(out, "creases.jpg"), 90)
    save(to_normal(height * 60, 0.22), os.path.join(out, "creases_normal.jpg"), 92)


def make_fabrics(source, out):
    make_strands(out)
    make_creases(out)
    for name, scan in FABRICS.items():
        grey = np.asarray(Image.open(os.path.join(source, f"fabric/{scan}_albedo.jpg")).convert("L"), float)
        grey = np.clip(128 + (grey - ndimage.gaussian_filter(grey, 80, mode="wrap")) * 1.2, 10, 245)
        Image.fromarray(grey.astype(np.uint8), "L").save(os.path.join(out, f"fabric_{name}.jpg"), quality=90)
        Image.open(os.path.join(source, f"fabric/{scan}_normal.jpg")).convert("RGB").save(os.path.join(out, f"fabric_{name}_normal.jpg"), quality=92)


def save(pixels, path, quality=95):
    Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8)).save(path, quality=quality)
