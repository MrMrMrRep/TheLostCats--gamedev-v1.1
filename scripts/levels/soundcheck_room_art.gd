@tool
class_name SoundcheckRoomArt
extends Node2D
## The back wall of a Soundcheck room (graybox with a little character):
## rain over the alley, brick for the venue, damp stone below, night sky on
## the roof, black drapes backstage. `size` px; origin = top-left.

enum Mood { ALLEY, BRICK, BASEMENT, CELLAR, ROOF, BACKSTAGE, RIG, STAGE }

@export var size := Vector2(640, 360):
	set(value):
		size = value
		queue_redraw()
@export var mood := Mood.BRICK:
	set(value):
		mood = value
		queue_redraw()

var _t := 0.0
var _sky: Node2D                            # rain and stars: redrawn each frame on their own


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_sky = Node2D.new()
	_sky.name = "Sky"
	add_child(_sky)
	_sky.draw.connect(_draw_sky)


## Only the rain (and the roof's twinkling stars) moves, so only this layer
## redraws; the brick wall under it is drawn once.
func _process(delta: float) -> void:
	if _sky and (mood == Mood.ALLEY or mood == Mood.ROOF):
		_t += delta
		_sky.queue_redraw()


func _draw_sky() -> void:
	if mood == Mood.ROOF:
		for i in 40:
			var p := Vector2(fposmod(i * 97.0, size.x), fposmod(i * 53.0, size.y * 0.6))
			_sky.draw_rect(Rect2(p, Vector2(1, 1)), Color("f2e8da") if (i + int(_t * 2.0)) % 7 else Color("9db6d8"))
	if mood == Mood.ALLEY or mood == Mood.ROOF:
		for i in 60:
			var x := fposmod(i * 71.0 + _t * 40.0, size.x)
			var y := fposmod(i * 37.0 + _t * 420.0, size.y)
			_sky.draw_line(Vector2(x, y), Vector2(x - 2, y + 7), Color(0.62, 0.77, 0.89, 0.35), 1.0)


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
			draw_rect(r, Color("524e58"))
			_blocks(Color("6c6476"), 48.0, 24.0)
		Mood.CELLAR:
			draw_rect(r, Color("41587a").darkened(0.4))
			_blocks(Color("2a2830"), 72.0, 36.0)
		Mood.ROOF:
			draw_rect(r, Color("1e2433"))
		Mood.BACKSTAGE:
			draw_rect(r, Color("2a2830"))
			var x := 0.0
			while x < size.x:
				draw_rect(Rect2(x, 0, 2, size.y), Color("232c42"))
				x += 18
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


func _bricks(face: Color, mortar: Color, y0: float, y1: float) -> void:
	draw_rect(Rect2(0, y0, size.x, y1 - y0), face)
	var y := y0
	var row := 0
	while y < y1:
		draw_rect(Rect2(0, y + 5, size.x, 1), mortar)
		var x := -8.0 if row % 2 == 0 else 0.0
		while x < size.x:
			draw_rect(Rect2(x, y, 1, 6), mortar)
			x += 16
		y += 6
		row += 1


func _blocks(line: Color, w: float, h: float) -> void:
	var y := 0.0
	var row := 0
	while y < size.y:
		draw_rect(Rect2(0, y, size.x, 1), line)
		var x := (w / 2.0) if row % 2 else 0.0
		while x < size.x:
			draw_rect(Rect2(x, y, 1, h), line)
			x += w
		y += h
		row += 1
