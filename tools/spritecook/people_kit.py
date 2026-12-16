#!/usr/bin/env python3
"""Cuts the SpriteCook passers-by (2026-12-10) into game sprites.

    python3 -I tools/spritecook/people_kit.py

Reads tools/spritecook/people_src/ (asset ids in spritecook-assets.json,
"people_*"):
  walk_<name>.png   an 8-frame walk to the right (square frames in a row)
  cyclists_*.png    four riders to the right on one sheet
and writes assets/sprites/world/people/walk_<name>.png (8 frames in a row,
all the same size, feet on the bottom row), bike_<name>.png, plus the table
scripts/world/people_kit.gd (PeopleKit). Everything is scaled to band size:
an adult ~54 art px high (1 art px = half a world px, like Joep), a rider on
a bike ~64. Colours merged (one palette per walk, so frames don't flicker),
alpha made hard, pure black becomes the palette's navy.
"""
import pathlib
from collections import deque

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SRC = ROOT / "tools/spritecook/people_src"
OUT = ROOT / "assets/sprites/world/people"
GD = ROOT / "scripts/world/people_kit.gd"
NAVY = (0x1e, 0x24, 0x33)
FRAMES = 8

# walker: height in art px (feet to the top of the head / hat)
WALKERS = {"beard": 55, "coat_bag": 54, "old": 52, "rain": 50, "suit": 56, "teen": 55, "tote": 54, "tourist": 52,
           "beanie": 54, "trench": 55, "satchel": 55}
# cyclist sheets, left to right: names; the whole rider + bike is this high
CYCLISTS = {
    "cyclists_a": (["grey", "flowers", "courier", "headscarf"], 64),
    "cyclists_b": (["beard", "blue", "courier2", "hijab"], 64),
}


def clean(img, colours=28):
    a = np.array(img.convert("RGBA"))
    alpha = np.where(a[:, :, 3] >= 128, 255, 0).astype(np.uint8)
    out = a[:, :, :3].copy()
    if colours:                                 # 0: keep the colours (a few skin pixels would merge into the coat)
        q = Image.fromarray(out, "RGB").quantize(colors=colours, method=Image.Quantize.MEDIANCUT,
                                                 dither=Image.Dither.NONE).convert("RGB")
        out = np.array(q)
    dark = (out[:, :, 0] < 20) & (out[:, :, 1] < 20) & (out[:, :, 2] < 28)
    out[dark] = NAVY
    out[alpha == 0] = 0
    return Image.fromarray(np.dstack([out, alpha]), "RGBA")


def shrink(img, sc):
    """Box-filtered on premultiplied colour, so the edges don't go dark."""
    a = np.array(img.convert("RGBA")).astype(np.float32) / 255.0
    a[:, :, :3] *= a[:, :, 3:4]
    w, h = max(1, round(img.width * sc)), max(1, round(img.height * sc))
    ch = [np.array(Image.fromarray(np.ascontiguousarray(a[:, :, i])).resize((w, h), Image.BOX)) for i in range(4)]
    out = np.dstack(ch)
    rgb = np.where(out[:, :, 3:4] > 1e-4, out[:, :, :3] / np.maximum(out[:, :, 3:4], 1e-4), 0.0)
    out = np.dstack([np.clip(rgb, 0, 1), out[:, :, 3]])
    return Image.fromarray((out * 255).round().astype(np.uint8), "RGBA")


def walker(name, height):
    img = Image.open(SRC / f"walk_{name}.png").convert("RGBA")
    f = img.height
    frames = [img.crop((i * f, 0, (i + 1) * f, f)) for i in range(FRAMES)]
    al = np.array(img)[:, :, 3] >= 128
    ys = np.nonzero(al.any(1))[0]
    xs = np.nonzero(np.vstack([np.array(fr)[:, :, 3] >= 128 for fr in frames]).reshape(FRAMES, f, f).any(0).any(0))[0]
    box = (xs[0], ys[0], xs[-1] + 1, ys[-1] + 1)          # the same crop for every frame: no wobble
    sc = height / (box[3] - box[1])
    small = [shrink(fr.crop(box), sc) for fr in frames]
    w, h = small[0].size
    strip = Image.new("RGBA", (w * FRAMES, h))
    for i, s in enumerate(small):
        strip.paste(s, (i * w, 0))
    strip = clean(strip)
    strip.save(OUT / f"walk_{name}.png")
    return w, h


def longest_run(row):
    best = c = 0
    for v in row:
        c = c + 1 if v else 0
        best = max(best, c)
    return best


def riders(mask):
    """x ranges of the riders: columns with something in them, split at gaps."""
    cols = mask.any(0)
    out, x = [], 0
    while x < len(cols):
        if cols[x]:
            x0 = x
            while x < len(cols) and cols[x]:
                x += 1
            if x - x0 > 12:
                out.append((x0, x))
        x += 1
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    walk = {n: walker(n, h) for n, h in WALKERS.items()}
    bikes = {}
    for sheet, (names, height) in CYCLISTS.items():
        img = Image.open(SRC / f"{sheet}.png").convert("RGBA")
        a = np.array(img)
        m = a[:, :, 3] >= 128
        ext = np.nonzero(m.any(0))[0]
        for y in range(m.shape[0]):
            if longest_run(m[y]) > 0.5 * (ext[-1] - ext[0]):
                m[y] = False                    # the drawn ground line
        a[:, :, 3] = np.where(m, a[:, :, 3], 0)
        img = Image.fromarray(a, "RGBA")
        spans = riders(m)
        assert len(spans) == len(names), (sheet, spans)
        for (x0, x1), name in zip(spans, names):
            ys = np.nonzero(m[:, x0:x1].any(1))[0]
            piece = img.crop((x0, ys[0], x1, ys[-1] + 1))
            piece = clean(shrink(piece, height / piece.height), 0)
            piece.save(OUT / f"bike_{name}.png")
            bikes[name] = piece.size
    lines = [
        "class_name PeopleKit",
        "## Generated by tools/spritecook/people_kit.py: the passers-by (SpriteCook).",
        "## WALKERS: name -> [texture, frame size]; 8 frames in a row, walking right,",
        "## feet on the bottom row. CYCLISTS: name -> texture, riding right, wheels",
        "## on the bottom row. In art px (draw at 0.5 for world px).",
        "",
        "const FRAMES := %d" % FRAMES,
        "const WALKERS := {",
    ]
    for n, (w, h) in walk.items():
        lines.append('\t"%s": [preload("res://assets/sprites/world/people/walk_%s.png"), Vector2i(%d, %d)],' % (n, n, w, h))
    lines += ["}", "const CYCLISTS := {"]
    for n in bikes:
        lines.append('\t"%s": preload("res://assets/sprites/world/people/bike_%s.png"),' % (n, n))
    lines += ["}", ""]
    GD.write_text("\n".join(lines))
    print("walkers", walk)
    print("cyclists", bikes)


if __name__ == "__main__":
    main()
