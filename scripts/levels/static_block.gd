@tool
class_name StaticBlock
extends Node2D
## How a solid part of the Static looks (Sync Signal): cracked red earth (the
## SpriteCook ground tile) with a lit ember lip on top; rusted tower steel. Purely visual; the
## collision is the level's Ground tiles under it. `size` px, origin = top-left.
##   STONE  the ground and walls
##   TOWER  the radio tower's rusted steel (Master Sync)
##   VENT   a crawl vent's grille

enum Style { STONE, TOWER, VENT }

const GROUND := preload("res://assets/static/level/ground.png")

@export var size := Vector2(48, 48):
	set(value):
		size = value
		queue_redraw()
@export var style := Style.STONE:
	set(value):
		style = value
		queue_redraw()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match style:
		Style.STONE:
			# the cracked red earth of the SpriteCook ground tile, darker with depth
			# at half size (its pixels match the band's), one continuous ground across blocks
			var o := Vector2(fposmod(position.x * 2.0, 256.0), fposmod(position.y * 2.0, 256.0))
			draw_texture_rect_region(GROUND, r, Rect2(o, size * 2.0), Color(0.62, 0.5, 0.48))
			draw_rect(Rect2(0, 6, size.x, size.y - 6), Color(StaticPalette.BLOOD, 0.35))
			draw_rect(Rect2(0, 0, size.x, 3), StaticPalette.EMBER.darkened(0.25))     # lit from the top-left
			draw_rect(Rect2(0, 3, size.x, 1), StaticPalette.RUST_DARK)
			draw_rect(Rect2(0, 0, 2, size.y), Color(StaticPalette.SALMON, 0.25))
			draw_rect(Rect2(size.x - 2, 0, 2, size.y), Color(StaticPalette.VOID, 0.3))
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
