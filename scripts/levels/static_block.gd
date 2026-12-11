@tool
class_name StaticBlock
extends Node2D
## How a solid part of the Static looks (Sync Signal): dark signal-stone with
## a cyan lip on top, circuit traces and rust bolts. Purely visual; the
## collision is the level's Ground tiles under it. `size` px, origin = top-left.
##   STONE  the ground and walls
##   TOWER  the radio tower's rusted steel (Master Sync)
##   VENT   a crawl vent's grille

enum Style { STONE, TOWER, VENT }

@export var size := Vector2(48, 48):
	set(value):
		size = value
		queue_redraw()
@export var style := Style.STONE:
	set(value):
		style = value
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match style:
		Style.STONE:
			draw_rect(r, StaticPalette.NIGHT)
			draw_rect(Rect2(0, 0, size.x, 2), StaticPalette.CYAN_DIM)          # lit from the top-left
			draw_rect(Rect2(0, 0, 2, size.y), Color(StaticPalette.INDIGO, 0.9))
			draw_rect(Rect2(0, size.y - 2, size.x, 2), StaticPalette.VOID.lightened(0.04))
			var i := 0
			var y := 10.0
			while y < size.y - 4.0:         # circuit traces
				var x0 := fposmod(i * 37.0, maxf(size.x - 20.0, 1.0)) + 4.0
				var x1 := minf(x0 + 14.0 + (i % 3) * 8.0, size.x - 4.0)
				draw_line(Vector2(x0, y), Vector2(x1, y), Color(StaticPalette.CYAN_DEEP, 0.9), 1.0)
				draw_line(Vector2(x1, y), Vector2(x1, minf(y + 6.0, size.y - 3.0)), Color(StaticPalette.CYAN_DEEP, 0.9), 1.0)
				draw_rect(Rect2(x0 - 1.0, y - 1.0, 2, 2), Color(StaticPalette.CYAN_DIM, 0.7))
				y += 13.0
				i += 1
		Style.TOWER:
			draw_rect(r, StaticPalette.RUST_DARK)
			draw_rect(Rect2(0, 0, size.x, 2), StaticPalette.RUST)
			var x := 0.0
			while x < size.x:               # girders
				draw_line(Vector2(x, 0), Vector2(minf(x + 12.0, size.x), size.y), Color(StaticPalette.RUST, 0.6), 1.0)
				x += 12.0
			var y2 := 6.0
			while y2 < size.y:
				draw_rect(Rect2(2, y2, 2, 2), StaticPalette.SCAN_DARK)       # bolts
				draw_rect(Rect2(size.x - 4, y2, 2, 2), StaticPalette.SCAN_DARK)
				y2 += 12.0
		Style.VENT:
			draw_rect(r, StaticPalette.INDIGO)
			var x2 := 2.0
			while x2 < size.x:
				draw_rect(Rect2(x2, 2, 2, size.y - 4), StaticPalette.SCAN_DARK)
				x2 += 5.0
			draw_rect(r, StaticPalette.RUST, false, 1.0)
