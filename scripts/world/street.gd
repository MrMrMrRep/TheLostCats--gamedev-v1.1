@tool
class_name WorldStreet
extends Node2D
## The street the band walks on and its edge toward the water, across the whole
## map. In town: cobbles, curb, stone quay wall, iron railing and bollards.
## Outside town: a motorway with a median barrier, edge lines, a hard shoulder,
## a guardrail and a grass verge down to the ditch.
## Origin at x 0, y = the street line (the band's feet).

@export var map_width := 3840.0
@export var map_min := 0.0
@export var town := Vector2(1100, 3640)
@export var kit_span := Vector2.ZERO        ## world x range with the canal-kit street (pavement, cobbles, quay)
@export var kit_roads: Array[Vector2] = []  ## parts of kit_span with an asphalt road instead of cobbles (the ring, hotels, industry)

const STREET_H := 14.0
const EDGE_H := 36.0                        # town: sidewalk + curb + quay wall, down to the water
const ROAD_H := 27.0                        # outside town: carriageway + hard shoulder
const VERGE_H := 11.0                       # grass verge from the guardrail down to the ditch
const ROAD_WATER := ROAD_H + VERGE_H        # outside town the ditch starts this far down
## SpriteCook strips, 1 texel = 1 world px, tiled along the street.
const SETTS := preload("res://assets/sprites/world/canal/setts.png")
const CURB_SETT := preload("res://assets/sprites/world/canal/curb.png")
const WALL := preload("res://assets/sprites/world/canal/wall.png")
const PAVER := preload("res://assets/sprites/world/canal/paver.png")
const CURB_ROAD := preload("res://assets/sprites/world/canal/curb_road.png")
const ASPHALT := preload("res://assets/sprites/world/canal/asphalt.png")
const BRIDGE := preload("res://assets/sprites/world/canal/bridge_span.png")
const SETTS_H := 16.0
const CURB_H := 4.0
const WALL_H := 16.0
const PAVER_H := 10.0
const ROAD_CURB_H := 3.0
const ASPHALT_H := 7.0                      # 10 + 3 + 7 + 16 = the 36 down to the water
const BRIDGE_DECK := 25.0                   # source row that sits on the street line
const BRIDGE_ARCH := 51.0                   # source row where the arch opens
## The canal-kit street, art px from the street line down (CanalRow.LIFT of
## pavement lies behind the band's feet): pavement, kerb, cobbles, the quay's
## coping stones and its wall down to the water at EDGE_H.
const KIT_PAVER := preload("res://assets/sprites/world/canal2/paver.png")
const KIT_SETTS := preload("res://assets/sprites/world/canal2/setts.png")
const KIT_WALL := preload("res://assets/sprites/world/canal2/quay_wall.png")
const KIT_KERB := 14                        # pavement -LIFT..14, kerb 14..17
const KIT_SETTS_Y := 17                     # cobbles 17..46
const KIT_COPING := 46                      # coping 46..50, wall 50..72
const KIT_WALL_Y := 50


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED   # the v3 street strip repeats
	set_process(not Engine.is_editor_hint())


var _win := Vector2(-INF, INF)              # world x range drawn last (ViewWindow): only near the camera


func _process(_delta: float) -> void:
	if ViewWindow.stale(self, _win):
		queue_redraw()


func _draw() -> void:
	_win = ViewWindow.range_for(self)
	# Town: the v3 street (pavement tiles, kerb, cobbles, quay with bollards
	# and mooring rings), one baked strip repeated along the town, under the
	# canal-kit street where that runs (now the whole town). Only near the camera.
	var a := maxf(town.x, _win.x)
	var b := minf(town.y, _win.y)
	var kit_covers := kit_span != Vector2.ZERO and kit_span.x <= town.x and kit_span.y >= town.y
	if WorldPalette.V3:
		if not kit_covers and b > a:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			for seg: V3Art in segments():
				var t := seg.texture()
				if t and seg.origin.x * 0.5 < b and (seg.origin.x + t.get_width()) * 0.5 > a:
					draw_texture(t, Vector2(seg.origin))
			draw_set_transform(Vector2.ZERO)
			_draw_town_surfaces(a, b)
		if kit_span != Vector2.ZERO:
			_draw_kit_street(maxf(kit_span.x, a), minf(kit_span.y, b))
	elif b > a:
		_draw_town_legacy(a, b)
	# Outside town the motorway (two lanes each way), and where it meets the
	# city's street the tapers (RoadLanes.WEST / EAST).
	_draw_motorway(maxf(map_min - 400.0, _win.x), minf(RoadLanes.WEST.x, _win.y))
	_draw_motorway(maxf(RoadLanes.EAST.y, _win.x), minf(map_width + 400.0, _win.y))
	_draw_taper(maxf(RoadLanes.WEST.x, _win.x), minf(town.x, _win.y))
	_draw_taper(maxf(town.y, _win.x), minf(RoadLanes.EAST.y, _win.y))


