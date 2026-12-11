@tool
class_name BaseRoomArt
extends Node2D
## The band's rehearsal room in the storage: brick back wall, wooden floor,
## a skirting board, a small high window, cables. `size` = the room (origin =
## top-left; the floor line is at `floor_y`).

@export var size := Vector2(640, 360):
	set(value):
		size = value
		queue_redraw()
@export var floor_y := 288.0:
	set(value):
		floor_y = value
		queue_redraw()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func _draw() -> void:
	var brick := Color("6a3a32")
	var mortar := Color("4a2822")
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, floor_y)), brick)
	# Running bond (16 x 6 px, every other row shifted half a brick), every
	# fifth-ish brick a shade lighter: it repeats every 80 x 60 px, so it is
	# one tile (PatternTexture), not ~17,000 rects (2026-12-11).
	var wall := PatternTexture.make("base_bricks", 80, 60, func(img: Image) -> void:
		for row in 10:
			var y := row * 6
			PatternTexture.fill(img, Rect2i(0, y + 5, 80, 1), mortar)
			var x := -8 if row % 2 == 0 else 0
			while x < 80:
				PatternTexture.fill(img, Rect2i(x, y, 1, 6), mortar)
				if (x * 7 + y) % 5 == 0:
					PatternTexture.fill(img, Rect2i(x + 1, y, 14, 5), brick.lightened(0.06))
				x += 16)
	draw_texture_rect(wall, Rect2(Vector2.ZERO, Vector2(size.x, floor_y)), true)
	# soft dark corners: it's a storage, not a palace
	for i in 6:
		draw_rect(Rect2(0, 0, size.x, 12 - i * 2), Color(0, 0, 0, 0.08))
	# small high window with the street light behind it
	var wx := size.x * 0.72
	draw_rect(Rect2(wx - 1, 61, 46, 22), Color("1d1a22"))
	draw_rect(Rect2(wx, 62, 44, 20), Color("3a4a6a"))
	draw_rect(Rect2(wx + 21, 62, 2, 20), Color("1d1a22"))
	draw_rect(Rect2(wx, 62, 44, 3), Color("5a6a8a"))
	# a long cable along the wall
	draw_line(Vector2(0, 120), Vector2(size.x * 0.4, 132), Color("1d1a22"), 1.0)
	draw_line(Vector2(size.x * 0.4, 132), Vector2(size.x, 118), Color("1d1a22"), 1.0)
	# skirting and floor planks (a plank joint every 60 px, shifted 18 px a row)
	draw_rect(Rect2(0, floor_y - 4, size.x, 4), Color("3a2a22"))
	draw_rect(Rect2(0, floor_y, size.x, size.y - floor_y), Color("8a5a3a"))
	var shift := int(fposmod(floor_y * 3.0, 60.0))
	var planks := PatternTexture.make("base_planks%d" % shift, 60, 60, func(img: Image) -> void:
		for row in 10:
			PatternTexture.fill(img, Rect2i(0, row * 6, 60, 1), Color("6a4228"))
			PatternTexture.fill(img, Rect2i(shift + row * 18, row * 6, 1, 6), Color("6a4228")))
	draw_texture_rect(planks, Rect2(0, floor_y, size.x, size.y - floor_y), true)
