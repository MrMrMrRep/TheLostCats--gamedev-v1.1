#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-10): no more openings
in the house rows. Text edits only, so the hand edits in the scene stay.
Safe to run twice.

    python3 -I tools/scene_edits/2026_12_10_close_rows.py

Every SideOpening under Bridges (the side canals with their bridges, the side
streets and the steegs) is removed. The house rows (CityBlock.kit) run on to
the next row or landmark, so the houses stand shoulder to shoulder where the
openings were (CanalRow no longer cuts steegjes into a row either). The
empty Bridges node stays.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"


def main():
    s = SCENE.read_text()
    m = re.search(r'\[ext_resource type="Script"[^\]]*path="res://scripts/world/side_opening.gd" id="([^"]+)"\]\n', s)
    gone = 0
    if m:
        rid = m.group(1)
        while True:
            hit = None
            for n in re.finditer(r'\[node name="[^"]+" type="Node2D" parent="Bridges"[^\]]*\]\n', s):
                end = s.find("\n\n", n.end())
                end = len(s) if end < 0 else end + 2
                if f'script = ExtResource("{rid}")' in s[n.end():end]:
                    hit = (n.start(), end)
                    break
            if hit is None:
                break
            s = s[:hit[0]] + s[hit[1]:]
            gone += 1
        s = s[:m.start()] + s[m.end():]     # the script isn't used any more
    SCENE.write_text(s)
    print("removed", gone, "openings")


if __name__ == "__main__":
    main()
