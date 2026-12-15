"""Cut the canal's floating plants from the SpriteCook renders.

    python3 -I tools/spritecook/water_plants.py

water_plants_src/ holds four tiny SpriteCook renders (pixel art, transparent
background, already at art-pixel size): lily pads with a flower, a duckweed
mat, drifting leaves and a feather, a clump of cattail reeds. This script:
- hardens the alpha (SpriteCook leaves a few half-transparent pixels),
- trims fully transparent rows and columns,
- turns pure black into the palette's navy (docs/art-style.md: no pure black),
- writes them to assets/sprites/world/scenery/ as water_lily.png,
  water_duckweed.png, water_leaves.png and water_reeds.png, the art
  WorldWaterPlants (scripts/world/water_plants.gd) draws along the canal and
  the ditches.

The colours are kept as drawn: the world's palette filter snaps them to the
32 colours at runtime, like the other SpriteCook scenery. Set PREVIEW=<dir>
to also write a magnified preview of the four on a canal-blue backdrop there.
"""
import hashlib
import os
import numpy as np
from PIL import Image

SRC = "tools/spritecook/water_plants_src/"
OUT = "assets/sprites/world/scenery/"
NAVY = (0x1d, 0x28, 0x38)                    # WorldPalette.T0
PACKS = [("lily.png", "water_lily.png"), ("duckweed.png", "water_duckweed.png"),
         ("leaves.png", "water_leaves.png"), ("reeds.png", "water_reeds.png")]


def cut(name):
    a = np.array(Image.open(SRC + name).convert("RGBA"))
    a[:, :, 3] = np.where(a[:, :, 3] >= 128, 255, 0)     # hard alpha
    opaque = a[:, :, 3] > 0
    a[opaque & (a[:, :, :3].sum(axis=2) == 0), :3] = NAVY  # no pure black
    ys, xs = np.nonzero(opaque)
    if xs.size == 0:
        raise SystemExit(f"{name}: empty")
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return a


def main():
    out = []
    for src, dst in PACKS:
        a = cut(src)
        path = OUT + dst
        Image.fromarray(a.astype(np.uint8), "RGBA").save(path)
        sha = hashlib.sha256(open(path, "rb").read()).hexdigest()[:12]
        print(f"wrote {path} {a.shape[1]}x{a.shape[0]} sha12 {sha}")
        out.append((dst, a, sha))
    preview = os.environ.get("PREVIEW")
    if preview:
        os.makedirs(preview, exist_ok=True)
        scale = 6
        w = max(a.shape[1] for _, a, _ in out) * scale + 8
        h = sum(a.shape[0] * scale + 8 for _, a, _ in out)
        img = Image.new("RGBA", (w, h), (0x35, 0x60, 0x6c, 255))  # canal water
        y = 4
        for _, a, _ in out:
            im = Image.fromarray(a.astype(np.uint8), "RGBA")
            im = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
            img.alpha_composite(im, (4, y))
            y += im.height + 8
        p = os.path.join(preview, "water_plants_preview.png")
        img.save(p)
        print("preview", p)


if __name__ == "__main__":
    main()
