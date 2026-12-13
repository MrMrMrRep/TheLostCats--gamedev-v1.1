class_name ResourceDrop
extends Node2D
## A bit of scrap, wire, a tube or a fragment, spilt from a pile or a raider
## (Basecamp.spill): it pops up, falls to the road, then flies to Joep and
## counts (Basecamp.gain). Nobody about: it counts anyway after a while.

const ICON := "res://assets/static/camp/icon_%s.png"
const POP := 0.45                           # s before it heads for Joep
const GIVE_UP := 5.0                        # s: counted wherever Joep is
const FLOOR_DROP := 6.0                     # px below the spill point: the road

var kind: StringName = &"scrap"
var camp: Basecamp
var velocity := Vector2.ZERO
var _t := 0.0
var _floor := INF
var _tex: Texture2D


func _ready() -> void:
	var p := ICON % ("fragment" if kind == &"fragments" else String(kind))
	_tex = load(p) if ResourceLoader.exists(p) else null
	z_index = 3


func _process(delta: float) -> void:
	_t += delta
	if _floor == INF:
		_floor = global_position.y + FLOOR_DROP
	var j: BandMember = camp.joep() if camp else null
	if _t < POP or j == null:
		velocity.y += 420.0 * delta
		global_position += velocity * delta
		if global_position.y > _floor:
			global_position.y = _floor
			velocity = Vector2(velocity.x * 0.5, -velocity.y * 0.3)
	else:
		var to := j.global_position + Vector2(0, -12) - global_position
		var speed := 120.0 + 400.0 * (_t - POP)
		if to.length() < 8.0 or _t > GIVE_UP:
			_collect()
			return
		global_position += to.normalized() * minf(speed * delta, to.length())
	queue_redraw()


func _collect() -> void:
	if camp:
		camp.gain(kind, 1)
	Audio.sfx(&"coin")
	queue_free()


func _draw() -> void:
	if _tex == null:
		draw_rect(Rect2(-2, -2, 4, 4), StaticPalette.WARM)
		return
	var s := _tex.get_size() * 0.75
	draw_texture_rect(_tex, Rect2(-s / 2.0, s), false)
