#!/usr/bin/env python3
"""Checks the art rules that can be checked by machine.

    python3 -I tools/check_palette.py              # report, exit 1 if any
    python3 -I tools/check_palette.py --fix        # replace each off-palette hex literal
    python3 -I tools/check_palette.py --all-pngs   # also list every other shipped PNG with pure black

Three checks:

1. Hex literals in scripts/world/*.gd: Color("rrggbb") / Color("rrggbbaa") must
   be one of the 32 WorldPalette colours (world_palette.gd is the palette
   itself). --fix writes WorldPalette.<name> for the nearest colour, using the
   same weighting as WorldPalette.nearest and the in-game snap, so the map looks
   the same before and after the fix.

2. Numeric black literals in scripts/**/*.gd: Color(0, 0, 0) and
   Color(0, 0, 0, a) with a >= 1.0 are opaque pure black, which the art rules
   forbid (docs/art-style.md: "no pure black; the darkest colour is
   navy/glass"). Translucent black is a shadow (Color(0, 0, 0, 0.35)) and fully
   transparent black is empty (Color(0, 0, 0, 0)), so both are allowed. An alpha
   that is not a plain number (a variable, an expression) is not judged.

3. The shipped character sheets in assets/sprites/characters (the band's
   sheets and their NPCs): no pixel may be opaque pure black
   (rgba 0,0,0,255). Transparent black padding is fine.
   - assets/sprites/characters/_temp is exempt: intermediate source renders,
     not referenced by any scene or profile.
   - The Static's art (assets/static) is exempt too: it has its own palette
     exception (docs/art-style.md §3b) and its own rules.
   - Other shipped PNGs (the canal and world sprites) still carry legacy pure
     black; --all-pngs lists them for a report instead of failing this run.
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PALETTE_FILE = ROOT / "scripts/world/world_palette.gd"
SCRIPTS = sorted((ROOT / "scripts/world").glob("*.gd"))
CODE = sorted(p for p in (ROOT / "scripts").rglob("*.gd") if p != PALETTE_FILE)
SHEETS = ROOT / "assets/sprites/characters"
SHEET_EXEMPT = [SHEETS / "_temp"]
LITERAL = re.compile(r'Color\("#?([0-9a-fA-F]{6})([0-9a-fA-F]{2})?"\)')
NUMERIC = re.compile(r'Color\(\s*([0-9.]+)\s*,\s*([0-9.]+)\s*,\s*([0-9.]+)\s*(?:,\s*([0-9.]+)\s*)?\)')
OPAQUE_BLACK = b"\x00\x00\x00\xff"


def palette():
    out = {}
    for m in re.finditer(r'^const ([A-Z]\d) := Color\("([0-9a-fA-F]{6})"\)', PALETTE_FILE.read_text(), re.M):
        out[m.group(1)] = tuple(int(m.group(2)[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return out


def nearest(rgb, pal):
    best, bd = None, 1e9
    for name, p in pal.items():
        d = ((rgb[0] - p[0]) * 0.30) ** 2 + ((rgb[1] - p[1]) * 0.59) ** 2 + ((rgb[2] - p[2]) * 0.11) ** 2
        if d < bd:
            best, bd = name, d
    return best


def check_hex_literals(pal, fix):
    """Check 1: hex colour literals in scripts/world/*.gd are WorldPalette colours."""
    hexes = {"%02x%02x%02x" % tuple(round(c * 255) for c in v) for v in pal.values()}
    found = 0
    for path in SCRIPTS:
        if path == PALETTE_FILE:
            continue
        text = path.read_text()

        def repl(m):
            nonlocal found
            hx = m.group(1).lower()
            rgb = tuple(int(hx[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
            name = nearest(rgb, pal)
            if hx not in hexes:
                found += 1
                if not fix:
                    line = text[:m.start()].count("\n") + 1
                    print(f"{path.relative_to(ROOT)}:{line}: #{hx} (nearest {name})")
            ref = f"WorldPalette.{name}"
            if m.group(2):
                return f"Color({ref}, {int(m.group(2), 16) / 255.0:.2f})"
            return ref

        new = LITERAL.sub(repl, text)
        if fix and new != text:
            path.write_text(new)
    if fix:
        print(f"replaced {found} off-palette literals (palette literals were renamed too)")
    else:
        print(f"{found} colours outside the palette")
    return 0 if fix or not found else 1


def _code(line):
    """The line with its comment cut off (GDScript comments start with #)."""
    return line.split("#", 1)[0]


def check_numeric_black():
    """Check 2: no opaque pure black Color(0, 0, 0) / Color(0, 0, 0, a >= 1.0) literal."""
    found = 0
    for path in CODE:
        for line_no, line in enumerate(path.read_text().splitlines(), 1):
            for m in NUMERIC.finditer(_code(line)):
                r, g, b, a = m.groups()
                if float(r) != 0 or float(g) != 0 or float(b) != 0:
                    continue
                if a is not None and float(a) < 1.0:
                    continue                    # a shadow or fully transparent: allowed
                found += 1
                print(f"{path.relative_to(ROOT)}:{line_no}: {m.group(0)} is opaque pure black")
    print(f"{found} opaque black numeric literals")
    return 1 if found else 0


def black_pixels(path):
    """How many pixels of a PNG are opaque pure black (0,0,0,255)."""
    try:
        from PIL import Image
    except ImportError:
        sys.exit("The PNG check needs Pillow: pip install pillow (or skip it and check only the code)")
    with Image.open(path) as im:
        data = im.convert("RGBA").tobytes()
    # Every pixel is 4 bytes, so only offsets on that grid are pixels; counting
    # the byte pattern directly could match across a pixel boundary.
    return sum(1 for i in range(0, len(data), 4) if data[i:i + 4] == OPAQUE_BLACK)


def check_sheets():
    """Check 3: no opaque pure black in the shipped character sheets."""
    found = 0
    for path in sorted(SHEETS.rglob("*.png")):
        if any(e in path.parents for e in SHEET_EXEMPT):
            continue
        n = black_pixels(path)
        if n:
            found += 1
            print(f"{path.relative_to(ROOT)}: {n} opaque pure black pixels")
    print(f"{found} character sheets with pure black")
    return 1 if found else 0


def list_other_pngs():
    """Advisory (--all-pngs): every shipped PNG outside the checked set that still has pure black."""
    print("other shipped PNGs with opaque pure black (not checked, not fixed here):")
    for path in sorted((ROOT / "assets").rglob("*.png")):
        if SHEETS in path.parents or (ROOT / "assets/static") in path.parents:
            continue                            # the checked sheets; the Static's own palette (§3b)
        n = black_pixels(path)
        if n:
            print(f"  {path.relative_to(ROOT)}: {n}")


def main():
    fix = "--fix" in sys.argv
    pal = palette()
    failed = check_hex_literals(pal, fix)
    failed |= check_numeric_black()
    failed |= check_sheets()
    if "--all-pngs" in sys.argv:
        list_other_pngs()
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
