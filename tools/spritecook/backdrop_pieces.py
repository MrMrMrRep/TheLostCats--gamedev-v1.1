#!/usr/bin/env python3
"""Cuts the backdrop pieces drawn by SpriteCook (BackdropPieces,
scripts/world/backdrop_pieces.gd) into assets/sprites/world/scenery/:

- canal_kit_src/sky_landmarks.png: five landmarks on one sheet (a crowned
  church tower, the station, the museum, the old gate tower, a high-rise),
  cut apart at their columns, with the haze of distance baked in (a blend
  towards the sky's blue: a modulate can only darken).
- canal_kit_src/factory_a.png, factory_b.png: smoking factories for the
  fields by the east motorway, whole.

    python3 -I tools/spritecook/backdrop_pieces.py
"""
import pathlib
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import canal_kit as ck                      # noqa: E402

OUT = ck.ROOT / "assets/sprites/world/scenery"
# name -> the sheet's columns
LANDMARKS = {"sky_church_tower": (10, 48), "sky_station": (54, 160), "sky_museum": (166, 238),
             "sky_gate_tower": (242, 276), "sky_highrise": (276, 340)}
FACTORIES = {"factory_a": "factory_a", "factory_b": "factory_b"}
HAZE = (np.array([176, 204, 224]), 0.28)    # the sky's blue, and how far towards it


def haze(img):
    a = np.array(img).astype(float)
    sky, k = HAZE
    a[:, :, :3] = a[:, :, :3] * (1.0 - k) + sky * k
    return Image.fromarray(a.round().astype(np.uint8), "RGBA")


def main():
    sheet = ck.keep_colours(Image.open(ck.SRC / "sky_landmarks.png"))
    for name, (x0, x1) in LANDMARKS.items():
        p = sheet.crop((x0, 0, x1, sheet.height))
        p = haze(p.crop(ck.bbox(p)))
        p.save(OUT / (name + ".png"))
        print(name, p.size)
    for name, src in FACTORIES.items():
        p = ck.keep_colours(Image.open(ck.SRC / (src + ".png")))
        p = p.crop(ck.bbox(p))
        p.save(OUT / (name + ".png"))
        print(name, p.size)


if __name__ == "__main__":
    main()
