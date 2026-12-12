"""Paves the village: the roads, the eight lots and the ground under the decorations of the map.

    python ferramentas/calcamento_da_vila.py

The look is the one approved in docs/tarefas/A9c/alvo.png: warm bricks in rows with a kerb of stones all around. The shape of
the roads and lots is what the drawn maps of arquivo/arte_v10 (A9c) paved over the maps of earth (arte_v5 and arte_v6, which
also give everything around). Writes Media/Village/map.tga and map_winter.tga (a full-size copy stays in arquivo/arte_v11) and, for
each piece of PLACES, the square that shows when the player buys it: deco_<id>_ground.tga and deco_<id>_ground_winter.tga.
Run it again after moving a piece (B.DECOR). Needs cv2.
"""
import pathlib
import sys

import cv2
import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tests"))
OUT = ROOT / "Media" / "Village"
FULL = ROOT / "arquivo" / "arte_v11"
MAPS = {"": ROOT / "arquivo/arte_v5/map@hd.png", "_winter": ROOT / "arquivo/arte_v6/map_winter@hd.png"}
PAVED = ROOT / "arquivo/arte_v10/map@hd.png"
UNIT = 1774 / 664               # pixels of the drawing for each unit of the map
SS = 2                          # everything is drawn this many times bigger, then reduced
SPAN, PX = 80, 128              # the square of a piece: 80 units of the map in 128 pixels, the feet in the middle
KERB = 9.5                      # width of the kerb and length of its stones, in pixels of the drawing
STONE = 15
WIDER = 9                       # how far the paving of arte_v10 runs over the grass and the flowers around the roads and lots
EDGE = 8                        # the dark frame of the map

# the paved place of each piece, in units from its feet: ("oval", x, y, rx, ry) or ("path", x1, y1, x2, y2, half width)
PLACES = {
    "fountain": [("oval", 0, -5, 29, 21)],
    "clock": [("oval", 0, -2, 15, 9), ("path", 0, 0, 0, 14, 8)],
    "statue": [("oval", 0, -2, 14, 9), ("path", 0, 0, 0, 14, 8)],
    "bench": [("oval", -6, -2, 24, 10), ("path", 11, -3, 13, -20, 7)],
    "flowers": [("oval", 6, -2, 23, 10), ("path", 18, -3, 16, -20, 7)],
    "well": [("oval", 1, -3, 14, 10), ("path", 0, -2, 32, -2, 6)],
    "windmill": [("oval", 0, -2, 19, 8)],
}
BRICKS = np.array([(196, 164, 145), (188, 154, 136), (203, 173, 157), (180, 148, 133), (192, 166, 155), (205, 162, 128), (184, 158, 148)], float)
MORTAR = np.array((122, 93, 75), float)
KERBS = np.array([(202, 181, 166), (188, 166, 152), (212, 192, 176), (196, 177, 168)], float)
SNOW = np.array((226, 230, 246), float)


def places():
    import test_homestead
    h = test_homestead.Homestead("test_a_new_homestead_has_two_plots_and_a_little_money")
    h.setUp()
    return {d["id"]: (d["x"], d["groundY"] or d["y"]) for d in h.lua.eval("NS.Balance.DECOR.list").values()}


def ellipse(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def smooth(mask, r):
    """The mask with its outline made round and even."""
    return ((cv2.GaussianBlur(mask.astype("float32"), (0, 0), r) > 0.5) * 255).astype("uint8")


def roads():
    """What is paved with no decoration, at SS times the size of the drawing."""
    old, new = (np.array(Image.open(p).convert("RGB")).astype(int) for p in (MAPS[""], PAVED))
    m = ((np.abs(old - new).max(-1) > 6) * 255).astype("uint8")
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, ellipse(9))        # the stones and flowers that were left on the lots
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, ellipse(7))
    m = cv2.erode(m, ellipse(WIDER))
    m[:, :EDGE + 6] = m[:, EDGE + 6:EDGE + 7]                   # the road goes on past the frame: no kerb across it
    m[:, -EDGE - 6:] = m[:, -EDGE - 7:-EDGE - 6]
    m = cv2.resize(m, None, fx=SS, fy=SS, interpolation=cv2.INTER_LINEAR)
    return cv2.dilate(smooth(m, 5 * SS), ellipse(2 * SS))


