#!/usr/bin/env python3
"""Re-finds the lit windows of the shipped canal-kit pieces and rewrites only
the WINDOWS table of scripts/world/canal_kit.gd (the art stays as it is).

    python3 -I tools/spritecook/kit_windows.py [--check]

Same rules as canal_kit.py (kit_windows / framed): a whole window with a
lighter frame round the glass; no door glass, sign boards, single panes or
slivers. Pieces that had no lit windows keep none. --check: only report what
would change.
"""
import pathlib
import re
import sys

from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import canal_kit as ck                      # noqa: E402

GAP_PIECES = {name: lamps for name, lamps in ck.GAP_LAMPS.items()}


def main():
    src = ck.GD.read_text()
    start = src.index("const WINDOWS := {")
    end = src.index("\n}", start)
    old = {m.group(1): m.group(2) for m in re.finditer(r'\t&"(\w+)": \[(.*?)\],', src[start:end])}
    lines = ["const WINDOWS := {"]
    changed = 0
    for name, rects in old.items():
        img = Image.open(ck.OUT / (name + ".png")).convert("RGBA")
        if not rects:
            win = []
        elif name in GAP_PIECES:
            win = [w for w in ck.windows(img) if w[1] + w[3] < img.height - 24 and w[2] >= 10] + GAP_PIECES[name]
        else:
            win = ck.kit_windows(name, img)
        text = ", ".join(f"Rect2i({x}, {y}, {w}, {h})" for x, y, w, h in win)
        if text != rects:
            changed += 1
            print(f"{name}: {rects.count('Rect2i')} -> {len(win)}")
        lines.append(f'\t&"{name}": [{text}],')
    print(f"{changed} of {len(old)} pieces changed")
    if "--check" not in sys.argv:
        ck.GD.write_text(src[:start] + "\n".join(lines) + src[end:])


if __name__ == "__main__":
    main()
