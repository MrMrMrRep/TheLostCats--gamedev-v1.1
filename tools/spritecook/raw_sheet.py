#!/usr/bin/env python3
"""Turns SpriteCook's raw house renders (2026-12-10, the varied heights) into
kit sheets that tools/spritecook/canal_kit.py cuts like the others.

    python3 -I tools/spritecook/raw_sheet.py [RAW_DIR]

RAW_DIR (default tools/spritecook/heights_src) holds the raw 1024 px renders
named as in SHEETS (asset ids in spritecook-assets.json, "heights_*"). The
raw renders are finer than SpriteCook's pixel output and the houses in them
touch, so per sheet: the white background is flooded away from the edges,
the houses are split at the measured seams (each snapped to the strongest
colour edge nearby), scaled by SCALE (one scale for all, so storeys and
windows match the older kit) and laid out on a transparent sheet with a gap
and a ground line under each house: tools/spritecook/canal_kit_src/<sheet>.png.
A pixel along a cut that a gap in its row separates from the house (the
neighbour's outline) goes (edge_slivers), and so do loose islands.
"""
import pathlib
import sys
from collections import deque

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "tools/spritecook/canal_kit_src"
NAVY = (0x1e, 0x24, 0x33, 255)
SCALE = 0.42                                # raw px -> art px: a window ~15x29, like the older kit
GAP = 6
# Art px to cut off a piece's (left, right) edge: slivers of the neighbour
# that touch the house, measured by eye. sheet -> {piece index: (l, r)}.
TRIM = {"ctr_a": {1: (0, 5), 2: (0, 9), 3: (7, 0)}}

# sheet: (raw file, input scale to raw px, seams in raw px). The houses'
# names are in canal_kit.py (FACADE_SHEETS), left to right.
SHEETS = {
    "hc_a": ("can1a.png", 1, [260, 410, 588, 765]),
    "hc_b": ("can1b.png", 1, [290, 460, 627, 803]),
    "hc_c": ("can2b.png", 1, [262, 440, 765]),
    "ctr_a": ("ctr1b.png", 1, [272, 442, 617, 792]),
    "trd_a": ("trd1a.png", 1, [257, 513, 765]),
    "trd_b": ("trd1b.png", 1, [258, 512, 762]),
    "flt_h": ("flt1b.png", 1, [263, 513, 766]),
    "hot_h_a": ("hot1a.png", 1, [262, 512, 767]),
    "hot_h_b": ("hot1b.png", 1, [262, 512, 765]),
    "wal_h_a": ("wal1a.png", 1, [256, 512, 764]),
    "wal_h_b": ("wal_t1.png", 2, [262, 515, 766]),
    "ot_h_a": ("ot1a.png", 2, [263, 512, 765]),
    "ot_h_b": ("ot1b.png", 2, [262, 512, 766]),
}