## The motorway over [x0, x1]: behind us the westbound carriageway (two lanes,
## hazier), the concrete median barrier (the band walks along its foot), our
## eastbound carriageway (two lanes), a hard shoulder, a steel guardrail and a
## grass verge down to the ditch.
func _draw_motorway(x0: float, x1: float) -> void:
	if x1 <= x0:
		return
	var p := WorldPalette
	var w := x1 - x0
	var far := RoadLanes.MW_FAR
	var far_road := p.ROAD.lerp(p.HAZE, 0.3)
	draw_rect(Rect2(x0, far.x - 1.0, w, 1), p.GRASS[1].lerp(p.HAZE, 0.4))         # verge edge
	draw_rect(Rect2(x0, far.x, w, far.y - far.x), far_road)
	draw_rect(Rect2(x0, far.x + 1.0, w, 1), p.WHITE.lerp(far_road, 0.45))          # edge line by the verge
	draw_rect(Rect2(x0, far.y - 1.0, w, 1), p.WHITE.lerp(far_road, 0.4))           # edge line by the median
	_dashes(x0, x1, (far.x + far.y) * 0.5, 8.0, 24.0, p.WHITE.lerp(far_road, 0.5)) # lane line
	draw_rect(Rect2(x0, -3, w, 3), WorldPalette.W3)                                # median barrier
	draw_rect(Rect2(x0, -3, w, 1), WorldPalette.W4)
	draw_rect(Rect2(x0, 0, w, ROAD_H), p.ROAD)
	draw_rect(Rect2(x0, 1, w, 1), p.WHITE.lerp(p.ROAD, 0.25))                      # edge line by the median
	_dashes(x0, x1, 11.0, 9.0, 36.0, p.WHITE.lerp(p.ROAD, 0.3))                    # lane line (3 : 9)
	draw_rect(Rect2(x0, 21, w, 1), p.WHITE.lerp(p.ROAD, 0.2))                      # edge line by the shoulder
	draw_rect(Rect2(x0, 22, w, ROAD_H - 22), p.ROAD.lightened(0.06))               # hard shoulder
	draw_rect(Rect2(x0, ROAD_H, w, VERGE_H), p.GRASS[0])
	draw_rect(Rect2(x0, ROAD_H, w, 1), p.GRASS[1])
	draw_rect(Rect2(x0, ROAD_H - 2, w, 2), WorldPalette.R3)                        # guardrail
	draw_rect(Rect2(x0, ROAD_H - 2, w, 1), WorldPalette.W4)
	var xp := x0 - fposmod(x0, 12.0)
	while xp < x1:
		draw_rect(Rect2(maxf(xp, x0), ROAD_H, 1, 3), WorldPalette.R1)
		xp += 12
	_motorway_details(x0, x1)


func _dashes(x0: float, x1: float, y: float, on: float, every: float, c: Color) -> void:
	var x := x0 - fposmod(x0, every)
	while x < x1:
		var s0 := maxf(x, x0)
		var s1 := minf(x + on, x1)
		if s1 > s0:
			draw_rect(Rect2(s0, y, s1 - s0, 1), c)
		x += every


