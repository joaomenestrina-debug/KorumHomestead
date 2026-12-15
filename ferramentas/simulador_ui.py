"""Runs a Korum addon outside the game and paints its window to PNG files.

    python ferramentas/simulador_ui.py            the screens of Korum Homestead -> arquivo/telas/homestead/

The addon's Lua runs for real (lupa, Lua 5.1) against ferramentas/simulador_ui.lua, a stand-in for the client's UI that
resolves the anchors into rectangles. This file paints those rectangles with Pillow: the addon's own textures (TGA),
tints, texture coordinates, rotation, masks, additive blending, and the texts with their colour codes.

The game's own font and item icons live inside its data. `ferramentas/icones_do_jogo.py` lists what the addon shows
and how to copy those files out of the installed game into a folder of this computer (KORUM_WOW_ASSETS, by default
C:/AI/Tools/wowf_extract). They stay there, never in the repository: they are Blizzard's. Without that folder the
simulator falls back to a stand-in font and drawn icons. What it still cannot be: the game; text metrics differ a little.
"""
import json
import os
import math
import pathlib
import re
import sys

from lupa import lua51
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
HERE = pathlib.Path(__file__).resolve().parent
S = 2                                   # pixels per UI unit (a sharp picture)
W, H = 1280, 720

GAME = pathlib.Path(os.environ.get("KORUM_WOW_ASSETS", "C:/AI/Tools/wowf_extract"))
_icon_map = GAME / "item_icons.json"
ITEM_ICONS = json.loads(_icon_map.read_text(encoding="utf-8")) if _icon_map.is_file() else {}


def game_icon(name):
    """An icon of the game (Interface\Icons\name), from the files copied out of it, or None."""
    p = GAME / "interface" / "icons" / (name.lower() + ".blp")
    return Image.open(p).convert("RGBA") if p.is_file() else None


FONT_FILES = [str(GAME / "fonts" / "frizqt__.ttf"), "C:/Windows/Fonts/candara.ttf", "C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf"]
FONT_PATH = next((f for f in FONT_FILES if pathlib.Path(f).exists()), None)
_fonts = {}


def font(size):
    key = round(size * S)
    if key not in _fonts:
        _fonts[key] = ImageFont.truetype(FONT_PATH, key) if FONT_PATH else ImageFont.load_default()
    return _fonts[key]


CODE = re.compile(r"\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t")


def runs(text, base):
    """'a |cffRRGGBBb|r c' -> [(text, (r, g, b)), ...]"""
    out, color, pos = [], base, 0
    for m in CODE.finditer(text):
        if m.start() > pos:
            out.append((text[pos:m.start()], color))
        tok = m.group(0)
        color = tuple(int(tok[i:i + 2], 16) for i in (4, 6, 8)) if tok.startswith("|c") else base
        pos = m.end()
    if pos < len(text):
        out.append((text[pos:], color))
    return out


def plain(text):
    return CODE.sub("", text).replace("|n", "\n")


def wrap(text, size, width):
    f = font(size)
    lines = []
    for para in text.split("\n"):
        cur = ""
        for word in para.split(" "):
            trial = (cur + " " + word) if cur else word
            if cur and f.getlength(trial) / S > width:
                lines.append(cur)
                cur = word
            else:
                cur = trial
        lines.append(cur)
    return lines


def line_height(size):
    a, d = font(size).getmetrics()
    return (a + d) / S


def measure(text, size, flags, width, wrapped):
    text = plain(text or "")
    f = font(size)
    if width and width > 0 and wrapped:
        lines = wrap(text, size, width)
        return max((f.getlength(l) / S for l in lines), default=0), line_height(size) * max(1, len(lines))
    lines = text.split("\n")
    return max((f.getlength(l) / S for l in lines), default=0), line_height(size) * max(1, len(lines))


# ----------------------------------------------------------------------------------------------------------------
# Textures
# ----------------------------------------------------------------------------------------------------------------
_images = {}
HERB_HUES = {2447: (236, 232, 205), 765: (150, 200, 190), 2449: (150, 110, 70), 785: (190, 120, 220), 2450: (120, 150, 70),
             2453: (150, 110, 190), 3355: (120, 160, 220), 3356: (210, 70, 80), 3357: (110, 190, 110), 3818: (150, 170, 150),
             3821: (230, 190, 70), 3358: (200, 200, 235), 3369: (90, 130, 100)}


