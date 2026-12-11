#!/usr/bin/env python3
"""One-off edit of scenes/world/world_map.tscn (2026-12-11): the canal
mirrors the street side like a real canal photo. Text edits only, so the
hand edits in the scene stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_11_canal_mirror.py

- Right under the waterline: the quay wall's own face, its coping and its
  stones (quay_rows 13 world px: the kit street's coping and wall, art rows
  46..72 under the street line, WorldStreet.KIT_COPING / EDGE_H), as a true
  mirror.
- Then straight on from the foot of the houses, 44 world px above the
  waterline (street_gap 44: the street line's 36 plus the pavement's
  CanalRow.LIFT, 8): the houses, the band and the cars from about the knees
  up (nearer, their feet are hidden by the quay, as in a photo), the sky.
  The cobbled road and the pavement are top surfaces, which a reflection
  never shows (they were mirrored from 24 on).
The ditches outside town (grass banks) keep their mirror as it was.
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
SCENE = ROOT / "scenes/world/world_map.tscn"
PROPS = {"street_gap": "44.0", "quay_rows": "13.0"}


def main():
    s = SCENE.read_text()
    m = re.search(r'\[node name="Canal" type="ColorRect" parent="Water"[^\]]*\]\n', s)
    assert m
    end = s.find("\n\n", m.end())
    body = s[m.end():end]
    for k, v in PROPS.items():
        if re.search(rf"^{k} = ", body, re.M):
            body = re.sub(rf"^{k} = .*$", f"{k} = {v}", body, flags=re.M)
        else:
            body += f"\n{k} = {v}"
    s = s[:m.end()] + body + s[end:]
    SCENE.write_text(s)


if __name__ == "__main__":
    main()