## Where the motorway meets the city's street, column by column: the
## westbound carriageway sweeps down towards the street, the median ends,
## each carriageway's two lanes merge into one (the lane line stops) and a
## footpath grows in above the road, until it's the town's road with one
## lane each way (RoadLanes).
func _draw_taper(x0: float, x1: float) -> void:
	if x1 <= x0:
		return
	var p := WorldPalette
	var far := RoadLanes.MW_FAR
	var road := RoadLanes.TOWN_ROAD
	var mid := (road.x + road.y) * 0.5
	var lift := CanalRow.LIFT * 0.5
	var x := floorf(x0)
	while x < x1:
		var cw := minf(1.0, x1 - x)
		var t := 1.0 - RoadLanes.motorway_weight(x + cw * 0.5)    # 0 motorway .. 1 town
		var f0 := roundf(lerpf(far.x, road.x, t))
		var f1 := roundf(lerpf(far.y, mid, t))
		var n0 := roundf(lerpf(0.0, mid, t))
		var n1 := roundf(lerpf(21.0, road.y, t))
		var sh := roundf(lerpf(ROAD_H, road.y, t))
		var tint := p.ROAD.lerp(p.HAZE, 0.3 * (1.0 - t))
		if f0 > -lift:                      # the footpath appears above the road
			draw_rect(Rect2(x, -lift, cw, f0 - 1.0 + lift), p.R3.lerp(p.W3, 0.35))
			draw_rect(Rect2(x, f0 - 2.0, cw, 1), p.W4)                          # kerb
		draw_rect(Rect2(x, f0, cw, f1 - f0), tint)                              # westbound
		if n0 - f1 >= 1.0:                  # what's left of the median
			draw_rect(Rect2(x, f1, cw, n0 - f1), WorldPalette.W3)
			draw_rect(Rect2(x, f1, cw, 1), WorldPalette.W4)
		draw_rect(Rect2(x, n0, cw, n1 - n0), p.ROAD)                            # eastbound
		if sh > n1:
			draw_rect(Rect2(x, n1, cw, sh - n1), p.ROAD.lightened(0.06))        # the shoulder narrows away
		draw_rect(Rect2(x, maxf(sh, n1), cw, ROAD_WATER - maxf(sh, n1)), p.GRASS[0])
		if t < 0.5 and fposmod(x, 27.0) < 8.0:   # lane lines until the lanes have merged
			draw_rect(Rect2(x, roundf((f0 + f1) * 0.5), cw, 1), p.WHITE.lerp(tint, 0.5))
		if t < 0.5 and fposmod(x, 36.0) < 9.0:
			draw_rect(Rect2(x, roundf(lerpf(11.0, (n0 + n1) * 0.5, t)), cw, 1), p.WHITE.lerp(p.ROAD, 0.3))
		if t >= 0.5 and fposmod(x, 36.0) < 18.0:  # then the town's centre line
			draw_rect(Rect2(x, roundf(f1), cw, 1), p.W4)
		if f0 <= -lift:                     # the edge line, until the footpath's kerb takes over
			draw_rect(Rect2(x, f0, cw, 1), p.WHITE.lerp(tint, 0.4))
		x += cw


## Cobble setts along the old town and the canal belt, concrete pavers and
## asphalt on the ring, and the same stone quay wall wherever the canal is.
## A canal opening is a bridge (iron rail, one arch) instead of the wall.
func _draw_town_surfaces(a: float, b: float) -> void:
	var holes := _bridge_spans()
	var centre := _centre_span()
	var canal := _canal_span()
	var cuts: Array[float] = [a, b, centre.x, centre.y, canal.x, canal.y]
	for hole: Vector2 in holes:
		cuts.append(hole.x)
		cuts.append(hole.y)
	cuts.sort()
	var xs: Array[float] = []
	for x: float in cuts:
		if xs.is_empty() or x > xs[-1] + 0.5:
			xs.append(x)
	for i in xs.size() - 1:
		var x0 := xs[i]
		var x1 := xs[i + 1]
		if x1 - x0 < 1.0 or _covered(x0, holes):
			continue
		_draw_piece(x0, x1, centre, canal)
	for hole: Vector2 in holes:
		var x0 := maxf(hole.x, a)
		var x1 := minf(hole.y, b)
		if x1 - x0 > 1.0 and not _in_kit(x0):
			_draw_bridge(x0, x1)


func _in_kit(x: float) -> bool:
	return kit_span != Vector2.ZERO and x >= kit_span.x and x < kit_span.y


func _covered(x: float, holes: Array) -> bool:
	for hole: Vector2 in holes:
		if x >= hole.x and x < hole.y:
			return true
	return false


