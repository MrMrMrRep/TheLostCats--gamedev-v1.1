#!/usr/bin/env python3
"""Cuts the SpriteCook canal-belt kit (2026-10-28) into game sprites.

    python3 -I tools/spritecook/canal_kit.py

Reads the raw SpriteCook sheets in tools/spritecook/canal_kit_src/ (asset ids
in spritecook-assets.json, "canal2_*"), writes the pieces to
assets/sprites/world/canal2/ and the kit table scripts/world/canal_kit.gd.

Every piece is drawn at 1 texel = 1 art px (half a world px), so nothing is
ever scaled in the game. Per piece: the colours are merged (SpriteCook leaves
1-step noise), alpha is made hard, pure black becomes the palette's navy, and
for facades the glass of each window is found (lit at night by NightGlow).
"""
import pathlib
from collections import deque

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SRC = ROOT / "tools/spritecook/canal_kit_src"
OUT = ROOT / "assets/sprites/world/canal2"
GD = ROOT / "scripts/world/canal_kit.gd"
NAVY = (0x1e, 0x24, 0x33)                   # docs/art-style.md: glass, the darkest colour
COLOURS = 48                                # per piece, after merging the noise

# Facade sheets: names left to right. Door houses: the double door's middle and
# the empty sign band above it, in piece px (measured on the cut pieces).
FACADE_SHEETS = {
    "fac_d1": ["res_blue", "res_cream", "res_brown", "res_red"],
    "fac_d2": ["res_blue2", "res_cream2", "res_ochre", "res_wine"],
    "fac_b1": ["shop_orange", "shop_cream", "shop_brown", "shop_red"],
    "fac_c2": ["merchant", "spout_green", "bakery"],
    "fac_e1": ["door_venue", "door_studio", "door_cafe"],
    # Old town (Nieuwmarkt / Zeedijk side): shops and older houses with shutters.
    "ot_shop_a": ["ot_cheese", "ot_cafe", "ot_bike", "ot_antique"],
    "ot_shop_b": ["ot_cheese2", "ot_cafe2", "ot_bike2", "ot_curio"],
    "ot_res_b": ["ot_res_a", "ot_res_b", "ot_res_c", "ot_res_d"],
    # De Wallen: the oldest narrow houses, red neon windows, brown bar, coffeeshop.
    "wal_a": ["wal_kroeg", "wal_neon_a", "wal_coffee", "wal_neon_b"],
    "wal_b": ["wal_kroeg2", "wal_coffee2", "wal_neon_c", "wal_neon_d"],
    # The flats east of the canal belt: 19th-century ring blocks with shops.
    "flats_a": ["flat_shop", "flat_cafe", "flat_laund"],
    "flats_b": ["flat_shop2", "flat_cafe2", "flat_laund2"],
    # The hotel street (west): boutique hotel, hostel, café.
    "hst_a": ["hot_boutique", "hot_hostel", "hot_cafe"],
    # Varied heights (2026-12-10, made from raw renders by raw_sheet.py): low
    # two-storey houses up to six storeys. "_" = not used (a seam that cut badly).
    "hc_a": ["hc_green", "hc_cream", "hc_brown", "hc_blue", "hc_ochre"],
    "hc_b": ["hc_red", "_", "_", "_", "hc_slate"],
    "hc_c": ["hc_cheese", "hc_flowers", "hc_bakery", "hc_cafe"],
    # The busy centre around the red light district: restaurants, bars, a casino.
    "ctr_a": ["ctr_italian", "ctr_cocktail", "ctr_souvenir", "ctr_casino", "ctr_pizza"],
    # The trendy edges of the centre: coffee, records, vintage, ramen, magazines.
    "trd_a": ["trd_coffee", "trd_vinyl", "trd_vintage", "trd_news"],
    "trd_b": ["trd_plants", "trd_records", "trd_ramen", "trd_kiosk"],
    "flt_h": ["flt_grocery", "flt_corner", "flt_salon", "flt_night"],
    "hot_h_a": ["hot_grand", "hot_casino", "hot_flags", "hot_brasserie"],
    "hot_h_b": ["hot_grand2", "hot_theatre", "hot_flags2", "hot_awning"],
    "wal_h_a": ["wal_h_kroeg", "wal_h_red", "wal_h_cabaret", "wal_h_fries"],
    "wal_h_b": ["_", "_", "wal_h_brown", "wal_h_coffee"],
    "ot_h_a": ["ot_h_chinese", "ot_h_tea", "ot_h_cafe", "ot_h_shutter"],
    "ot_h_b": ["ot_h_lantern", "ot_h_antique", "ot_h_brown", "ot_h_graffiti"],
}
# Sheets cut by their empty columns (pieces that aren't wall-to-wall facades:
# park fence, gate and pond, sheds), optionally one band of rows. Pool items
# (no window glow when `glow` is False) or landmarks (KitLandmark).
COLUMN_SHEETS = {
    "park_a": (["park_fence", "park_gate", "park_pond"], None, False),
    "ind_a": (["ind_workshop", "ind_shed", "ind_office", "ind_warehouse"], (150, 288), True),
    "sm_a": (["lm_station", "lm_mall"], None, True),
    "cp_a": (["lm_carpark", "lm_selfstorage"], None, True),
    "ah_a": (["lm_ahotel_a", "lm_ahotel_b"], None, True),
}
# Door houses: the empty sign band above the double door (piece px, measured).
SIGNS = {
    "door_venue": (48, 171, 110, 13),
    "door_studio": (7, 188, 90, 12),
    "door_cafe": (5, 188, 85, 12),
    # Landmarks' empty boards (KitLandmark.sign_text).
    "lm_mall": (73, 103, 94, 26), "lm_selfstorage": (32, 1, 123, 18), "lm_band_storage": (135, 72, 235, 25),
    "lm_ahotel_a": (84, 2, 83, 27), "lm_ahotel_b": (95, 4, 75, 22),
}
# Modern buildings: light glass and grey-blue walls fool windows(), so their
# window grids are measured by eye: (columns x, rows y, w, h) in piece px.
# (Also any facade whose windows() misses: its windows one by one.)
WINDOW_GRIDS = {
    "lm_ahotel_a": [((31, 51, 71, 101, 121), (43, 80, 116, 153, 190), 16, 28),
                    ((174, 196), (84, 121, 158, 194), 20, 24)],
    "lm_ahotel_b": [((84, 116, 149, 179), (57, 97, 137, 179), 14, 21),
                    ((18, 48), (97, 137, 178), 7, 21)],
    # The red-light bars: light grey panes the detector can't see (2026-12-11).
    "wal_kroeg": [((39,), (58,), 19, 23), ((9,), (100,), 15, 27), ((40,), (101,), 16, 31), ((73,), (99,), 16, 27),
                  ((8,), (152,), 16, 29), ((41,), (153,), 17, 30), ((74,), (152,), 17, 28)],
    "wal_kroeg2": [((41,), (58,), 15, 20), ((7,), (100,), 16, 24), ((41,), (101,), 18, 29), ((75,), (99,), 16, 24),
                   ((10,), (152,), 15, 27), ((44,), (153,), 17, 30), ((77,), (152,), 17, 27)],
    "lm_mall": [((5, 35, 170, 200), (60,), 26, 34), ((82, 106, 128), (5, 52), 20, 38), ((82, 106, 128), (136,), 20, 30),
                ((22, 44, 170, 190), (152, 195), 18, 34)],
}


