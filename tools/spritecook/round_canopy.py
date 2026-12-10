"""Round off tree canopies cut by a piece's straight left/right edge.

    python3 -I tools/spritecook/round_canopy.py <in.png> <out.png>

SpriteCook drew the park pieces (park_fence, park_gate, park_pond) with
trees running off their sides, so the joints showed trees cut by a straight
line. This bites round leaf clumps out of those edges (above the fence: the
top 66 % of the piece), gives the new edge a darker rim and drops the leftover
islands. Run it on assets/sprites/world/canal2/park_*.png after
tools/spritecook/canal_kit.py (which writes them uncut from park_a.png).
"""
import sys, random
import numpy as np
from PIL import Image

def fix(path, out, canopy_frac=0.66, depth=30, seed=3):
    rnd = random.Random(seed)
    a = np.array(Image.open(path).convert("RGBA")).astype(np.int32)
    h, w = a.shape[:2]
    lim = int(h * canopy_frac)
    op = a[:, :, 3] >= 128
    for side in (0, 1):
        col = 0 if side == 0 else w - 1
        y = 0
        while y < lim:
            if not op[y, col]:
                y += 1
                continue
            y0 = y
            while y < lim and op[y, col]:
                y += 1
            y1 = y                              # run [y0, y1)
            if y1 - y0 < 6:
                continue
            r = (y1 - y0) / 2.0
            yc = y0 + r
            D = min(depth, r * 0.9)
            bottom_open = y1 >= lim             # the run goes on into the trunks: keep its foot
            jit = 0
            P = 20.0                            # leaf clumps: round bumps down the edge
            for yy in range(y0, y1):
                t = (yy + 0.5 - yc) / r
                if bottom_open and t > 0:
                    t = 0.0
                top = D * (1 - np.sqrt(max(0.0, 1 - t * t)))
                u = ((yy - y0) % P) / (P / 2) - 1.0
                bump = 7.0 * (1 - np.sqrt(max(0.0, 1 - u * u)))
                fade = min(1.0, (lim - yy) / 12.0) if bottom_open else 1.0
                d = top + (5.0 + bump) * fade + 1.0
                if yy % 4 == 0:
                    jit = rnd.choice((0, 0, 1, 1, 2))
                d = int(round(d + jit))
                for k in range(d):
                    x = k if side == 0 else w - 1 - k
                    a[yy, x, 3] = 0
                # a darker rim on the new edge
                for k in range(d, d + 2):
                    x = k if side == 0 else w - 1 - k
                    if 0 <= x < w and a[yy, x, 3] >= 128:
                        f = 0.62 if k == d else 0.82
                        a[yy, x, :3] = (a[yy, x, :3] * f).astype(np.int32)
    # drop the little islands the rounding left
    from collections import deque
    op = a[:, :, 3] >= 128
    seen = np.zeros_like(op)
    for y0 in range(h):
        for x0 in range(w):
            if op[y0, x0] and not seen[y0, x0]:
                q = deque([(y0, x0)]); seen[y0, x0] = True; comp = []
                while q:
                    cy, cx = q.popleft(); comp.append((cy, cx))
                    for ny in (cy - 1, cy, cy + 1):
                        for nx in (cx - 1, cx, cx + 1):
                            if 0 <= ny < h and 0 <= nx < w and op[ny, nx] and not seen[ny, nx]:
                                seen[ny, nx] = True; q.append((ny, nx))
                if len(comp) < 150:
                    for cy, cx in comp:
                        a[cy, cx, 3] = 0
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").save(out)

if __name__ == "__main__":
    fix(sys.argv[1], sys.argv[2])
