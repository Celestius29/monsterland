"""Plans the keeper's camp and Greenvale Hamlet: what stands where, where people can walk,
and where the ground is trodden bare.

Run: python tools/build_places.py
Metres from the middle, with the way in at +Z. A yaw of 0 faces +Z; 90 faces +X.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_creature_data import Raw, Tres, name


def basis(yaw):
    a = np.radians(yaw); c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def write(yaw, at):
    b = basis(yaw)
    return "Transform3D(%s)" % ", ".join("%g" % round(float(v), 4) for v in (*b[0], *b[1], *b[2], *at))


class Place:
    def __init__(self, id, title, radius):
        self.id, self.title, self.radius = id, title, radius
        self.pieces, self.spots, self.links, self.paths, self.patches, self.plants = [], {}, [], [], [], {}

    def put(self, piece, x, z, yaw=0, y=0.0):
        self.pieces.append((piece, x, y, z, yaw))

    def spot(self, id, x, z, yaw=0, *links, y=0.0):
        """Where someone stands, facing `yaw`. People face -Z of a transform, so it is turned round."""
        self.spots[id] = (x, y, z, yaw + 180); self.links += [f"{id} {other}" for other in links]

    def row(self, plant, x, z, dx, dz, count, size=1.0):
        """Plants in a line, each a little out of it. They are only looked at, not picked."""
        rng = np.random.default_rng(int(abs(x * 97 + z * 31)) + count)
        for i in range(count):
            b = basis(rng.uniform(0, 360)) * size * rng.uniform(.82, 1.15)
            at = (x + dx * i + rng.uniform(-.05, .05), 0, z + dz * i + rng.uniform(-.05, .05))
            self.plants.setdefault(plant, []).append("Transform3D(%s)" % ", ".join("%g" % round(float(v), 4) for v in (*b[0], *b[1], *b[2], *at)))

    def path(self, *points):
        self.paths += [p for a, b in zip(points, points[1:]) for p in (a, b)]

    def home(self, piece, id, x, z, yaw, width, depth, door, inside, hub, beds=1):
        """A house with its door, furniture and the way in. `door` is the door's place along the front;
        furniture and spots inside are given in the house's own metres."""
        b = basis(yaw)
        at = lambda a, c: ((b @ np.array([a, 0, c]))[0] + x, (b @ np.array([a, 0, c]))[2] + z)
        self.put(piece, x, z, yaw)
        # Bare ground under the floor, or grass would grow through it.
        self.patches += [(*at(a, c), 1.35) for a in np.arange(-width / 2 + .8, width / 2, 1.5) for c in np.arange(-depth / 2 + .8, depth / 2, 1.5)]
        dx = -width / 2 + door
        self.spot(f"{id}_step", *at(dx, depth / 2 + 1.1), yaw, hub); self.spot(f"{id}_door", *at(dx, depth / 2 - .9), yaw + 180, f"{id}_step")
        self.path(at(dx, depth / 2 + .6), self.spots[hub][0:3:2])
        for kind, a, c, turn, *spot in inside:
            if kind:
                self.put(kind, *at(a, c), yaw + turn, .08)
            if spot:
                (label, sa, sc, face), *more = spot
                self.spot(f"{id}_{label}", *at(sa, sc), yaw + face, f"{id}_door", y=.08)
                for label, sa, sc, face in more: self.spot(f"{id}_{label}", *at(sa, sc), yaw + face, f"{id}_door", y=.08)

    def save(self):
        vectors = lambda kind, rows: Raw("%s(%s)" % (kind, ", ".join("%g" % round(float(v), 3) for r in rows for v in r)))
        known = set(self.spots)
        for link in self.links:
            for end in link.split(): assert end in known, (self.id, link)
        Tres("PlaceDefinition", "places/place_definition").save(f"data/places/{self.id}.tres", id=name(self.id), display_name=self.title, radius=float(self.radius),
             pieces=Raw("Array[StringName]([%s])" % ", ".join(f'&"{p[0]}"' for p in self.pieces)),
             piece_places=Raw("Array[Transform3D]([%s])" % ", ".join(write(p[4], p[1:4]) for p in self.pieces)),
             spots=Raw("Dictionary[StringName, Transform3D]({%s})" % ", ".join(f'&"{k}": {write(v[3], v[:3])}' for k, v in self.spots.items())),
             links=Raw("PackedStringArray(%s)" % ", ".join(f'"{l}"' for l in self.links)),
             paths=vectors("PackedVector2Array", self.paths), patches=vectors("PackedVector3Array", self.patches),
             plants=Raw("Dictionary[StringName, Array]({%s})" % ", ".join(f'&"{k}": [{", ".join(v)}]' for k, v in self.plants.items())))
        print(self.id, len(self.pieces), "pieces,", len(self.spots), "spots")