func _draw_piece(a: float, b: float, centre: Vector2, canal: Vector2) -> void:
	if b - a < 1.0:
		return
	var mid := (a + b) * 0.5
	var on_centre := mid >= centre.x and mid < centre.y
	var on_canal := mid >= canal.x and mid < canal.y
	if on_centre:
		_tile(SETTS, a, 0.0, b - a, SETTS_H)
		_tile(CURB_SETT, a, SETTS_H, b - a, CURB_H)
		_tile(WALL, a, SETTS_H + CURB_H, b - a, WALL_H)
	elif on_canal:
		_tile(PAVER, a, 0.0, b - a, PAVER_H)
		_tile(CURB_ROAD, a, PAVER_H, b - a, ROAD_CURB_H)
		_tile(ASPHALT, a, PAVER_H + ROAD_CURB_H, b - a, ASPHALT_H)
		_tile(WALL, a, EDGE_H - WALL_H, b - a, WALL_H)
	else:
		_tile(PAVER, a, 0.0, b - a, 12.0)
		_tile(CURB_ROAD, a, 12.0, b - a, 4.0)
		_tile(ASPHALT, a, 16.0, b - a, EDGE_H - 16.0)


## The canal-kit street over [a, b] (world x), at 1 texel = 1 art px. Where a
## side canal passes under it: the same deck on a brick arch.
func _draw_kit_street(a: float, b: float) -> void:
	if b <= a:
		return
	var holes := _bridge_spans()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
	var x0 := a * 2.0
	var w := (b - a) * 2.0
	var lift := float(CanalRow.LIFT)
	_kit_tile(KIT_PAVER, Rect2(x0, -lift, w, KIT_KERB + lift))
	draw_rect(Rect2(x0, -lift, w, 1), WorldPalette.R1)                  # shadow line at the foot of the houses
	draw_rect(Rect2(x0, KIT_KERB, w, 1), WorldPalette.W4)               # kerb stone, lit from above
	draw_rect(Rect2(x0, KIT_KERB + 1, w, 2), WorldPalette.R3)
	_kit_tile(KIT_SETTS, Rect2(x0, KIT_SETTS_Y, w, KIT_COPING - KIT_SETTS_Y))
	for r: Vector2 in kit_roads:
		var road := Vector2(maxf(r.x, a), minf(r.y, b))
		if road.y > road.x:
			_kit_asphalt(road.x * 2.0, (road.y - road.x) * 2.0)
			if r.x > kit_span.x and r.x >= a:   # cobbles meet asphalt: a stone threshold, not a cut
				_kit_threshold(r.x * 2.0, 1.0)
			if r.y < kit_span.y and r.y <= b:
				_kit_threshold(r.y * 2.0, -1.0)
	draw_rect(Rect2(x0, KIT_SETTS_Y, w, 1), WorldPalette.R1)            # gutter
	for m: Array in _road_mouths():           # side streets run across the pavement into the street
		if m[1] > a and m[0] < b:
			_kit_road_mouth(m[0] * 2.0, m[1] * 2.0, m[2], m[3])
	draw_rect(Rect2(x0, KIT_COPING, w, 1), WorldPalette.W3)             # coping
	draw_rect(Rect2(x0, KIT_COPING + 1, w, 2), WorldPalette.R2)
	draw_rect(Rect2(x0, KIT_COPING + 3, w, 1), WorldPalette.R0)
	var wall_h := EDGE_H * 2.0 - KIT_WALL_Y
	_kit_tile(KIT_WALL, Rect2(x0, KIT_WALL_Y, w, wall_h))
	for hole: Vector2 in holes:
		var h0 := maxf(hole.x, a) * 2.0
		var h1 := minf(hole.y, b) * 2.0
		if h1 - h0 > 8.0:
			_kit_arch(h0, h1)
	draw_set_transform(Vector2.ZERO)


var _mouths: Array = []
var _mouths_ready := false


## Where side streets meet the street: [x0, x1 (world x, this node's
## space), the opening's piece, its road's columns on the piece (Vector3i)].
func _road_mouths() -> Array:
	if _mouths_ready:
		return _mouths
	_mouths_ready = true
	var root := _map_root()
	if root == null:
		return _mouths
	for o in root.find_children("*", "SideOpening", true, false):
		var op := o as SideOpening
		var m: Vector3 = op.road_mouth()
		if m != Vector3.ZERO:
			_mouths.append([m.x - global_position.x, m.y - global_position.x, op.piece(), CanalKit.ROADS[op.piece()]])
	return _mouths