def herb_icon(item_id):
    """A drawn stand-in for a herb's icon: the real ones are inside the game's data."""
    n = 128
    hue = HERB_HUES.get(item_id, (160, 200, 160))
    img = Image.new("RGBA", (n, n), (18, 32, 28, 255))
    d = ImageDraw.Draw(img)
    for y in range(n):
        t = y / n
        d.line([(0, y), (n, y)], fill=(int(20 + 26 * t), int(44 + 30 * t), int(38 + 22 * t), 255))
    d.line([(64, 118), (60, 70)], fill=(70, 140, 80, 255), width=6)
    d.ellipse([28, 74, 62, 96], fill=(60, 130, 75, 255))
    d.ellipse([62, 82, 98, 102], fill=(70, 145, 85, 255))
    petals = 5 + item_id % 3
    for i in range(petals):
        a = 2 * math.pi * i / petals + (item_id % 7) * 0.2
        cx, cy = 60 + math.cos(a) * 20, 50 + math.sin(a) * 20
        d.ellipse([cx - 15, cy - 15, cx + 15, cy + 15], fill=hue + (255,))
    d.ellipse([49, 39, 71, 61], fill=(250, 215, 90, 255))
    return img.filter(ImageFilter.GaussianBlur(0.6))


def coin_icon():
    n = 128
    img = Image.new("RGBA", (n, n), (30, 26, 16, 255))
    d = ImageDraw.Draw(img)
    d.ellipse([18, 18, 110, 110], fill=(214, 168, 60, 255))
    d.ellipse([30, 30, 98, 98], fill=(244, 206, 96, 255))
    return img


def circle_mask(size):
    m = Image.new("L", (size[0] * 4, size[1] * 4), 0)
    ImageDraw.Draw(m).ellipse([0, 0, size[0] * 4 - 1, size[1] * 4 - 1], fill=255)
    return m.resize(size, Image.LANCZOS)


def load_texture(path, addon_dirs):
    if path is None:
        return None
    if isinstance(path, (int, float)):
        path = "icon:%d" % int(path)
    if path in _images:
        return _images[path]
    img = None
    low = path.replace("/", "\\").lower()
    if low.startswith("icon:"):
        name = ITEM_ICONS.get(low[5:])
        img = (name and game_icon(name)) or herb_icon(int(low[5:]))
    elif low.startswith("interface\\icons\\") and game_icon(low.split("\\")[-1]) is not None:
        img = game_icon(low.split("\\")[-1])
    elif "inv_misc_coin" in low:
        img = coin_icon()
    elif "minimap-trackingborder" in low:
        img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        ImageDraw.Draw(img).ellipse([4, 4, 72, 72], outline=(190, 160, 90, 255), width=6)
    else:
        for name, folder in addon_dirs.items():
            prefix = ("interface\\addons\\" + name + "\\").lower()
            if low.startswith(prefix):
                rel = path.replace("/", "\\")[len(prefix):].split("\\")
                base = folder.joinpath(*rel)
                for ext in ("", ".tga", ".png", ".blp"):
                    p = base.with_name(base.name + ext)
                    if p.is_file():
                        img = Image.open(p).convert("RGBA")
                        break
    _images[path] = img
    return img


