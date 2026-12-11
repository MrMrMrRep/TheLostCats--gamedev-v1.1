#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11): a P sign by The
International (chapter B: the band drives the van there to pick up Geoff), on
the street just west of its door, in front of the trees by the market. Text
edit only, so the hand edits stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_parking_international.py
"""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
NODE = '''[node name="ParkingInternational" type="Node2D" parent="Places/OldTown"]
position = Vector2(8760, 288)
script = ExtResource("24_2lmj1")
width = 110.0

'''


def main():
    s = SCENE.read_text()
    if 'name="ParkingInternational"' in s:
        return
    anchor = '[node name="CanalBelt" type="Node2D" parent="Places"'
    assert anchor in s and 'path="res://scripts/world/parking_spot.gd" id="24_2lmj1"' in s
    SCENE.write_text(s.replace(anchor, NODE + anchor, 1))


if __name__ == "__main__":
    main()
