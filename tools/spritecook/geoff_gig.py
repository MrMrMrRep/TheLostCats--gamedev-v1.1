#!/usr/bin/env python3
"""Geoff's gig outfit (from the green room on: black shirt half open, grey
baggy trousers, flip-flops, beanie, sunglasses, tattoos), a second sheet in the
band's format: assets/sprites/characters/singer_geoff_gig/singer_geoff_gig_sheet.png
+ .json, 96 px cells facing right, one row per animation, the same animation
names as singer_geoff (boxes, active frames and spawns carried over from it).
Then `python3 -I tools/build_member_frames.py singer_geoff_gig` for the SpriteFrames.

Sources (tools/spritecook/geoff_gig_src/, SpriteCook asset ids in spritecook-assets.json):
  base.png    Geoff's idle frame repainted in the new outfit (edit of the old
              frame, the user's photo as the style guide)
  <anim>.png  animated from base.png by SpriteCook (pixel-engine), 62 px cells

    python3 -I tools/spritecook/geoff_gig.py
"""
import json
import pathlib

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SRC = ROOT / "tools/spritecook/geoff_gig_src"
OLD = ROOT / "assets/sprites/characters/singer_geoff/singer_geoff.json"
MEMBER = "singer_geoff_gig"
OUT = ROOT / "assets/sprites/characters" / MEMBER
CELL = 96
SRC_CELL = 62
CELL_AT = (18, 34)                          # a 62 px frame's corner in the 96 px cell (feet on y 95)
LIFT = {"jump": 4, "wall_slide": 4, "wall_jump": 4}   # strips drawn centred: down onto the ground line
COLUMNS = 16

# name: (source strip, frames of it, in order)
ANIMS = {
    "idle_breathing": ("idle_breathing", list(range(8))),
    "idle_instrument_in": ("instrument_in", list(range(8))),
    "idle_instrument_loop": ("instrument_loop", [1, 2, 3, 4, 5]),
    "idle_instrument_out": ("instrument_in", [6, 4, 1]),
    "idle_drinking": ("idle_drinking", list(range(16))),
    "idle_smoking": ("idle_smoking", list(range(16))),
    "walk": ("walk", list(range(8))),
    "run": ("run", list(range(1, 10))),
    "crouch": ("crouch", [1, 2, 3]),
    "crouch_hold": ("crouch", [4, 5, 6, 7]),
    "wall_slide": ("wall_slide", [1, 2, 3, 2]),
    "wall_jump": ("wall_jump", [1, 2, 3, 3]),
    "jump_rise": ("jump", [2, 3]),
    "jump_apex": ("jump", [4]),
    "jump_fall": ("jump", [6]),
    "jump_land": ("jump", [1, 0]),
    "use": ("use", list(range(6))),
    "attack_punch": ("punch", list(range(8))),
    "attack_throw": ("throw", list(range(8))),
    "attack_special_a": ("special", list(range(12))),
}
# what changes from the old sheet's data (the rest is carried over)
SPAWN_FRAME = {"attack_throw": 6}


def cells(strip):
    img = Image.open(SRC / f"{strip}.png").convert("RGBA")
    lift = LIFT.get(strip, 0)
    out = []
    for i in range(img.width // SRC_CELL):
        cell = Image.new("RGBA", (CELL, CELL))
        cell.alpha_composite(img.crop((i * SRC_CELL, 0, (i + 1) * SRC_CELL, SRC_CELL)), (CELL_AT[0], CELL_AT[1] + lift))
        out.append(cell)
    return out


def main():
    old = json.loads(OLD.read_text())
    strips = {}
    rows = []
    for name, (strip, order) in ANIMS.items():
        if strip not in strips:
            strips[strip] = cells(strip)
        rows.append((name, [strips[strip][i] for i in order]))
    height = sum(-(-len(c) // COLUMNS) for _, c in rows) * CELL
    sheet = Image.new("RGBA", (COLUMNS * CELL, height))
    data = {"meta": dict(old["meta"], app="TheLostCats sprite pipeline (tools/spritecook/geoff_gig.py)",
                         image=f"{MEMBER}_sheet.png", size={"w": sheet.width, "h": sheet.height}, member=MEMBER,
                         frameTags=[]),
            "frames": {}, "animations": {}, "palette": old.get("palette", {})}
    row = 0
    n = 0
    for name, cs in rows:
        was = old["animations"][name]
        for i, c in enumerate(cs):
            x, y = (i % COLUMNS) * CELL, (row + i // COLUMNS) * CELL
            sheet.alpha_composite(c, (x, y))
            data["frames"][f"{name}_{i + 1:02d}"] = {"frame": {"x": x, "y": y, "w": CELL, "h": CELL},
                                                     "duration": round(1000 / was["fps"])}
        m = len(was["boxes"])                # the old boxes, stretched over the new frame count
        boxes = [was["boxes"][round(i * (m - 1) / max(1, len(cs) - 1))] for i in range(len(cs))]
        anim = {"frames": len(cs), "fps": was["fps"], "loop": was["loop"], "boxes": boxes, "row": row}
        if "active_frames" in was:
            anim["active_frames"] = [f for f in was["active_frames"] if f < len(cs)]
        if "spawn" in was:
            anim["spawn"] = dict(was["spawn"], frame=SPAWN_FRAME.get(name, was["spawn"]["frame"]))
        data["animations"][name] = anim
        data["meta"]["frameTags"].append({"name": name, "from": n, "to": n + len(cs) - 1, "direction": "forward"})
        n += len(cs)
        row += -(-len(cs) // COLUMNS)
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT / f"{MEMBER}_sheet.png", optimize=True)
    (OUT / f"{MEMBER}.json").write_text(json.dumps(data, indent=1) + "\n")
    print(MEMBER, sheet.size, {k: v["frames"] for k, v in data["animations"].items()})


if __name__ == "__main__":
    main()
