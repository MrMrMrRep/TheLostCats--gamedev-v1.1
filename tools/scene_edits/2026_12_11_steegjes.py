#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11): two steegjes in
the canal belt's rows. Text edits only, so the hand edits in the scene stay.
Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_steegjes.py

Each is a KitLandmark with the piece gap_steeg (a steeg seen straight on: the
set-back house at its end, sky above; tools/spritecook/canal_kit.py, GAPS),
104 art px = 52 world px wide, standing where one block of houses ends. The
block after it moves to the steeg's right edge (CityBlock.kit_span: a row
stops at the next landmark and starts after one that ends at its position),
so the row before ends at the steeg, the row after starts right behind it,
and the block after that still starts at its own position: no overlaps.
"""
WIDTH = 52.0                                # gap_steeg: 104 art px
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
# name: (x, the block after it)
STEEGS = {"Steeg1": (10706.0, "Block50_1"), "Steeg2": (13242.0, "Block90_1")}


def main():
    s = SCENE.read_text()
    for name, (x, before) in STEEGS.items():
        if f'name="{name}"' in s:
            continue
        m = re.search(rf'\[node name="{before}" type="Node2D" parent="Buildings/CanalBelt"[^\]]*\]\n', s)
        assert m, before
        block = (f'[node name="{name}" type="Node2D" parent="Buildings/CanalBelt"]\n'
                 f'position = Vector2({x}, 288)\n'
                 'script = ExtResource("93_kitlm")\n'
                 'piece = &"gap_steeg"\n\n')
        s = s[:m.start()] + block + s[m.start():]
    for name, (x, before) in STEEGS.items():  # the block after it: to the steeg's right edge
        m = re.search(rf'\[node name="{before}" type="Node2D" parent="Buildings/CanalBelt"[^\]]*\]\n', s)
        end = s.find("\n\n", m.end())
        body = s[m.end():end]
        body = re.sub(r"position = Vector2\([^)]*\)", f"position = Vector2({x + WIDTH:g}, 288)", body)
        s = s[:m.end()] + body + s[end:]
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
