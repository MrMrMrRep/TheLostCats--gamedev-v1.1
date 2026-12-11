class_name Spotlight
extends Node2D
## A swinging stage light (map `☼`): a beam `beam_len` px long swings
## ±`arc_deg` on a `period` s pendulum. 1 dmg ("heat") to whoever's in the
## beam; cross in the shadow windows. Origin = the lamp.

@export var beam_len := 168.0
@export var arc_deg := 35.0
@export var period := 3.0
@export var width := 18.0
@export var offset := 0.0

var _t := 0.0


func _ready() -> void:
	_t = offset
	z_index = 3


func angle() -> float:
	return deg_to_rad(arc_deg) * sin(TAU * _t / period)


func in_beam(p: Vector2) -> bool:
	var local := (p - global_position).rotated(-angle())
	return local.y > 0.0 and local.y < beam_len and absf(local.x) < width * (0.4 + 0.6 * local.y / beam_len)


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	var level := Level.of(self)
	if level == null:
		return
	for m in level.band.members:
		if not m.is_dead and in_beam(m.global_position + Vector2(0, -14)):
			m.hurt(1, global_position)


func _draw() -> void:
	var a := angle()
	var tip := Vector2(0, beam_len).rotated(a)
	var side := Vector2(width, 0).rotated(a)
	draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), tip + side, tip - side]), Color(1.0, 0.96, 0.7, 0.16))
	draw_rect(Rect2(-5, -5, 10, 7), Color("5a6070"))
	draw_circle(Vector2(0, 2).rotated(a), 3.0, Color("fff3b0"))