## The side street's road across the pavement, down to the gutter (art px x
## range at the back of the pavement). It carries on from the piece's own
## road: asphalt continues its bottom row, cobbles the setts. The corners
## round out towards the street, kerb stones curving with them.
func _kit_road_mouth(m0: float, m1: float, piece: StringName, road: Vector3i) -> void:
	var lift := float(CanalRow.LIFT)
	var tex := CanalRow.texture(piece)
	var top := -lift
	var rows := int(float(KIT_SETTS_Y) - top)
	for i in rows:
		var spread := roundf(float(i) / float(rows) * 10.0)
		var r := Rect2(m0 - spread, top + i, (m1 - m0) + spread * 2.0, 1.0)
		if road.z == 1:
			draw_texture_rect_region(tex, r, Rect2(road.x, tex.get_height() - 1, road.y - road.x, 1))
		else:
			draw_texture_rect_region(KIT_SETTS, r, Rect2(fposmod(r.position.x, KIT_SETTS.get_width()),
				fposmod(r.position.y - KIT_SETTS_Y, KIT_SETTS.get_height()), r.size.x, 1.0))
		draw_rect(Rect2(r.position.x - 1.0, r.position.y, 1.0, 1.0), WorldPalette.R3)   # kerb stones
		draw_rect(Rect2(r.end.x, r.position.y, 1.0, 1.0), WorldPalette.R3)


## Where the cobbles end and the asphalt begins (art px x, `into` = the side
## the asphalt is on): a band of light kerb stones across the road, its joints
## staggered, a dark seam on the asphalt side.
func _kit_threshold(x: float, into: float) -> void:
	var p := WorldPalette
	var x0 := x if into > 0.0 else x - 5.0
	var h := float(KIT_COPING - KIT_SETTS_Y)
	draw_rect(Rect2(x0, KIT_SETTS_Y, 5, h), p.R3)
	draw_rect(Rect2(x0, KIT_SETTS_Y, 5, 1), p.W4)
	for y in range(KIT_SETTS_Y + 4, KIT_COPING, 4):
		var off := 0.0 if (y / 4) % 2 == 0 else 2.0
		draw_rect(Rect2(x0 + off, y, 3, 1), p.R2)
	draw_rect(Rect2(x0 + (5.0 if into > 0.0 else -1.0), KIT_SETTS_Y, 1, h), p.R1)


## Asphalt instead of cobbles (art px): the ring road in front of the flats,
## with worn patches and a dashed centre line.
func _kit_asphalt(x0: float, w: float) -> void:
	var p := WorldPalette
	var h := float(KIT_COPING - KIT_SETTS_Y)
	draw_rect(Rect2(x0, KIT_SETTS_Y, w, h), p.R0)
	draw_rect(Rect2(x0, KIT_SETTS_Y + 1, w, 1), p.R1)
	var x := x0 - fposmod(x0, 7.0)
	while x < x0 + w:                       # a little grain
		var hh := NightGlow.spot_hash(x, 3.0)
		if hh < 0.5:
			draw_rect(Rect2(maxf(x, x0), KIT_SETTS_Y + 3 + int(hh * 2.0 * (h - 6)), 2, 1), p.R1)
		x += 7.0
	var d := x0 - fposmod(x0, 36.0)
	while d < x0 + w:                       # centre line: 18 on, 18 off (none where the lanes merge into one)
		var s0 := maxf(d, x0)
		var s1 := minf(d + 18.0, x0 + w)
		if s1 > s0 and RoadLanes.centre_weight(s0 * 0.5 + global_position.x) < 0.3:
			draw_rect(Rect2(s0, KIT_SETTS_Y + h * 0.5 - 1.0, s1 - s0, 2), p.W4)
		d += 36.0


## A brick arch under the street where a side canal runs out (art px).
func _kit_arch(x0: float, x1: float) -> void:
	var p := WorldPalette
	var cx := (x0 + x1) * 0.5
	var half := (x1 - x0) * 0.5 - 10.0
	var top := float(KIT_COPING + 4)        # the crown, just under the coping
	var bottom := EDGE_H * 2.0
	var rise := bottom - top
	var ring := PackedVector2Array()
	var hole := PackedVector2Array()
	var steps := 24
	for i in steps + 1:
		var t := PI * float(i) / float(steps)
		ring.append(Vector2(cx - cos(t) * (half + 5.0), bottom - sin(t) * (rise + 3.0)))
	for i in range(steps, -1, -1):
		var t := PI * float(i) / float(steps)
		ring.append(Vector2(cx - cos(t) * half, bottom - sin(t) * rise))
	for i in steps + 1:
		var t := PI * float(i) / float(steps)
		hole.append(Vector2(roundf(cx - cos(t) * half), roundf(bottom - sin(t) * rise)))
	draw_colored_polygon(hole, p.T0)
	draw_colored_polygon(ring, p.B1)
	for i in range(0, steps + 1, 2):        # voussoir joints
		var t := PI * float(i) / float(steps)
		var d := Vector2(-cos(t), -sin(t))
		draw_line(Vector2(cx, bottom) + Vector2(d.x * half, d.y * rise), Vector2(cx, bottom) + Vector2(d.x * (half + 5.0), d.y * (rise + 3.0)), p.B0, 1.0)
	draw_rect(Rect2(cx - half, bottom - 3.0, half * 2.0, 3.0), p.T1)  # the water in the arch


