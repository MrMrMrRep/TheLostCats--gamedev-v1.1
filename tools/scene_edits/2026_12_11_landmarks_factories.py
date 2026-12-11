#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11, later): the
city's landmarks over the roofs (Background/CanalLandmarks, a WorldParallax
between the far skyline and the back row) and smoking factories in the
fields by the east motorway (Background/PolderFar/Factories), both
BackdropPieces (scripts/world/backdrop_pieces.gd). Text edits only, so the
hand edits stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_landmarks_factories.py
"""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
EXT = '[ext_resource type="Script" path="res://scripts/world/backdrop_pieces.gd" id="97_bdpcs"]\n'
LANDMARKS = '''[node name="CanalLandmarks" type="Node2D" parent="Background"]
script = ExtResource("3_x5aeg")
factor = 0.3

[node name="Landmarks" type="Node2D" parent="Background/CanalLandmarks"]
script = ExtResource("97_bdpcs")
pieces = Array[StringName]([&"sky_station", &"sky_church_tower", &"sky_gate_tower", &"sky_museum", &"sky_highrise"])
xs = PackedFloat32Array(8300, 10420, 12150, 13560, 16700)
lifts = PackedFloat32Array(30, 0, 8, 62, 46)
base = 212.0

'''
FACTORIES = '''[node name="Factories" type="Node2D" parent="Background/PolderFar"]
script = ExtResource("97_bdpcs")
pieces = Array[StringName]([&"factory_a", &"factory_b"])
xs = PackedFloat32Array(18980, 20950)
base = 262.0
texel = 0.5
day_tint = Color(0.9, 0.93, 0.97, 1)

'''


def main():
    s = SCENE.read_text()
    if EXT not in s:
        last = s.rindex("[ext_resource ")
        end = s.index("\n", last) + 1
        s = s[:end] + EXT + s[end:]
    if 'name="CanalLandmarks"' not in s:
        anchor = '[node name="PolderFar" type="Node2D" parent="Background"'
        assert anchor in s
        s = s.replace(anchor, LANDMARKS + anchor, 1)
    if 'name="Factories"' not in s:
        anchor = '[node name="BackStreet" type="Node2D" parent="Background"'
        assert anchor in s
        s = s.replace(anchor, FACTORIES + anchor, 1)
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
