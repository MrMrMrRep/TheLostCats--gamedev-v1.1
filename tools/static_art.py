#!/usr/bin/env python3
"""Composes the Static's art from the SpriteCook pieces (docs/art-style.md §3b).

    python3 -I tools/static_art.py            # everything
    python3 -I tools/static_art.py map film   # only these parts (map, level, film, camp)

The drawing is SpriteCook's (project "The Lost Cats - The Static"; every
asset id is in assets/static/spritecook-assets.json). The chosen downloads
live in assets/static/src/ (a .gdignore keeps Godot out). This script only
crops, joins and resizes them into what the game loads:

    assets/static/map/    the Static overworld's layers (scenes/world/static_map.tscn)
    assets/static/level/  Sync Signal's skies and props (scenes/levels/sync_signal.tscn)
    assets/static/film/   the comic film's panels (scenes/story/static_transition.tscn)
    assets/static/camp/   Chapter D's basecamp: buildings, props, raiders, HUD icons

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


# --- the basecamp (Chapter D) -----------------------------------------------------------------

def shrink(im: Image.Image, f: float) -> Image.Image:
    """Down to f of its size, still pixel art: premultiplied resample (no dark
    fringe), then a hard alpha edge."""
    w, h = max(1, round(im.width * f)), max(1, round(im.height * f))
    out = im.convert("RGBa").resize((w, h), Image.LANCZOS if f < 0.5 else Image.BOX).convert("RGBA")
    a = np.asarray(out).copy()
    a[..., 3] = np.where(a[..., 3] >= 110, 255, 0)
    return Image.fromarray(a)


def split_x(im: Image.Image, min_gap: int = 3) -> list:
    """The pieces of a strip of separate things, cut at empty columns."""
    a = np.asarray(im)[..., 3].max(axis=0) > 0
    pieces, start, gap = [], None, 0
    for x, on in enumerate(list(a) + [False] * min_gap):
        if on:
            if start is None:
                start = x
            gap = 0
        elif start is not None:
            gap += 1
            if gap >= min_gap:
                pieces.append(crop(im.crop((start, 0, x - gap + 1, im.height))))
                start, gap = None, 0
    return pieces


def strip(im: Image.Image, frame: int, f: float) -> Image.Image:
    """An animation strip (square frames side by side), each frame shrunk."""
    n = im.width // frame
    cells = [shrink(im.crop((i * frame, 0, (i + 1) * frame, frame)), f) for i in range(n)]
    out = Image.new("RGBA", (cells[0].width * n, cells[0].height))
    for i, c in enumerate(cells):
        out.alpha_composite(c, (i * c.width, 0))
    return out


# world scale of each piece (the band is ~28 px tall, the van 84 px long)
CAMP = {
    "desk0": ("camp_desk0", 0.36), "desk1": ("camp_desk1", 0.42), "desk2": ("camp_desk2", 0.42),
    "desk3": ("camp_desk3", 0.40), "cot": ("camp_cot", 0.26), "bench": ("camp_bench", 0.27),
    "lance": ("camp_lance", 0.24), "bigdish": ("camp_bigdish", 0.6), "rift": ("camp_rift", 0.5),
    "vanbay": ("camp_vanbay", 0.7), "tools": ("camp_tools", 0.3),
    "mite": ("camp_mite", 0.5), "hunter": ("camp_hunter", 0.5), "brute": ("camp_brute", 0.5),
}
ANTENNA = (0.3, 0.36, 0.42)                 # tier 1..3
CAMP_RUINS = ("hut", "shed", "onair")
CAMP_PROPS = ("scrap", "scrap2", "wire", "tubes")
CAMP_ICONS = ("scrap", "wire", "tubes", "fragment")
CAMP_ANIMS = {"mite_walk": ("camp_mite_walk", 36, 0.5), "hunter_hover": ("camp_hunter_hover", 48, 0.5),
              "brute_walk": ("camp_brute_walk", 72, 0.5)}


def build_camp(rec: dict) -> None:
    for out, (n, f) in CAMP.items():
        save(shrink(crop(load(n)), f), "camp/%s.png" % out, rec, [n])
    mast = crop(load("camp_antenna"))
    for tier, f in enumerate(ANTENNA, 1):
        save(shrink(mast, f), "camp/antenna%d.png" % tier, rec, ["camp_antenna"])
    ruins = split_x(crop(load("camp_ruins")), 4)
    assert len(ruins) == len(CAMP_RUINS), len(ruins)
    for name, im in zip(CAMP_RUINS, ruins):
        save(shrink(im, 0.6), "camp/ruin_%s.png" % name, rec, ["camp_ruins"])
    props = split_x(crop(load("camp_scavenge")), 3)
    assert len(props) == len(CAMP_PROPS), len(props)
    for name, im in zip(CAMP_PROPS, props):
        save(shrink(im, 0.75), "camp/pile_%s.png" % name, rec, ["camp_scavenge"])
    icons = split_x(crop(load("camp_icons")), 2)
    assert len(icons) == len(CAMP_ICONS), len(icons)
    for name, im in zip(CAMP_ICONS, icons):
        save(shrink(im, 12.0 / max(im.size)), "camp/icon_%s.png" % name, rec, ["camp_icons"])
    for out, (n, frame, f) in CAMP_ANIMS.items():
        save(strip(load(n), frame, f), "camp/%s.png" % out, rec, [n])


def main() -> None:
    parts = sys.argv[1:] or ["map", "level", "film", "camp"]
    manifest = BASE / "spritecook-assets.json"
    data = json.loads(manifest.read_text())
    out = data.setdefault("outputs", {})
    for part in parts:
        {"map": build_map, "level": build_level, "film": build_film, "camp": build_camp}[part](out)
    manifest.write_text(json.dumps(data, indent=1) + "\n")


if __name__ == "__main__":
    main()