func _tile(tex: Texture2D, x: float, y: float, w: float, h: float) -> void:
	draw_texture_rect_region(tex, Rect2(x, y, w, h), Rect2(fposmod(x, tex.get_width()), 0.0, w, h))


## A kit texture tiled over `r` (art px), the pattern anchored to the kit
## street's start (not the rect's), so it doesn't shift when the drawn
## window moves.
func _kit_tile(tex: Texture2D, r: Rect2) -> void:
	var src := Rect2(fposmod(r.position.x - kit_span.x * 2.0, tex.get_width()), 0.0, r.size.x, r.size.y)
	draw_texture_rect_region(tex, r, src)


## One arch module stretched across the opening. The deck is the street line;
## the railing stands above it and the arch meets the water.
func _draw_bridge(a: float, b: float) -> void:
	var bh := float(BRIDGE.get_height())
	var scale := EDGE_H / (bh - BRIDGE_DECK)
	var arch_y := (BRIDGE_ARCH - BRIDGE_DECK) * scale
	draw_rect(Rect2(a, arch_y, b - a, EDGE_H - arch_y), WorldPalette.T1)
	draw_rect(Rect2(a, arch_y + 4.0, b - a, 2.0), WorldPalette.T2)
	var saved := texture_repeat
	texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
	draw_texture_rect(BRIDGE, Rect2(a - 2.0, -BRIDGE_DECK * scale, b - a + 4.0, bh * scale), false)
	texture_repeat = saved


var _bridges: Array[Vector2] = []
var _bridges_ready := false
var _canal := Vector2(-1, -1)


func _bridge_spans() -> Array[Vector2]:
	if _bridges_ready:
		return _bridges
	_bridges_ready = true
	var root := _map_root()
	if root == null:
		return _bridges
	for o in root.find_children("*", "SideOpening", true, false):
		var op := o as SideOpening
		if op.kind != SideOpening.Kind.CANAL:
			continue
		var m := op.mouth()
		if m == Vector2.ZERO:
			continue
		_bridges.append(m - Vector2(global_position.x, global_position.x))
	_bridges.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	return _bridges


func _canal_span() -> Vector2:
	if _canal.x >= 0.0:
		return _canal
	_canal = Vector2(7092.0, town.y)
	var root := _map_root()
	if root == null:
		return _canal
	var canal := root.find_child("Canal", true, false)
	if canal is ColorRect:
		var rect := canal as ColorRect
		var origin := 0.0
		if canal.get_parent() is Node2D:
			origin = (canal.get_parent() as Node2D).global_position.x
		_canal = Vector2(origin + rect.offset_left, origin + rect.offset_right)
	return _canal


func _map_root() -> Node:
	if not is_inside_tree():
		return null
	var n: Node = self
	while n.get_parent():
		n = n.get_parent()
	return n


func _centre_span() -> Vector2:
	var a := town.x
	var b := town.y
	var found := false
	if is_inside_tree():
		for z in WorldZone.all(self):
			if String(z.name) in ["OldTown", "CanalBelt"]:
				var r: Vector2 = z.span()
				if not found:
					a = r.x
					b = r.y
					found = true
				else:
					a = minf(a, r.x)
					b = maxf(b, r.y)
	return Vector2(a, b)


const STREET_PAINTER := preload("res://scripts/world/v3/v3_street.gd")
const SEGMENT := 2048                       ## art px per baked street piece
const OLD_ZONES := ["OldTown", "CanalBelt"]
const INDUSTRY_ZONES := ["Industry", "Storage"]

var _segments: Array = []


