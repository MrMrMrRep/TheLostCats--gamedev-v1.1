class_name StaticStrip
extends RefCounted
## The Static map's zones, built the Kingdom Two Crowns way: one long strip
## cut into zones from a recipe. Each zone has its own ground (what the band
## walks on, the water right under its front edge) and its own few backdrop
## layers, whose copies are scattered (seeded, so the same every time)
## instead of repeating on a fixed beat. A zone's far layers are laid out for
## the view over it (StaticScenery `zone`), so the parallax never drags a
## landmark into its neighbour; its ground is fixed to the world (`span`),
## its west edge ragged over the last one's. Only the sky, the moon, the far
## ridges and the hanging rocks run on under all of it.
##   zones(): [name, x0, x1, ground, [layer, ...]]; ground is a file in
##   assets/static/map/ (ground_*.png, tools/static_art.py); a layer is a
##   StaticScenery layer without its zone (added here). Art: map/, level/, camp/.
## West of the tower (x 9,600) is the road of Chapters A-C; east of it,
## Chapter D's (the camp, Static Sally's booth and the wilds past it).

const M := "res://assets/static/map/"
const L := "res://assets/static/level/"
const C := "res://assets/static/camp/"
const ROAD_TOP := 198.0
const GROUND_BOTTOM := 242.0                # ground_*.png: 44 px from the road's top (198)
const RED := Color("ef3a1c")
const TEAL := Color("7fe0cf")

## The tower's east side: Chapter D's part of the map starts here.
const START := 9600.0
## The end of the map (the road's east wall).
const END := 28800.0


static func _my(y: float) -> float:
	return y - 360.0


## A backdrop layer: `tex`, parallax f, scale s, its first copy x px into
## the zone, its bottom `down` px under the road's top (behind the ground;
## negative: up in the sky).
static func _b(tex: String, f: float, s: float, x: float, down: float, extra := {}) -> Dictionary:
	var d := {"tex": tex, "f": Vector2(f, 0), "s": s, "at": Vector2(x, _my(ROAD_TOP + down))}
	d.merge(extra)
	return d


static func _sc(lo: float, hi: float, seed: int) -> Dictionary:
	return {"scatter": Vector3(lo, hi, seed)}