def camp():
    p = Place("keepers_camp", "Keeper's Camp", 10)
    p.put("campfire", 0, 0, 20); p.put("camp_tent", -5.2, -4.2, 40); p.put("bench", 0, -2.3, 0); p.put("bench", 2.5, .3, -80); p.put("hay_cart", 5.6, -5.2, -30)
    p.put("crates", -2.4, -5.8, 10); p.put("barrel", -7.4, -1.6, 0); p.put("lantern", 3.4, 6.6, 180); p.put("signpost", -3.0, 8.6, 20)
    p.put("training_post", 7.4, 1.6, -70); p.put("training_post", 7.6, 4.4, -100); p.put("workbench", -7.0, 3.0, 90)
    p.put("nest", -1.7, -4.0, 0)
    p.patches = [(0, 0, 3.2), (6.6, 3.0, 2.6), (-4.0, -3.2, 1.6), (-6.0, 3.0, 1.4)]
    p.paths = [(0, 2), (0, 10.5), (2, 1), (6, 2.6), (-2, 1), (-6, 3)]
    p.spot("hub", 0, 3.4, 0); p.spot("fire", -1.5, 1.6, -45, "hub"); p.spot("welcome", 1.2, 4.6, 0, "hub"); p.spot("seat", 0, -2.05, 0, "fire")
    p.spot("tent", -4.0, -2.6, 40, "fire"); p.spot("bed", -5.45, -4.25, 40, "tent"); p.spot("bench", -5.9, 3.0, -90, "hub"); p.spot("training", 5.2, 3.0, 90, "hub"); p.spot("cart", 3.9, -3.4, 140, "fire")
    for i, (x, z) in enumerate(((-1.9, 5.6), (.2, 6.2), (2.2, 5.9))): p.spot(f"starter_{i + 1}", x, z, 0, "hub")
    p.spot("choice", .2, 8.4, 180, "hub")
    p.save()


