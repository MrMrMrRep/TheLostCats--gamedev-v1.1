@tool
class_name SoundcheckRoomArt
extends Node2D
## The back wall of a Soundcheck room (graybox with a little character):
## rain over the alley, brick for the venue, damp stone below, night sky on
## the roof, black drapes backstage. `size` px; origin = top-left.
##
## Performance (2026-12-11): the repeating walls (brick, stone blocks, drape
## stripes) are one tiled texture each (`_pattern()`, made once and shared),
## not thousands of 1 px rects; the wall is drawn once. Only the weather
## layer (rain, twinkling stars: `_Weather`, a child) redraws every frame,
## and only while it is on screen.

enum Mood { ALLEY, BRICK, BASEMENT, CELLAR, ROOF, BACKSTAGE, RIG, STAGE }

const RAIN_DROPS := 60
const STARS := 40

@export var size := Vector2(640, 360):
	set(value):
		size = value
		queue_redraw()
		if _weather:
			_weather.queue_redraw()
@export var mood := Mood.BRICK:
	set(value):
		mood = value
		queue_redraw()
		if _weather:
			_weather.queue_redraw()

var _t := 0.0
var _weather: Node2D

static var _patterns := {}                  # key -> ImageTexture, shared by every room


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_weather = Node2D.new()
	_weather.name = "_Weather"
	_weather.draw.connect(_draw_weather)
	add_child(_weather, false, Node.INTERNAL_MODE_FRONT)


func _process(delta: float) -> void:
	if mood != Mood.ALLEY and mood != Mood.ROOF:
		return
	if Engine.is_editor_hint() or not _on_screen():
		return
	_t += delta
	_weather.queue_redraw()


## Any of this wall in the camera's view?
func _on_screen() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	var view := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	return view.intersects(Rect2(global_position, size))


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	match mood:
		Mood.ALLEY:
			draw_rect(r, Color("232c42"))
			_bricks(Color("4e2c26"), Color("3b2522"), 0.0, size.y * 0.75)
		Mood.BRICK:
			draw_rect(r, Color("5c4149"))
			_bricks(Color("5c4149"), Color("4e2c26"), 0.0, size.y)
		Mood.BASEMENT:
			_blocks(Color("524e58"), Color("6c6476"), 48, 24)
		Mood.CELLAR:
			_blocks(Color("41587a").darkened(0.4), Color("2a2830"), 72, 36)
		Mood.ROOF:
			draw_rect(r, Color("1e2433"))
		Mood.BACKSTAGE:
			draw_texture_rect(_pattern("drape", 18, 1, func(x: int, _y: int) -> Color:
				return Color("232c42") if x < 2 else Color("2a2830")), r, true)
		Mood.RIG:
			draw_rect(r, Color("1e2433"))
			var x := 0.0
			while x < size.x:
				draw_line(Vector2(x, 0), Vector2(x + 48, 48), Color("2a2830"), 1.0)
				draw_line(Vector2(x + 48, 0), Vector2(x, 48), Color("2a2830"), 1.0)
				x += 48
		Mood.STAGE:
			draw_rect(r, Color("232c42"))
			draw_rect(Rect2(size.x * 0.66, 0, size.x * 0.34, size.y), Color("5c4149"))
			var x := size.x * 0.66
			while x < size.x:
				draw_rect(Rect2(x, 0, 3, size.y), Color("4e2c26"))
				x += 20


## Running bond, 16 x 6 px bricks with 1 px mortar (every other row shifted
## half a brick), from y0 to y1.
func _bricks(face: Color, mortar: Color, y0: float, y1: float) -> void:
	var tex := _pattern("bricks%s%s" % [face.to_html(), mortar.to_html()], 16, 12, func(x: int, y: int) -> Color:
		var row := y / 6
		var vertical := x == (8 if row == 0 else 0)
		return mortar if y % 6 == 5 or vertical else face)
	draw_texture_rect(tex, Rect2(0, y0, size.x, y1 - y0), true)


## Stone blocks w x h with 1 px joints, every other row shifted half a block
## (the face is a plain rect: the joints alone are the texture).
func _blocks(face: Color, line: Color, w: int, h: int) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), face)
	var tex := _pattern("blocks%s%dx%d" % [line.to_html(), w, h], w, h * 2, func(x: int, y: int) -> Color:
		var vertical := x == ((w / 2) if y >= h else 0)
		return line if y % h == 0 or vertical else Color.TRANSPARENT)
	draw_texture_rect(tex, Rect2(Vector2.ZERO, size), true)


## A w x h tile painted by `pixel(x, y)`, made once per key.
static func _pattern(key: String, w: int, h: int, pixel: Callable) -> Texture2D:
	if _patterns.has(key):
		return _patterns[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			img.set_pixel(x, y, pixel.call(x, y))
	var tex := ImageTexture.create_from_image(img)
	_patterns[key] = tex
	return tex


func _draw_weather() -> void:
	if mood == Mood.ROOF:
		for i in STARS:
			var p := Vector2(fposmod(i * 97.0, size.x), fposmod(i * 53.0, size.y * 0.6))
			_weather.draw_rect(Rect2(p, Vector2(1, 1)), Color("f2e8da") if (i + int(_t * 2.0)) % 7 else Color("9db6d8"))
	if (mood == Mood.ALLEY or mood == Mood.ROOF) and not Engine.is_editor_hint():
		for i in RAIN_DROPS:
			var x := fposmod(i * 71.0 + _t * 40.0, size.x)
			var y := fposmod(i * 37.0 + _t * 420.0, size.y)
			_weather.draw_line(Vector2(x, y), Vector2(x - 2, y + 7), Color(0.62, 0.77, 0.89, 0.35), 1.0)
