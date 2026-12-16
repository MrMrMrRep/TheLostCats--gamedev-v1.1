@tool
class_name StaticLife
extends Node2D
## Procedural ground detail and living touches for the Static overworld map.
##
## The map's ten zones (StaticStrip) each get a seeded scatter of small props at
## the walking line, in the sky or on the water: reeds and fireflies in the
## marsh, salt crystals on the flats, gulls and floating debris in the drowned
## town, smoke over the camp huts, a heron on the shallows. Everything is drawn
## in code with the Static palette, so no new SpriteCook art is needed and the
## palette exception stays intact (docs/art-style.md §3b).
##
## Kept at the origin; only the visible slice of the 28,800 px road is drawn.

const ROAD_TOP := 198.0
const FLOOR_Y := 216.0
const WATER_Y := 238.0

@export var enabled := true:
	set(value):
		enabled = value
		queue_redraw()

var _t := 0.0
var _props: Array = []


func _ready() -> void:
	_build()


## The seeded prop scatter, rebuilt once per zone from the recipe.
func _build() -> void:
	_props.clear()
	for z: Array in StaticStrip.zones():
		var zone: String = z[0]
		var x0: float = z[1]
		var x1: float = z[2]
		var rng := RandomNumberGenerator.new()
		rng.seed = 11000 + int(x0)
		var span := x1 - x0
		var n := maxi(3, int(span / 460.0))
		for i in n:
			var x := x0 + 30.0 + (span - 60.0) * ((float(i) + rng.randf()) / float(n))
			_props.append(_make(_kind(zone, rng), x, rng))
	# Fixed landmarks: chimney smoke over the camp, a heron on the shallows,
	# gulls out over the drowned town.
	_add("smoke", 12095.0, ROAD_TOP - 40.0, 1.0)
	_add("smoke", 13035.0, ROAD_TOP - 48.0, 0.8)
	_add("heron", 19850.0, WATER_Y - 6.0, 1.0)
	_add("gull", 26400.0, ROAD_TOP - 70.0, 1.0)
	_add("gull", 27600.0, ROAD_TOP - 92.0, 0.8)
	# A weathered marker at each zone border makes the change read in the world.
	for z: Array in StaticStrip.zones():
		if float(z[1]) > 0.0:
			_add("marker", float(z[1]), FLOOR_Y, 0.9)


func _add(kind: String, x: float, y: float, scale: float) -> void:
	_props.append({"kind": kind, "x": x, "y": y, "s": scale,
		"phase": x * 0.013, "speed": 0.7 + fmod(x, 7.0) * 0.05})


## Which props belong to a zone (keeps each biome visually distinct).
func _kind(zone: String, rng: RandomNumberGenerator) -> String:
	var table: Array[String]
	match zone:
		"the causeway": table = ["mote", "crack", "mote"]
		"poppy marsh": table = ["reed", "firefly", "reed"]
		"the eye's shore": table = ["reed", "mote", "glint"]
		"far side": table = ["mote", "crack"]
		"village": table = ["mote", "crack"]
		"dish field": table = ["firefly", "mote", "glint"]
		"the booth": table = ["mote", "glint"]
		"salt flats": table = ["salt", "salt", "glint"]
		"wire forest": table = ["firefly", "reed", "mote"]
		"drowned town": table = ["gull", "debris", "ripple"]
		_: table = ["mote"]
	return table[rng.randi_range(0, table.size() - 1)]


func _make(kind: String, x: float, rng: RandomNumberGenerator) -> Dictionary:
	var y := FLOOR_Y
	match kind:
		"mote", "firefly", "gull":
			y = ROAD_TOP - 30.0 - rng.randf() * 70.0
		"glint":
			y = ROAD_TOP - 6.0 - rng.randf() * 12.0
		"salt", "reed", "crack":
			y = FLOOR_Y - rng.randf() * 3.0
		"debris", "ripple":
			y = WATER_Y + rng.randf() * 18.0
	return {"kind": kind, "x": x, "y": y, "s": 0.7 + rng.randf() * 0.8,
		"phase": rng.randf() * TAU, "speed": 0.6 + rng.randf() * 0.9}


func _process(delta: float) -> void:
	if not enabled:
		return
	_t += delta
	queue_redraw()


## The view in world px (StaticScenery's convention: a fixed start view in the
## editor, the real canvas view in game).
func _view() -> Rect2:
	if Engine.is_editor_hint() or not is_inside_tree():
		return Rect2(0.0, -60.0, 640.0, 420.0)
	var ct := get_viewport().get_canvas_transform()
	var sc := ct.get_scale()
	var size := get_viewport().get_visible_rect().size / sc
	return Rect2(-ct.origin / sc, size)


func _draw() -> void:
	if not enabled:
		return
	var view := _view()
	var left := view.position.x - 80.0
	var right := view.end.x + 80.0
	for p: Dictionary in _props:
		var x := float(p["x"])
		if x < left or x > right:
			continue
		_draw_prop(p)


func _c(col: Color, a: float) -> Color:
	return Color(col.r, col.g, col.b, clampf(a, 0.0, 1.0))


