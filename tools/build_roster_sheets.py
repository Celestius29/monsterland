"""Lays out the nine roster sheets, one per element, from photographs of the models in the game.

1. godot --path . --script res://scripts/tools/roster_photos.gd -- <folder>
   then the same with the ids from `python tools/build_roster_sheets.py --angles`
2. python tools/build_roster_sheets.py <folder> [element ...]

Names, stages and families are read from data/creatures, so a sheet always shows what is in the game.
"""
import math, os, re, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
OUT = os.path.join(ROOT, "docs", "roster")
W, H = 3840, 2400
MARGIN, HEAD, GAP = 64, 222, 30
TITLE, LABEL = 148, 104

# Forms that say more from another side: camera turn and lift in degrees.
ANGLES = dict(aetherwing=(28, 38), cloudrazor=(28, 40), skydrake=(28, 34), stormsoar=(26, 34), arcjaw=(58, 30), sparkit=(58, 30),
    stormrend=(50, 24), voltigris=(58, 26), voidreaver=(58, 28), shadefin=(48, 34), infernox=(36, 24), ignivara=(30, 32),
    fulgarion=(8, 24), stormborn=(16, 8), obsidrake=(48, 10), abyssveil=(48, 24), nullmourn=(56, 8), starlance=(58, 14),
    briarox=(52, 20), grovefather=(52, 18), verdantyr=(52, 20), vinelet=(52, 18), marivex=(52, 20), pelagorn=(52, 18),
    thalassor=(52, 16), deepmaw=(50, 14), cosmiore=(20, 16), radiarch=(16, 8), celesthorn=(16, 8))

# Name, subtitle, colour of the page, colour of the element.
PAGES = {
    1: ("Ember", "Fire, heat and volcanic life", (104, 74, 60), (255, 138, 62)),
    2: ("Verdant", "Forest, growth and plant life", (172, 184, 152), (62, 118, 44)),
    3: ("Tide", "Rivers, oceans and aquatic life", (156, 182, 189), (12, 98, 128)),
    4: ("Gale", "Wind, atmosphere and flight", (108, 132, 152), (206, 236, 244)),
    5: ("Terra", "Earth, minerals and geological life", (186, 168, 140), (128, 76, 28)),
    6: ("Frost", "Ice, snow and cold", (72, 96, 120), (178, 226, 250)),
    7: ("Tempest", "Electricity, storms and electromagnetic energy", (92, 91, 114), (255, 220, 92)),
    8: ("Umbral", "Shadows, darkness and the void", (174, 161, 186), (88, 42, 132)),
    9: ("Astral", "Celestial, cosmic and stellar life", (98, 88, 126), (255, 226, 158)),
}


def font(name, size):
    return ImageFont.truetype(os.path.join(ROOT, "assets", "fonts", name), size)


def read_families():
    from creature_catalogue import FAMILIES
    plans = {line["lineage"]: line["plan"] for line in FAMILIES}
    families = {}
    folder = os.path.join(ROOT, "data", "creatures")
    for file in os.listdir(folder):
        text = open(os.path.join(folder, file), encoding="utf8").read()
        body = text[text.rindex("[resource]"):]
        get = lambda key, default: (re.search(rf"^{key} = (.*)$", body, re.M) or (0, default))[1].strip('&"')
        if get("lineage", ""):
            families.setdefault((int(get("element", "0")), get("lineage", "")), []).append((int(get("stage", "1")), file[:-5], get("display_name", ""), get("hovers", "false") == "true"))
    order = list(plans)
    return {element: [(plans[key[1]], sorted(forms)) for key, forms in sorted(families.items(), key=lambda one: order.index(one[0][1])) if key[0] == element]
            for element in PAGES}


