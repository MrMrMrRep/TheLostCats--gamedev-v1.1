class_name PatternTexture
extends RefCounted
## Repeating wall patterns (brick, stone joints, planks, drapes) as one small
## tile, made once per key and shared, drawn with
## `draw_texture_rect(tex, rect, true)` on a CanvasItem whose texture_repeat
## is ENABLED. One draw command instead of thousands of 1 px rects
## (2026-12-11: those rects cost the Soundcheck and the practice hall up to
## 19,000 drawn items a frame).

static var _cache := {}


## The tile `key` (w x h px, transparent), painted once by `paint(img)`.
static func make(key: String, w: int, h: int, paint: Callable) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	paint.call(img)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


## Fill `r` in the tile, wrapping round its edges (a pattern drawn from
## negative x, or past the right edge, lands where it repeats).
static func fill(img: Image, r: Rect2i, c: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			img.set_pixel(posmod(x, w), posmod(y, h), c)