func _draw_prop(p: Dictionary) -> void:
	var kind: String = p["kind"]
	var x := float(p["x"])
	var y := float(p["y"])
	var s := float(p["s"])
	var t := _t * float(p["speed"]) + float(p["phase"])
	match kind:
		"mote":
			var c := _c(StaticPalette.CYAN, 0.22 + 0.16 * sin(t * 2.3))
			draw_circle(Vector2(x + sin(t * 0.7) * 10.0, y + sin(t * 1.1) * 6.0), 1.2 * s, c)
		"firefly":
			var pulse := 0.5 + 0.5 * sin(t * 3.1)
			var at := Vector2(x + cos(t * 0.9) * 12.0, y + sin(t * 1.3) * 9.0)
			draw_circle(at, 4.0 * s, _c(StaticPalette.GREEN, 0.08 + 0.1 * pulse))
			draw_circle(at, 1.6 * s, _c(StaticPalette.HOT, 0.4 + 0.5 * pulse))
		"reed":
			var sway := sin(t * 1.6) * 3.0
			for i in 4:
				var bx := x + (float(i) - 1.5) * 3.0 * s
				var h := (10.0 + float(i) * 4.0) * s
				draw_line(Vector2(bx, y), Vector2(bx + sway, y - h), _c(StaticPalette.GREEN_DIM, 0.55), 1.0)
		"crack":
			draw_line(Vector2(x - 7.0 * s, y + 1.0), Vector2(x + 6.0 * s, y + 3.0), _c(StaticPalette.VOID, 0.5), 1.0)
			draw_line(Vector2(x + 2.0 * s, y + 2.0), Vector2(x + 9.0 * s, y), _c(StaticPalette.INDIGO, 0.6), 1.0)
		"salt":
			var a := 0.35 + 0.3 * absf(sin(t * 1.7))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x, y - 7.0 * s), Vector2(x + 5.0 * s, y), Vector2(x - 5.0 * s, y)]),
				_c(StaticPalette.SCAN, a))
			draw_colored_polygon(PackedVector2Array([
				Vector2(x + 6.0 * s, y - 4.0 * s), Vector2(x + 10.0 * s, y), Vector2(x + 3.0 * s, y)]),
				_c(StaticPalette.HOT, a * 0.8))
		"glint":
			var a := maxf(0.0, sin(t * 2.4)) * 0.5
			draw_line(Vector2(x - 4.0 * s, y), Vector2(x + 4.0 * s, y), _c(StaticPalette.HOT, a), 1.0)
			draw_line(Vector2(x, y - 4.0 * s), Vector2(x, y + 4.0 * s), _c(StaticPalette.HOT, a), 1.0)
		"gull":
			var flap := sin(t * 4.0) * 4.0 * s
			var c := _c(StaticPalette.SCAN, 0.45)
			draw_line(Vector2(x - 9.0 * s, y + flap), Vector2(x, y - 2.0 * s), c, 1.0)
			draw_line(Vector2(x, y - 2.0 * s), Vector2(x + 9.0 * s, y + flap), c, 1.0)
		"heron":
			var c := _c(StaticPalette.PAPER, 0.7)
			draw_line(Vector2(x, y), Vector2(x, y - 14.0 * s), c, 2.0)
			draw_line(Vector2(x, y - 14.0 * s), Vector2(x + 5.0 * s, y - 16.0 * s), c, 2.0)
			draw_line(Vector2(x, y - 10.0 * s), Vector2(x - 6.0 * s, y - 8.0 * s), c, 1.0)
			draw_line(Vector2(x - 2.0 * s, y), Vector2(x - 3.0 * s, y + 6.0 * s), c, 1.0)
			draw_line(Vector2(x + 2.0 * s, y), Vector2(x + 4.0 * s, y + 6.0 * s), c, 1.0)
		"smoke":
			for i in 4:
				var k := fposmod(t * 0.25 + float(i) / 4.0, 1.0)
				var yy := y - k * 34.0 * s
				var xx := x + sin(t * 0.8 + float(i)) * 4.0 * k * s
				draw_circle(Vector2(xx, yy), (2.0 + k * 5.0) * s, _c(StaticPalette.FOG_LIGHT, (1.0 - k) * 0.22))
		"debris":
			draw_rect(Rect2(x - 6.0 * s, y + sin(t) * 1.5, 12.0 * s, 3.0 * s), _c(StaticPalette.RUST_DARK, 0.6))
		"ripple":
			var k := fposmod(t * 0.5, 1.0)
			var r := 4.0 + k * 14.0 * s
			draw_arc(Vector2(x, y), r, 0.0, TAU, 12, _c(StaticPalette.CYAN_DIM, 0.25 * (1.0 - k)), 1.0)
		"marker":
			# a leaning post with a small plate facing the next zone
			draw_line(Vector2(x, y), Vector2(x + 2.0 * s, y - 20.0 * s), _c(StaticPalette.RUST_DARK, 0.75), 2.0)
			draw_rect(Rect2(x - 7.0 * s, y - 27.0 * s, 16.0 * s, 8.0 * s), _c(StaticPalette.INDIGO, 0.9))
			draw_rect(Rect2(x - 5.0 * s, y - 25.0 * s, 12.0 * s, 4.0 * s), _c(StaticPalette.CYAN_DIM, 0.55))
			draw_circle(Vector2(x + 8.0 * s, y - 23.0 * s), 1.0 * s, _c(StaticPalette.HOT, 0.5 + 0.3 * sin(t * 2.0)))