def draw_icon(element, size, color):
    """A plain sign for each element, drawn large and made smaller for clean edges."""
    n = size * 4
    sign = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(sign)
    p = lambda x, y: (x * n, y * n)
    def blob(points, fill=255):
        # A closed smooth curve through the points.
        out = []
        for i in range(len(points)):
            a, b, c, e = (points[(i + k - 1) % len(points)] for k in range(4))
            for s in range(16):
                t = s / 16
                out.append(tuple(n * 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - e[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + e[k]) * t ** 3) for k in (0, 1)))
        d.polygon(out, fill=fill)
    def stroke(points, width):
        w = width * n
        q = [p(*one) for one in points]
        d.line(q, fill=255, width=round(w), joint="curve")
        for x, y in (q[0], q[-1]):
            d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)
    if element == 1:
        blob([(.52, .06), (.62, .28), (.80, .50), (.78, .78), (.52, .94), (.25, .80), (.20, .56), (.34, .40), (.44, .28)])
        blob([(.52, .52), (.62, .68), (.60, .84), (.49, .88), (.39, .80), (.42, .66)], 0)
    elif element == 2:
        blob([(.86, .10), (.86, .46), (.68, .76), (.36, .82), (.18, .66), (.22, .38), (.48, .18)])
        d.line([p(.10, .94), p(.34, .66), p(.72, .26)], fill=0, width=round(.035 * n)); stroke([(.08, .95), (.24, .77)], .05)
    elif element == 3:
        blob([(.50, .05), (.62, .30), (.80, .58), (.72, .86), (.50, .95), (.28, .86), (.20, .58), (.38, .30)])
        d.arc((.32 * n, .46 * n, .70 * n, .84 * n), 95, 175, fill=0, width=round(.045 * n))
    elif element == 4:
        for y, x, r, way in ((.36, .60, .13, 1), (.52, .74, .15, 1), (.68, .50, .12, -1)):
            turn = [(x + r * math.sin(a), y - way * (r - r * math.cos(a))) for a in [math.pi * k / 20 * 1.45 for k in range(21)]]
            stroke([(.08, y)] + turn, .062)
    elif element == 5:
        d.polygon([p(.04, .86), p(.36, .24), p(.52, .52), p(.64, .36), p(.96, .86)], fill=255)
        d.line([p(.36, .24), p(.44, .48), p(.36, .62), p(.42, .86)], fill=0, width=round(.03 * n))
    elif element == 6:
        for k in range(6):
            a = math.pi / 3 * k + math.pi / 6
            at = lambda r, turn=0.0: (.5 + r * math.cos(a + turn), .5 + r * math.sin(a + turn))
            stroke([(.5, .5), at(.43)], .05); stroke([at(.38, .32), at(.25), at(.38, -.32)], .042)
    elif element == 7:
        d.polygon([p(.60, .04), p(.20, .56), p(.46, .56), p(.36, .96), p(.80, .40), p(.53, .40)], fill=255)
    elif element == 8:
        d.ellipse((.10 * n, .10 * n, .90 * n, .90 * n), fill=255); d.ellipse((.32 * n, .04 * n, 1.02 * n, .74 * n), fill=0)
        d.ellipse((.58 * n, .30 * n, .70 * n, .42 * n), fill=255)
    else:
        for r, twist, thin in ((.46, 0, .10), (.28, math.pi / 4, .10)):
            d.polygon([p(.5 + (r if k % 2 == 0 else thin) * math.cos(math.pi / 4 * k + twist), .5 + (r if k % 2 == 0 else thin) * math.sin(math.pi / 4 * k + twist)) for k in range(8)], fill=255)
    icon = Image.new("RGBA", (n, n), color + (0,))
    icon.putalpha(sign)
    return icon.resize((size, size), Image.LANCZOS)


def cut_out(folder, name):
    picture = Image.open(os.path.join(folder, name + ".png")).convert("RGBA")
    box = picture.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    if box[0] <= 0 or box[1] <= 0 or box[2] >= picture.width or box[3] >= picture.height:
        print("cut off at the edge:", name)
    return picture.crop(box)


def fit(picture, room, share):
    """Similar areas for long and round bodies, and younger forms a little smaller."""
    w, h = picture.size
    scale = min(room[0] / w, room[1] / h) * 1.0
    even = math.sqrt(room[0] * room[1] * 0.62 / (w * h))
    scale = min(scale, even) * share
    return picture.resize((max(1, round(w * scale)), max(1, round(h * scale))), Image.LANCZOS)


