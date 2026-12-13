class_name StaticStrip
extends RefCounted
## The Static map east of the tower (Chapter D), built the Kingdom Two Crowns
## way: one long strip, cut into zones from a recipe, each zone a few layers
## whose copies are scattered (seeded, so the same every time) instead of
## repeating on a fixed beat. The zones' far layers are laid out for the view
## over them (StaticScenery `zone`), so the parallax never drags a zone's
## landmark into its neighbour. The map's own layers (sky, moon, ridges,
## road) run on under all of it: the look stays the Static map's.
##   ZONES: [name, x0, x1, [layer, ...]]; a layer is a StaticScenery layer
##   without its zone (added here). Art: assets/static/map/ and camp/.

const M := "res://assets/static/map/"
const C := "res://assets/static/camp/"
const ROAD_TOP := 198.0
const RED := Color("ef3a1c")
const TEAL := Color("7fe0cf")

## Where the strip starts: the tower's east side.
const START := 9600.0


static func _my(y: float) -> float:
	return y - 360.0


static func zones() -> Array:
	return [
		["far side", START, 11300.0, [
			{"tex": M + "poles.png", "f": Vector2(0.85, 0), "s": 0.8, "at": Vector2(0, _my(ROAD_TOP + 8)),
				"scatter": Vector3(380, 760, 11)},
			{"tex": M + "pylon.png", "f": Vector2(0.6, 0), "s": 0.7, "at": Vector2(200, _my(ROAD_TOP + 4)),
				"scatter": Vector3(700, 1300, 12), "mod": Color(0.8, 0.8, 0.85), "lights": [[Vector2(46, 2), RED, 2.6]]},
		]],
		["village", 11300.0, 14100.0, [
			# old houses far off on the ridge, dark against the sea
			{"tex": C + "ruin_shed.png", "f": Vector2(0.45, 0), "s": 0.55, "at": Vector2(150, _my(ROAD_TOP + 2)),
				"scatter": Vector3(500, 900, 21), "mod": Color(0.45, 0.5, 0.55)},
			{"tex": C + "ruin_hut.png", "f": Vector2(0.5, 0), "s": 0.6, "at": Vector2(420, _my(ROAD_TOP + 3)),
				"scatter": Vector3(600, 1000, 22), "mod": Color(0.5, 0.52, 0.58)},
			# the fallen dish: the camp's landmark, behind the Desk
			{"tex": C + "bigdish.png", "f": Vector2(0.8, 0), "at": Vector2(1500, _my(ROAD_TOP + 6)), "mod": Color(0.82, 0.86, 0.92)},
			{"tex": M + "poles.png", "f": Vector2(0.85, 0), "s": 0.8, "at": Vector2(0, _my(ROAD_TOP + 8)),
				"scatter": Vector3(500, 900, 23)},
		]],
		["dish field", 14100.0, 16300.0, [
			{"tex": M + "dishes_b.png", "f": Vector2(0.55, 0), "s": 0.8, "at": Vector2(0, _my(ROAD_TOP + 6)),
				"scatter": Vector3(520, 900, 31)},
			{"tex": M + "dishes_a.png", "f": Vector2(0.65, 0), "s": 0.9, "at": Vector2(180, _my(ROAD_TOP + 6)),
				"scatter": Vector3(640, 1100, 32)},
			{"tex": M + "pylon.png", "f": Vector2(0.6, 0), "s": 0.8, "at": Vector2(300, _my(ROAD_TOP + 4)),
				"scatter": Vector3(600, 1000, 33), "lights": [[Vector2(46, 2), RED, 2.2]]},
		]],
		["the booth", 16300.0, 18000.0, [
			{"tex": M + "pylon.png", "f": Vector2(0.6, 0), "s": 0.9, "at": Vector2(400, _my(ROAD_TOP + 4)),
				"lights": [[Vector2(46, 2), RED, 1.4]]},
			{"tex": M + "poles.png", "f": Vector2(0.85, 0), "s": 0.8, "at": Vector2(100, _my(ROAD_TOP + 8)),
				"scatter": Vector3(300, 600, 41)},
		]],
	]


## The strip's layers for a map `width` px long (none if it ends at the tower).
static func layers(width: float) -> Array:
	var out := []
	for z: Array in zones():
		if z[1] >= width:
			continue
		for l: Dictionary in z[3]:
			var d := l.duplicate()
			d["zone"] = Vector2(z[1], minf(z[2], width))
			out.append(d)
	return out


## The zone a world x is in ("" west of the strip).
static func zone_at(x: float) -> String:
	for z: Array in zones():
		if x >= z[1] and x < z[2]:
			return z[0]
	return ""
