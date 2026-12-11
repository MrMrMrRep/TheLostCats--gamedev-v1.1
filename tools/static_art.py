#!/usr/bin/env python3
"""Composes the Static's art from the SpriteCook pieces (docs/art-style.md §3b).

    python3 -I tools/static_art.py            # everything
    python3 -I tools/static_art.py map film   # only these parts (map, level, film)

The drawing is SpriteCook's (project "The Lost Cats - The Static"; every
asset id is in assets/static/spritecook-assets.json). The chosen downloads
live in assets/static/src/ (a .gdignore keeps Godot out). This script only
crops, joins and resizes them into what the game loads:

    assets/static/map/    the Static overworld's layers (scenes/world/static_map.tscn)
    assets/static/level/  Sync Signal's skies and props (scenes/levels/sync_signal.tscn)
    assets/static/film/   the comic film's panels (scenes/story/static_transition.tscn)

To change a piece: generate it again with SpriteCook, put the download in
src/ under the same name, record its asset id in the manifest and re-run.
"""
import hashlib
import json
import pathlib
import sys

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = ROOT / "assets/static"
SRC = BASE / "src"

# 4x4 ordered dither (Bayer), for seams that stay pixel art.
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16.0 + 1.0 / 32.0


def load(name: str) -> Image.Image:
    for ext in (".png", ".webp"):
        p = SRC / (name + ext)
        if p.exists():
            return Image.open(p).convert("RGBA")
    raise SystemExit("missing source: %s (see the manifest)" % (SRC / name))


def crop(im: Image.Image) -> Image.Image:
    """Cut to what's drawn (the alpha's bounds)."""
    return im.crop(im.getbbox())


def _cross(left: np.ndarray, right: np.ndarray, overlap: int) -> np.ndarray:
    """left, its last `overlap` columns dithered over into right's first ones."""
    h = left.shape[0]
    k = (np.arange(overlap, dtype=np.float32) + 0.5) / overlap            # 0 -> 1 across the seam
    th = np.tile(BAYER, (h // 4 + 1, overlap // 4 + 1))[:h, :overlap]
    zone = np.where((k[None, :] > th)[..., None], right[:, :overlap], left[:, -overlap:])
    return np.concatenate([left[:, :-overlap], zone], axis=1)


def dither_join(strips: list, overlap: int, wrap: bool) -> Image.Image:
    """Strips side by side, each overlapping the last by `overlap` px and
    crossing over in an ordered dither (no blur: pixel art stays pixel art).
    With wrap the end crosses back into the start, so the result tiles."""
    arrs = [np.asarray(s.convert("RGBA")) for s in strips]
    h = min(a.shape[0] for a in arrs)
    out = arrs[0][:h]
    for a in arrs[1:]:
        out = np.concatenate([_cross(out, a[:h], overlap), a[:h, overlap:]], axis=1)
    if wrap:
        tail = _cross(out, out[:, :overlap], overlap)[:, -overlap:]
        out = np.concatenate([out[:, overlap:-overlap], tail], axis=1)
    return Image.fromarray(np.ascontiguousarray(out))


def same_canvas(a: Image.Image, b: Image.Image) -> tuple:
    """Two frames of one thing (the eye open / shut) on one canvas, bottom-centred."""
    w, h = max(a.width, b.width), max(a.height, b.height)
    out = []
    for im in (a, b):
        c = Image.new("RGBA", (w, h))
        c.alpha_composite(im, ((w - im.width) // 2, h - im.height))
        out.append(c)
    return tuple(out)


def save(im: Image.Image, rel: str, record: dict, src: list) -> None:
    p = BASE / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    if p.suffix == ".webp":
        im.convert("RGB").save(p, "WEBP", quality=84, method=6)
    else:
        im.save(p, optimize=True)
    record[rel] = {"from": src, "sha12": hashlib.sha256(p.read_bytes()).hexdigest()[:12], "size": list(im.size)}
    print("wrote %s %dx%d" % (rel, im.width, im.height))


# --- the overworld ----------------------------------------------------------------------------

def build_map(rec: dict) -> None:
    sky = dither_join([load("sky_star_a"), load("sky_star_b")], 64, wrap=True)
    save(sky, "map/sky.png", rec, ["sky_star_a", "sky_star_b"])
    save(load("moon_a"), "map/moon.png", rec, ["moon_a"])
    for n in ("far_a", "far_b", "hang_a", "hang_b", "peaks_a", "peaks_b", "peaks2_a", "peaks2_b",
              "dishes_a", "dishes_b"):
        save(crop(load(n)), "map/%s.png" % n, rec, [n])
    save(crop(load("pylon_a")), "map/pylon.png", rec, ["pylon_a"])
    save(crop(load("poles_a")), "map/poles.png", rec, ["poles_a"])
    save(crop(load("gate_a")), "map/tower.png", rec, ["gate_a"])
    save(load("road_a"), "map/road.png", rec, ["road_a"])
    save(crop(load("fore_a")), "map/fore.png", rec, ["fore_a"])
    eye, shut = same_canvas(crop(load("eye_a")), crop(load("eyeshut_b")))
    save(eye, "map/eye_open.png", rec, ["eye_a"])
    save(shut, "map/eye_shut.png", rec, ["eyeshut_b"])


# --- Sync Signal ------------------------------------------------------------------------------

LEVEL_SKIES = {1: "l1sky_b", 2: "l2sky_a", 3: "l3sky_b", 4: "l4sky_b", 5: "l5sky_a"}


def build_level(rec: dict) -> None:
    for room, n in LEVEL_SKIES.items():
        save(load(n), "level/sky%d.png" % room, rec, [n])
    for n in ("bigpylon_a", "bigpylon_b", "tangle_a", "tangle_b", "bigdish_a", "bigdish_b", "flowers_a", "flowers_b"):
        save(crop(load(n)), "level/%s.png" % n, rec, [n])
    save(crop(load("mancar_a")), "level/mancar.png", rec, ["mancar_a"])
    save(load("ground_a"), "level/ground.png", rec, ["ground_a"])


# --- the film ---------------------------------------------------------------------------------

FILM = ["cafe", "top", "cab", "hand", "mirror", "front", "moon", "tear", "rip", "skull", "static"]
FILM_SIZE = (1280, 720)


def build_film(rec: dict) -> None:
    for n in FILM:
        im = load("film_" + n).resize(FILM_SIZE, Image.LANCZOS)
        save(im, "film/%s.webp" % n, rec, ["film_" + n])


def main() -> None:
    parts = sys.argv[1:] or ["map", "level", "film"]
    manifest = BASE / "spritecook-assets.json"
    data = json.loads(manifest.read_text())
    out = data.setdefault("outputs", {})
    for part in parts:
        {"map": build_map, "level": build_level, "film": build_film}[part](out)
    manifest.write_text(json.dumps(data, indent=1) + "\n")


if __name__ == "__main__":
    main()
