#!/usr/bin/env python3
"""One-off edit of scenes/levels/storage.tscn (2026-12-11): the chapters swap
round (docs/story.md), so the band loads the van *before* they find Geoff.
Geoff isn't in the storage any more: the caretaker (only Geoff talks him round)
goes, and so does Geoff's mic case (he has his mic with him). The second
floor's sign drops the caretaker line. Text edits only. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_story_swap.py
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/levels/storage.tscn"


def drop_node(s, name, parent):
    m = re.search(rf'\[node name="{name}" type="Area2D" parent="{parent}"[^\]]*\]\n', s)
    if not m:
        return s
    end = s.find("\n\n", m.end())
    return s[:m.start()] + s[end + 2:]


def drop_resource(s, rid):
    if f'ExtResource("{rid}")' in s:
        return s
    return re.sub(rf'\[ext_resource [^\]]*id="{rid}"\]\n', "", s)


def main():
    s = SCENE.read_text()
    s = drop_node(s, "Caretaker", "Rooms/Floor2")
    s = drop_node(s, "Case_geoff", "Rooms/Unit")
    s = drop_resource(s, "12_y8dml")         # bouncer.gd
    s = drop_resource(s, "22_c448v")         # mic_case.tres
    s = s.replace('hint = "Caretaker: Geoff talks (K).\nPallets: The Germ (K).', 'hint = "Pallets: The Germ (K).')
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
