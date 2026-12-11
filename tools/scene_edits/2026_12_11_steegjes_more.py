#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11): four more
steegjes in the canal belt's rows, in three more designs (canal_kit.py,
GAPS: a hofje gate, a warehouse at the end of an alley, a white bell gable).
Text edits only, so the hand edits in the scene stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_steegjes_more.py

Same rule as 2026_12_11_steegjes.py: the steeg stands where a block starts,
and that block moves to the steeg's right edge (piece width / 2 world px).

Also stone steps down to the water in the quay wall in front of the hofje
(QuaySteps, scripts/world/quay_steps.gd): before QuayTrees and Water, so the
canal mirrors them and the elms keep off them.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
WIDTH = {"gap_hofje": 81, "gap_warehouse": 105, "gap_bell": 100}   # art px
# name: (piece, x, the block after it)
STEEGS = {"Steeg3": ("gap_bell", 11564.0, "Block70_0"),
          "Steeg4": ("gap_warehouse", 12516.0, "Block80_1"),
          "Steeg5": ("gap_hofje", 13718.0, "Block100_0"),
          "Steeg6": ("gap_bell", 15956.0, "Block140_0")}
STEPS = {"QuaySteps1": 13722.0}


def head(s, name):
    m = re.search(rf'\[node name="{name}" type="Node2D" parent="Buildings/CanalBelt"[^\]]*\]\n', s)
    assert m, name
    return m


def main():
    s = SCENE.read_text()
    for name, (piece, x, before) in STEEGS.items():
        if f'name="{name}"' in s:
            continue
        m = head(s, before)
        block = (f'[node name="{name}" type="Node2D" parent="Buildings/CanalBelt"]\n'
                 f'position = Vector2({x}, 288)\n'
                 'script = ExtResource("93_kitlm")\n'
                 f'piece = &"{piece}"\n\n')
        s = s[:m.start()] + block + s[m.start():]
    for name, (piece, x, before) in STEEGS.items():  # the block after it: to the steeg's right edge
        m = head(s, before)
        end = s.find("\n\n", m.end())
        body = re.sub(r"position = Vector2\([^)]*\)",
                      f"position = Vector2({x + WIDTH[piece] / 2.0:g}, 288)", s[m.end():end])
        s = s[:m.end()] + body + s[end:]
    if 'id="96_qstep"' not in s:
        m = re.search(r'\[ext_resource [^\]]*id="95_geord"\]\n', s)
        s = (s[:m.end()] + '[ext_resource type="Script" path="res://scripts/world/quay_steps.gd" id="96_qstep"]\n'
             + s[m.end():])
    for name, x in STEPS.items():
        if f'name="{name}"' in s:
            continue
        m = re.search(r'\[node name="QuayTrees" type="Node2D" parent="\."[^\]]*\]\n', s)
        s = (s[:m.start()] + f'[node name="{name}" type="Node2D" parent="."]\n'
             f'position = Vector2({x}, 288)\nscript = ExtResource("96_qstep")\nz_index = 4\n\n' + s[m.start():])
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
