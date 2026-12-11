class_name FreqZap
extends Node2D
## Where a frequency-gun shot hits (or runs out): a burst of teal lightning,
## 3 frames (SpriteCook, tools/spritecook/freq_gun.py), then it fades.

const SHEET := preload("res://assets/sprites/items/freq_gun/freq_zap.png")
const FRAMES := 3
const FPS := 20.0
const FADE := 0.18
const SCALE := 0.45

var size := 1.0                             # 0.5: a shot that ran out of range
var _t := 0.0


func _ready() -> void:
	z_index = 6
	rotation = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	if _t >= FRAMES / FPS + FADE:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var w := SHEET.get_width() / float(FRAMES)
	var h := float(SHEET.get_height())
	var frame := mini(int(_t * FPS), FRAMES - 1)
	var a := clampf(1.0 - (_t - FRAMES / FPS) / FADE, 0.0, 1.0)
	var k := SCALE * size * (1.0 + 0.3 * maxf(_t - FRAMES / FPS, 0.0) / FADE)
	draw_texture_rect_region(SHEET, Rect2(-w * k / 2.0, -h * k / 2.0, w * k, h * k),
		Rect2(frame * w, 0, w, h), Color(1, 1, 1, a))