def opaque(img):
    """Mask of the houses: alpha, or (raw renders on white) everything the
    near-white flood from the edges doesn't reach."""
    rgba = np.array(img.convert("RGBA")).astype(int)
    if (rgba[:, :, 3] < 128).mean() > 0.05:
        return rgba, rgba[:, :, 3] >= 128
    rgb = rgba[:, :, :3]
    white = (rgb.min(2) > 222) & ((rgb.max(2) - rgb.min(2)) < 20)
    h, w = white.shape
    bg = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if white[y, x]:
                bg[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if white[y, x] and not bg[y, x]:
                bg[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for ny, nx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= ny < h and 0 <= nx < w and white[ny, nx] and not bg[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))
    # The light fringe the render left around the silhouette.
    fringe = (rgb.min(2) > 200) & ~bg
    near = np.zeros_like(bg)
    near[1:] |= bg[:-1]
    near[:-1] |= bg[1:]
    near[:, 1:] |= bg[:, :-1]
    near[:, :-1] |= bg[:, 1:]
    bg |= fringe & near
    rgba[:, :, 3] = np.where(bg, 0, 255)
    return rgba, ~bg


def base_row(mask):
    """The street line: the row most columns end on."""
    cols = [np.nonzero(mask[:, x])[0] for x in range(mask.shape[1])]
    ends = [c[-1] for c in cols if len(c) > 50]
    return int(np.median(ends))


def snap(rgba, mask, x, top, base, reach=12):
    """The seam near x: the column with the strongest colour step."""
    rows = slice(top + (base - top) // 3, base - 20)
    a = rgba[rows, :, :3].astype(float)
    best, bx = -1.0, x
    for c in range(max(1, x - reach), min(rgba.shape[1] - 1, x + reach)):
        d = np.abs(a[:, c] - a[:, c - 1]).sum(1).mean()
        if not mask[rows, c].any() or not mask[rows, c - 1].any():
            d += 1000.0                     # an empty column is the best seam
        if d > best:
            best, bx = d, c
    return bx


def islands_off(piece, keep=0.04):
    """Bits standing apart from the house (a sliver of the neighbour, a stray
    pixel of the gap): transparent. Islands of at least `keep` of the house stay."""
    a = np.array(piece)
    solid = a[:, :, 3] >= 128
    h, w = solid.shape
    label = np.zeros((h, w), int)
    sizes = [0]
    for y in range(h):
        for x in range(w):
            if solid[y, x] and not label[y, x]:
                n = len(sizes)
                label[y, x] = n
                q = deque([(y, x)])
                count = 0
                while q:
                    cy, cx = q.popleft()
                    count += 1
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not label[ny, nx]:
                            label[ny, nx] = n
                            q.append((ny, nx))
                sizes.append(count)
    big = max(sizes)
    for n, size in enumerate(sizes):
        if n and size < big * keep:
            a[label == n, 3] = 0
    return Image.fromarray(a, "RGBA")


def edge_slivers(piece, inset=6):
    """A column or two of the neighbour's outline along the cut (often running
    up past the roof): a pixel within `inset` px of either edge that a
    transparent pixel in the same row separates from the house goes."""
    a = np.array(piece)
    solid = a[:, :, 3] >= 128
    h, w = solid.shape
    if w <= inset * 3:
        return piece
    for y in range(h):
        for x in range(inset):
            if solid[y, x] and not solid[y, x + 1: inset + 1].all():
                a[y, x, 3] = 0
        for x in range(w - inset, w):
            if solid[y, x] and not solid[y, w - inset - 1: x].all():
                a[y, x, 3] = 0
    return Image.fromarray(a, "RGBA")


def main():
    raw = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "tools/spritecook/heights_src"
    for sheet, (name, up, seams) in SHEETS.items():
        img = Image.open(raw / name)
        if up != 1:
            img = img.convert("RGBA").resize((img.width * up, img.height * up), Image.NEAREST)
        rgba, mask = opaque(img)
        base = base_row(mask)
        top = int(np.nonzero(mask[: base + 1].any(1))[0][0])
        cut = [0] + [snap(rgba, mask, s, top, base) for s in seams] + [mask.shape[1]]
        pieces = []
        for x0, x1 in zip(cut, cut[1:]):
            m = mask[: base + 1, x0:x1]
            cols = np.nonzero(m[top + (base - top) // 2:].any(0))[0]
            x0, x1 = x0 + int(cols[0]), x0 + int(cols[-1]) + 1
            # A pale strip of the gap the render left between two houses: off.
            body = slice(top + (base - top) // 3, base - 20)
            lum = rgba[body, :, :3].astype(float) @ np.array([0.3, 0.59, 0.11])
            fill = mask[body].mean(0)

            def pale(c):
                return lum[:, c].mean() > 160 or fill[c] < 0.9

            for _ in range(14):
                if pale(x0):
                    x0 += 1
                elif pale(x1 - 1):
                    x1 -= 1
                else:
                    break
            # Only the widest run of columns (a short break is a pale trim
            # inside the house): a sliver of the neighbour goes.
            filled = mask[body, x0:x1].mean(0) > 0.5
            runs, c = [], 0
            while c < len(filled):
                if filled[c]:
                    s = c
                    while c < len(filled) and filled[c]:
                        c += 1
                    if runs and s - runs[-1][1] <= 4:
                        runs[-1] = (runs[-1][0], c)
                    else:
                        runs.append((s, c))
                c += 1
            s, e = max(runs, key=lambda r: r[1] - r[0])
            x0, x1 = x0 + s, x0 + e
            m = mask[: base + 1, x0:x1]
            mid = m[:, m.shape[1] // 5: m.shape[1] * 4 // 5]   # not a sliver of a taller neighbour
            t = int(np.nonzero(mid.any(1))[0][0])
            part = rgba[t: base + 1, x0:x1].copy()
            part[:, :, 3] = np.where(mask[t: base + 1, x0:x1], 255, 0)
            piece = Image.fromarray(part.astype(np.uint8), "RGBA")
            size = (max(1, round(piece.width * SCALE)), max(1, round(piece.height * SCALE)))
            piece = piece.resize(size, Image.BOX)
            left, right = TRIM.get(sheet, {}).get(len(pieces), (0, 0))
            piece = piece.crop((left, 0, piece.width - right, piece.height))
            pieces.append(islands_off(edge_slivers(piece)))
        w = sum(p.width for p in pieces) + GAP * (len(pieces) + 1)
        h = max(p.height for p in pieces) + 4
        out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        x = GAP
        for p in pieces:
            out.alpha_composite(p, (x, h - 2 - p.height))
            for gx in range(x, x + p.width):      # the ground line canal_kit.py drops
                out.putpixel((gx, h - 2), NAVY)
            x += p.width + GAP
        out.save(OUT / (sheet + ".png"))
        print(sheet, out.size, [p.size for p in pieces])


if __name__ == "__main__":
    main()