def paint(items, addon_dirs, background):
    canvas = background.copy()
    for it in items:
        x, y, w, h, alpha = it["x"], it["y"], it["w"], it["h"], it["alpha"] or 0
        if alpha <= 0.003 or it.get("skip"):
            continue
        px, py = round(x * S), round((H - y - h) * S)
        pw, ph = max(0, round(w * S)), max(0, round(h * S))
        if it["kind"] == "texture":
            if pw < 1 or ph < 1:
                continue
            va = (it.get("va") if it.get("va") is not None else 1) * alpha
            tint = (it.get("vr", 1), it.get("vg", 1), it.get("vb", 1))
            if it.get("sa") is not None:
                col = tuple(int(255 * max(0, min(1, it[k] * t))) for k, t in zip(("sr", "sg", "sb"), tint))
                img = Image.new("RGBA", (pw, ph), col + (int(255 * max(0, min(1, it["sa"]))),))
            else:
                src = load_texture(it.get("texture"), addon_dirs)
                if src is None:
                    continue
                if it.get("c1") is not None:
                    sw, sh = src.size
                    box = (round(it["c1"] * sw), round(it["c3"] * sh), round(it["c2"] * sw), round(it["c4"] * sh))
                    if box[2] <= box[0] or box[3] <= box[1]:
                        continue
                    src = src.crop(box)
                img = src.resize((pw, ph), Image.LANCZOS)
                if it.get("desaturated"):
                    a = img.getchannel("A")
                    img = Image.merge("RGBA", (*Image.merge("RGB", [img.convert("L")] * 3).split(), a))
                if tint != (1, 1, 1):
                    r, g, b, a = img.split()
                    r, g, b = (ch.point(lambda v, t=t: int(v * max(0, min(1, t)))) for ch, t in zip((r, g, b), tint))
                    img = Image.merge("RGBA", (r, g, b, a))
            if it.get("masked"):
                img.putalpha(ImageChops.multiply(img.getchannel("A"), circle_mask(img.size)))
            if va < 0.999:
                img.putalpha(img.getchannel("A").point(lambda v: int(v * max(0, min(1, va)))))
            if it.get("rotation"):
                side = int(math.hypot(pw, ph)) + 4
                big = Image.new("RGBA", (side, side), (0, 0, 0, 0))
                big.paste(img, ((side - pw) // 2, (side - ph) // 2))
                img = big.rotate(math.degrees(it["rotation"]), resample=Image.BICUBIC)
                px, py = px - (side - pw) // 2, py - (side - ph) // 2
            if it.get("blend") == "ADD":
                layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
                layer.paste(img, (px, py))
                r, g, b, a = layer.split()
                lit = Image.merge("RGB", [ImageChops.multiply(ch, a) for ch in (r, g, b)])
                canvas = Image.merge("RGBA", (*ImageChops.add(canvas.convert("RGB"), lit).split(), canvas.getchannel("A")))
            else:
                canvas.alpha_composite(img, (px, py)) if (0 <= px and 0 <= py and px + img.size[0] <= canvas.size[0]
                                                           and py + img.size[1] <= canvas.size[1]) else _composite(canvas, img, px, py)
        else:
            text = it.get("text") or ""
            if not plain(text).strip():
                continue
            size = it.get("size") or 12
            f = font(size)
            base = tuple(int(255 * max(0, min(1, it.get(k) or 0))) for k in ("tr", "tg", "tb"))
            a = int(255 * max(0, min(1, alpha * (it.get("ta") or 1))))
            layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
            d = ImageDraw.Draw(layer)
            lh = line_height(size) * S
            raw_lines = text.replace("|n", "\n").split("\n")
            if it.get("fixed") and it.get("wrap") and w > 0:
                # colour codes do not survive the wrap of this simulator; wrapped texts are plain in the addon
                raw_lines = wrap(plain(text), size, w)
            total = lh * len(raw_lines)
            top = py + (ph - total) / 2
            for i, line in enumerate(raw_lines):
                segs = runs(line, base)
                full = "".join(s for s, _ in segs)
                if it.get("fixed") and not it.get("wrap") and w > 0 and f.getlength(full) / S > w + 0.5:
                    while full and f.getlength(full + "...") / S > w:
                        full = full[:-1]
                    segs = [(full + "...", base)]
                length = sum(f.getlength(s) for s, _ in segs)
                j = (it.get("justify") or "CENTER").upper()
                cx = px if j == "LEFT" else (px + pw - length if j == "RIGHT" else px + (pw - length) / 2)
                cy = top + lh * i + lh / 2
                for s, col in segs:
                    kw = {}
                    if "OUTLINE" in (it.get("flags") or ""):
                        kw = {"stroke_width": S, "stroke_fill": (0, 0, 0, a)}
                    d.text((cx, cy), s, font=f, fill=col + (a,), anchor="lm", **kw)
                    cx += f.getlength(s)
            canvas = Image.alpha_composite(canvas, layer)
    return canvas


def _composite(canvas, img, px, py):
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    layer.paste(img, (px, py))
    canvas.alpha_composite(layer)


def backdrop():
    """Something like a game behind the window, so the translucent surfaces read as they will."""
    img = Image.new("RGB", (W * S, H * S))
    d = ImageDraw.Draw(img)
    for y in range(H * S):
        t = y / (H * S)
        d.line([(0, y), (W * S, y)], fill=(int(64 + 60 * (1 - t)), int(96 + 40 * (1 - t)), int(120 - 30 * t)))
    d.polygon([(0, 900), (500, 620), (900, 820), (1500, 560), (2100, 800), (2560, 640), (2560, 1440), (0, 1440)], fill=(46, 78, 60))
    d.polygon([(0, 1100), (700, 940), (1500, 1060), (2560, 900), (2560, 1440), (0, 1440)], fill=(58, 92, 56))
    return img.filter(ImageFilter.GaussianBlur(18)).convert("RGBA")


# ----------------------------------------------------------------------------------------------------------------
# The game
# ----------------------------------------------------------------------------------------------------------------
class Game:
    def __init__(self, locale="enUS", names=None):
        lua = self.lua = lua51.LuaRuntime(unpack_returned_tuples=True)
        lua.globals().PY_MEASURE = measure
        lua.execute((HERE / "simulador_ui.lua").read_text(encoding="utf-8"))
        lua.execute(f"SIM.locale = '{locale}'; SIM.W, SIM.H = {W}, {H}")
        lua.execute("ITEM_NAMES = {}; C_Item = {GetItemNameByID = function(id) return ITEM_NAMES[id] end, "
                    "GetItemIconByID = function(id) return 'icon:' .. id end, RequestLoadItemDataByID = function() end}")
        for item_id, name in (names or {}).items():
            lua.execute(f"ITEM_NAMES[{item_id}] = [[{name}]]")
        self.dirs = {}

    def load(self, addon, files):
        folder = ROOT if (ROOT / f"{addon}.toc").exists() else ROOT / "addons" / addon
        self.dirs[addon] = folder
        self.lua.execute("NS = NS or {}")
        for f in files:
            self.lua.eval("function(p, a) SIM.Load(p, a, NS) end")(str(folder / f), addon)
        self.lua.execute(f"SIM.Fire('ADDON_LOADED', '{addon}'); SIM.Fire('PLAYER_LOGIN')")

    def run(self, code):
        self.lua.execute(code)

    def advance(self, seconds):
        self.lua.execute(f"SIM.Advance({seconds})")

    def shot(self, path, frame_name=None, margin=36, right=0):
        items = [dict(i.items()) for i in self.lua.eval("SIM.Dump()").values()]
        img = paint(items, self.dirs, backdrop())
        if frame_name:
            x, y, w, h = self.lua.eval(f"function() local r = SIM.Rect({frame_name}) return r[1], r[2], r[3], r[4] end")()
            box = (max(0, round((x - margin) * S)), max(0, round((H - y - h - margin) * S)),
                   min(W * S, round((x + w + margin + right) * S)), min(H * S, round((H - y + margin) * S)))
            img = img.crop(box)
        path.parent.mkdir(parents=True, exist_ok=True)
        img.convert("RGB").save(path)
        return path


PT_NAMES = {2447: "Botão-da-paz", 765: "Folha-prata", 2449: "Raiz-telúrica", 785: "Magi-real", 2450: "Cardo-farpado",
            2453: "Erva-moura", 3355: "Aço-flor Selvagem", 3356: "Sangue-real", 3357: "Raiz-da-vida", 3818: "Folha-pálida",
            3821: "Espinheira-dourada", 3358: "Bigode-de-hadgar", 3369: "Musgo-de-túmulo", 13468: "Lótus-negro"}
HOMESTEAD = [line.strip() for line in (ROOT / "KorumHomestead.toc").read_text(encoding="utf-8").splitlines()
             if line.strip().endswith(".lua")]


def window(path, locale, setup, view, after="", settle=2.0, clock_at=None, before_view="", after_settle=0.6, frame="KorumHomesteadFrame"):
    """One screen of the window, saved at path: a fresh game with that save, the window open on that view."""
    g = Game(locale, PT_NAMES if locale == "ptBR" else None)
    g.run("math.randomseed(11)")
    if clock_at is not None:
        g.run(f"SIM.clock = {clock_at}")
    g.run("KorumHomesteadDB = " + setup)
    g.load("KorumHomestead", HOMESTEAD)
    if before_view:
        g.run(before_view)
    # the result cards of the groups collected while the scene was set up are not the scene (unless it asks for them)
    g.run("if NS.Dungeons and not KEEP_RESULTS then NS.Dungeons.results = {} end")
    g.run(f"NS.UI:Show('{view}')")
    g.advance(settle)
    if after:
        g.run(after)
        g.advance(after_settle)
    return g.shot(path, frame)


def homestead(out):
    made = []

    def scene(name, locale, setup, view, **kw):
        made.append(window(out / f"{name}.png", locale, setup, view, **kw))

    now = 1700000000
    mid = ("{coins = 1240, xp = 150, level = 6, nplots = 5, selected = 2450, tutorial = {done = true}, newsSeen = 1000,"
           " seen = {hall = true, garden = true, barn = true, market = true, mine = true, pond = true, workshop = true, inn = true},"
           " stats = {harvested = 412, earned = 3980, delivered = 9},"
           " buildings = {hall = 4, garden = 4, barn = 3, market = 2, mine = 2, pond = 3, workshop = 2, inn = 3}, goods = {ore = 34, fish = 18, heal = 2},"
           f" work = {{id = 'barn', at = {now - 200}, time = 480}},"
           f" plots = {{[1] = {{plant = 2450, at = {now - 2000}}}, [2] = {{plant = 2453, at = {now - 700}}},"
           f" [3] = {{plant = 785, at = {now - 330}}}, [4] = {{plant = 2447, at = {now - 20}}}}},"
           " crops = {[2447] = 14, [765] = 9, [2449] = 6, [785] = 12, [2450] = 5},"
           " orders = {{plant = 785, qty = 8, coins = 358, xp = 80, npc = 2}, {plant = 2450, qty = 7, coins = 560, xp = 122, npc = 4},"
           " {plant = 2449, qty = 4, coins = 115, xp = 24, npc = 1}}}")
    away_mid = mid.replace(f"plant = 2447, at = {now - 20}", f"plant = 2447, at = {now - 200}")
    away = (away_mid[:-1] + f", lastSeen = {now - 8 * 3600},"
            " snapshot = {goods = {ore = 0, fish = 0, heal = 2}, buildings = {hall = 4, garden = 4, barn = 3, market = 2, mine = 2, pond = 3, workshop = 2, inn = 3}},"
            f" made = {{mine = {now - 8 * 3600}, pond = {now - 8 * 3600}}},"
            " followers = {[1] = {done = 0, mission = {kind = 'short', at = " + str(now - 8 * 3600) + ", time = 1800}}}}")
    scene("0-hoje", "ptBR", mid, "today")
    scene("0b-today-english", "enUS", mid, "today")
    scene("0c-hoje-primeiro-uso", "ptBR", "{}", "today")
    scene("1-vila-primeiro-uso", "ptBR", "{}", "village")
    scene("1e-estalagem-cartas-fora", "ptBR", mid, "inn", before_view="NS.UI.innTab = 'followers'; NS.UI.innFilter = 'away'")
    for tab in ("today", "garden", "orders"):
        scene("1f-compacta-" + tab, "ptBR", mid, "today", frame="KorumHomesteadCompact",
              after=f"NS.UI:ShowCompact('{tab}'); NS.UI.compact.frame:ClearAllPoints(); NS.UI.compact.frame:SetPoint('CENTER')")
    scene("1b-gaveta-horta", "ptBR", mid, "village", before_view="NS.UI.drawer = 'garden'")
    scene("1c-drawer-mine-english", "enUS", mid, "village", before_view="NS.UI.drawer = 'mine'")
    scene("1d-gaveta-celeiro", "ptBR", mid, "village", before_view="NS.UI.drawer = 'barn'")
    scene("2-vila-em-jogo", "ptBR", mid, "village")
    first = mid.replace("seen = {hall = true, garden = true, barn = true, market = true, mine = true, pond = true, workshop = true, inn = true}", "seen = {}")
    scene("3a-sede-tutorial", "ptBR", first, "hall")
    scene("10c-oficina-tutorial", "ptBR", first, "workshop")
    scene("3-sede", "ptBR", mid, "hall")
    scene("4-horta", "ptBR", mid, "garden")
    scene("4b-horta-menu-sementes", "ptBR", mid, "garden", after="NS.UI.screens.garden:OpenMenu(5)")
    scene("5-celeiro", "ptBR", mid, "barn")
    scene("6-mercado", "ptBR", mid, "orders")
    scene("7-village-english", "enUS", mid, "village")
    scene("10-oficina", "ptBR", mid, "workshop", after="NS.Workshop:Craft('heal'); NS.Workshop:Craft('heal'); NS.UI:Refresh()")
    scene("10b-oficina-culinaria", "ptBR", mid, "workshop", after="NS.UI.trade = 'cooking'; NS.Workshop:Craft('stew'); NS.UI:Refresh()")
    inn = ("NS.db.buildings.inn = 6; NS.db.goods.fish = 300; "
           "for fid, lv in pairs({mira = 12, tobin = 9, elda = 11, garrick = 8, sela = 10, bram = 7}) do NS.Inn:Get(fid).level = lv; NS.Inn:Get(fid).xp = 300 end; "
           "NS.db.dungeons.merit = 1; NS.Inn:Promote('mira', 2); NS.Inn:Promote('elda', 1); "
           "NS.Rand = function() return 1 end; NS.Dungeons:Send('scarlet', {'garrick', 'sela', 'bram'}); "
           "NS.Dungeons:Send('deadmines', {'tobin', 'mira'}); NS.db.trips[2].at = NS.Now() - 99999; NS.Dungeons:CollectAll(); "
           "NS.Dungeons:Send('blackfathom', {'tobin', 'elda'}); NS.db.trips[2].at = NS.Now() - 7300; NS.Rand = nil")
    scene("11-estalagem", "ptBR", mid, "inn", before_view=inn)
    scene("11b-estalagem-masmorras", "ptBR", mid, "inn", before_view=inn + "; NS.UI.innTab = 'dungeons'")
    scene("11c-estalagem-grupo", "ptBR", mid, "inn", before_view=inn + "; NS.Dungeons:CollectAll(); NS.UI.innDungeon = 'gnomeregan'; NS.UI.innParty = {'tobin'}")
    scene("11d-estalagem-ficha", "ptBR", mid, "inn", before_view=inn + "; NS.db.goods.gw3 = 1; NS.db.goods.ga2 = 1; NS.Inn:Equip('mira', 'gw3'); NS.UI.innFollower = 'mira'")
    scene("11f-estalagem-livro", "ptBR", mid, "inn", before_view=inn + "; NS.db.dungeons.combos = {crossfire = true, wall = true}; NS.db.dungeons.trophies = {deadmines = 1, ragefire = 1, scarlet = 1}; NS.UI.innTab = 'book'")
    scene("11g-estalagem-opcoes", "ptBR", mid, "inn", before_view=inn + "; NS.Dungeons:CollectAll(); NS.db.goods.heal = 2; NS.db.goods.stew = 1; NS.db.dungeons.combos = {crossfire = true}; NS.Inn:Get('sela').ability = 'fireball'; NS.UI.innDungeon = 'scarlet'; NS.UI.innParty = {'mira', 'sela', 'elda'}; NS.UI.innOpts = {potion = 'heal', food = 'stew', boss = true}")
    scene("11h-estalagem-mestre", "ptBR", mid, "inn", before_view=inn + "; NS.Inn:Get('garrick').level = 30; NS.UI.innFollower = 'garrick'")
    scene("11e-inn-english", "enUS", mid, "inn", before_view=inn + "; NS.Dungeons:CollectAll(); NS.UI.innDungeon = 'scarlet'; NS.UI.innParty = NS.Dungeons:Suggest('scarlet')")
    found = ("; for _, id in ipairs({'hoderik', 'lyra', 'corvo', 'ilyanna'}) do NS.Inn:Welcome(id, 12); NS.Inn:Greeted(id) end; "
             "NS.Inn:Get('ilyanna').level = 30")
    scene("11i-estalagem-ranking", "ptBR", mid, "inn", before_view=inn + found + "; NS.UI.innTab = 'ranking'")
    scene("11j-estalagem-chegada", "ptBR", mid, "inn", before_view=inn + "; NS.Inn:Welcome('aldric', 3)")
    scene("11k-estalagem-ficha-nova", "ptBR", mid, "inn", before_view=inn + found + "; NS.UI.innFollower = 'ilyanna'")
    call = ("; local e = NS.Events:Spawn('call'); e.call, e.place = 'rescue', 'alcaz'; local d = e.def; "
            "d.call, d.place, d.threats, d.size, d.hours, d.level, d.mult, d.env = 'rescue', 'alcaz', {'horde', 'magic'}, 3, 1.5, 10, 1.5, 'fortress'")
    scene("17e-chamado", "ptBR", mid, "visitors", before_view=inn + "; NS.Dungeons:CollectAll()" + call + "; NS.Events:Spawn('merchant')")
    scene("17f-chamado-grupo", "ptBR", mid, "inn", before_view=inn + "; NS.Dungeons:CollectAll()" + call +
          "; NS.UI.innDungeon = e.def.id; NS.UI.innParty = NS.Dungeons:Suggest(e.def.id)")
    scene("17g-call-english", "enUS", mid, "visitors", before_view=inn + "; NS.Dungeons:CollectAll()" + call)
    back = ("; KEEP_RESULTS = true; NS.Rand = function() return 1 end; NS.Dungeons:Send('deadmines', {'mira', 'elda'}); NS.Rand = nil; "
            "for _, trip in ipairs(NS.db.trips) do trip.at = NS.Now() - 999999 end; NS.Dungeons:CollectAll()")
    scene("11l-estalagem-resultado", "ptBR", mid, "inn", before_view=inn + "; NS.Dungeons:CollectAll(); NS.Dungeons.results = {}" + back)
    scene("11m-inn-result-english", "enUS", mid, "inn", before_view=inn + "; NS.Dungeons:CollectAll(); NS.Dungeons.results = {}" + back)
    scene("16-ajustes", "ptBR", mid, "settings")
    visitors = ("NS.db.level = 30; NS.db.buildings.workshop = 3; NS.Orders:Ensure(); NS.Events:Spawn('urgent'); "
                "local e = NS.Events:Spawn('caravan'); local t = e.trades[1]; "
                "if type(t.give) == 'number' then NS.db.crops[t.give] = t.n else NS.db.goods[t.give] = t.n end")
    scene("17-visitantes", "ptBR", mid, "visitors", before_view=visitors)
    scene("17b-visitors-english", "enUS", mid, "visitors", before_view=visitors)
    scene("17c-mercador-e-achado", "ptBR", mid, "visitors", before_view="NS.Events:Spawn('merchant'); NS.Events:Spawn('ore')")
    scene("17d-vila-com-carrinho", "ptBR", mid, "village", before_view="NS.Events:Spawn('fish')")
    # the Feast of Winter Veil (Festivals.lua): the snowy map and the three decorations, with the cart
    winter = 1797768000                                                  # 20/12/2026, 12h
    scene("18-vila-veu-de-inverno", "ptBR", mid, "village", clock_at=winter, before_view="NS.Events:Spawn('fish')")
    scene("12-novidades", "ptBR", mid.replace("newsSeen = 1000", "newsSeen = 0"), "village", settle=5)
    scene("12b-whats-new-english", "enUS", mid.replace("newsSeen = 1000", "newsSeen = 0"), "village", settle=5)
    scene("13-fora-8h", "ptBR", away, "village", settle=5)
    scene("13b-away-english", "enUS", away, "village", settle=5)
    history_two = ("for i = 1, 2 do local o = NS.Daily:Order(); NS.db.crops[o.plant] = o.qty; "
                   "assert(NS.Daily:Deliver()); if i < 2 then SIM.clock = SIM.clock + 86400; NS.Daily:Ensure() end end; "
                   "SIM.clock = SIM.clock + 86400; NS.Daily:Ensure()")
    scene("14-mercado-encomenda-do-dia", "ptBR", mid, "orders", before_view=history_two, clock_at=now - 2 * 86400)
    history_six = ("NS.db.level = 20; NS.db.xp = 0; "
                   "for i = 1, 6 do local o = NS.Daily:Order(); NS.db.crops[o.plant] = o.qty; "
                   "assert(NS.Daily:Deliver()); if i < 6 then SIM.clock = SIM.clock + 86400; NS.Daily:Ensure() end end; "
                   "SIM.clock = SIM.clock + 86400; NS.Daily:Ensure()")
    scene("14b-mercado-sequencia-7", "ptBR", mid, "orders",
          after="local o = NS.Daily:Order(); NS.db.crops[o.plant] = o.qty; NS.UI.screens.orders:DeliverDaily()",
          before_view=history_six, clock_at=now - 6 * 86400, after_settle=1.4)
    deliver_today = "local o = NS.Daily:Order(); NS.db.crops[o.plant] = o.qty; assert(NS.Daily:Deliver())"
    scene("14c-mercado-dia-feito", "ptBR", mid, "orders", before_view=deliver_today, clock_at=now)
    for i, page in enumerate(("start", "buildings", "herbs", "tips")):
        scene(f"9{i + 1}-guia-{page}", "ptBR", mid, "guide", after=f"NS.UI.guidePage = '{page}'; NS.UI:Refresh()")
    # the icon on the screen, with a notification coming out of it
    g = Game("ptBR", PT_NAMES)
    g.run("KorumHomesteadDB = " + mid)
    g.load("KorumHomestead", HOMESTEAD)
    g.advance(6.6)
    made.append(g.shot(out / "8-icone-na-tela.png", "KorumHomesteadIcon", margin=44, right=300))
    g.advance(8)
    made.append(g.shot(out / "8b-icone-alerta.png", "KorumHomesteadIcon", margin=44, right=320))

    g = Game("ptBR", PT_NAMES)
    g.run("math.randomseed(11)")
    g.run("KorumHomesteadDB = " + mid)
    g.load("KorumHomestead", HOMESTEAD)
    g.run("NS.db.crops = {}; NS.db.plots = {}; local o = NS.Daily:Order(); NS.db.crops[o.plant] = o.qty; NS.UI:Refresh()")
    g.advance(6.6)
    made.append(g.shot(out / "15-icone-encomenda-do-dia.png", "KorumHomesteadIcon", margin=44, right=300))
    made.append(reminder(out / "19-lembrete-voo.png", "ptBR", mid, "flight"))
    made.append(reminder(out / "19b-reminder-queue-english.png", "enUS", mid, "queue"))
    return made


def reminder(path, locale, setup, reason, before=""):
    """The reminder card of a flight or a queue (UI/Reminder.lua), alone on the screen."""
    g = Game(locale, PT_NAMES if locale == "ptBR" else None)
    g.run("math.randomseed(11)")
    g.run("KorumHomesteadDB = " + setup)
    g.load("KorumHomestead", HOMESTEAD)
    if before:
        g.run(before)
    g.run(f"NS.UI:Reminder('{reason}')")
    g.advance(1)
    return g.shot(path, "KorumHomesteadReminder", margin=30)


def pagina(out):
    """The pictures of the addon's page (docs/curseforge.md): a few screens of a village well along, the same ones in
    English (out/en) and in Portuguese (out/pt), so each half of the page shows the window in its own language."""
    now = 1700000000
    seen = "seen = {hall = true, garden = true, barn = true, market = true, mine = true, pond = true, workshop = true, inn = true}"
    rich = ("{coins = 8640, xp = 0, level = 31, bubble = {show = false}, selected = 3356, tutorial = {done = true}, newsSeen = 1000, " + seen + ","
            " stats = {harvested = 2140, earned = 31800, delivered = 64},"
            " buildings = {hall = 5, garden = 5, barn = 4, market = 4, mine = 4, pond = 4, workshop = 4, inn = 4},"
            " goods = {ore = 86, fish = 52, heal = 3, stew = 2},"
            f" work = {{id = 'market', at = {now - 900}, time = 2400}},"
            f" plots = {{[1] = {{plant = 3356, at = {now - 9000}}}, [2] = {{plant = 3357, at = {now - 2400}}},"
            f" [3] = {{plant = 3355, at = {now - 1500}}}, [4] = {{plant = 2450, at = {now - 600}}},"
            f" [5] = {{plant = 785, at = {now - 120}}}}},"
            " crops = {[2447] = 22, [765] = 18, [2449] = 11, [785] = 16, [2450] = 9, [3355] = 6, [3356] = 4},"
            " orders = {{plant = 3355, qty = 6, coins = 540, xp = 120, npc = 2}, {plant = 2450, qty = 7, coins = 560, xp = 122, npc = 4},"
            " {plant = 785, qty = 10, coins = 410, xp = 90, npc = 1}}}")
    away = (rich[:-1] + f", lastSeen = {now - 8 * 3600},"
            " snapshot = {goods = {ore = 40, fish = 20, heal = 3, stew = 2}, buildings = {hall = 5, garden = 5, barn = 4, market = 4, mine = 4, pond = 4, workshop = 4, inn = 4}},"
            f" made = {{mine = {now - 8 * 3600}, pond = {now - 8 * 3600}}},"
            " followers = {[1] = {done = 6, mission = {kind = 'short', at = " + str(now - 8 * 3600) + ", time = 1800}}}}")
    visitors = ("NS.Orders:Ensure(); NS.Events:Spawn('urgent'); "
                "local e = NS.Events:Spawn('caravan'); local t = e.trades[1]; "
                "if type(t.give) == 'number' then NS.db.crops[t.give] = t.n else NS.db.goods[t.give] = t.n end")
    inn = ("NS.Rand = function() return 1 end; NS.Inn:Get('elda').level = 6; "
           "NS.Dungeons:Send('ragefire', {'mira'}); NS.Dungeons:Send('deadmines', {'tobin', 'elda'}); "
           "NS.db.trips[2].at = NS.Now() - 99999; NS.Rand = nil; NS.UI:Refresh()")
    shots = [
        ("1-village", rich, "village", dict(before_view="NS.Events:Spawn('fish')")),
        ("2-visitors", rich, "visitors", dict(before_view=visitors)),
        ("3-garden", rich, "garden", {}),
        ("4-workshop", rich, "workshop", dict(after="NS.Workshop:Craft('heal'); NS.Workshop:Craft('heal'); NS.UI:Refresh()")),
        ("5-inn", rich, "inn", dict(before_view=inn)),
        ("6-away", away, "village", dict(settle=5)),
        ("7-winter-veil", rich, "village", dict(clock_at=1797768000, before_view="NS.Events:Spawn('fish')")),
    ]
    made = []
    for lang, locale in (("en", "enUS"), ("pt", "ptBR")):
        for name, setup, view, kw in shots:
            path = window(out / lang / f"{name}.png", locale, setup, view, **kw)
            img = Image.open(path)                 # lighter for the page: about the width it is shown at
            img.resize((1000, round(img.height * 1000 / img.width)), Image.LANCZOS).save(path, optimize=True)
            made.append(path)
    return made


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if "pagina" in sys.argv[1:]:           # python ferramentas/simulador_ui.py pagina -> docs/pagina/en, docs/pagina/pt
        for p in pagina(ROOT / "docs" / "pagina"):
            print(p)
    else:
        for p in homestead(ROOT / "arquivo" / "telas" / "homestead"):
            print(p)
