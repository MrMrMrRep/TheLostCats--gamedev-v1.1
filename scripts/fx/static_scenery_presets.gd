class_name StaticSceneryPresets
extends RefCounted
## The layer lists StaticScenery draws (see its header for the keys), back to
## front. The art is SpriteCook's, composed by tools/static_art.py.
##   map        the Static overworld (scenes/world/static_map.tscn): a starry
##              ink sky, the green moon, hanging rocks, teal ridges and coral
##              peaks in a void sea, the eye, pylons, dishes, poles, the road
##   r1 .. r5   Sync Signal's rooms (one mood each): a dusk sky, pylons, dish
##              arrays, cable poles, a man by his car, a red flower field

const M := "res://assets/static/map/"
const L := "res://assets/static/level/"

## Where the Static map's road and water sit (world px; the floor is at FLOOR).
const MAP_ROAD_TOP := 198.0
const MAP_FLOOR := 216.0
const MAP_WATER := 290.0
const MAP_HORIZON := 172.0
const MAP_TOWER_DOOR := Vector2(62, 222)    # the doorway in tower.png (px)
const MAP_TOWER_X := 9360.0                 # tower.png's left edge (the map went on east of it in Chapter D)
const MAP_VIEW := Vector2(640, 360)         # the map's 1x view: its layers are laid out for it (StaticScenery.base_view)
const MAP_OVERSCAN := 60.0                  # px of sky and sea past the map's top and bottom: the 80% zoom's view (450 high)

const RED := Color("ef3a1c")
const TEAL := Color("7fe0cf")


static func layers(preset: StringName, size: Vector2) -> Array:
	match preset:
		&"map":
			return _map(size)
		&"r1":
			return _r1(size)
		&"r2":
			return _r2(size)
		&"r3":
			return _r3(size)
		&"r4":
			return _r4(size)
		&"r5":
			return _r5(size)
	return []


## y of a bottom edge given as a world y on a 360-high map.
static func _my(world_y: float) -> float:
	return world_y - 360.0


