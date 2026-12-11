class_name RewireNode
extends Control
## One node of the Signal Rewire board: a dark disc with its number. Grey while
## it still needs wires, green when it has exactly its number, red when it has
## too many. A pulsing glow when it's right; corner ticks for the keyboard /
## gamepad cursor; a hot ring when picked. The board (SignalRewireMinigame)
## sets the state; this only draws. Centred on `position + size / 2`.

const R := 12.0

var index := 0
var need := 0
var have := 0
var cursor := false
var picked := false
var solved := false                         # the whole board: everything glows green
var flash := 0.0                            # > 0: a refused wire flashes it red
var _t := 0.0


func _init() -> void:
	size = Vector2(R * 2.0 + 16.0, R * 2.0 + 16.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func centre() -> Vector2:
	return position + size / 2.0


func place(at: Vector2) -> void:
	position = at - size / 2.0


func _process(delta: float) -> void:
	_t += delta
	flash = maxf(flash - delta, 0.0)
	queue_redraw()


func ring_color() -> Color:
	if flash > 0.0 or (have > need and not solved):
		return StaticPalette.RED
	if have == need or solved:
		return StaticPalette.GREEN
	return StaticPalette.SCAN


func _draw() -> void:
	var c := size / 2.0
	var ring := ring_color()
	var pulse := 0.6 + 0.4 * sin(_t * 4.0 + index * 0.7)
	if have == need or solved:
		draw_circle(c, R + 6.0, Color(StaticPalette.GREEN, 0.10 * pulse))
		draw_circle(c, R + 3.0, Color(StaticPalette.GREEN, 0.16 * pulse))
	elif have > need:
		draw_circle(c, R + 4.0, Color(StaticPalette.RED, 0.18))
	draw_circle(c, R, StaticPalette.VOID)
	draw_arc(c, R, 0.0, TAU, 28, ring, 2.0)
	draw_arc(c, R - 3.0, 0.0, TAU, 24, Color(ring, 0.25), 1.0)
	# The number, plus a small "have" gauge under it (ticks per wire).
	var font := get_theme_default_font()
	var txt := str(need)
	var ts := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	draw_string(font, c + Vector2(-ts.x / 2.0, 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ring.lightened(0.2))
	if have > 0 and not solved:
		var n := mini(have, 8)
		var w := n * 3.0 - 1.0
		for i in n:
			draw_rect(Rect2(c + Vector2(-w / 2.0 + i * 3.0, R - 5.0), Vector2(2, 2)), Color(ring, 0.8))
	if picked:
		draw_arc(c, R + 4.0, 0.0, TAU, 28, StaticPalette.HOT, 1.5)
	if cursor and not solved:
		var r := R + 7.0
		for k in 4:
			var ang := k * PI / 2.0 + PI / 4.0
			var q := c + Vector2(cos(ang), sin(ang)) * r
			draw_rect(Rect2(q - Vector2(1.5, 1.5), Vector2(3, 3)), StaticPalette.HOT)
