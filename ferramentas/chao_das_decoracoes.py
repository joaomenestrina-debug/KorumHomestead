"""Draws the ground under the decorations of the map (Decor.lua), so that each one belongs to the village.

    python ferramentas/chao_das_decoracoes.py

Everything on the map stands on packed earth joined to the road. For each piece of GROUND this script opens a patch of
that earth at the place of the piece (B.DECOR), with the earth and the colours of the edges taken from the map itself, and
writes only the patch, as Media/Village/deco_<id>_ground.tga and deco_<id>_ground_winter.tga (for the snowy map).
A patch drawn by hand in arquivo/arte_v9 (A9b: the road parting around the fountain) wins over the script's; it only fits the
place it was drawn for. Run this again after moving a piece. Where the map already is road, the patch is transparent: the road runs on through it.
"""
import pathlib
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
OUT = ROOT / "Media" / "Village"
MAPS = {"": ROOT / "arquivo/arte_v5/map@hd.png", "_winter": ROOT / "arquivo/arte_v6/map_winter@hd.png"}
DRAWN = ROOT / "arquivo" / "arte_v9"
SPAN = 80                       # each texture covers a square of 80 units of the map (664 x 332), the feet in the middle
PX = 128                        # ... in 128 pixels
WORK = 4                        # drawn at this many pixels for each unit, then reduced

# the shapes of each patch, relative to the feet of the piece: ("oval", x, y, rx, ry) or ("path", x1, y1, x2, y2, half width)
GROUND = {
    "fountain": [("oval", 0, -6, 29, 16)],
    "clock": [("oval", 0, -2, 15, 8), ("path", 0, 0, 0, 14, 6)],
    "statue": [("oval", 0, -2, 14, 8), ("path", 0, 0, 0, 14, 6)],
    "bench": [("oval", -6, -2, 23, 8), ("path", 12, -3, 16, -22, 5)],
    "flowers": [("oval", 6, -2, 22, 8), ("path", 17, -3, 15, -22, 5)],
    "well": [("oval", 0, -4, 18, 11), ("path", 0, -4, 30, -4, 7)],
    "windmill": [("oval", 0, -2, 18, 7)],
}