def with_place(mask, shapes, at):
    """The mask joined to the place of one piece, with round corners where they meet."""
    k = UNIT * SS
    new = np.zeros_like(mask)
    for kind, *v in shapes:
        if kind == "oval":
            x, y, rx, ry = v
            cv2.ellipse(new, (round((at[0] + x) * k), round((at[1] + y) * k)), (round(rx * k), round(ry * k)), 0, 0, 360, 255, -1)
        else:
            x1, y1, x2, y2, half = v
            cv2.line(new, (round((at[0] + x1) * k), round((at[1] + y1) * k)), (round((at[0] + x2) * k), round((at[1] + y2) * k)), 255, round(2 * half * k))
    joined = mask | new
    near = cv2.dilate(new, ellipse(9 * SS)) > 0
    r = 22 * SS                                                 # the rounding is big, so only where the piece is, on a small cut
    ys, xs = np.nonzero(near)
    cut = np.s_[max(0, ys.min() - 2 * r):ys.max() + 2 * r, max(0, xs.min() - 2 * r):xs.max() + 2 * r]
    closed = joined.copy()
    closed[cut] = smooth(cv2.morphologyEx(joined[cut], cv2.MORPH_CLOSE, ellipse(r // 2)), 4 * SS)
    out = mask.copy()
    out[near] = closed[near] | mask[near]
    return out, near


def bricks(shape):
    """The paving for the whole map: rows of bricks, the same wherever it shows."""
    h, w = shape
    rng = np.random.default_rng(9)
    row, joint, r = 10 * SS, 1.1 * SS, 2.2 * SS
    ys, xs = np.mgrid[0:h, 0:w].astype("float32")
    wave = cv2.resize(rng.random((h // 60 + 2, w // 60 + 2)).astype("float32"), (w, h), interpolation=cv2.INTER_CUBIC) - 0.5
    ys += wave * 5 * SS                                         # the rows are not ruled with a ruler
    n = np.clip((ys // row).astype(int) + 1, 0, h // row + 2)
    v = ys % row
    colour = np.zeros((h, w, 3), "float32")
    sdf = np.zeros((h, w), "float32")
    for i in range(n.max() + 1):
        widths = rng.uniform(13, 23, w // (12 * SS) + 4) * SS
        cuts = np.cumsum(widths) - rng.uniform(20, 40) * SS
        tone = BRICKS[rng.integers(0, len(BRICKS), len(cuts) + 1)] + rng.normal(0, 7, (len(cuts) + 1, 1))
        at = n == i
        x = xs[at]
        j = np.searchsorted(cuts, x)
        left = np.where(j > 0, cuts[np.maximum(j - 1, 0)], -99)
        length = cuts[np.minimum(j, len(cuts) - 1)] - left
        sdf[at] = rounded(x - left, v[at], length, row, r) - joint / 2
        colour[at] = tone[j]
    light = np.clip((row * 0.5 - v) / row, -0.5, 0.5) * 22      # lit from above
    colour += light[..., None] * (sdf > 0)[..., None]
    grain = cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype("float32"), (0, 0), 1.3 * SS) * 22
    colour += grain[..., None]
    a = np.clip(sdf / (0.9 * SS), 0, 1)[..., None]
    return MORTAR * (1 - a) + colour * a


def rounded(u, v, length, height, r):
    """How far inside a rectangle with round corners each point is."""
    qx, qy = np.abs(u - length / 2) - length / 2 + r, np.abs(v - height / 2) - height / 2 + r
    return -(np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r)


def pave(art, mask, floor, winter):
    """The map with the mask paved and its kerb."""
    h, w = mask.shape
    kerb = KERB * SS
    ink = np.full((h, w), 255, "uint8")
    along, size, tone = (np.zeros((h, w), "float32") for _ in range(3))
    rng = np.random.default_rng(4)
    for c in cv2.findContours(mask, cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)[0]:
        p = c[:, 0].astype(float)
        if len(p) < 60:
            continue
        wide = np.concatenate([p[-9:], p, p[:9]])               # the staircase of the pixels does not count as length
        even = np.stack([np.convolve(wide[:, i], np.ones(19) / 19, "valid") for i in (0, 1)], 1)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(even, axis=0).T))])
        count = max(4, round(s[-1] / (STONE * SS)))
        cuts = (np.arange(count + 1) + np.concatenate([[0], rng.uniform(-0.14, 0.14, count - 1), [0]])) * s[-1] / count
        j = np.clip(np.searchsorted(cuts, s, "right") - 1, 0, count - 1)
        x, y = c[:, 0, 0], c[:, 0, 1]
        ink[y, x] = 0
        along[y, x], size[y, x], tone[y, x] = s - cuts[j], (cuts[1:] - cuts[:-1])[j], rng.random(count)[j]
    dist, label = cv2.distanceTransformWithLabels(ink, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(ink == 0)
    index = np.zeros(label.max() + 1, int)
    index[label[ys, xs]] = np.arange(len(ys))
    near = index[label]
    u, length, pick = (f[ys, xs][near] for f in (along, size, tone))
    inside = mask > 0
    d = np.where(inside, dist, -dist)
    out = art.astype("float32").copy()
    # outside: a soft shadow on the grass, and the snow piled a little against the stones
    if winter:
        bank = np.clip(1 - np.abs(d + 3 * SS) / (3 * SS), 0, 1)[..., None] * 0.85
        out = out * (1 - bank) + (SNOW - 8) * bank
    shade = np.where(inside, 0, np.clip(1 + d / (3.2 * SS), 0, 1))[..., None] * (0.45 if winter else 0.6)
    out = out * (1 - shade) + np.array((70, 58, 62) if winter else (48, 50, 18), float) * shade
    # the paving, darker beside the kerb
    ground = floor.copy()
    if winter:
        ground = ground * np.array((0.97, 0.99, 1.06)) + 3
    ground *= (1 - 0.34 * np.clip(1 - (d - kerb) / (4 * SS), 0, 1))[..., None]
    out[inside] = ground[inside]
    # the kerb: one stone after the other, lit from above
    edge = rounded(u, d, length, kerb, 2.8 * SS) - 0.55 * SS
    stone = KERBS[(pick * len(KERBS)).astype(int) % len(KERBS)] + ((pick * 37 % 1) - 0.5)[..., None] * 16
    gy = cv2.Sobel(cv2.GaussianBlur(d.astype("float32"), (0, 0), 3), cv2.CV_32F, 0, 1)
    gy = np.clip(gy / (np.abs(gy).max() * 0.7 + 1e-6), -1, 1)
    top = np.clip(0.5 - d / kerb, -0.5, 0.5) * gy               # > 0 on the upper half of each stone
    stone = stone + top[..., None] * 62
    if winter:                                                  # snow on the kerb, with the stone showing below
        snow = np.clip(1.0 + top * 1.4 - (pick * 13 % 1) * 0.25, 0, 1)[..., None]
        stone = stone * (1 - snow) + SNOW * snow
    a = np.clip(edge / (0.9 * SS), 0, 1)[..., None]
    line = np.array((84, 72, 80) if winter else (70, 56, 42), float)
    band = inside & (d <= kerb)
    out[band] = (line * (1 - a) + stone * a)[band]
    frame = EDGE * SS
    out[:, :frame], out[:, -frame:] = art[:, :frame], art[:, -frame:]
    return np.clip(out, 0, 255)


def small(img, size):
    return cv2.resize(img.astype("float32"), size, interpolation=cv2.INTER_AREA)


def main():
    where = places()
    plain = roads()
    floor = bricks(plain.shape)
    FULL.mkdir(exist_ok=True)
    for suffix, path in MAPS.items():
        source = Image.open(path).convert("RGBA")
        art = np.array(source.convert("RGB").resize((source.width * SS, source.height * SS), Image.BICUBIC))
        base = pave(art, plain, floor, bool(suffix))
        done = np.dstack([small(base, source.size), np.array(source)[..., 3]]).round().astype("uint8")
        done = Image.fromarray(done, "RGBA")
        done.save(FULL / f"map{suffix}@hd.png")
        done.resize((1024, 512), Image.LANCZOS).save(OUT / f"map{suffix}.tga", compression=None)
        for name, shapes in PLACES.items():
            mask, near = with_place(plain, shapes, where[name])
            full = pave(art, mask, floor, bool(suffix))
            # only around what the piece changes, fading into the map
            change = cv2.dilate((mask != plain).astype("uint8") * 255, ellipse(10 * SS))
            alpha = cv2.GaussianBlur(change, (0, 0), 2 * SS).astype("float32")
            x, y = where[name]
            half = SPAN / 2 * UNIT * SS
            m = np.float32([[2 * half / 512, 0, x * UNIT * SS - half], [0, 2 * half / 512, y * UNIT * SS - half]])
            cut = cv2.warpAffine(np.dstack([full.astype("float32"), alpha]), m, (512, 512), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP)
            border = max(cut[0, :, 3].max(), cut[-1, :, 3].max(), cut[:, 0, 3].max(), cut[:, -1, 3].max())
            if border > 8:
                print(f"AVISO: {name} não cabe no seu quadrado de {SPAN} unidades")
            Image.fromarray(small(cut, (PX, PX)).round().clip(0, 255).astype("uint8"), "RGBA").save(OUT / f"deco_{name}_ground{suffix}.tga", compression=None)
    print(f"2 mapas e {len(PLACES) * len(MAPS)} lugares em {OUT}")


if __name__ == "__main__":
    main()
