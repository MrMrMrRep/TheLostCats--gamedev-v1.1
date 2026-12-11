"""The frequency gun's art (SpriteCook, 2026-12-12) -> assets/sprites/items/freq_gun/.

Sources in tools/spritecook/freq_gun_src/ (ids in spritecook-assets.json, freq_gun_*):
  design.png      the full-size design (reference only)
  gun.png         the gun at the band's density (32 px; drawn at 0.5 in the world)
  shot_anim.webp  the shot, 6 frames of 120 px (frame 3 has a grey smudge: left out)
  zap_anim.webp   the hit, 6 frames of 62 px (4-6 are a flat disc: only 1-3; the game fades it)
Output:
  freq_gun.png    the gun, cropped, pointing right
  freq_shot.png   5 frames in a row, one shared box, the head on the right
  freq_zap.png    3 frames in a row, centred

usage: python3 -I tools/spritecook/freq_gun.py
"""
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "freq_gun_src")
OUT = os.path.join(HERE, "..", "..", "assets", "sprites", "items", "freq_gun")


def frames(path, cell, keep):
    sheet = Image.open(os.path.join(SRC, path)).convert("RGBA")
    return [sheet.crop((i * cell, 0, (i + 1) * cell, cell)) for i in keep]


def strip(cells, name):
    box = None
    for c in cells:
        b = c.getbbox()
        box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    w, h = box[2] - box[0], box[3] - box[1]
    out = Image.new("RGBA", (w * len(cells), h))
    for i, c in enumerate(cells):
        out.alpha_composite(c.crop(box), (i * w, 0))
    out.save(os.path.join(OUT, name))
    print(name, len(cells), "frames of", w, "x", h)


def main():
    os.makedirs(OUT, exist_ok=True)
    gun = Image.open(os.path.join(SRC, "gun.png")).convert("RGBA")
    gun = gun.crop(gun.getbbox())
    gun.save(os.path.join(OUT, "freq_gun.png"))
    print("freq_gun.png", gun.size)
    strip(frames("shot_anim.webp", 120, [0, 1, 3, 4, 5]), "freq_shot.png")
    strip(frames("zap_anim.webp", 62, [0, 1, 2]), "freq_zap.png")


if __name__ == "__main__":
    main()
