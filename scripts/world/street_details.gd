class_name WorldStreetDetails
extends Node2D
## Small life on the buildings, near the camera only: smoke curling from some
## chimneys and drifting with the wind, flags waving (a Dutch flag on the
## landmarks, an Amsterdam flag hanging from a few houses), curtains moving
## in a few open windows by day, and pigeons on the roof ridges that fly off
## when the band comes close and come back a while later. Drawn over the
## buildings, behind the street furniture. Origin = the map's (0, 0).

const STREET_Y := 288.0
const WIND := 1.0                           # +1: the smoke drifts east
const SMOKE_SHARE := 0.26                   # of the houses
const FLAG_SHARE := 0.05
const CURTAIN_SHARE := 0.06                 # of the windows
const PIGEON_SHARE := 0.14
const SCARE := 52.0                         # world px: pigeons fly off when the band is this close
const AWAY := 22.0                          # seconds before they come back
const LANDMARK_FLAGS := {                   # piece -> where its flagpole stands: x 0..1 across (its foot goes on the roof there, landmark_pole)
	&"lm_theatre": Vector2(0.5, 0.0), &"lm_grand_hotel": Vector2(0.5, 0.02), &"lm_international": Vector2(0.86, 0.04),
	&"lm_waag": Vector2(0.5, 0.0), &"lm_band_storage": Vector2(0.2, 0.06), &"lm_ahotel_a": Vector2(0.5, 0.0),
}
const DUTCH := [WorldPalette.B2, WorldPalette.W5, WorldPalette.T2]            # red, white, blue (in the palette)
const AMSTERDAM := [WorldPalette.B2, WorldPalette.T0, WorldPalette.B2]        # red, black, red

var map: Node                               # the world map (its leader scares the pigeons)
var _flown := {}                            # roof id -> time the pigeons flew off
var _blocks: Array = []                     # [CityBlock, its kit span] (the span is costly to work out: once)
var _landmarks: Array[KitLandmark] = []


func _ready() -> void:
	_collect.call_deferred()                # once the map is complete


func _collect() -> void:
	var root := get_parent()
	for n in root.find_children("*", "CityBlock", true, false):
		if (n as CityBlock).kit:
			_blocks.append([n, (n as CityBlock).kit_span()])
	for n in root.find_children("*", "KitLandmark", true, false):
		if LANDMARK_FLAGS.has((n as KitLandmark).piece):
			_landmarks.append(n)


var _clock := [0.0]


func _process(delta: float) -> void:
	if ViewWindow.due(_clock, delta, 30.0):   # slow movers: 30 redraws a second is plenty
		queue_redraw()


func _draw() -> void:
	var win := ViewWindow.range_for(self, 0.3)
	var t := Time.get_ticks_msec() / 1000.0
	var night := WorldDayCycle.night_now
	var lx := INF
	if map and "leader" in map and map.leader:
		lx = map.leader.global_position.x
	for e: Array in _blocks:
		var b: CityBlock = e[0]
		var sp: Vector2 = e[1]
		if not ViewWindow.overlaps(win, sp.x, sp.y - sp.x):
			continue
		for it: Array in b.kit_row():
			var name: StringName = it[0]
			var w := CanalRow.width(name) * 0.5
			var x0 := b.global_position.x + float(it[1]) * 0.5
			if not ViewWindow.overlaps(win, x0, w):
				continue
			_facade(name, x0, w, t, night, lx)
	for l in _landmarks:
		var s := l.span()
		if not ViewWindow.overlaps(win, s.x, s.y - s.x):
			continue
		_pole_flag(landmark_pole(l), t, DUTCH)


## Where a landmark's flagpole stands: LANDMARK_FLAGS' spot across it, its
## foot on the roof (the piece's first opaque pixel in that column, sunk one
## px in), never in the air above a sloping roof.
static func landmark_pole(l: KitLandmark) -> Vector2:
	var s := l.span()
	var f: Vector2 = LANDMARK_FLAGS[l.piece]
	var w := CanalRow.width(l.piece)
	var x := roundf(s.x + f.x * w * 0.5)   # a whole world px: the pole is one wide ...
	var col := clampi(int(round((x - s.x) * 2.0)), 0, w - 2)
	var tops := CanalRow.column_tops(l.piece)
	var roof := float(maxi(tops[col], tops[col + 1]))   # ... two art px: its foot on the lower of the two
	var top := STREET_Y - (CanalRow.height(l.piece) + (CanalRow.LIFT if l.on_pavement else 0)) * 0.5
	return Vector2(x, top + roof * 0.5 + 1.0)


