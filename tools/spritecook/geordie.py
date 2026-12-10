#!/usr/bin/env python3
"""Geordie's sprite sheet (the van driver, NPC at the storage), in the band's
format: assets/sprites/characters/npc_geordie/npc_geordie_sheet.png + .json,
96 px cells facing right, one row per animation. Then run
`python3 -I tools/build_member_frames.py npc_geordie` for the SpriteFrames.

Sources (tools/spritecook/geordie_src/, SpriteCook asset ids in spritecook-assets.json):
  base.png               the 96 px idle frame (Germ's idle frame repainted as Geordie)
  idle_breathing.png     8 frames  \\
  walk.png               8 frames   |  animated from base.png by SpriteCook,
  idle_drinking.png      16 frames  |  80 px cells (base.png's figure sits at
  idle_smoking.png       16 frames  |  CELL_AT in the 96 px cell)
  rock_out.png           12 frames /   (0-1 raise the fist, 2-11 the headbang loop)

    python3 -I tools/spritecook/geordie.py
"""
import json
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SRC = ROOT / "tools/spritecook/geordie_src"
MEMBER = "npc_geordie"
OUT = ROOT / "assets/sprites/characters" / MEMBER
CELL = 96
SRC_CELL = 80
CELL_AT = (5, 15)                           # an 80 px frame's corner in the 96 px cell (feet on y 95)
COLUMNS = 16

# name: (source strip, source frame order, fps, loop)
ROCK = [0, 1] + list(range(2, 12)) * 3 + [1, 0]
ANIMS = {
    "idle_breathing": ("idle_breathing", list(range(8)), 6, True),
    "walk": ("walk", list(range(8)), 10, True),
    "idle_drinking": ("idle_drinking", list(range(16)), 8, False),
    "idle_smoking": ("idle_smoking", list(range(16)), 8, False),
    "rock_out": ("rock_out", ROCK, 10, False),
}


def frames(strip):
    img = Image.open(SRC / f"{strip}.png").convert("RGBA")
    out = []
    for i in range(img.width // SRC_CELL):
        cell = Image.new("RGBA", (CELL, CELL))
        cell.alpha_composite(img.crop((i * SRC_CELL, 0, (i + 1) * SRC_CELL, SRC_CELL)), CELL_AT)
        out.append(cell)
    return out


def main():
    rows = []                               # (name, [cells], order, fps, loop)
    for name, (strip, order, fps, loop) in ANIMS.items():
        rows.append((name, frames(strip), order, fps, loop))
    height = sum(-(-len(cells) // COLUMNS) for _, cells, *_ in rows) * CELL
    sheet = Image.new("RGBA", (COLUMNS * CELL, height))
    data = {"meta": {"app": "TheLostCats sprite pipeline (tools/spritecook/geordie.py)", "image": f"{MEMBER}_sheet.png",
                     "size": {"w": sheet.width, "h": sheet.height}, "cell": [CELL, CELL], "origin": [48, 95],
                     "facing": "right", "member": MEMBER, "frameTags": []},
            "frames": {}, "animations": {}}
    row = 0
    n = 0
    for name, cells, order, fps, loop in rows:
        at = []
        for i, c in enumerate(cells):
            x, y = (i % COLUMNS) * CELL, (row + i // COLUMNS) * CELL
            sheet.alpha_composite(c, (x, y))
            at.append({"x": x, "y": y, "w": CELL, "h": CELL})
        for k, i in enumerate(order):
            data["frames"][f"{name}_{k + 1:02d}"] = {"frame": at[i], "duration": round(1000 / fps)}
        data["meta"]["frameTags"].append({"name": name, "from": n, "to": n + len(order) - 1, "direction": "forward"})
        data["animations"][name] = {"frames": len(order), "fps": fps, "loop": loop, "row": row}
        n += len(order)
        row += -(-len(cells) // COLUMNS)
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{MEMBER}_sheet.png")
    (OUT / f"{MEMBER}.json").write_text(json.dumps(data, indent=1) + "\n")
    print(MEMBER, sheet.size, {k: v["frames"] for k, v in data["animations"].items()})


if __name__ == "__main__":
    main()
