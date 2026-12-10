#!/usr/bin/env python3
"""One-off edit of the levels (2026-12-10): every band member has one skill
(the special, K); the instrument (L) only plays the instrument now. Text
edits only, so the hand edits in the scenes stay. Safe to run twice.

    python3 -I tools/scene_edits/2026_12_10_one_skill.py

abilities_test.tscn
- JOEP: the camera (only his shockwave reached it) gets a wall plug by the
  floor, outside its view: hack the plug.
- THE GERM: the 0.6 s timed gate (Drumbeat Master) is an ordinary gate: the
  lever opens it for good.
- NIKKI: no grapple hooks; her bridge (K) crosses the pit, up + K the wall.
- The signs say what each one's single skill does (glass: The Germ now).
venue_puzzle.tscn: the signs (the ramp is K, The Germ breaks the glass,
Geoff talks the bouncer round with K).
"""
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


def node(s, name):
    m = re.search(r'\[node name="%s" type="[^"]+" parent="[^"]*"[^\]]*\]\n' % re.escape(name), s)
    assert m, name
    end = s.find("\n\n", m.end())
    return m.start(), m.end(), (len(s) if end < 0 else end)


def set_hint(s, name, text):
    a, b, e = node(s, name)
    body = s[b:e]
    body = re.sub(r'hint = "(?:[^"\\]|\\.)*"', 'hint = "%s"' % text, body, flags=re.S)
    return s[:b] + body + s[e:]


def drop(s, name):
    if re.search(r'\[node name="%s" ' % re.escape(name), s) is None:
        return s
    a, b, e = node(s, name)
    return s[:a] + s[e + 2:]


def abilities():
    p = ROOT / "scenes/levels/abilities_test.tscn"
    s = p.read_text()
    s = set_hint(s, "SignJOEP", "Special (K): hack what's in reach, even\nthrough a wall plug: the panel up there,\nand the camera (its plug's by the floor).")
    s = set_hint(s, "SignJAY", "Special (K): lift the flight case and\nthrow it (K again), or throw a mate up.\nThe glass: only The Germ's rage punch\nbreaks it.")
    s = set_hint(s, "SignTHEGERM", "Special (K): rage punch, through rats,\ncrates and glass (in the air: a slam).\nThe lever opens the gate.")
    s = set_hint(s, "SignNIKKI", "Special (K): a bridge of notes for\neveryone across the pit; hold up for\nstairs over the wall.")
    s = set_hint(s, "SignGEOFF", "Special (K): the voice and the charm:\nbouncers, security, sound guys, staff\ndoors. Not rats. And Geoff buys cheaper.")
    if 'name="CameraPlug"' not in s:
        a, b, e = node(s, "Camera")
        s = s[:e] + '\n\n[node name="CameraPlug" type="Node2D" parent="Rooms/Hall"]\nposition = Vector2(1164, 276)\nscript = ExtResource("12_afbtb")\ntarget = NodePath("../Camera")' + s[e:]
    a, b, e = node(s, "TimedGate")
    body = s[b:e].replace('script = ExtResource("18_7dcle")', 'script = ExtResource("14_ofcga")')
    body = "\n".join(l for l in body.split("\n") if not l.startswith("open_time"))
    s = s[:b] + body + s[e:]
    s = drop(s, "PitHook")
    s = drop(s, "WallHook")
    for rid in ("18_7dcle", "20_yppcr"):
        if f'ExtResource("{rid}")' not in s:
            s = re.sub(r'\[ext_resource [^\]]*id="%s"\]\n' % rid, "", s)
    p.write_text(s)


def venue():
    p = ROOT / "scenes/levels/venue_puzzle.tscn"
    s = p.read_text()
    s = s.replace("Nikki plays a ramp of notes (up + L) onto the shelf", "Nikki plays a ramp of notes (up + K) onto the shelf")
    s = s.replace("Joep hacks the fuse box (K). Jay's slap bass (L) breaks the glass.\nGeoff charms the bouncer (L).",
                  "Joep hacks the fuse box (K). The Germ's rage punch (K) breaks the glass.\nGeoff talks the bouncer round (K).")
    p.write_text(s)


if __name__ == "__main__":
    abilities()
    venue()