## The town street in pieces of SEGMENT art px (StreetPainter: the district
## from the Zone nodes, bridges and side street mouths from the SideOpenings).
## Each piece's origin.x is its art x.
func segments() -> Array:
	if not _segments.is_empty():
		return _segments
	var zones := []
	for z in WorldZone.all(self):
		var r: Vector2 = z.span()
		var k: int = STREET_PAINTER.Kind.NEW
		if String(z.name) in OLD_ZONES:
			k = STREET_PAINTER.Kind.OLD
		elif String(z.name) in INDUSTRY_ZONES:
			k = STREET_PAINTER.Kind.INDUSTRY
		zones.append([int(r.x * 2.0), int(r.y * 2.0), k])
	var bridges := []
	var mouths := []
	var root := get_tree().edited_scene_root if Engine.is_editor_hint() else owner
	if root == null:
		root = get_parent()
	for o in root.find_children("*", "SideOpening", true, false):
		var c := int((o as Node2D).global_position.x * 2.0)
		var half := int(o.open_width)
		if o.kind == SideOpening.Kind.CANAL:
			bridges.append([c - half, c + half])
		else:
			mouths.append([c - half, c + half])
	var a := int(town.x * 2.0)
	var b := int(town.y * 2.0)
	var spec := "%s|%s|%s" % [zones, bridges, mouths]
	var x := a
	while x < b:
		var w := mini(SEGMENT, b - x)
		var x0 := x
		var key := "street_seg|%d|%d|%s|cobble2" % [x0, w, spec.md5_text()]
		var art := V3Cache.art(key, func() -> V3Art:
			return STREET_PAINTER.street_segment(x0, w, zones, bridges, mouths))
		art.origin = Vector2i(x0, 0)
		_segments.append(art)
		x += w
	return _segments


## Motorway life: asphalt repairs and tyre marks, white reflector posts on the
## verge and the green hectometre posts (every 100 m, with their number).
func _motorway_details(a: float, b: float) -> void:
	var p := WorldPalette
	var x := a - fposmod(a, 50.0)
	while x < b:
		var h := NightGlow.spot_hash(x, 31.0)
		if h < 0.18:                        # a darker repaired strip
			draw_rect(Rect2(x, 3 + int(h * 40.0), 18 + h * 60.0, 3), p.T0.lerp(p.ROAD, 0.5))
		elif h < 0.3:                       # tyre marks
			draw_rect(Rect2(x, 15, 30, 1), p.T0.lerp(p.ROAD, 0.3))
			draw_rect(Rect2(x + 4, 18, 26, 1), p.T0.lerp(p.ROAD, 0.3))
		x += 50.0
	var xr := a - fposmod(a, 25.0)
	while xr < b:                           # reflector posts on the verge
		draw_rect(Rect2(xr, ROAD_H - 6, 1, 6), p.WHITE)
		draw_rect(Rect2(xr, ROAD_H - 5, 1, 1), p.O2)
		xr += 25.0
	var xh := a - fposmod(a, 100.0)
	while xh < b:                           # hectometre posts
		draw_rect(Rect2(xh + 12, ROAD_H - 9, 3, 9), p.G1)
		draw_rect(Rect2(xh + 12, ROAD_H - 9, 3, 3), p.WHITE)
		xh += 100.0


func _draw_town_legacy(a: float, b: float) -> void:
	var p := WorldPalette
	draw_rect(Rect2(a, 0, b - a, STREET_H), p.COBBLE)
	for y in range(2, int(STREET_H), 3):
		var xs := a - fposmod(a, 6.0) - (y % 2) * 3
		while xs < b:
			draw_rect(Rect2(xs, y, 4, 1), p.COBBLE_DARK)
			xs += 6
	draw_rect(Rect2(a, STREET_H, b - a, 2), p.CURB)
	draw_rect(Rect2(a, STREET_H + 2, b - a, EDGE_H - STREET_H - 2), p.QUAY)
	for y in range(int(STREET_H) + 3, int(EDGE_H), 3):
		var xq := a + (y % 2) * 5
		while xq < b:
			draw_rect(Rect2(xq, y, 1, 3), p.QUAY_DARK)
			xq += 10
	var xr := a
	while xr < b:
		draw_rect(Rect2(xr, 8, 1, 8), p.IRON)
		xr += 10
	draw_rect(Rect2(a, 8, b - a, 1), p.IRON)
	var xb := a + 30
	while xb < b:
		draw_rect(Rect2(xb, 10, 3, 6), p.IRON)
		xb += 90