def grid_windows(name, img):
    if name not in WINDOW_GRIDS:
        return windows(img)
    return [(x, y, w, h) for xs, ys, w, h in WINDOW_GRIDS[name] for y in ys for x in xs]
# Gable silhouette per facade: neighbours never share one.
GABLES = {
    "res_blue": 0, "res_blue2": 0, "shop_orange": 0,
    "res_cream": 1, "res_cream2": 1, "shop_cream": 1,
    "res_brown": 2, "res_ochre": 2, "shop_brown": 2, "bakery": 2,
    "res_red": 3, "res_wine": 3, "shop_red": 3,
    "merchant": 4, "spout_green": 5,
    "door_venue": 4, "door_studio": 5, "door_cafe": 2,
    "ot_cheese": 2, "ot_cafe": 0, "ot_bike": 1, "ot_antique": 6,
    "ot_cheese2": 2, "ot_cafe2": 0, "ot_bike2": 1, "ot_curio": 6,
    "ot_res_a": 6, "ot_res_b": 2, "ot_res_c": 0, "ot_res_d": 1,
    "wal_kroeg": 2, "wal_neon_a": 0, "wal_coffee": 7, "wal_neon_b": 6,
    "wal_kroeg2": 6, "wal_coffee2": 2, "wal_neon_c": 0, "wal_neon_d": 3,
    "flat_shop": 8, "flat_cafe": 10, "flat_laund": 9, "flat_shop2": 10, "flat_cafe2": 8, "flat_laund2": 9,
    "hot_boutique": 11, "hot_hostel": 12, "hot_cafe": 13,
    "park_fence": 20, "park_gate": 21, "park_pond": 22,
    "ind_workshop": 30, "ind_shed": 31, "ind_office": 32, "ind_warehouse": 33,
}
# The varied heights: every house its own silhouette (40 and up).
for _i, _n in enumerate(n for names in list(FACADE_SHEETS.values())[13:] for n in names if n != "_"):
    GABLES[_n] = 40 + _i
# Landmarks: one building each, a row anchor like an opening (KitLandmark).
LANDMARKS = {"waag_a": "lm_waag", "church_n1": "lm_church", "church_oude": "lm_oude_kerk",
             "th_c": "lm_theatre", "th_b": "lm_grand_hotel", "bs_c": "lm_band_storage", "tw_a": "lm_tower",
             "term_a": "lm_terminal", "intl_a": "lm_international"}
