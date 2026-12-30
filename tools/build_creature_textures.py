"""Paints the strand, hair, feather, scale and frond textures that creatures wear.

Run: python tools/build_creature_textures.py <poly-haven-folder>
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

OUT = Path(__file__).resolve().parent.parent / "assets/textures/creatures"
rng = np.random.default_rng(5)
smooth = lambda lo, hi, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - lo) / (hi - lo), 0, 1))


def save(name, *channels):
    data = np.stack(channels, -1)
    Image.fromarray((np.clip(data, 0, 1) * 255 + .5).astype(np.uint8)).save(OUT / name)


def normal_of(height, strength, wrap=("wrap", "wrap")):
    dx = ndi.sobel(height, 1, mode=wrap[1]) * strength
    dy = ndi.sobel(height, 0, mode=wrap[0]) * strength
    n = np.stack([-dx, dy, np.ones_like(height)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5


def tile_noise(size, sigma):
    g = ndi.gaussian_filter(rng.standard_normal((size, size)), sigma, mode="wrap")
    return g / g.std()


def strands(size=512, count=44):
    """Red: how far each strand reaches. Green: a value per strand. Blue: clumping."""
    jitter, length, shade = rng.uniform(-.34, .34, (count, count, 2)), rng.uniform(.45, 1, (count, count)), rng.random((count, count))
    y, x = np.mgrid[0:size, 0:size] / size * count
    best, value = np.zeros((size, size)), np.zeros((size, size))
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cy, cx = np.floor(y).astype(int) + oy, np.floor(x).astype(int) + ox
            j = jitter[cy % count, cx % count]
            d = np.hypot(y - cy - .5 - j[..., 0], x - cx - .5 - j[..., 1])
            reach = np.clip(1 - d / .78, 0, 1) ** .75 * length[cy % count, cx % count]
            better = reach > best
            best = np.where(better, reach, best)
            value = np.where(better, shade[cy % count, cx % count], value)
    clump = .5 + .22 * tile_noise(size, 26) + .12 * tile_noise(size, 9)
    save("strands.png", best, value, clump)


def hair(width=128, height=512, cells=4):
    """Four locks side by side. Red: shade, alpha: coverage. The root is at the top."""
    shade, alpha = np.zeros((height, width * cells)), np.zeros((height, width * cells))
    v = np.linspace(0, 1, height)
    for c in range(cells):
        middle = width * (c + .5)
        for _ in range(46):
            start, end = rng.normal(0, .19), rng.normal(0, .17)
            bend, wave, phase = rng.normal(0, .09), rng.uniform(0, .025), rng.uniform(0, 6.3)
            reach, thick, tone = rng.uniform(.55, 1), rng.uniform(1.0, 2.3), rng.uniform(.45, 1)
            x = middle + width * np.clip(start + (end - start) * v + bend * np.sin(v * 3.1) + wave * np.sin(v * 9 + phase), -.46, .46)
            r = thick * np.clip(1 - v / reach, 0, 1) ** .55
            cols = np.arange(width * c, width * (c + 1))
            d = np.abs(cols[None] - x[:, None])
            cover = np.clip(r[:, None] - d + .5, 0, 1) * (r[:, None] > .05)
            tint = tone * (1 - .35 * np.clip(d / np.maximum(r[:, None], .1), 0, 1))
            part = (slice(None), slice(width * c, width * (c + 1)))
            shade[part] = shade[part] * (1 - cover) + tint * cover
            alpha[part] = np.maximum(alpha[part], cover)
    solid = ndi.gaussian_filter(alpha, 3)
    fill = ndi.gaussian_filter(shade * alpha, 3) / np.maximum(solid, 1e-3)
    save("hair.png", np.where(alpha > .02, shade, fill), np.zeros_like(shade), np.zeros_like(shade), alpha)


def feathers(size=256, cells=4):
    """Body, covert, flight and tail feathers side by side, quill at the top."""
    shade, alpha, height = (np.zeros((size * 2, size * cells)) for _ in range(3))
    v, x = np.meshgrid(np.linspace(0, 1, size * 2), np.linspace(-1, 1, size), indexing="ij")
    shapes = [(.86, .86, .55, .34), (.70, .70, .75, .22), (.34, .66, 2.2, .06), (.60, .60, 1.6, .08)]
    for c, (left, right, blunt, fluff) in enumerate(shapes):
        shaft = .10 * np.sin(v * 2.0) * (c == 2)
        u = x - shaft
        side = np.where(u < 0, left, right)
        profile = np.clip(v / .22, 0, 1) ** .7 * np.clip(1 - np.clip((v - .55) / .45, 0, 1) ** (1.4 + blunt), 0, 1) ** .62
        barb = v * 26 - np.abs(u) * (9 if c < 2 else 13)
        ragged = np.interp(barb * 3 % 97, np.arange(98), rng.random(98))
        edge = side * profile * (1 - fluff * ragged)
        for _ in range(4):  # Splits, where barbs have come unhooked.
            at, s = rng.uniform(8, 20), rng.choice([-1, 1])
            split = np.abs(barb - at) < .10 + .5 * np.clip(np.abs(u) - .25, 0, 1)
            edge = np.where(split & (np.sign(u) == s), np.minimum(edge, .30 + .2 * rng.random()), edge)
        cover = smooth(.012, -.012, np.abs(u) - edge)
        lines = .5 + .5 * np.sin(barb * 2 * np.pi * 2.2)
        rib = smooth(.045, .0, np.abs(u))
        part = (slice(None), slice(size * c, size * (c + 1)))
        shade[part] = np.clip(.72 + .16 * lines - .20 * smooth(.5, 1, np.abs(u) / np.maximum(edge, .02)) + .25 * rib, 0, 1)
        height[part] = lines * .35 + rib * 2.2 - (u / .8) ** 2 * 1.2
        alpha[part] = np.maximum(cover, rib * (v < .3) * (v > .0))
    n = normal_of(height, .35, ("nearest", "nearest"))
    save("feather.png", shade, shade, shade, alpha)
    save("feather_normal.png", n[..., 0], n[..., 1], n[..., 2])


def scales(size=512, count=20):
    """Overlapping rounded scales, tiling both ways."""
    y, x = np.mgrid[0:size, 0:size] / size * count
    height, tone = np.full((size, size), -9.), np.zeros((size, size))
    values = rng.random((count, count))
    for row in range(-1, 3):  # Later rows lie on top of earlier ones.
        r = np.floor(y).astype(int) - row
        shift = (r % 2) * .5
        for o in (0, 1):
            col = np.floor(x - shift).astype(int) + o
            dx, dy = x - col - shift, y - r
            d = np.hypot(dx / .62, dy / 1.25) + .0 * dy
            inside = (d < 1) & (dy >= 0)
            h = (1 - d ** 2.5) * .55 + dy * .55
            better = inside & (h > height)
            height = np.where(better, h, height)
            tone = np.where(better, values[r % count, col % count], tone)
    height = ndi.gaussian_filter(height, .8, mode="wrap")
    n = normal_of(height, 1.1)
    save("scales.png", n[..., 0], n[..., 1], .45 + .55 * np.clip(height - height.min(), 0, 1), tone * .5 + .5)


def moss_sprig(size):
    """A cushion of moss seen from the side: short stems, each set with tiny leaves."""
    w, h = size
    y, x = np.mgrid[0:h, 0:w].astype(float)
    out = np.zeros((h, w, 4))

    def blade(ax, ay, bx, by, r, color):
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy), 0, 1)
        cover = np.clip(r * np.sin(np.clip(t * .8 + .2, 0, 1) * np.pi) ** .7 - np.hypot(x - ax - dx * t, (y - ay - dy * t)) + .5, 0, 1)
        out[..., :3] = out[..., :3] * (1 - cover[..., None]) + np.array(color) * (.75 + .5 * t[..., None]) * cover[..., None]
        out[..., 3] = np.maximum(out[..., 3], cover)
    for _ in range(26):
        lean, tall = rng.normal(0, .30), rng.uniform(.5, .95) * h
        ax, bx = w / 2 + rng.normal(0, w * .10), w / 2 + lean * w
        bx = np.clip(bx, w * .08, w * .92)
        tone = rng.uniform(.6, 1.15)
        blade(ax, -4, bx, tall, 2.2, np.array([.24, .22, .08]) * tone)
        for i in range(17):
            t = .12 + .88 * i / 16
            px, py = ax + (bx - ax) * t, -4 + (tall + 4) * t
            side, reach = (-1) ** i, w * .11 * (1.1 - .6 * t)
            blade(px, py, px + side * reach, py + reach * rng.uniform(.8, 1.8), 4.6, np.array([.30 + .16 * t, .42 + .14 * t, .10]) * tone * rng.uniform(.8, 1.15))
    return out


def fronds(folder, size=(256, 512)):
    """Fern fronds, moss and a sprig cut from scanned plants, side by side, root at the top."""
    load = lambda p: np.asarray(Image.open(folder / p).convert("RGB"), float) / 255
    fern, fern_arm = load("mod/fern_02/textures/fern_02_diff_1k.jpg"), load("mod/fern_02/textures/fern_02_arm_1k.jpg")
    fern_mask = smooth(.10, .25, 1 - fern_arm[..., 1])
    sheet = np.zeros((size[1], size[0] * 4, 4))
    boxes = [(fern, fern_mask, (80, 90, 240, 975)), (fern, fern_mask, (315, 20, 470, 775)),
             (fern, fern_mask, (500, 500, 650, 970))]
    for i, (color, mask, (x0, y0, x1, y1)) in enumerate(boxes):
        cut = np.concatenate([color, mask[..., None]], -1)[y0:y1, x0:x1]
        # Bleed the plant's own colour outwards, so edges do not pick up the background.
        solid = ndi.gaussian_filter(cut[..., 3], 5)[..., None]
        near = np.stack([ndi.gaussian_filter(cut[..., k] * cut[..., 3], 5) for k in range(3)], -1) / np.maximum(solid, 1e-3)
        cut[..., :3] = np.where(cut[..., 3:] > .5, cut[..., :3], near)
        image = Image.fromarray((np.clip(cut, 0, 1) * 255).astype(np.uint8)[::-1]).resize(size, Image.LANCZOS)
        sheet[:, i * size[0]:(i + 1) * size[0]] = np.asarray(image, float) / 255
    sheet[:, size[0] * 3:] = moss_sprig(size)
    grey = sheet[..., :3].mean(-1, keepdims=True)
    sheet[..., :3] = np.clip((grey + (sheet[..., :3] - grey) * 1.1) * 1.5, 0, 1)
    save("frond.png", *np.moveaxis(sheet, -1, 0))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    strands(); hair(); feathers(); scales()
    if len(sys.argv) > 1:
        fronds(Path(sys.argv[1]))
