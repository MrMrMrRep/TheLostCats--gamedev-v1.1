#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11, later): more
room between the canal houses. Two pocket parks (gap_park: a lime tree, a
bench, a railing) and two little lanes (gap_lane: bollards, bikes, the backs
of low houses at its end), each a KitLandmark where a block started; that
block moves to the gap's right edge (x + piece width / 2: art px to world px), as with the
steegjes. Text edits only, so the hand edits in the scene stay. Safe to run
twice.

    python3 -I tools/scene_edits/2026_12_11_wide_gaps.py
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
WIDTH = {"gap_park": 404, "gap_lane": 202}   # art px
# name: (piece, x, the block after it)
GAPS = {"Park1": ("gap_park", 10310.0, "Block50_0"),
        "Lane1": ("gap_lane", 11116.0, "Block60_0"),
        "Lane2": ("gap_lane", 14218.0, "Block110_0"),
        "Park2": ("gap_park", 14752.0, "Block120_0")}


def node(s, name):
    m = re.search(rf'\[node name="{name}" type="Node2D" parent="Buildings/CanalBelt"[^\]]*\]\n', s)
    if not m:
        return None
    return m.start(), m.end(), s.find("\n\n", m.end())


def main():
    s = SCENE.read_text()
    for name, (piece, x, after) in GAPS.items():
        if node(s, name) is None:
            start = node(s, after)[0]
            s = s[:start] + (f'[node name="{name}" type="Node2D" parent="Buildings/CanalBelt"]\n'
                             f'position = Vector2({x:g}, 288)\nscript = ExtResource("93_kitlm")\n'
                             f'piece = &"{piece}"\n\n') + s[start:]
        _, a, b = node(s, after)
        body = re.sub(r"position = Vector2\([^)]*\)",
                      f"position = Vector2({x + WIDTH[piece] / 2.0:g}, 288)", s[a:b])
        s = s[:a] + body + s[b:]
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