static func _map(size: Vector2) -> Array:
	var w := size.x
	var out := [
		{"tex": M + "sky.png", "f": Vector2(0.02, 0), "at": Vector2(0, _my(288)), "rep": 896.0},
		# over the sky's top (a zoomed-out view): more of its starry top rows
		{"tex": M + "sky.png", "src": Rect2(0, 0, 896, 120), "f": Vector2(0.02, 0), "at": Vector2(0, _my(0)), "rep": 896.0},
		{"tex": M + "moon.png", "f": Vector2(0.03, 0), "s": 0.75, "at": Vector2(360, _my(214))},
		{"tex": M + "hang_b.png", "f": Vector2(0.06, 0), "s": 0.7, "at": Vector2(40, _my(120)), "rep": 1500.0,
			"bob": Vector2(3, 9.0), "mod": Color(0.75, 0.8, 0.85)},
		{"tex": M + "far_b.png", "f": Vector2(0.08, 0), "at": Vector2(150, _my(MAP_HORIZON + 2)), "rep": 820.0, "mod": Color(0.8, 0.85, 0.9)},
		{"tex": M + "far_a.png", "f": Vector2(0.1, 0), "at": Vector2(520, _my(MAP_HORIZON + 4)), "rep": 1100.0},
		# the void sea up to the road: still, a lighter line at the horizon
		{"grad": [Color("2a4b49"), Color("1f3132")], "h": 40.0, "at": Vector2(0, _my(MAP_ROAD_TOP + 10)), "f": Vector2(1, 0)},
		{"grad": [Color("466a6b"), Color("2a4b49")], "h": 2.0, "at": Vector2(0, _my(MAP_HORIZON - 6)), "f": Vector2(1, 0)},
		{"tex": M + "hang_a.png", "f": Vector2(0.15, 0), "s": 0.72, "at": Vector2(700, _my(118)), "rep": 1700.0, "bob": Vector2(4, 7.0)},
		{"tex": M + "eye_open.png", "tex2": M + "eye_shut.png", "f": Vector2(0.2, 0), "s": 0.8, "at": Vector2(1150, _my(MAP_HORIZON + 26)),
			"rep": 2300.0, "blink": Vector2(7.0, 0.35)},
		{"tex": M + "peaks2_b.png", "f": Vector2(0.26, 0), "s": 0.8, "at": Vector2(-60, _my(MAP_ROAD_TOP + 4)), "rep": 1900.0},
		{"tex": M + "peaks_a.png", "f": Vector2(0.3, 0), "at": Vector2(560, _my(MAP_ROAD_TOP + 2)), "rep": 1500.0},
		{"tex": M + "peaks2_a.png", "f": Vector2(0.34, 0), "s": 0.85, "at": Vector2(1250, _my(MAP_ROAD_TOP + 6)), "rep": 2100.0},
		{"tex": M + "peaks_b.png", "f": Vector2(0.38, 0), "s": 0.8, "at": Vector2(1900, _my(MAP_ROAD_TOP + 4)), "rep": 2500.0},
		{"tex": M + "dishes_b.png", "f": Vector2(0.55, 0), "s": 0.8, "at": Vector2(380, _my(MAP_ROAD_TOP + 6)), "rep": 1600.0},
		{"tex": M + "pylon.png", "f": Vector2(0.6, 0), "s": 0.8, "at": Vector2(140, _my(MAP_ROAD_TOP + 4)), "rep": 900.0,
			"lights": [[Vector2(46, 2), RED, 2.2]]},
		{"tex": M + "dishes_a.png", "f": Vector2(0.65, 0), "s": 0.9, "at": Vector2(1100, _my(MAP_ROAD_TOP + 6)), "rep": 1600.0},
		{"tex": M + "poles.png", "f": Vector2(0.85, 0), "s": 0.8, "at": Vector2(700, _my(MAP_ROAD_TOP + 8)), "rep": 1300.0},
		{"tex": M + "road.png", "f": Vector2.ONE, "at": Vector2(0, _my(MAP_ROAD_TOP + 144)), "rep": 256.0},
		{"tex": M + "tower.png", "f": Vector2.ONE, "at": Vector2(MAP_TOWER_X, _my(MAP_FLOOR + 4)),
			"lights": [[Vector2(52, 2), RED, 1.6], [Vector2(62, 205), TEAL, 3.0]]},
		{"tex": M + "fore.png", "f": Vector2(1.35, 0), "at": Vector2(0, _my(318 + 145)), "rep": 512.0, "front": true,
			"mod": Color(0.7, 0.75, 0.78)},
	]
	# east of the tower (Chapter D): the zones of StaticStrip, behind the road
	var road := out.find_custom(func(l: Dictionary) -> bool: return String(l.get("tex", "")).ends_with("road.png"))
	var strip := StaticStrip.layers(w)
	for i in strip.size():
		out.insert(road + i, strip[i])
	return out


# --- Sync Signal: one mood per room ------------------------------------------------------------
# Levels look through a 2x camera (320 x 180 world px). The skies (512 x 288)
# hang furthest back, their horizon just over the floor (FLOOR px above the
# room's bottom); the props are drawn at half size, so their pixels match the
# band's, standing on the horizon behind the play; the front flowers slide by
# faster than the floor.

const FLOOR := -72.0

static func _sky(n: int, horizon_up: float) -> Dictionary:
	return {"tex": L + "sky%d.png" % n, "f": Vector2(0.1, 0.1), "at": Vector2(-6, FLOOR + horizon_up)}


static func _p(tex: String, f: float, x: float, up: float, s := 0.5, extra := {}) -> Dictionary:
	var d := {"tex": L + tex, "f": Vector2(f, f), "s": s, "at": Vector2(x, FLOOR + up)}
	d.merge(extra)
	return d


## Under the floor line it falls away into the dark (the phase floors' void,
## the pits), and dark flowers slide by in front.
static func _front() -> Array:
	return [{"grad": [Color(0.08, 0.02, 0.02, 0.0), Color("141516")], "h": 80.0, "at": Vector2(0, 0), "f": Vector2.ONE},
		{"tex": L + "flowers_b.png", "f": Vector2(1.3, 1.0), "s": 0.5, "at": Vector2(0, 30), "rep": 256.0, "front": true,
			"mod": Color(0.42, 0.3, 0.32)}]


