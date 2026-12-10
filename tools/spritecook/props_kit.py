#!/usr/bin/env python3
"""Cuts the SpriteCook street props (2026-12-10) into game sprites.

    python3 -I tools/spritecook/props_kit.py

Reads tools/spritecook/props_src/ (asset ids in spritecook-assets.json,
"props_*"), writes assets/sprites/world/props/<name>.png and the table
scripts/world/prop_kit.gd (PropKit). Per sheet: the drawn ground lines go,
the objects are found by their alpha (parts that overlap in x are one
object), read row by row, left to right, and scaled so the sheet's
reference object has its real size in art px (1 art px = half a world px,
like the facades). Then the colours are merged, alpha made hard, pure black
becomes the palette's navy.
"""
import pathlib
from collections import deque

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SRC = ROOT / "tools/spritecook/props_src"
OUT = ROOT / "assets/sprites/world/props"
GD = ROOT / "scripts/world/prop_kit.gd"
NAVY = (0x1e, 0x24, 0x33)

# sheet: (names row by row, left to right ("" = not used, "+" = part of the
# one before: a bench of the beer table), reference index,
# "h" or "w", its size in art px[, {name: height in art px} for the ones
# drawn out of scale]). A door is 76 art px high.
SHEETS = {
    "street_a": (["kiosk", "vend_red", "vend_blue", "ad_column", "flower_cart", "fries_cart"], 0, "h", 92),
    "terrace_a": (["parasol_red", "parasol_green", "heater", "menu_board", "olive",
                   "parasol_red2", "heater2", "menu_board2", "beer_table", "+", "+", "olive2"], 0, "h", 84),
    "patrons_a": (["p_wine", "p_beer", "p_coffee", "p_laugh", "p_paper", "p_tourist"], 1, "h", 34),
    "ads_a": (["ad_cola", "ad_stroop", "ad_live", "ad_casino", "ad_friet", "ad_hotel"], 0, "w", 62),
    # the second round (2026-12-10): more variety, so no two the same stand side by side
    "street_b": (["icecream_cart", "stroop_cart", "herring_stand", "paper_rack", "mailbox", "bench"], 2, "h", 90,
                 {"icecream_cart": 96, "stroop_cart": 84, "paper_rack": 44, "mailbox": 48, "bench": 32}),
    "street_c": (["tulip_box", "bottle_bank", "food_truck", "flower_stand", "atm", "planter_tree"], 4, "h", 74,
                 {"tulip_box": 44, "bottle_bank": 56, "food_truck": 92, "flower_stand": 80, "planter_tree": 78}),
    "terrace_b": (["parasol_navy", "parasol_cream", "bar_table", "+", "hedge", "easel",
                   "", "parasol_yellow", "bar_table2", "hedge2", "easel2"], 0, "h", 84),
    "patrons_b": (["q_wine", "q_cap", "q_laptop", "q_pastry", "q_phone", "q_rain"], 0, "h", 44),
}


def longest_run(row):
    best = c = 0
    for v in row:
        c = c + 1 if v else 0
        best = max(best, c)
    return best


def objects(mask, merge=True):
    """Bounding boxes of the objects, row by row, left to right."""
    m = mask.copy()
    cols = np.nonzero(m.any(0))[0]
    ext = cols[-1] - cols[0] + 1
    for y in range(m.shape[0]):
        if longest_run(m[y]) > 0.5 * ext:
            m[y] = False                        # a drawn ground line
    h, w = m.shape
    seen = np.zeros_like(m)
    boxes = []
    for y in range(h):
        for x in range(w):
            if m[y, x] and not seen[y, x]:
                seen[y, x] = True
                q = deque([(y, x)])
                xs, ys = [x], [y]
                while q:
                    cy, cx = q.popleft()
                    for ny in range(cy - 1, cy + 2):
                        for nx in range(cx - 1, cx + 2):
                            if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True
                                q.append((ny, nx))
                                xs.append(nx)
                                ys.append(ny)
                if len(xs) > 12:
                    boxes.append([min(xs), min(ys), max(xs) + 1, max(ys) + 1])
    merged = merge
    while merged:                               # a parasol over its table, a head over its body
        merged = False
        for i in range(len(boxes)):
            for j in range(i + 1, len(boxes)):
                a, b = boxes[i], boxes[j]
                ov = min(a[2], b[2]) - max(a[0], b[0])
                if ov > 0.25 * min(a[2] - a[0], b[2] - b[0]) and a[1] < b[3] + 12 and b[1] < a[3] + 12:
                    boxes[i] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
                    del boxes[j]
                    merged = True
                    break
            if merged:
                break
    rows = sorted({round(b[3] / 40) for b in boxes})
    return sorted(boxes, key=lambda b: (rows.index(round(b[3] / 40)), b[0])), m


