#!/usr/bin/env python3
"""Check that every res:// path referenced from scripts, scenes and resources exists.

Scans .gd, .tscn, .tres, .godot and .cfg files (skipping .godot/ and build
output) for literal `res://...` strings and verifies each resolves to a file or
directory in this project. Dynamic paths built at runtime are not visible here;
only literal references are checked.

Usage: python3 tools/check_refs.py [-v]
Exit: 0 all references resolve, 1 at least one is missing, 2 usage error.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCAN_SUFFIXES = {".gd", ".tscn", ".tres", ".godot", ".cfg", ".gdshader"}
SKIP_DIRS = {".godot", ".git", "build", "__pycache__"}
# Archived one-off generator/editor scripts keep historical references to
# files that have since been deleted; scanning them by default adds noise.
# Pass --all to include them.
ARCHIVE_DIRS = {"scene_edits"}
# Optional art directories: the code checks for them at runtime and falls
# back to procedural painting when they are absent (no refined art saved yet):
#   res://assets/sprites/world/blocks/   scripts/world/city_block.gd REFINED_DIR
#   res://assets/sprites/world/openings/ scripts/world/side_opening.gd REFINED_DIR
ALLOW = {
    "res://assets/sprites/world/blocks/",
    "res://assets/sprites/world/openings/",
}
REF = re.compile(r"res://[^\"'\]\s),;]+")


def main() -> int:
    args = sys.argv[1:]
    verbose = "-v" in args
    include_archive = "--all" in args
    bad = 0
    total = 0
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file() or path.suffix not in SCAN_SUFFIXES:
            continue
        parts = path.relative_to(ROOT).parts
        if any(part in SKIP_DIRS for part in parts):
            continue
        if not include_archive and any(part in ARCHIVE_DIRS for part in parts):
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
        seen = set()
        for ref in REF.findall(text):
            if ref in seen:
                continue
            seen.add(ref)
            # Format strings ("%s", "%d") and placeholders ("...") are built
            # at runtime and cannot be checked statically.
            if "%" in ref or "..." in ref:
                continue
            total += 1
            if ref in ALLOW:
                continue
            target = ROOT / ref[len("res://"):]
            if not target.exists():
                bad += 1
                rel = path.relative_to(ROOT)
                print(f"MISSING {ref}  (from {rel})")
    if verbose:
        print(f"{total} references checked, {bad} missing")
    if bad:
        return 1
    if not verbose:
        print(f"all {total} res:// references resolve")
    return 0


if __name__ == "__main__":
    sys.exit(main())