static func _r1(_size: Vector2) -> Array:
	return [
		_sky(1, 43),
		_p("mancar.png", 0.15, 300, 20),
		_p("bigpylon_b.png", 0.3, 120, 14, 0.4, {"rep": 520.0, "mod": Color(0.8, 0.55, 0.45), "lights": [[Vector2(84, 3), RED, 2.0]]}),
		_p("bigpylon_a.png", 0.45, 340, 8, 0.5, {"rep": 760.0, "lights": [[Vector2(112, 3), RED, 2.4]]}),
		_p("tangle_a.png", 0.6, 60, 4, 0.45, {"rep": 300.0, "mod": Color(0.85, 0.62, 0.5)}),
		_p("tangle_b.png", 0.6, 210, 4, 0.45, {"rep": 300.0, "flip": true, "mod": Color(0.85, 0.62, 0.5)}),
		_p("flowers_a.png", 0.8, 0, 2, 0.5, {"rep": 256.0, "mod": Color(0.8, 0.62, 0.55)}),
	] + _front()


static func _r2(_size: Vector2) -> Array:
	return [
		_sky(2, 30),
		_p("mancar.png", 0.15, 60, 24),
		_p("bigpylon_a.png", 0.3, 20, 16, 0.5, {"mod": Color(0.7, 0.5, 0.45), "lights": [[Vector2(112, 3), RED, 1.8]]}),
		_p("bigpylon_b.png", 0.45, 250, 10, 0.7, {"flip": true, "lights": [[Vector2(84, 3), RED, 2.6]]}),
		_p("tangle_a.png", 0.6, 140, 4, 0.45, {"rep": 340.0, "mod": Color(0.8, 0.55, 0.5)}),
		_p("flowers_a.png", 0.8, 0, 2, 0.5, {"rep": 256.0, "mod": Color(0.7, 0.5, 0.45)}),
	] + _front()


static func _r3(_size: Vector2) -> Array:
	return [
		_sky(3, 110),
		_p("mancar.png", 0.18, 180, 6, 0.5, {"flip": true}),
		_p("bigdish_b.png", 0.3, 420, 8, 0.5, {"mod": Color(0.75, 0.55, 0.45)}),
		_p("tangle_b.png", 0.55, 40, -18, 0.45, {"rep": 280.0, "mod": Color(0.85, 0.6, 0.5)}),
		_p("bigpylon_b.png", 0.45, 300, -10, 0.45, {"rep": 640.0, "lights": [[Vector2(84, 3), RED, 2.2]]}),
		_p("flowers_a.png", 0.8, 0, -22, 0.5, {"rep": 256.0, "mod": Color(0.75, 0.55, 0.45)}),
	] + _front()


static func _r4(_size: Vector2) -> Array:
	return [
		_sky(4, 58),
		_p("bigdish_a.png", 0.25, 100, 14, 0.3, {"rep": 210.0, "mod": Color(0.55, 0.55, 0.65)}),
		_p("bigdish_b.png", 0.4, 260, 8, 0.45, {"rep": 460.0, "flip": true}),
		_p("bigpylon_a.png", 0.55, 520, 4, 0.45, {"rep": 820.0, "lights": [[Vector2(112, 3), RED, 1.6]]}),
		_p("tangle_a.png", 0.7, 200, 2, 0.45, {"rep": 420.0}),
	] + _front()


static func _r5(_size: Vector2) -> Array:
	return [
		_sky(5, 130),
		_p("bigpylon_b.png", 0.35, 30, 20, 0.5, {"rep": 520.0, "lights": [[Vector2(84, 3), RED, 2.0]]}),
		_p("flowers_a.png", 0.55, 0, 6, 0.5, {"rep": 256.0, "mod": Color(0.85, 0.8, 0.8)}),
		_p("tangle_a.png", 0.6, 210, 4, 0.45, {"rep": 330.0, "mod": Color(0.95, 0.9, 0.9)}),
		_p("flowers_b.png", 0.8, 0, 2, 0.5, {"rep": 256.0}),
	] + _front()