static func zones() -> Array:
	var pylon_light := {"lights": [[Vector2(46, 2), RED, 2.2]]}
	return [
		# the van's road in from the void: asphalt, the old dishes (the only ones this side)
		["the causeway", 0.0, 3400.0, "ground_road.png", [
			_b(M + "peaks_a.png", 0.3, 1.0, 300, 2, _sc(1300, 1900, 101)),
			_b(M + "peaks2_b.png", 0.26, 0.8, 1100, 4, _sc(1500, 2300, 102)),
			_b(M + "dishes_b.png", 0.55, 0.8, 2300, 6),
			_b(M + "pylon.png", 0.6, 0.8, 600, 4, _sc(900, 1500, 103).merged(pylon_light)),
			_b(M + "poles.png", 0.85, 0.8, 200, 8, _sc(700, 1200, 104)),
		]],
		# red poppies on cracked clay, wire poles leaning, rocks floating over the sea
		["poppy marsh", 3400.0, 6600.0, "ground_earth.png", [
			_b(M + "hang_a.png", 0.15, 0.72, 400, -80, _sc(1300, 2100, 111).merged({"bob": Vector2(4, 7.0)})),
			_b(M + "peaks_b.png", 0.38, 0.8, 600, 4, _sc(1400, 2200, 112).merged({"mod": Color(0.85, 0.7, 0.8)})),
			_b(L + "bigpylon_b.png", 0.45, 0.36, 1500, 4, {"lights": [[Vector2(84, 3), RED, 2.4]]}),
			_b(L + "tangle_a.png", 0.7, 0.45, 100, 4, _sc(500, 950, 113).merged({"mod": Color(0.75, 0.7, 0.75)})),
			_b(L + "tangle_b.png", 0.8, 0.5, 450, 6, _sc(700, 1300, 114).merged({"flip": true})),
		]],
		# black rock by the water, the eye watching from the sea, the tower at the end
		["the eye's shore", 6600.0, 9600.0, "ground_basalt.png", [
			_b(M + "peaks2_a.png", 0.34, 0.85, 200, 6, _sc(1400, 2000, 121)),
			# The eye blinks far off, but holds its stare while the band is on its shore.
			_b(M + "eye_open.png", 0.2, 0.8, 1300, 26 - (ROAD_TOP - 172.0), {"tex2": M + "eye_shut.png", "blink": Vector2(7.0, 0.35),
				"watch": Vector2(6600.0, 9600.0)}),
			_b(M + "peaks_b.png", 0.38, 0.7, 900, 4, _sc(1600, 2400, 122).merged({"flip": true, "mod": Color(0.6, 0.7, 0.75)})),
			_b(M + "pylon.png", 0.6, 0.8, 2300, 4, pylon_light),
			_b(M + "poles.png", 0.85, 0.8, 500, 8, _sc(900, 1500, 123)),
		]],
		# past the tower: the road goes on a while, cables on poles
		["far side", START, 11300.0, "ground_road.png", [
			_b(M + "peaks_a.png", 0.3, 0.9, 200, 2, _sc(1200, 1800, 131).merged({"flip": true})),
			_b(M + "poles.png", 0.85, 0.8, 0, 8, _sc(380, 760, 11)),
			_b(M + "pylon.png", 0.6, 0.7, 200, 4, _sc(700, 1300, 12).merged({"mod": Color(0.8, 0.8, 0.85),
				"lights": [[Vector2(46, 2), RED, 2.6]]})),
		]],
		# the camp: old houses on the ridge, the fallen dish behind the Desk
		["village", 11300.0, 14100.0, "ground_earth.png", [
			_b(M + "peaks2_b.png", 0.26, 0.8, 300, 4, _sc(1500, 2100, 141)),
			_b(C + "ruin_shed.png", 0.45, 0.55, 150, 2, _sc(500, 900, 21).merged({"mod": Color(0.45, 0.5, 0.55)})),
			_b(C + "ruin_hut.png", 0.5, 0.6, 420, 3, _sc(600, 1000, 22).merged({"mod": Color(0.5, 0.52, 0.58)})),
			_b(C + "bigdish.png", 0.8, 1.0, 1500, 6, {"mod": Color(0.82, 0.86, 0.92)}),
			_b(M + "poles.png", 0.85, 0.8, 0, 8, _sc(500, 900, 23)),
		]],
		# a few big dishes still turning on rusted ground: the one dish field
		["dish field", 14100.0, 16300.0, "ground_rust.png", [
			_b(M + "peaks_a.png", 0.3, 0.8, 100, 2, _sc(1300, 1900, 151).merged({"mod": Color(0.8, 0.75, 0.8)})),
			_b(M + "dishes_b.png", 0.55, 0.8, 500, 6),
			_b(M + "dishes_a.png", 0.65, 0.9, 1500, 6),
			_b(M + "pylon.png", 0.6, 0.8, 1000, 4, _sc(800, 1300, 33).merged(pylon_light)),
		]],
		# Sally's square: the old cobbles, one big pylon
		["the booth", 16300.0, 18000.0, "ground_cobbles.png", [
			_b(M + "peaks2_a.png", 0.34, 0.8, 200, 6, _sc(1300, 1800, 161).merged({"flip": true})),
			_b(M + "pylon.png", 0.6, 0.9, 400, 4, {"lights": [[Vector2(46, 2), RED, 1.4]]}),
			_b(M + "poles.png", 0.85, 0.8, 100, 8, _sc(300, 600, 41)),
		]],
		# east of the booth (new): a white crust of salt, wide and empty, a man by his car far off
		["salt flats", 18000.0, 21800.0, "ground_salt.png", [
			_b(M + "peaks_b.png", 0.38, 0.6, 500, 2, _sc(1800, 2600, 171).merged({"mod": Color(0.95, 0.85, 0.9)})),
			_b(M + "hang_a.png", 0.12, 0.5, 900, -90, _sc(1600, 2400, 172).merged({"bob": Vector2(3, 8.0), "mod": Color(0.8, 0.85, 0.9)})),
			_b(L + "mancar.png", 0.25, 0.5, 1900, 3),
			_b(L + "bigpylon_a.png", 0.45, 0.3, 3000, 4, {"mod": Color(0.7, 0.75, 0.8), "lights": [[Vector2(112, 3), RED, 3.0]]}),
		]],
		# a forest of cable poles grown over with moss, wires hanging between
		["wire forest", 21800.0, 25200.0, "ground_moss.png", [
			_b(M + "peaks2_b.png", 0.26, 0.9, 200, 4, _sc(1300, 1900, 181).merged({"flip": true, "mod": Color(0.6, 0.75, 0.7)})),
			_b(L + "bigpylon_a.png", 0.4, 0.32, 800, 4, _sc(1300, 2000, 182).merged({"mod": Color(0.6, 0.7, 0.7),
				"lights": [[Vector2(112, 3), RED, 2.0]]})),
			_b(L + "tangle_b.png", 0.55, 0.4, 0, 4, _sc(180, 420, 183).merged({"mod": Color(0.5, 0.62, 0.6)})),
			_b(L + "tangle_a.png", 0.7, 0.5, 150, 4, _sc(260, 560, 184).merged({"mod": Color(0.7, 0.8, 0.78)})),
			_b(L + "tangle_b.png", 0.85, 0.6, 300, 6, _sc(500, 900, 185).merged({"flip": true})),
		]],
		# a town the sea took: its roofs out in the water, the last dish leaning, the road's end
		["drowned town", 25200.0, END, "ground_slate.png", [
			# (src: only their tops, standing in the sea band over the horizon)
			_b(C + "ruin_onair.png", 0.35, 0.5, 300, -12, _sc(900, 1500, 191).merged({"src": Rect2(0, 0, 95, 56),
				"mod": Color(0.4, 0.55, 0.6)})),
			_b(C + "ruin_hut.png", 0.42, 0.6, 600, -12, _sc(700, 1200, 192).merged({"src": Rect2(0, 0, 95, 50),
				"mod": Color(0.45, 0.6, 0.65)})),
			_b(C + "ruin_shed.png", 0.5, 0.65, 100, -10, _sc(800, 1300, 193).merged({"src": Rect2(0, 0, 97, 66),
				"flip": true, "mod": Color(0.5, 0.62, 0.66)})),
			_b(L + "bigdish_b.png", 0.6, 0.45, 2200, -8, {"src": Rect2(0, 0, 158, 200), "flip": true,
				"mod": Color(0.65, 0.75, 0.8)}),
			_b(M + "poles.png", 0.85, 0.8, 400, 8, _sc(900, 1600, 194)),
		]],
	]


## The zones' layers for a map `width` px long: each zone's ground (fixed to
## the world) and backdrop. Zones past the map's end are left out.
static func layers(width: float) -> Array:
	var grounds := []
	var back := []
	for z: Array in zones():
		if z[1] >= width:
			continue
		var span := Vector2(z[1], minf(z[2], width))
		grounds.append({"tex": M + z[3], "f": Vector2.ONE, "at": Vector2(0, _my(GROUND_BOTTOM)), "rep": 256.0, "span": span})
		for l: Dictionary in z[4]:
			var d := l.duplicate()
			d["zone"] = span
			back.append(d)
	# far before near, whichever zone (the order the parallax needs)
	var keyed := []
	for i in back.size():
		keyed.append([back[i]["f"].x, i])
	keyed.sort()
	var out := []
	for k: Array in keyed:
		out.append(back[k[1]])
	return out + grounds


## The zone a world x is in ("" off the map).
static func zone_at(x: float) -> String:
	for z: Array in zones():
		if x >= z[1] and x < z[2]:
			return z[0]
	return ""
