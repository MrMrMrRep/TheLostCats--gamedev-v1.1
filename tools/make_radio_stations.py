"""The van radio's stations, from the user's recorded broadcasts (2026-12-12).

Each broadcast becomes 60 s Ogg Vorbis pieces (mono, 22 kHz, ~30 kbps: car
radio), in audio/stations/<station>/<broadcast>_<piece>.ogg. Godot doesn't
import that folder (.gdignore) and the web build doesn't pack it: the game
loads one piece at a time (VanRadio, RadioTuner): from the folder when it runs
from the project, else over HTTP from the web build (the Web workflow copies the
folder next to index.html). The station list with every piece's exact length
goes to resources/radio/stations.json.

The sources (the .m4a files, ~330 MB) are not in the repository. Name the
folder that holds them:

    python3 -I tools/make_radio_stations.py /path/to/the/m4a/files

Stations (dial order; channel 5 is "off", no file):
  1 ChillX 69.7 FM   The Slow Lane, then the 8-bit broadcast, then again
  2 Pixel FM         Saturday Selects
  3 Space FM         the 8-bit broadcast
  4 Dance Dance Retribution (DDR)   the 8-bit broadcast
"""
import json
import os
import shutil
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "audio", "stations")
LIST = os.path.join(ROOT, "resources", "radio", "stations.json")
PIECE = 60.0

STATIONS = [
    {"id": "chillx", "name": "ChillX 69.7 FM", "broadcasts": [
        {"title": "The Slow Lane", "file": "ChillX_69.7_FM_The_Slow_Lane.m4a"},
        {"title": "8-bit", "file": "CHILLX_8bit_converted_by_soundandgo.com_.m4a"}]},
    {"id": "pixel_fm", "name": "Pixel FM", "broadcasts": [
        {"title": "Saturday Selects", "file": "PIXEL_FM_Saturday_Selects.m4a"}]},
    {"id": "space_fm", "name": "Space FM", "broadcasts": [
        {"title": "8-bit", "file": "Space_FM_8bit_converted_by_soundandgo.com_.m4a"}]},
    {"id": "ddr", "name": "Dance Dance Retribution (DDR)", "broadcasts": [
        {"title": "8-bit", "file": "DDR_8bit_converted_by_soundandgo.com_.m4a"}]},
]


def find(src_dirs, name):
    for d in src_dirs:
        for dirpath, _, files in os.walk(d):
            for f in files:
                if f.endswith(name):            # uploads get a prefix ("f34fb4d2-ChillX...")
                    return os.path.join(dirpath, f)
    sys.exit("missing source: " + name)


def duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


def main():
    src_dirs = sys.argv[1:]
    if not src_dirs:
        sys.exit(__doc__)
    if os.path.isdir(OUT):
        shutil.rmtree(OUT)
    os.makedirs(OUT)
    open(os.path.join(OUT, ".gdignore"), "w").close()
    stations = []
    for st in STATIONS:
        os.makedirs(os.path.join(OUT, st["id"]))
        broadcasts = []
        for b, bc in enumerate(st["broadcasts"]):
            src = find(src_dirs, bc["file"])
            pattern = os.path.join(OUT, st["id"], "%d_%%03d.ogg" % b)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-vn", "-ac", "1", "-ar", "22050",
                            "-c:a", "libvorbis", "-q:a", "0", "-f", "segment", "-segment_time", str(PIECE),
                            "-reset_timestamps", "1", pattern], check=True)
            pieces = sorted(f for f in os.listdir(os.path.join(OUT, st["id"])) if f.startswith("%d_" % b))
            lengths = [round(duration(os.path.join(OUT, st["id"], f)), 3) for f in pieces]
            broadcasts.append({"title": bc["title"], "seconds": round(sum(lengths), 3), "pieces": lengths})
            print(st["id"], b, bc["title"], "%d pieces, %.0f s" % (len(lengths), sum(lengths)))
        stations.append({"id": st["id"], "name": st["name"], "broadcasts": broadcasts})
    os.makedirs(os.path.dirname(LIST), exist_ok=True)
    with open(LIST, "w") as f:
        json.dump({"piece_seconds": PIECE, "stations": stations}, f, indent=1)
        f.write("\n")
    total = sum(os.path.getsize(os.path.join(dp, f)) for dp, _, fs in os.walk(OUT) for f in fs)
    print("audio/stations: %.1f MB" % (total / 1e6))


if __name__ == "__main__":
    main()
