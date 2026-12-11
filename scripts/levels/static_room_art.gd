@tool
class_name StaticRoomArt
extends Node2D
## The back of a room in the Static (Sync Signal): an indigo void with purple
## fog banks, rusted radio towers with blinking red lights far off, a faint
## circuit grid, drifting static and slow scan lines. `mood` shifts the mix
## per room; `size` px; origin = top-left. Palette: StaticPalette.

enum Mood { SPLIT, CARRIER, ECHO, GAUNTLET, MASTER }

@export var size := Vector2(640, 360):
	set(value):
		size = value
		queue_redraw()
@export var mood := Mood.SPLIT:
	set(value):
		mood = value
		queue_redraw()

var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, StaticPalette.VOID)
	# a deep gradient up top
	var bands := 8
	for i in bands:
		var k := float(i) / bands
		draw_rect(Rect2(0, size.y * k * 0.6, size.x, size.y * 0.6 / bands + 1.0), Color(StaticPalette.NIGHT, 0.6 * (1.0 - k)))
	# the circuit grid
	var grid := 48.0
	var gx := 0.0
	while gx < size.x:
		draw_rect(Rect2(gx, 0, 1, size.y), Color(StaticPalette.CYAN_DEEP, 0.25))
		gx += grid
	var gy := 0.0
	while gy < size.y:
		draw_rect(Rect2(0, gy, size.x, 1), Color(StaticPalette.CYAN_DEEP, 0.18))
		gy += grid
	# far towers (rust silhouettes with red lights)
	var towers := int(size.x / 260.0) + 1
	for i in towers:
		var x := fposmod(i * 263.0 + float(mood) * 71.0, size.x)
		var h := size.y * (0.35 + 0.15 * float((i * 37 + int(mood) * 11) % 5) / 4.0)
		_tower(Vector2(x, size.y * 0.92), h, i)
	# fog banks
	var fog_c := StaticPalette.FOG if mood != Mood.MASTER else StaticPalette.FOG_LIGHT
	for i in 5:
		var y := size.y * (0.35 + i * 0.13)
		var drift := sin(_t * 0.15 + i) * 40.0
		draw_rect(Rect2(drift - 60.0, y, size.x + 120.0, 10.0 + i * 3.0), Color(fog_c, 0.07 + 0.02 * i))
	# mood extras
	match mood:
		Mood.ECHO:
			for i in 6:                     # ghost silhouettes far back
				var x := fposmod(i * 149.0 + _t * 3.0, size.x)
				draw_rect(Rect2(x, size.y * 0.6, 8, 22), Color(StaticPalette.MAGENTA_DIM, 0.12))
		Mood.GAUNTLET:
			var y := fposmod(_t * 30.0, size.y)
			draw_rect(Rect2(0, y, size.x, 1), Color(StaticPalette.RED, 0.12))
		Mood.MASTER:
			var cx := size.x * 0.72
			draw_rect(Rect2(cx - 2, 0, 4, size.y), Color(StaticPalette.CYAN, 0.05 + 0.03 * sin(_t * 2.0)))
		Mood.CARRIER:
			var x := fposmod(_t * 18.0, size.x)
			draw_rect(Rect2(x, 0, 1, size.y), Color(StaticPalette.CYAN, 0.1))
	# drifting static specks
	var seed_i := int(_t * 6.0)
	for i in int(size.x * size.y / 2600.0):
		var h := (i * 7919 + seed_i * 104729) % 100003
		var p := Vector2(float(h % 9973) / 9973.0 * size.x, float(h % 7919) / 7919.0 * size.y)
		draw_rect(Rect2(p, Vector2(1, 1)), Color(StaticPalette.SCAN, 0.18 if i % 3 else 0.35))
	# slow scan lines
	var sy := fposmod(_t * 14.0, 6.0)
	while sy < size.y:
		draw_rect(Rect2(0, sy, size.x, 1), Color(StaticPalette.VOID, 0.35))
		sy += 6.0


func _tower(foot: Vector2, h: float, i: int) -> void:
	var c := Color(StaticPalette.RUST_DARK, 0.8)
	var w := 18.0
	var top := foot + Vector2(0, -h)
	draw_line(foot + Vector2(-w, 0), top, c, 2.0)
	draw_line(foot + Vector2(w, 0), top, c, 2.0)
	var k := 0.1
	while k < 0.95:                         # cross-bracing
		var a := foot.lerp(top, k) + Vector2(-w * (1.0 - k), 0)
		var b := foot.lerp(top, k + 0.12) + Vector2(w * (1.0 - k - 0.12), 0)
		draw_line(a, b, Color(c, 0.6), 1.0)
		k += 0.12
	var blink := int(_t * 1.2 + i * 0.7) % 2 == 0
	draw_circle(top + Vector2(0, -2), 2.0, StaticPalette.RED if blink else StaticPalette.RUST)
	if blink:
		draw_circle(top + Vector2(0, -2), 6.0, Color(StaticPalette.RED, 0.15))
