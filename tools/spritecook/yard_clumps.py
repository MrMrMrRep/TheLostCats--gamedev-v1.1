"""Turn the backyard tree strips into free-standing clumps of trees.

    python3 -I tools/spritecook/yard_clumps.py

assets/sprites/world/canal2/yard_a.png and yard_b.png are seamless strips
(SpriteCook): opaque from edge to edge, with a flat dark band along the
bottom. CanalBackdrop draws the yards as clumps with gaps between them, so
the strips' straight ends and flat bottom showed as hard rectangles, floating
over the hazy back row wherever the street opens up (the Waag's square, the
park). This writes yard_a_clump.png and yard_b_clump.png next to them:
- both ends rounded off like the side of a tree crown (leaf bumps, darker rim),
- the underside cut into crown bottoms (scallops) instead of a flat line,
- trunks under some crowns, TRUNK art px down to the ground, so in an opening
  the trees stand on the square. CanalBackdrop.YARD_TRUNKS draws the clumps
  that much lower, so the crowns stay where the strip's were.
Colours: the trunks use the palette (docs/art-style.md section 3), lit from
the left.
"""
import os
import random
import numpy as np
from PIL import Image

DIR = "assets/sprites/world/canal2/"
TRUNK = 112                                  # art px of trunk below the strip (56 world px)
END_R = 58                                   # art px: how deep the rounded ends bite in
BARK = (0x4a, 0x34, 0x34)                    # W0
BARK_LIT = (0x7a, 0x5a, 0x4a)                # W1
BARK_DARK = (0x1d, 0x28, 0x38)               # T0


def rim(a, y, x, k):
    """Darken the pixel next to a new edge (k = 0: the edge itself)."""
    if 0 <= y < a.shape[0] and 0 <= x < a.shape[1] and a[y, x, 3] >= 128:
        f = 0.62 if k == 0 else 0.82
        a[y, x, :3] = (a[y, x, :3] * f).astype(np.int32)


def clump(name, seed):
    rnd = random.Random(seed)
    src = np.array(Image.open(DIR + name + ".png").convert("RGBA")).astype(np.int32)
    h, w = src.shape[:2]
    a = np.zeros((h + TRUNK, w, 4), np.int32)
    a[:h] = src
    op = src[:, :, 3] >= 128

    # The underside: crown bottoms (scallops) instead of the flat dark band.
    bottom = np.full(w, h, np.int32)         # first cut-away row per column
    x = 0
    lows = []                                # the lowest point of each crown (trunks go there)
    while x < w:
        p = rnd.randint(26, 44)
        depth = rnd.randint(10, 18)
        for i in range(p):
            if x + i >= w:
                break
            u = (i + 0.5) / p * 2.0 - 1.0
            cut = 3 + depth * (1.0 - np.sqrt(max(0.0, 1.0 - u * u)))
            bottom[x + i] = h - int(round(cut + rnd.choice((0, 0, 0, 1))))
        lows.append(x + p // 2)
        x += p
    for x in range(w):
        a[bottom[x]:h, x, 3] = 0
        for k in range(2):
            rim(a, bottom[x] - 1 - k, x, k)

    # The two ends: the side of a tree crown, round with leaf bumps.
    for side in (0, 1):
        cols = range(0, END_R + 14) if side == 0 else range(w - END_R - 14, w)
        rows = np.nonzero(op[:, list(cols)].any(axis=1))[0]
        if rows.size == 0:
            continue
        y0 = int(rows.min())                  # the highest leaves near this end: round from there
        y1 = h
        ry = (y1 - y0) / 2.0
        yc = y0 + ry
        P = 18.0
        jit = 0
        for y in range(y0, y1):
            t = (y + 0.5 - yc) / ry
            d = END_R * (1.0 - np.sqrt(max(0.0, 1.0 - t * t)))
            u = ((y - y0) % P) / (P / 2) - 1.0
            d += 6.0 * (1.0 - np.sqrt(max(0.0, 1.0 - u * u))) + 3.0
            if y % 4 == 0:
                jit = rnd.choice((0, 0, 1, 1, 2))
            d = int(round(d + jit))
            for k in range(d):
                xx = k if side == 0 else w - 1 - k
                a[y, xx, 3] = 0
            for k in range(2):
                rim(a, y, d + k if side == 0 else w - 1 - d - k, k)

    # Trunks under some crowns, clear of the rounded ends: a stout bole with
    # a root flare, forking into two limbs that vanish into the leaves.
    def bark(y, xx, c):
        if 0 <= y < a.shape[0] and 0 <= xx < w:
            if y < h and a[y, xx, 3] >= 128 and y < bottom[xx]:
                return                        # behind the leaves
            a[y, xx, :3] = c
            a[y, xx, 3] = 255

    picks = []                                # three trees: under the crowns nearest 1/4, 1/2, 3/4 across
    for f in (0.24, 0.5, 0.76):
        lx = min(lows, key=lambda v: abs(v - (f * w + rnd.randint(-12, 12))))
        if lx not in picks:
            picks.append(lx)
    for lx in picks:
        tw = rnd.choice((9, 10, 11))
        top = int(bottom[lx]) - 4             # starts up inside the crown
        fork = top + rnd.randint(16, 24)      # where the limbs part
        H = h + TRUNK
        for y in range(fork, H):
            flare = max(0, 6 - (H - 1 - y)) // 2   # the roots spread at the foot
            x0 = lx - tw // 2 - flare
            x1 = lx + (tw - tw // 2) + flare
            for xx in range(x0, x1):
                i = xx - x0
                c = BARK_LIT if i < 2 else BARK_DARK if i >= x1 - x0 - 2 else BARK
                bark(y, xx, c)
        for dirn in (-1, 1):                  # two limbs up into the crown
            for k in range(fork - top + 1):
                y = fork - k
                cx = lx + dirn * (k * 2 // 3) + (0 if dirn < 0 else 1)
                for i in range(-2, 3):
                    c = BARK_LIT if i == -2 else BARK_DARK if i == 2 else BARK
                    bark(y, cx + i, c)

    # Drop specks the cutting left.
    from collections import deque
    op2 = a[:, :, 3] >= 128
    seen = np.zeros_like(op2)
    H = a.shape[0]
    for sy in range(H):
        for sx in range(w):
            if op2[sy, sx] and not seen[sy, sx]:
                q = deque([(sy, sx)])
                seen[sy, sx] = True
                comp = []
                while q:
                    cy, cx = q.popleft()
                    comp.append((cy, cx))
                    for ny in (cy - 1, cy, cy + 1):
                        for nx in (cx - 1, cx, cx + 1):
                            if 0 <= ny < H and 0 <= nx < w and op2[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True
                                q.append((ny, nx))
                if len(comp) < 60:
                    for cy, cx in comp:
                        a[cy, cx, 3] = 0
    out = DIR + name + "_clump.png"
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(out)
    print("wrote", out, a.shape[1], "x", a.shape[0])


if __name__ == "__main__":
    clump("yard_a", 11)
    clump("yard_b", 12)
