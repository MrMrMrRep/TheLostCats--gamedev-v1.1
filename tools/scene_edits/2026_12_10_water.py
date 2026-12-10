#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-10): everything on the
road is reflected in the water, near things first. Text edits only, so the
hand edits in the scene stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_10_water.py

- The water's live mirror (shaders/water_reflection.gdshader) reads the
  screen as it is when the water is drawn, so whatever is drawn after it isn't
  reflected: the band's van (z 2), the traffic (z 1 and 3) and the quay trees
  (z 4) weren't. The Water node now draws at z 4, after them (and after the
  quay trees, which come before it in the tree); the front layers that stand
  in front of the canal (FrontGround, Canopies, Foreground, z 4) come after
  it, so they aren't mirrored. The houseboats and the water life, which float
  on the water, move up to z 4 too (after the Water node), so they stay on it.
- The mirror starts halfway across the road (street_gap 24 world rows above the
  waterline), not at the street line: what drives
  and parks on it are reflected first, then the pavement and the band, then
  the houses, then the sky.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
Z = 4
GAP = "24.0"


def main():
    s = SCENE.read_text()

    def set_props(name, parent, props, typ):
        nonlocal s
        m = re.search(r'\[node name="%s" type="%s" parent="%s"[^\]]*\]\n' % (re.escape(name), typ, re.escape(parent)), s)
        assert m, name
        if s[m.end():m.end() + 1] == "\n":   # a node with no properties of its own
            end = m.end() - 1
        else:
            end = s.find("\n\n", m.end())
            end = len(s) if end < 0 else end
        lines = [ln for ln in s[m.end():end].split("\n") if ln and ln.split(" = ")[0] not in props]
        lines += [f"{k} = {v}" for k, v in props.items()]
        s = s[:m.end()] + "\n".join(lines) + s[end:]

    set_props("Water", ".", {"z_index": str(Z)}, "Node2D")
    for name in ("Houseboats", "WaterLife5", "WaterLife9"):
        set_props(name, ".", {"z_index": str(Z)}, "Node2D")
    for name in ("DitchWest", "Canal", "DitchEast"):
        set_props(name, "Water", {"street_gap": GAP}, "ColorRect")
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