def noise(shape, cell, rng):
    h, w = shape
    small = rng.random((h // cell + 3, w // cell + 3)).astype("float32")
    return np.array(Image.fromarray(small).resize((w, h), Image.BICUBIC)) - 0.5


def distance(shapes, xs, ys):
    """Roughly how many units inside the patch each point is (negative: outside)."""
    best = np.full(xs.shape, -1e9)
    for kind, *v in shapes:
        if kind == "oval":
            x, y, rx, ry = v
            d = (1 - np.hypot((xs - x) / rx, (ys - y) / ry)) * min(rx, ry)
        else:
            x1, y1, x2, y2, half = v
            dx, dy = x2 - x1, y2 - y1
            t = np.clip(((xs - x1) * dx + (ys - y1) * dy) / (dx * dx + dy * dy), 0, 1)
            d = half - np.hypot(xs - x1 - t * dx, ys - y1 - t * dy)
        best = np.maximum(best, d)
    return best


def patch(art, place, shapes, winter, seed):
    n = SPAN * WORK
    x0, y0 = place[0] - SPAN / 2, place[1] - SPAN / 2
    k = art.width / 664
    under = np.array(art.transform((n, n), Image.EXTENT, (x0 * k, y0 * k, (x0 + SPAN) * k, (y0 + SPAN) * k), Image.BICUBIC).convert("RGB")).astype(float)
    r, g, b = under[..., 0], under[..., 1], under[..., 2]
    road = (r > 165) & (r - b > 60) & (r - g > 30) & (g > 95)
    road = np.array(Image.fromarray((road * 255).astype("uint8")).filter(ImageFilter.MedianFilter(9))) > 128
    # the earth: the middle of the Market's lot, mirrored to fill the square
    earth = np.array(art.crop((int(222 * k), int(236 * k), int(290 * k), int(256 * k))).resize((68 * WORK, 20 * WORK), Image.BICUBIC).convert("RGB")).astype(float)
    earth = np.concatenate([earth, earth[::-1]], 0)
    earth = np.concatenate([earth, earth[:, ::-1]], 1)
    earth = np.tile(earth, (n // earth.shape[0] + 1, n // earth.shape[1] + 1, 1))[:n, :n]
    rng = np.random.default_rng(seed)
    ys, xs = np.mgrid[0:n, 0:n] / WORK - SPAN / 2
    d = distance(shapes, xs, ys) + noise((n, n), 14, rng) * 2.6 + noise((n, n), 5, rng) * 0.9
    inside = d > 0
    colour = earth + (noise((n, n), 3, rng) * 14)[..., None]
    colour -= np.clip(2.4 - d, 0, 2.4)[..., None] * np.array([26, 24, 12])             # darker by the edge, like the lots
    rim = (d <= 0) & (d > -1.5)                                                        # the dark line of grass around it
    dark = np.array([98, 76, 52] if winter else [74, 84, 22])
    colour[rim] = dark + noise((n, n), 3, rng)[rim][:, None] * 34
    # a low light on the outer side: tufts of grass, or the bank of the snow
    outer = (d <= -1.5) & (d > -2.6)
    colour[outer] = (np.array([226, 230, 246]) if winter else np.array([128, 142, 30])) + noise((n, n), 2, rng)[outer][:, None] * 50
    near_road = np.array(Image.fromarray((road * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9))) > 128
    alpha = np.where(inside, 1.0, np.where(rim | outer, 0.85, 0.0))
    alpha[road] = 0
    alpha[(rim | outer) & near_road] = 0
    rgba = np.dstack([np.clip(colour, 0, 255), alpha * 255]).astype("uint8")
    return reduce(Image.fromarray(rgba, "RGBA"))


def reduce(img):
    """To the size of the game, with the colour weighted by the transparency (no dark or light line at the edges)."""
    pre = np.array(img).astype(float)
    pre[..., :3] *= pre[..., 3:] / 255
    small = np.stack([np.array(Image.fromarray(pre[..., c].astype("float32")).resize((PX, PX), Image.LANCZOS)) for c in range(4)], -1)
    small[..., :3] = small[..., :3] / np.maximum(small[..., 3:], 1) * 255
    return Image.fromarray(np.clip(small, 0, 255).astype("uint8"), "RGBA")


# what the drawing of the fountain left of the old road inside the island, in pixels of its square (x1, y1, x2, y2), and
# where in the same square the clean grass (or snow) that covers it comes from (x, y)
LEFTOVER = {"fountain": [((330, 238, 452, 292), (200, 340))]}

# ... and what is inside the drawing itself (a corner of a lot, with its flowers): the corners of the spot, and the grass
SPOT = {"fountain": [([(118, 178), (134, 168), (160, 158), (196, 151), (226, 149), (226, 172), (204, 200), (124, 200)], (60, 190))]}


def cover(drawn, under, name):
    """The drawing over the leftovers covered with grass: under the drawing where the old road shows, over it in SPOT."""
    base = np.array(under).astype(int)
    r, g, b = base[..., 0], base[..., 1], base[..., 2]
    road = Image.fromarray(((r > 110) & (r - b > 45) & (r - g > 18)).astype("uint8") * 255)
    road = road.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(2))
    out = Image.new("RGBA", drawn.size)
    for (x1, y1, x2, y2), (gx, gy) in LEFTOVER.get(name, []):
        w, h = x2 - x1, y2 - y1
        box = Image.new("L", (w, h))
        box.paste(255, (6, 6, w - 6, h - 6))
        box = np.minimum(np.array(box.filter(ImageFilter.GaussianBlur(3))), np.array(road.crop((x1, y1, x2, y2))))
        piece = under.crop((gx, gy, gx + w, gy + h)).convert("RGBA")
        piece.putalpha(Image.fromarray(box))
        out.paste(piece, (x1, y1))
    out.alpha_composite(drawn)
    for corners, (dx, dy) in SPOT.get(name, []):
        mask = Image.new("L", drawn.size)
        ImageDraw.Draw(mask).polygon(corners, fill=255)
        moved = Image.new("RGBA", drawn.size)
        moved.paste(under.convert("RGBA"), (-dx, -dy))
        out.paste(moved, (0, 0), mask.filter(ImageFilter.GaussianBlur(1.5)))
    return out


def places():
    import test_homestead
    h = test_homestead.Homestead("test_a_new_homestead_has_two_plots_and_a_little_money")
    h.setUp()
    return {d["id"]: (d["x"], d["groundY"] or d["y"]) for d in h.lua.eval("NS.Balance.DECOR.list").values()}


def main():
    where = places()
    for suffix, path in MAPS.items():
        art = Image.open(path).convert("RGB")
        for i, (name, shapes) in enumerate(GROUND.items()):
            drawn = DRAWN / f"deco_{name}_ground{suffix}@hd.png"
            x, y = where[name]
            k = art.width / 664
            square = art.transform((512, 512), Image.EXTENT, ((x - 40) * k, (y - 40) * k, (x + 40) * k, (y + 40) * k), Image.BICUBIC)
            ground = (reduce(cover(Image.open(drawn).convert("RGBA"), square, name)) if drawn.is_file()
                      else patch(art, where[name], shapes, bool(suffix), 40 + i))
            ground.save(OUT / f"deco_{name}_ground{suffix}.tga", compression=None)
    print(f"{len(GROUND) * len(MAPS)} pedaços de chão em {OUT}")


if __name__ == "__main__":
    main()