def clean(img, colours=40):
    a = np.array(img.convert("RGBA"))
    alpha = np.where(a[:, :, 3] >= 128, 255, 0).astype(np.uint8)
    q = Image.fromarray(a[:, :, :3], "RGB").quantize(colors=colours, method=Image.Quantize.MEDIANCUT,
                                                       dither=Image.Dither.NONE).convert("RGB")
    out = np.array(q)
    dark = (out[:, :, 0] < 20) & (out[:, :, 1] < 20) & (out[:, :, 2] < 28)
    out[dark] = NAVY
    return Image.fromarray(np.dstack([out, alpha]), "RGBA")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    sizes = {}
    for sheet, spec in SHEETS.items():
        names, ref, axis, size = spec[:4]
        heights = spec[4] if len(spec) > 4 else {}  # art px high: SpriteCook drew these out of scale
        img = Image.open(SRC / (sheet + ".png")).convert("RGBA")
        mask = np.array(img)[:, :, 3] >= 128
        boxes, kept = objects(mask, sheet != "ads_a")   # the boards hang close above each other
        assert len(boxes) == len(names), (sheet, boxes)
        for i in range(len(names) - 1, 0, -1):
            if names[i] == "+":
                a, b = boxes[i - 1], boxes[i]
                boxes[i - 1] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]
                del boxes[i]
        names = [n for n in names if n != "+"]
        rb = boxes[ref]
        scale = size / ((rb[3] - rb[1]) if axis == "h" else (rb[2] - rb[0]))
        a = np.array(img)
        a[:, :, 3] = np.where(kept, a[:, :, 3], 0)
        src = Image.fromarray(a, "RGBA")
        for b, name in zip(boxes, names):
            if not name:
                continue
            piece = src.crop(tuple(b))
            sc = heights[name] / piece.height if name in heights else scale
            piece = piece.resize((max(1, round(piece.width * sc)), max(1, round(piece.height * sc))), Image.BOX)
            piece = clean(piece)
            bb = piece.getchannel("A").getbbox()
            piece = piece.crop(bb)
            piece.save(OUT / (name + ".png"))
            sizes[name] = piece.size
            print(f"{name:14s} {piece.size[0]:3d}x{piece.size[1]:3d}")
    lines = ["class_name PropKit",
             "## The SpriteCook street props (2026-12-10): kiosks, vending machines, terraces,",
             "## their patrons, the adverts. Generated by tools/spritecook/props_kit.py (don't",
             "## edit by hand). 1 texel = 1 art px = half a world px: draw at scale 0.5.",
             "## Origin of a prop: bottom-left on the ground.",
             "",
             'const DIR := "res://assets/sprites/world/props/"',
             "",
             "## Texture sizes (art px).",
             "const SIZES := {"]
    for k, (w, h) in sizes.items():
        lines.append(f"\t&\"{k}\": Vector2i({w}, {h}),")
    lines += ["}", "", "static var _tex := {}", "", "",
              "static func texture(name: StringName) -> Texture2D:",
              "\tif not _tex.has(name):",
              "\t\t_tex[name] = load(DIR + String(name) + \".png\")",
              "\treturn _tex[name]", ""]
    GD.write_text("\n".join(lines))


if __name__ == "__main__":
    main()