def build(element, families, folder):
    name, about, ground, accent = PAGES[element]
    is_dark = sum(ground) < 420
    ink = (250, 247, 240) if is_dark else (34, 30, 28)
    page = Image.new("RGBA", (W, H), ground + (255,))
    d = ImageDraw.Draw(page)
    page.alpha_composite(draw_icon(element, 168, accent), (MARGIN, 28))
    d.text((MARGIN + 208, 112), name, font=font("Alegreya.ttf", 150), fill=ink, anchor="lm")
    start = MARGIN + 208 + d.textlength(name, font=font("Alegreya.ttf", 150)) + 56
    d.text((start, 130), about, font=font("AlegreyaSans-Regular.ttf", 62), fill=ink, anchor="lm")
    tall = (H - HEAD - MARGIN - 2 * GAP) // 3
    assert len(families) == 3, name
    for row, (plan, forms) in enumerate(families):
        y = HEAD + row * (tall + GAP)
        panel = Image.new("RGBA", (W, H))
        ImageDraw.Draw(panel).rounded_rectangle((MARGIN, y, W - MARGIN, y + tall), 22, fill=(255, 255, 255, 26) if is_dark else (255, 255, 255, 62))
        page.alpha_composite(panel)
        d = ImageDraw.Draw(page)
        title = f"{forms[0][2]} family"
        d.text((MARGIN + 40, y + 58), title, font=font("Alegreya.ttf", 76), fill=ink, anchor="lm")
        d.text((MARGIN + 42, y + 121), plan[0].upper() + plan[1:], font=font("AlegreyaSans-Regular.ttf", 48), fill=ink, anchor="lm")
        cell = (W - 2 * MARGIN - 40) / len(forms)
        floor = y + tall - LABEL - 12
        for i, (stage, id, shown, hovers) in enumerate(forms):
            assert stage == i + 1, id
            middle = MARGIN + 20 + cell * (i + 0.5)
            share = 0.86 + 0.14 * i / (len(forms) - 1)
            lift = 44 if hovers else 0
            body = fit(cut_out(folder, id), (cell - 124, floor - y - (24 if i else TITLE) - lift), share)
            shade = Image.new("L", (W, 160), 0)
            ImageDraw.Draw(shade).ellipse((middle - body.width * .40, 62, middle + body.width * .40, 98), fill=70 if hovers else 105)
            dark = Image.new("RGBA", (W, 160), (12, 10, 14, 0)); dark.putalpha(shade.filter(ImageFilter.GaussianBlur(17)))
            page.alpha_composite(dark, (0, floor - 84))
            page.alpha_composite(body, (round(middle - body.width / 2), floor - body.height - lift))
            d = ImageDraw.Draw(page)
            letters = font("AlegreyaSans-Bold.ttf", 62)
            wide = d.textlength(shown, font=letters) + 82
            x, line = middle - wide / 2, y + tall - 56
            d.ellipse((x, line - 31, x + 62, line + 31), fill=accent)
            d.text((x + 31, line + 1), str(stage), font=font("AlegreyaSans-Bold.ttf", 46), fill=(28, 24, 26) if sum(accent) > 400 else (255, 255, 255), anchor="mm")
            d.text((x + 82, line), shown, font=letters, fill=ink, anchor="lm")
            if i:
                ax, ay = MARGIN + 20 + cell * i, floor - 200
                d.line((ax - 38, ay, ax + 14, ay), fill=accent, width=13)
                d.polygon([(ax + 6, ay - 28), (ax + 42, ay), (ax + 6, ay + 28)], fill=accent)
    os.makedirs(OUT, exist_ok=True)
    page.convert("RGB").save(os.path.join(OUT, f"{name.lower()}_roster_sheet.png"), optimize=True)


if __name__ == "__main__":
    if sys.argv[1:] == ["--angles"]:
        print(" ".join(f"{id}:{turn}:{lift}" for id, (turn, lift) in ANGLES.items()))
    else:
        for element, families in read_families().items():
            if len(sys.argv) < 3 or PAGES[element][0].lower() in sys.argv[2:]:
                build(element, families, sys.argv[1])