def hamlet():
    p = Place("greenvale_hamlet", "Greenvale Hamlet", 33)
    s = p.spot
    s("gate", 0, 29, 0); s("lane", 0, 19, 0, "gate"); s("green_s", 0, 9, 0, "lane"); s("green_e", 7, 1, 90, "green_s"); s("green_w", -7, 1, -90, "green_s"); s("green_n", 0, -6.5, 180, "green_e", "green_w")
    p.path((0, 33), (0, 19), (0, 9), (6, 3), (6.4, -2), (0, -6.5), (-6.4, -2), (-6, 3), (0, 9))
    p.patches = [(0, 0, 3.4), (-9.5, -3.4, 2.6), (13.0, -6.2, 3.0)]
    p.put("well", 0, 0, 25); s("well", 1.9, 1.2, -120, "green_e", "green_s"); s("chat_1", -2.6, 3.4, 60, "green_w", "green_s"); s("chat_2", -1.3, 4.4, -120, "green_w", "green_s"); s("chat_3", 3.4, -2.8, -60, "green_e", "green_n"); s("chat_4", 2.1, -3.6, 60, "green_n")
    p.put("bench", 3.7, 5.6, -140); s("bench_1", 3.35, 5.25, -140, "green_s", "green_e"); s("bench_2", 4.05, 5.95 - .1, -140, "green_s", "green_e")
    p.put("bench", -4.6, -4.6, 45); s("bench_3", -4.3, -4.6, 45, "green_n", "green_w"); s("bench_4", -4.75, -4.15, 45, "green_n", "green_w")
    p.put("notice_board", -3.4, 11.4, 25); s("notices", -2.7, 12.9, 205, "green_s", "lane"); p.put("signpost", 2.4, 28.5, 0); p.put("waystone", -5.2, 24.2, 20)
    # The hall: kitchen on the left, long table on the right. The elder and the cook live here.
    p.home("hall", "hall", 0, -17.5, 0, 10.4, 7.0, 5.8, [
        ("stove", -3.55, -2.75, 0, ("stove", -3.45, -1.5, 180)), ("shelf", -1.35, -3.05, 0), ("oven", -2.2, 6.4, 0, ),
        ("table", 2.9, -.3, 0, ("eat_1", 2.3, .55, 180), ("eat_2", 3.4, .55, 180), ("eat_3", 2.3, -1.15, 0), ("eat_4", 3.4, -1.15, 0)), ("bench", 2.9, .72, 180), ("bench", 2.9, -1.32, 0),
        ("bed", 4.4, 1.9, 180, ("bed_elder", 4.4, 1.9, 180)), ("bed", -.1, -2.35, 0, ("bed_cook", -.1, -2.35, 0)), ("rug", .6, 1.4, 0), ("barrel", -4.7, 2.6, 0), ("crates", -4.4, 1.2, 80)], "green_n")
    s("oven", -2.2, -9.9, 180, "green_n"); p.put("cooking_pot", 4.6, -11.2, 0); s("pot", 3.3, -10.4, 125, "green_n", "hall_step"); p.put("grill", 7.2, -12.2, -20); p.put("table", -5.2, -10.6, 10)
    # The trader's cottage and stall, on the west side.
    p.home("cottage", "store", -16.5, -5.5, 90, 6.4, 5.2, 3.75, [
        ("bed", 2.3, -1.3, 0, ("bed", 2.3, -1.3, 0)), ("table", -.6, -1.5, 0, ("table", -.6, -.6, 180)), ("chair", -.6, -.55, 180), ("shelf", .9, -2.2, 0), ("rug", .2, .8, 0), ("storage_chest", 2.4, 1.6, -90)], "green_w")
    p.put("market_stall", -10.0, -3.2, 90); s("stall", -11.0, -3.2, 90, "store_step"); s("stall_front", -8.2, -3.2, -90, "green_w"); p.put("barrel", -12.2, -8.8, 0); p.put("crates", -11.6, -10.1, 60); p.put("hay_cart", -15.4, -12.4, 100)
    # The herbalist, with a garden.
    p.home("herbalist_cottage", "herbs", -16.0, 9.5, 100, 5.6, 5.0, 1.25, [
        ("bed", 2.0, -1.2, 0, ("bed", 2.0, -1.2, 0)), ("table", -.5, -1.4, 0, ("table", -.5, -.5, 180)), ("shelf", .85, -2.1, 0), ("shelf", -2.3, -.2, 90), ("rug", .2, .7, 10)], "green_w")
    p.patches += [(-10.2, 15.0, 1.7), (-12.8, 16.6, 1.7)]; s("garden_1", -11.4, 13.6, 170, "herbs_step"); s("garden_2", -9.0, 16.6, -110, "herbs_step", "lane")
    # The smithy, on the east side.
    p.put("smithy", 14.8, -8.5, -78); p.put("workbench", 10.8, -11.8, 10); s("anvil", 13.6, -9.3, -190, "smith_yard"); s("forge", 14.6, -6.9, 105, "smith_yard"); s("smith_yard", 11.2, -6.4, 100, "green_e", "green_n"); p.path((6.4, -2), (11.4, -6.4))
    p.home("cottage", "smith", 20.5, -17.0, -35, 6.4, 5.2, 3.75, [
        ("bed", 2.3, -1.3, 0, ("bed", 2.3, -1.3, 0)), ("table", -.6, -1.5, 0, ("table", -.6, -.6, 180)), ("chair", -.6, -.55, 180), ("rug", .2, .8, 0), ("barrel", 2.6, 1.8, 0)], "smith_yard")
    # The farm.
    p.home("farmhouse", "farm", 17.5, 7.0, -90, 7.4, 5.4, 3.95, [
        ("bed", 2.8, -1.4, 0, ("bed", 2.8, -1.4, 0)), ("table", -.4, -1.6, 0, ("table", -.4, -.7, 180)), ("chair", -.4, -.65, 180), ("shelf", 1.35, -2.3, 0), ("rug", .4, .9, 0), ("crates", 2.6, 1.6, 0)], "green_e")
    p.patches += [(9.5 + i * 2.1, 18.0 + k * 2.1, 1.5) for i in range(4) for k in range(3)]
    for i in range(5):
        p.put("timber_fence", 9.0 + i * 2, 15.4, 0); p.put("timber_fence", 9.0 + i * 2, 24.4, 0)
    for k in range(4):
        p.put("timber_fence", 18.0, 16.4 + k * 2.15, 90)
        if k != 1: p.put("timber_fence", 8.0, 16.4 + k * 2.15, 90)
    s("field_gate", 6.6, 18.6, 90, "lane"); s("field_1", 10.4, 19.0, 60, "field_gate"); s("field_2", 13.2, 21.4, 150, "field_1"); s("field_3", 15.8, 18.4, -60, "field_2", "field_1"); p.put("hay_cart", 20.6, 13.6, 15); p.put("barrel", 14.0, 11.6, 0)
    for x, z, yaw in ((2.3, 15.0, -90), (-7.8, 4.6, 45), (8.4, -4.4, -120), (-2.6, 24.4, 90), (2.9, -8.6, -30), (12.6, 3.4, -100)): p.put("lantern", x, z, yaw)
    for plant, z, step, size in (("cabbage", 17.3, .62, 1.35), ("carrot", 20.0, .42, 1.1), ("tomato", 22.5, .62, 1.1), ("pumpkin", 23.4, 1.15, 1.1)): p.row(plant, 9.4, z, step, 0, int(7.6 / step), size)
    for plant, x, z, dx, dz, n in (("mint", -11.2, 14.4, .42, .08, 6), ("thyme", -11.1, 15.1, .40, .08, 6), ("basil", -11.0, 15.8, .42, .08, 5), ("feverleaf", -13.9, 16.0, .46, .1, 6), ("sage", -13.8, 16.9, .5, .1, 5), ("rosemary", -13.6, 17.7, .55, .1, 4)): p.row(plant, x, z, dx, dz, n)
    p.row("apple", 20.4, 18.0, .6, 3.2, 2, 1.5); p.row("pear", 23.4, 11.0, 0, 3.4, 2, 1.4)
    p.save()


camp(); hamlet()