# Gaps in the row (2026-12-11, redone the same day): a steeg seen straight
# on, flat like the fronts (no vanishing point, so the canal mirrors it the
# right way up), kept as drawn: the set-back house at its end, the shaded
# side walls of the two houses beside it, the alley floor. Only the strips of
# the neighbours' own fronts at the render's outer edges are cut off (the
# row's houses stand there), and no colours are merged.
# source -> (name, the columns kept, (where the left side wall ends, where
# the right one starts) in piece px). KitLandmark cuts each side wall's top
# to the height of the house beside it in the row (CanalKit.GAP_SIDES).
GAPS = {"steeg_alley": ("gap_alley", (44, 194), (10, 142)),
        "steeg_bell": ("gap_bell", (26, 133), (18, 91)),
        "steeg_hofje": ("gap_hofje", (26, 133), (23, 85)),
        "steeg_warehouse": ("gap_warehouse", (26, 133), (12, 95)),
        # Wider gaps (2026-12-11, later): room between the houses. A pocket
        # park (a lime tree, a bench, a railing; drawn at half scale, so
        # doubled with EPX) and a little lane (bollards, bikes, the backs of
        # low houses at its end). Columns after the doubling.
        "steeg_park": ("gap_park", (0, 404), (14, 390)),
        "steeg_lane": ("gap_lane", (34, 236), (28, 184))}
GAP_SCALE = {"steeg_park": 2}
# Side walls drawn shorter than the row's houses: run up to this height
# (art px; the brick repeats), KitLandmark cuts them to the houses beside.
GAP_TALL = {"gap_park": 480}
# Lowered (2026-12-11): the set-back house loses its floors between these
# two rows (piece px, middle columns only: the side walls stay whole), so it
# stands well below the row's houses and the steeg reads as a gap.
GAP_LOWER = {"gap_alley": (142, 290)}
# Their lit glass at night: the set-back house's windows (found; none in the
# bottom rows, none narrower than 10 px) plus the wall lantern's glass (piece px).
GAP_LAMPS = {"gap_alley": [(121, 305, 8, 9)], "gap_bell": [(86, 165, 7, 8)],
             "gap_hofje": [(86, 165, 7, 9)], "gap_warehouse": [(12, 164, 7, 8)],
             "gap_park": [(257, 288, 12, 13)],
             "gap_lane": [(82, 284, 9, 21), (101, 284, 8, 21), (93, 254, 4, 8), (129, 278, 8, 23),
                          (156, 278, 8, 23), (176, 278, 7, 23), (177, 247, 6, 14), (36, 276, 9, 9)]}
# Night-life people for the red light district (RedLightNight): drawn at twice
# the band's size, so halved (nearest) to stand at band scale.
NIGHT_SHEET = ("night_b", ["nl_hoodie", "nl_leather", "nl_coat", "nl_cap", "nl_tourist"])
# Neon signs: one sheet, read row by row, left to right.
NEON_SHEET = ("neon_a", ["neon_heart", "neon_cocktail", "neon_bar", "neon_leaf", "neon_guitar", "neon_star"])
# Strips (backgrounds, trees, openings) and tiling textures: source -> name.
STRIPS = {
    "back4": "back_row", "back3": "skyline_low",
    "sky2": "skyline_a", "sky1": "skyline_b",
    "yard1": "yard_a", "yard3": "yard_b",
    "gapc2": "gap_canal", "gaps2": "gap_street", "gaps1": "gap_street_b",
}
# Openings: a side canal / side street / steeg seen between two complete
# corner houses (flat kit fronts, their side walls and roofs running into the
# depth). Made by SpriteCook edits of kit-front + view + kit-front composites.
OPENINGS = {
    "open_c1b": "open_canal_a", "open_c1c": "open_canal_b", "open_c2a": "open_canal_c", "open_c2b": "open_canal_d",
    "open_s1a": "open_street_a", "open_s1b": "open_street_b", "open_s2b": "open_steeg",
    "open_ots": "open_ot_street", "open_otg": "open_ot_steeg",
    "open_wc": "open_wal_canal", "open_ws": "open_wal_steeg", "open_fs": "open_fl_street",
    "open_hs": "open_hot_street", "open_ts": "open_th_steeg", "open_ir": "open_ind_road", "open_is": "open_ind_steeg",
}
# Where each side street's own road leaves its piece: the columns between its
# kerbs on the bottom row (piece px, after the crop) and 1 for asphalt, 0 for
# cobbles. Measured by eye on the pieces; the street runs the road across the
# pavement there (Street._kit_road_mouth). Steegs have none: the pavement runs on.
ROADS = {
    "open_street_a": (160, 280, 0), "open_street_b": (160, 280, 0),
    "open_ot_street": (166, 287, 0), "open_fl_street": (161, 283, 1),
    "open_hot_street": (168, 309, 1), "open_ind_road": (152, 292, 1),
}
# Steegjes between two houses of a row (CanalRow.ALLEY_VIEWS): SpriteCook
# edits of two kit fronts with an 84 px gap; the gap's columns are the piece.
# Its edges are the two houses' side walls running into the steeg (CanalRow
# draws a narrower steeg from its two edges, so the walls always show).
ALLEYS = {"steeg_canal": ("alley_canal", 212, 296), "steeg_wallen": ("alley_wallen", 215, 299)}
TREES = {"tree_a": ["elm_0", "elm_1"], "trees": ["elm_2", "elm_3", "elm_4"]}
TEXTURES = {"tex_setts": "setts", "tex_paver": "paver", "tex_wall": "quay_wall"}