func _facade(name: StringName, x0: float, w: float, t: float, night: float, lx: float) -> void:
	if CanalRow.POOLS[&"park"].has(name):
		return
	var h := CanalRow.height(name) * 0.5
	var top := STREET_Y - h - CanalRow.LIFT * 0.5
	var sd := NightGlow.spot_hash(x0, 7.0)
	if sd < SMOKE_SHARE and night < 0.95 or sd < SMOKE_SHARE * 0.5:
		_smoke(Vector2(x0 + w * (0.3 if sd < SMOKE_SHARE * 0.5 else 0.7), top + 3.0), t, sd, night)
	if sd > 0.5 and sd < 0.5 + FLAG_SHARE:
		_house_flag(Vector2(x0 + w * 0.15, top + h * 0.38), t)
	if sd > 0.6 and sd < 0.6 + PIGEON_SHARE and night < 0.5:
		_pigeons(Vector2(x0 + w * 0.5, top), w, t, sd, lx)
	if night < 0.4:
		for r: Rect2i in CanalKit.WINDOWS.get(name, []):
			var wr := Rect2(x0 + r.position.x * 0.5, top + r.position.y * 0.5, r.size.x * 0.5, r.size.y * 0.5)
			var ws := NightGlow.spot_hash(wr.position.x, wr.position.y + 3.0)
			if ws < CURTAIN_SHARE and wr.size.x >= 3.0:
				_curtains(wr, t, ws, 1.0 - night / 0.4)


## Puffs of smoke rising from a chimney and drifting with the wind.
func _smoke(at: Vector2, t: float, sd: float, night: float) -> void:
	var col := WorldPalette.W5.lerp(WorldPalette.T2, 0.3 + night * 0.5)
	for k in 6:
		var age := fposmod(t / 6.0 + float(k) / 6.0 + sd * 3.0, 1.0)
		var p := at + Vector2(WIND * age * 26.0 + sin(t * 0.9 + k) * 1.5, -age * 26.0)
		var r := 1.5 + age * 5.0
		draw_circle(p, r, Color(col, 0.5 * (1.0 - age) * smoothstep(0.0, 0.08, age)))


## A flag on a pole on a landmark's roof, waving.
func _pole_flag(at: Vector2, t: float, colours: Array) -> void:
	draw_rect(Rect2(at.x, at.y - 14.0, 1, 14), WorldPalette.T0)
	_waving(Vector2(at.x + 1.0, at.y - 14.0), 10, 6, t, colours)


## A flag hanging from a short pole out of a house's front (Amsterdam's).
func _house_flag(at: Vector2, t: float) -> void:
	draw_line(at, at + Vector2(7, -5), WorldPalette.T0, 1.0)
	_waving(at + Vector2(7, -5), 7, 5, t, AMSTERDAM)


## A flag `w` x `h` world px whose cloth ripples in the wind, stripes across.
func _waving(at: Vector2, w: int, h: int, t: float, colours: Array) -> void:
	for col in w:
		var f := float(col) / float(w)
		var dy := sin(t * 5.0 - col * 0.7) * 1.2 * f
		var shade := 1.0 - 0.18 * (0.5 + 0.5 * sin(t * 5.0 - col * 0.7 + 1.2))
		for s in colours.size():
			var c: Color = colours[s]
			draw_rect(Rect2(at.x + col, at.y + dy + s * h / float(colours.size()), 1, h / float(colours.size()) + 0.5), c * shade)


## Curtains drawn half across a window, swaying a little in a draught.
func _curtains(r: Rect2, t: float, sd: float, a: float) -> void:
	var sway := sin(t * 0.9 + sd * 40.0) * 0.6
	var cw := r.size.x * 0.3
	var c := Color(WorldPalette.W5, 0.7 * a)
	draw_rect(Rect2(r.position.x, r.position.y, cw + sway, r.size.y), c)
	draw_rect(Rect2(r.end.x - cw + sway, r.position.y, cw - sway, r.size.y), c)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 1.0), Color(WorldPalette.W4, 0.8 * a))


## Two or three pigeons on the roof ridge, bobbing; they fly off up and away
## when the band comes close, and come back after a while.
func _pigeons(at: Vector2, w: float, t: float, sd: float, lx: float) -> void:
	var id := int(at.x)
	var flown: float = _flown.get(id, -1000.0)
	if absf(lx - at.x) < SCARE and t - flown > AWAY:
		_flown[id] = t
		flown = t
	var since := t - flown
	var n := 2 + int(sd * 10.0) % 2
	for k in n:
		var p := at + Vector2((float(k) - n * 0.5) * 5.0, -1.0)
		var body := WorldPalette.W4.lerp(WorldPalette.T2, 0.4)
		if since < 3.0:                     # flying off: up and away, wings beating
			var f := since / 3.0
			p += Vector2((8.0 + k * 3.0) * since * 6.0, -since * 30.0 - k * 2.0)
			var flap := 1.5 if fposmod(t * 12.0 + k, 2.0) < 1.0 else -1.0
			draw_rect(Rect2(p.x - 1.0, p.y - 1.0, 3, 2), Color(body, 1.0 - f))
			draw_line(p + Vector2(-2, flap), p + Vector2(2, flap), Color(body, 1.0 - f), 1.0)
		elif since > AWAY - 2.0 or since >= AWAY:
			var bob := 0.5 if fposmod(t * 0.7 + k * 1.3 + sd * 5.0, 3.0) < 0.3 else 0.0   # pecking now and then
			draw_rect(Rect2(p.x - 1.5, p.y - 2.0 + bob, 3, 2), body)
			draw_rect(Rect2(p.x + 1.0, p.y - 3.0 + bob * 2.0, 1.5, 1.5), body.darkened(0.2))
