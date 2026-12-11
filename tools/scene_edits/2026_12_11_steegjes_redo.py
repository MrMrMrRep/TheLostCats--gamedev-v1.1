#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11, later): the six
steegjes get the four drawings kept whole (canal_kit.py, GAPS: gap_alley,
gap_bell, gap_hofje, gap_warehouse), and the block after each moves to the
new right edge (x + piece width / 2). Text edits only, so the hand edits in
the scene stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_steegjes_redo.py
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
WIDTH = {"gap_alley": 150, "gap_bell": 107, "gap_hofje": 107, "gap_warehouse": 107}   # art px
# name: (piece, x, the block after it)
STEEGS = {"Steeg1": ("gap_alley", 10706.0, "Block50_1"),
          "Steeg3": ("gap_bell", 11564.0, "Block70_0"),
          "Steeg4": ("gap_warehouse", 12516.0, "Block80_1"),
          "Steeg2": ("gap_alley", 13242.0, "Block90_1"),
          "Steeg5": ("gap_hofje", 13718.0, "Block100_0"),
          "Steeg6": ("gap_bell", 15956.0, "Block140_0")}


def node(s, name):
    m = re.search(rf'\[node name="{name}" type="Node2D" parent="Buildings/CanalBelt"[^\]]*\]\n', s)
    assert m, name
    end = s.find("\n\n", m.end())
    return m.end(), end


def main():
    s = SCENE.read_text()
    for name, (piece, x, after) in STEEGS.items():
        a, b = node(s, name)
        body = re.sub(r'piece = &"[^"]*"', f'piece = &"{piece}"', s[a:b])
        s = s[:a] + body + s[b:]
        a, b = node(s, after)
        body = re.sub(r"position = Vector2\([^)]*\)",
                      f"position = Vector2({x + WIDTH[piece] / 2.0:g}, 288)", s[a:b])
        s = s[:a] + body + s[b:]
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