def clean(img, colours=COLOURS, hard_alpha=True):
    """Merge near colours, hard alpha, no pure black."""
    rgba = img.convert("RGBA")
    a = np.array(rgba)
    alpha = a[:, :, 3]
    rgb = Image.fromarray(a[:, :, :3], "RGB")
    q = rgb.quantize(colors=colours, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.array(q)
    dark = (out[:, :, 0] < 20) & (out[:, :, 1] < 20) & (out[:, :, 2] < 28)
    out[dark] = NAVY
    if hard_alpha:
        alpha = np.where(alpha >= 128, 255, 0).astype(np.uint8)
    return Image.fromarray(np.dstack([out, alpha]), "RGBA")


def keep_colours(img):
    """Hard alpha and no pure black, the drawing's colours otherwise kept."""
    a = np.array(img.convert("RGBA"))
    dark = (a[:, :, 0] < 20) & (a[:, :, 1] < 20) & (a[:, :, 2] < 28)
    a[dark, :3] = NAVY
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)
    return Image.fromarray(a, "RGBA")


def bbox(img):
    return img.getchannel("A").point(lambda v: 255 if v >= 128 else 0).getbbox()


def cut_facades(sheet, names):
    """Houses in a row on one ground line (the sheet's last opaque row is that
    line: dropped). A house's span is where its wall is, measured across the
    upper storeys, so hanging signs and brackets don't widen it."""
    a = np.array(sheet.convert("RGBA"))[:, :, 3] >= 128
    rows = np.nonzero(a.any(1))[0]
    ground = rows[-1]                       # the drawn ground line
    base = ground - 1
    while a[base].sum() < a[ground].sum() * 0.5 and base > ground - 4:
        base -= 1
    body = a[: base - 4].sum(0)
    spans, x = [], 0
    while x < a.shape[1]:
        if body[x] > 0:
            s = x
            while x < a.shape[1] and body[x] > 0:
                x += 1
            if x - s > 30:
                spans.append([s, x])
        x += 1
    assert len(spans) == len(names), (names, spans)
    out = []
    for (s, e), name in zip(spans, names):
        top = int(np.nonzero(a[:, s:e].any(1))[0][0])
        # The wall: columns opaque half way up the upper storeys.
        probe = a[top + (base - top) // 2, s:e]
        cols = np.nonzero(probe)[0]
        x0, x1 = s + int(cols[0]), s + int(cols[-1]) + 1
        out.append((name, sheet.crop((x0, top, x1, base + 1))))
    return out


def windows(img):
    """Glass panes: dark, bluish regions of window size. Rects in piece px."""
    a = np.array(img.convert("RGBA")).astype(int)
    r, g, b, al = a[:, :, 0], a[:, :, 1], a[:, :, 2], a[:, :, 3]
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    glass = (al > 0) & (lum < 80) & (b >= r) & (b + 6 >= g)
    h, w = glass.shape
    seen = np.zeros_like(glass)
    found = []
    for y in range(h):
        for x in range(w):
            if not glass[y, x] or seen[y, x]:
                continue
            q = deque([(y, x)])
            seen[y, x] = True
            pts = []
            while q:
                cy, cx = q.popleft()
                pts.append((cy, cx))
                for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                    if 0 <= ny < h and 0 <= nx < w and glass[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
            ys = [p[0] for p in pts]
            xs = [p[1] for p in pts]
            x0, x1, y0, y1 = min(xs), max(xs) + 1, min(ys), max(ys) + 1
            bw, bh = x1 - x0, y1 - y0
            if not (3 <= bw <= 60 and 4 <= bh <= 44):
                continue
            if len(pts) < 0.45 * bw * bh:
                continue
            if y1 > h - 6 and bh > 28:          # a door, not a window
                continue
            found.append((x0, y0, bw, bh))
    # Panes of one window (split by glazing bars) -> one rect.
    found.sort(key=lambda t: (t[0], t[1]))
    merged = []
    for f in found:
        for i, m in enumerate(merged):
            mx0, my0, mw, mh = m
            if f[0] <= mx0 + mw + 2 and mx0 <= f[0] + f[2] + 2 and f[1] <= my0 + mh + 2 and my0 <= f[1] + f[3] + 2:
                nx0, ny0 = min(mx0, f[0]), min(my0, f[1])
                nx1, ny1 = max(mx0 + mw, f[0] + f[2]), max(my0 + mh, f[1] + f[3])
                if nx1 - nx0 > 30 and ny1 - ny0 > 30:
                    continue                # a door next to a window: keep apart
                merged[i] = (nx0, ny0, nx1 - nx0, ny1 - ny0)
                break
        else:
            merged.append(f)
    # (Flower boxes, basement lights: wide and low; tested after the merge, so
    # a short upper sash still joins the pane under it.)
    merged = [m for m in merged if m[2] >= 5 and m[3] >= 7 and not (m[2] > 1.6 * m[3] and m[3] < 12)]
    out = [t for t in (trim(glass, m) for m in merged) if framed(a, glass, t)]
    return [m for m in out if not any(o != m and inside(m, o) for o in out)]   # no window in a window


def inside(m, o):
    return m[0] >= o[0] and m[1] >= o[1] and m[0] + m[2] <= o[0] + o[2] and m[1] + m[3] <= o[1] + o[3]


def trim(glass, m):
    """Shave edge rows / columns that are mostly not glass (a balcony railing
    under the window, a sill): the light only fills the glass."""
    x0, y0, bw, bh = m
    x1, y1 = x0 + bw, y0 + bh
    while y1 - y0 > 4 and glass[y1 - 1, x0:x1].mean() < 0.7:
        y1 -= 1
    while y1 - y0 > 4 and glass[y0, x0:x1].mean() < 0.7:
        y0 += 1
    while x1 - x0 > 3 and glass[y0:y1, x1 - 1].mean() < 0.7:
        x1 -= 1
    while x1 - x0 > 3 and glass[y0:y1, x0].mean() < 0.7:
        x0 += 1
    return (x0, y0, x1 - x0, y1 - y0)


# A real window (2026-12-11, "some window lights float"): a whole window, not
# one pane of it or a sliver; a lighter frame or wall all round the glass (not
# a dark door, a sign board or a shadow); not the glass of a ground-floor door.
MIN_WINDOW = (9, 12)                        # piece px
FRAME_LIFT = 24                             # the ring round the glass this much lighter (luminance)


def framed(a, glass, m):
    x0, y0, bw, bh = m
    h, w = glass.shape
    if bw < MIN_WINDOW[0] or bh < MIN_WINDOW[1]:
        return False
    if y0 + bh > h - 8:                     # standing on the street: a door
        return False
    if y0 > h - 75 and bh > 1.3 * bw and (bw <= 14 or h - (y0 + bh) < 15):   # narrow or low tall glass on the ground floor: a door
        return False
    inner = glass[y0:y0 + bh, x0:x0 + bw]
    if inner.mean() < 0.7:                  # mostly glass (a railing or a grille is not)
        return False
    ring = band(glass.shape, m, 2)
    alpha = a[:, :, 3] > 0
    if (ring & alpha).sum() < 0.8 * ring.sum():   # at the edge of the piece
        return False
    if glass[band(glass.shape, m, 4)].mean() > 0.2:   # more glass round it: one pane of a bigger window, or a dark patch
        return False
    lum = 0.3 * a[:, :, 0] + 0.59 * a[:, :, 1] + 0.11 * a[:, :, 2]
    return lum[ring].mean() - lum[y0:y0 + bh, x0:x0 + bw][inner].mean() >= FRAME_LIFT


def band(shape, m, d):
    """The ring of pixels up to `d` px round rect `m`."""
    x0, y0, bw, bh = m
    h, w = shape
    ring = np.zeros(shape, bool)
    ring[max(0, y0 - d):min(h, y0 + bh + d), max(0, x0 - d):min(w, x0 + bw + d)] = True
    ring[y0:y0 + bh, x0:x0 + bw] = False
    return ring


def gap_piece(src):
    """One gap (GAPS) from its SpriteCook source: doubled if drawn small
    (GAP_SCALE), its columns cut, hard alpha, the rows trimmed, lowered."""
    name, (x0, x1), sides = GAPS[src]
    raw = Image.open(SRC / (src + ".png")).convert("RGBA")
    for _ in range(GAP_SCALE.get(src, 1) // 2):
        raw = epx(keep_colours(raw))
    img = keep_colours(raw.crop((x0, 0, x1, raw.height)))
    img = img.crop((0,) + bbox(img)[1:2] + (img.width,) + bbox(img)[3:4])   # rows only: the side walls' columns stay
    if name in GAP_LOWER:
        img = lower_gap(img, sides, *GAP_LOWER[name])
    if name in GAP_TALL:
        img = tall_sides(img, sides, GAP_TALL[name])
    return img


def tall_sides(img, sides, height, period=32):
    """The side walls' columns run up to `height`: their top `period` rows
    of brick repeat upwards. The middle gets open sky above."""
    a = np.array(img)
    out = np.zeros((height, a.shape[1], 4), np.uint8)
    out[height - a.shape[0]:] = a
    for x0, x1 in ((0, sides[0]), (sides[1], a.shape[1])):
        col = out[:, x0:x1]
        top = int(np.nonzero((col[:, :, 3] > 0).all(1))[0][0])
        block = col[top + 4:top + 4 + period].copy()          # below the coping
        y = top + 4
        while y > 0:
            y0 = max(y - period, 0)
            col[y0:y] = block[period - (y - y0):]
            y -= period
    return Image.fromarray(out)


def epx(img):
    """Pixel art doubled the EPX / Scale2x way: crisp, with the diagonals
    rounded off instead of stair-stepped blocks."""
    a = np.array(img.convert("RGBA")).astype(np.int64)
    key = (a[:, :, 0] << 24) | (a[:, :, 1] << 16) | (a[:, :, 2] << 8) | a[:, :, 3]
    p = np.pad(key, 1, mode="edge")
    c, up, dn, lf, rt = p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    e0 = np.where((up == lf) & (up != rt) & (lf != dn), up, c)
    e1 = np.where((up == rt) & (up != lf) & (rt != dn), rt, c)
    e2 = np.where((dn == lf) & (dn != rt) & (lf != up), lf, c)
    e3 = np.where((dn == rt) & (dn != lf) & (rt != up), dn, c)
    h, w = key.shape
    out = np.zeros((h * 2, w * 2), np.int64)
    out[0::2, 0::2], out[0::2, 1::2], out[1::2, 0::2], out[1::2, 1::2] = e0, e1, e2, e3
    rgba = np.stack([(out >> 24) & 255, (out >> 16) & 255, (out >> 8) & 255, out & 255], -1).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def lower_gap(img, sides, y0, y1):
    """The steeg's end house without rows y0..y1 (between its side walls):
    what was above moves down, the top opens to the sky."""
    a = np.array(img)
    l, r = sides
    out = a.copy()
    out[:, l:r] = 0
    out[y1:, l:r] = a[y1:, l:r]
    out[y1 - y0:y1, l:r] = a[:y0, l:r]
    return Image.fromarray(out)


def kit_windows(name, img):
    """The lit windows of a shipped piece (what main() writes to WINDOWS),
    minus the sign boards."""
    found = grid_windows(name, img)
    board = SIGNS.get(name)
    if board and name not in WINDOW_GRIDS:
        bx, by, bw, bh = board
        found = [f for f in found if f[0] >= bx + bw or f[0] + f[2] <= bx or f[1] >= by + bh or f[1] + f[3] <= by]
    return found


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    facades = {}
    for src, names in FACADE_SHEETS.items():
        sheet = Image.open(SRC / (src + ".png"))
        for name, piece in cut_facades(sheet, names):
            if name == "_":
                continue
            piece = clean(piece)
            piece.save(OUT / (name + ".png"))
            facades[name] = (piece.size, kit_windows(name, piece))
    strips = {}
    for src, name in STRIPS.items():
        img = clean(Image.open(SRC / (src + ".png")), 64)
        img = img.crop(bbox(img))
        img.save(OUT / (name + ".png"))
        strips[name] = img.size
    mouths = {}
    for src, name in OPENINGS.items():
        img = clean(Image.open(SRC / (src + ".png")), 64)
        img = img.crop(bbox(img))
        img.save(OUT / (name + ".png"))
        facades[name] = (img.size, kit_windows(name, img))
        if "canal" in name:
            mouths[name] = water_mouth(img)
    for src, (name, x0, x1) in ALLEYS.items():
        img = clean(Image.open(SRC / (src + ".png")), 64).crop((x0, 0, x1, 288))
        a = np.array(img)[:, :, 3]
        top = int(np.nonzero(a.any(1))[0][0])
        img = img.crop((0, top, img.width, img.height))
        img.save(OUT / (name + ".png"))
        strips[name] = img.size
    for src, names in TREES.items():
        img = clean(Image.open(SRC / (src + ".png")), 40)
        a = np.array(img)[:, :, 3] > 0
        last = int(np.nonzero(a.any(1))[0][-1])
        cols = a[: last - 6].any(0)         # above the drawn ground line
        spans, x = [], 0
        while x < len(cols):
            if cols[x]:
                s = x
                while x < len(cols) and cols[x]:
                    x += 1
                if x - s > 20:
                    spans.append((s, x))
            x += 1
        assert len(spans) == len(names), (src, spans)
        for (s, e), name in zip(spans, names):
            piece = img.crop((s, 0, e, img.height))
            # The drawn ground line under the trees: cut where the trunk ends.
            al = np.array(piece)[:, :, 3] > 0
            widths = al.sum(1)
            bottom = int(np.nonzero(widths)[0][-1])
            while bottom > 0 and widths[bottom] > (e - s) * 0.6:
                bottom -= 1
            piece = piece.crop((0, 0, piece.width, bottom + 1))
            piece = piece.crop(bbox(piece))
            piece.save(OUT / (name + ".png"))
            strips[name] = piece.size
    for src, name in TEXTURES.items():
        clean(Image.open(SRC / (src + ".png")), 32, hard_alpha=False).save(OUT / (name + ".png"))
    for src, (names, band, glow) in COLUMN_SHEETS.items():
        for name, piece in cut_columns(Image.open(SRC / (src + ".png")), names, band):
            piece = clean(piece, 56)
            piece.save(OUT / (name + ".png"))
            facades[name] = (piece.size, kit_windows(name, piece) if glow else [])
    for src, name in LANDMARKS.items():
        img = clean(Image.open(SRC / (src + ".png")), 64)
        img = img.crop(bbox(img))
        img = ground_trim(img)
        img = img.crop(bbox(img))
        img.save(OUT / (name + ".png"))
        facades[name] = (img.size, kit_windows(name, img))
    for src in GAPS:
        name = GAPS[src][0]
        img = gap_piece(src)
        img.save(OUT / (name + ".png"))
        lit = [w for w in windows(img) if w[1] + w[3] < img.height - 24 and w[2] >= 10]   # not a flower or a crate
        facades[name] = (img.size, lit + GAP_LAMPS.get(name, []))
    src, names = NEON_SHEET
    sheet = clean(Image.open(SRC / (src + ".png")), 32)
    al = np.array(sheet)[:, :, 3] > 0
    boxes = []
    seen = np.zeros_like(al)
    for y in range(al.shape[0]):
        for x in range(al.shape[1]):
            if al[y, x] and not seen[y, x]:
                q = deque([(y, x)])
                seen[y, x] = True
                xs, ys = [], []
                while q:
                    cy, cx = q.popleft()
                    xs.append(cx)
                    ys.append(cy)
                    for ny in range(cy - 2, cy + 3):          # tubes may break: join near pixels
                        for nx in range(cx - 2, cx + 3):
                            if 0 <= ny < al.shape[0] and 0 <= nx < al.shape[1] and al[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True
                                q.append((ny, nx))
                if len(xs) > 30:
                    boxes.append((min(xs), min(ys), max(xs) + 1, max(ys) + 1))
    boxes = [bx for bx in boxes if not any(o != bx and o[0] <= bx[0] and o[1] <= bx[1] and o[2] >= bx[2] and o[3] >= bx[3] for o in boxes)]
    boxes.sort(key=lambda bx: (round(bx[1] / 40), bx[0]))
    assert len(boxes) == len(names), boxes
    for bx, name in zip(boxes, names):
        piece = sheet.crop(bx)
        piece.save(OUT / (name + ".png"))
        strips[name] = piece.size
    src, names = NIGHT_SHEET
    raw = Image.open(SRC / (src + ".png")).convert("RGBA")
    small = clean(raw.resize((raw.width // 2, raw.height // 2), Image.NEAREST), 40)
    al = np.array(small)[:, :, 3] > 0
    cols = al.any(0)
    spans, x = [], 0
    while x < len(cols):
        if cols[x]:
            st = x
            while x < len(cols) and (cols[x] or (x + 1 < len(cols) and cols[x + 1])):
                x += 1
            if x - st > 6:
                spans.append((st, x))
        x += 1
    assert len(spans) == len(names), spans
    for (a0, a1), name in zip(spans, names):
        piece = small.crop((a0, 0, a1, small.height))
        piece = piece.crop(bbox(piece))
        piece.save(OUT / (name + ".png"))
        strips[name] = piece.size
    neons = {}
    for name in facades:
        if name.startswith("wal_") or name.startswith("open_wal"):
            neons[name] = neon_windows(Image.open(OUT / (name + ".png")))
    write_gd(facades, strips, mouths, neons, ROADS)
    for k, (size, win) in facades.items():
        print(f"{k:12s} {size[0]:3d}x{size[1]:3d}  windows {len(win)}")
    for k, size in strips.items():
        print(f"{k:12s} {size[0]:3d}x{size[1]:3d}")


def water_mouth(img):
    """Columns where the side canal's water meets the bottom edge (piece px):
    the run of water around the middle."""
    a = np.array(img.convert("RGBA")).astype(int)
    row = a[-3]
    wet = [row[x, 3] > 0 and row[x, 2] > row[x, 0] + 25 and row[x, 1] > row[x, 0] for x in range(a.shape[1])]
    mid = a.shape[1] // 2
    near = [x for x in range(a.shape[1]) if wet[x]]
    assert near, "no water at the bottom"
    x0 = x1 = min(near, key=lambda x: abs(x - mid))
    while x0 > 0 and (wet[x0 - 1] or (x0 > 1 and wet[x0 - 2])):
        x0 -= 1
    while x1 < a.shape[1] - 1 and (wet[x1 + 1] or (x1 < a.shape[1] - 2 and wet[x1 + 2])):
        x1 += 1
    return (x0, x1 + 1)


def cut_columns(sheet, names, band=None):
    """Pieces separated by empty columns, feet on the sheet's ground line (dropped)."""
    if band:
        sheet = sheet.crop((0, band[0], sheet.width, min(band[1], sheet.height)))
    a = np.array(sheet.convert("RGBA"))[:, :, 3] >= 128
    rows = np.nonzero(a.any(1))[0]
    base = rows[-1]
    for _ in range(8):                      # a drawn ground strip wider than the pieces: drop it
        if a[base].sum() > a[base - 1].sum() * 1.3 or a[base].mean() > 0.97:
            base -= 1
    cols = a[: base - 2].any(0)
    spans, x = [], 0
    while x < len(cols):
        if cols[x]:
            st = x
            while x < len(cols) and (cols[x] or (x + 1 < len(cols) and cols[x + 1])):
                x += 1
            if x - st > 20:
                spans.append((st, x))
        x += 1
    assert len(spans) == len(names), (names, spans)
    out = []
    for (s0, s1), name in zip(spans, names):
        piece = sheet.crop((s0, 0, s1, base + 1))
        out.append((name, piece.crop(bbox(piece))))
    return out


def neon_windows(img):
    """Red-light windows: red curtains framed by red neon tubes (piece px)."""
    a = np.array(img.convert("RGBA")).astype(int)
    r, g, b, al = a[:, :, 0], a[:, :, 1], a[:, :, 2], a[:, :, 3]
    red = (al > 0) & (r > 110) & (g < 55) & (r > g * 2.5) & (r > b * 1.8)
    grown = red.copy()                      # join the tube pieces and curtain of one window
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            grown |= np.roll(np.roll(red, dy, 0), dx, 1)
    red = grown & (al > 0)
    h, w = red.shape
    seen = np.zeros_like(red)
    out = []
    for y in range(h):
        for x in range(w):
            if not red[y, x] or seen[y, x]:
                continue
            q = deque([(y, x)])
            seen[y, x] = True
            xs, ys = [], []
            while q:
                cy, cx = q.popleft()
                xs.append(cx)
                ys.append(cy)
                for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                    if 0 <= ny < h and 0 <= nx < w and red[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
            x0, x1, y0, y1 = min(xs), max(xs) + 1, min(ys), max(ys) + 1
            if 6 <= x1 - x0 <= 70 and 8 <= y1 - y0 <= 70 and len(xs) >= 20:
                out.append((x0, y0, x1 - x0, y1 - y0))
    return out


def ground_trim(img):
    """Drop a drawn ground line under a landmark (a thin dark full-width row)."""
    a = np.array(img.convert("RGBA"))
    last = a[-1]
    op = last[:, 3] > 0
    if op.mean() > 0.6 and np.median(last[op][:, :3].sum(1)) < 200:
        return img.crop((0, 0, img.width, img.height - 1))
    return img


def write_gd(facades, strips, mouths, neons=None, roads=None):
    lines = [
        "class_name CanalKit",
        "## The SpriteCook canal-belt kit (2026-10-28): flat facades, the back",
        "## layers, trees and the openings. Generated by tools/spritecook/canal_kit.py",
        "## (don't edit by hand). 1 texel = 1 art px = half a world px: draw at",
        "## scale 0.5, never stretched. Facade origin: bottom-left on the street line.",
        "",
        'const DIR := "res://assets/sprites/world/canal2/"',
        "",
        "## name -> glass rects (texture px), lit at night.",
        "const WINDOWS := {",
    ]
    for name, (size, win) in facades.items():
        rects = ", ".join(f"Rect2i({x}, {y}, {w}, {h})" for x, y, w, h in win)
        lines.append(f'\t&"{name}": [{rects}],')
    lines += ["}", "", "## Door houses: the empty sign band above the door (texture px).", "const SIGNS := {"]
    for name, (x, y, w, h) in SIGNS.items():
        lines.append(f'\t&"{name}": Rect2i({x}, {y}, {w}, {h}),')
    lines += ["}", "", "## Openings over a side canal: the water's columns at the bottom edge (texture px).", "const MOUTHS := {"]
    for name, (x0, x1) in mouths.items():
        lines.append(f'\t&"{name}": Vector2i({x0}, {x1}),')
    lines += ["}", "", "## Side streets: their road's columns at the bottom edge (texture px) and 1 for asphalt (0: cobbles).", "const ROADS := {"]
    for name, (x0, x1, asphalt) in (roads or {}).items():
        lines.append(f'\t&"{name}": Vector3i({x0}, {x1}, {asphalt}),')
    lines += ["}", "", "## Red-light windows (red curtains, neon frames): lit red at night (texture px).", "const NEON := {"]
    for name, rects in (neons or {}).items():
        lines.append(f'\t&"{name}": [' + ", ".join(f"Rect2i({x}, {y}, {w}, {h})" for x, y, w, h in rects) + "],")
    lines += ["}", "", "## Gable silhouette per facade (neighbours differ).", "const GABLES := {"]
    for name, g in GABLES.items():
        lines.append(f'\t&"{name}": {g},')
    lines += ["}", "", "## Steegjes: where the left side wall ends and the right one starts (texture px);", "## KitLandmark cuts each to the height of the house beside it.", "const GAP_SIDES := {"]
    for _src, (name, _cols, (l, r)) in GAPS.items():
        lines.append(f'\t&"{name}": Vector2i({l}, {r}),')
    lines += ["}", "", "## Texture sizes (art px).", "const SIZES := {"]
    for name, (size, _win) in facades.items():
        lines.append(f'\t&"{name}": Vector2i({size[0]}, {size[1]}),')
    for name, size in strips.items():
        lines.append(f'\t&"{name}": Vector2i({size[0]}, {size[1]}),')
    lines += ["}", ""]
    GD.write_text("\n".join(lines))


if __name__ == "__main__":
    main()
