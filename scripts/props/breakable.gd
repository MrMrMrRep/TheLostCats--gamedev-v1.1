@tool
class_name Breakable
extends StaticBody2D
## Solid thing that gives way to the right hit (skills v3, docs/skills.md):
##   walls  B (FRAGILE_WALL, GLASS)   Jay's slap ("slap")
##   thick  T (THICK_WALL)            a boosted slap or Four + Slap
##   floor  F (CRACKED_FLOOR)         the Germ's Four on the Floor ("stomp")
##   thick  f (THICK_FLOOR)           a boosted stomp or Four + Slap (a normal
##                                    stomp only cracks it more)
##   crates   (WOOD)                  any hit: slap, stomp, the Germ's sticks
## Four + Slap ("combo") breaks them all. Origin = bottom centre. Resets on
## death (in levels that reset rooms). `fall_to`: what a broken floor or wall
## turns into (R8's stage flat wedges into a step): a solid block placed there.
## Placeholder art drawn in code.

signal broken

enum Mat { GLASS, FRAGILE_WALL, WOOD, CRACKED_FLOOR, THICK_WALL, THICK_FLOOR }

const BREAKS_WITH := {
	Mat.GLASS: [&"slap", &"slap_boost", &"melee", &"poke", &"combo", &"impact"],
	Mat.FRAGILE_WALL: [&"slap", &"slap_boost", &"combo", &"impact"],
	Mat.WOOD: [&"slap", &"slap_boost", &"melee", &"stomp", &"stomp_boost", &"combo", &"impact"],
	Mat.CRACKED_FLOOR: [&"stomp", &"stomp_boost", &"combo", &"impact"],
	Mat.THICK_WALL: [&"slap_boost", &"combo"],
	Mat.THICK_FLOOR: [&"stomp_boost", &"combo"],
}
## Hits that only crack a thick block (feedback: "need more").
const CRACKS_WITH := {
	Mat.THICK_WALL: [&"slap"],
	Mat.THICK_FLOOR: [&"stomp"],
}

@export var id: StringName                  ## the level remembers it broke (Level flag "broken_<id>")
@export var wedge := Rect2()                ## after breaking: a solid block here (local px), e.g. a fallen stage flat
@export var substance := Mat.WOOD:
	set(value):
		substance = value
		queue_redraw()
@export var size := Vector2(24, 48):
	set(value):
		size = value
		_update_shape()
		queue_redraw()

var is_broken := false
var cracks := 0                             # a thick block hit with too little

var _shape: CollisionShape2D
var _wedge: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 0                # world
	collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()
	if wedge.size != Vector2.ZERO:
		_wedge = CollisionShape2D.new()
		_wedge.shape = RectangleShape2D.new()
		(_wedge.shape as RectangleShape2D).size = wedge.size
		_wedge.position = wedge.get_center()
		_wedge.disabled = true
		add_child(_wedge)
	if not Engine.is_editor_hint():
		add_to_group(&"resettable")
		add_to_group(&"breakable")


## Returns true if this attack breaks this substance.
func break_by(kind: StringName) -> bool:
	if is_broken:
		return false
	if not BREAKS_WITH[substance].has(kind):
		if CRACKS_WITH.get(substance, []).has(kind):
			cracks += 1
			Audio.sfx(&"punch")
			GameFeel.shake(get_tree(), 1.5, 0.1)
			FloatText.spawn(get_parent(), global_position + Vector2(0, -size.y - 8), "Too thick!", Color(1.0, 0.8, 0.5))
			queue_redraw()
		return false
	is_broken = true
	if _wedge:
		_wedge.set_deferred("disabled", false)
	var level := Level.of(self) if is_inside_tree() else null
	if level and id != &"":
		level.set_flag(StringName("broken_%s" % id))
	Audio.sfx(&"break")
	GameFeel.shake(get_tree(), 3.0, 0.2)
	_shape.set_deferred("disabled", true)
	_burst()
	queue_redraw()
	broken.emit()
	return true


## Breaks without a hit (a level that remembers it broke).
func set_broken() -> void:
	if is_broken:
		return
	is_broken = true
	_shape.set_deferred("disabled", true)
	if _wedge:
		_wedge.set_deferred("disabled", false)
	queue_redraw()


func is_floor() -> bool:
	return substance == Mat.CRACKED_FLOOR or substance == Mat.THICK_FLOOR


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return                              # the world doesn't reset in these levels
	is_broken = false
	cracks = 0
	queue_redraw()
	_shape.set_deferred("disabled", false)
	if _wedge:
		_wedge.set_deferred("disabled", true)


func _update_shape() -> void:
	if _shape:
		(_shape.shape as RectangleShape2D).size = size
		_shape.position = Vector2(0, -size.y / 2.0)


func _burst() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 14
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = size / 2.0
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.0
	p.color = _color()
	p.position = position + Vector2(0, -size.y / 2.0)
	get_parent().add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _color() -> Color:
	match substance:
		Mat.GLASS: return Color(0.7, 0.9, 1.0, 0.8)
		Mat.FRAGILE_WALL: return Color("7a7680")
		Mat.WOOD: return Color("8a5a32")
		Mat.THICK_WALL: return Color("3d6f8f")
		Mat.THICK_FLOOR: return Color("3d6f8f")
		_: return Color("4a3a30")


func _draw() -> void:
	if is_broken:
		if wedge.size != Vector2.ZERO:       # the fallen piece, wedged
			draw_rect(wedge, Color("6b4a35"))
			draw_rect(wedge, Color("3a2a24"), false, 1.0)
		return
	var r := Rect2(-size.x / 2.0, -size.y, size.x, size.y)
	match substance:
		Mat.GLASS:
			draw_rect(r, Color(0.6, 0.85, 1.0, 0.35))
			draw_rect(r, Color(0.8, 0.95, 1.0, 0.9), false, 1.0)
			draw_line(r.position + Vector2(4, 6), r.position + Vector2(10, 0), Color(1, 1, 1, 0.8), 1.0)
		Mat.FRAGILE_WALL:
			draw_rect(r, Color("5e5a64"))
			draw_polyline(PackedVector2Array([r.position + Vector2(6, 4), r.position + Vector2(12, 16), r.position + Vector2(8, 26), r.position + Vector2(16, size.y - 4)]), Color("2a2830"), 1.0)
		Mat.WOOD:
			draw_rect(r, Color("8a5a32"))
			draw_rect(r, Color("4a2e18"), false, 1.0)
			draw_line(r.position, r.end, Color("4a2e18"), 1.0)
			draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), Color("4a2e18"), 1.0)
		Mat.THICK_WALL, Mat.THICK_FLOOR:
			draw_rect(r, Color("3d6f8f"))
			draw_rect(r.grow(-2.0), Color("2e5470"), false, 2.0)
			for i in cracks + 1:
				var y := r.position.y + (i + 1) * r.size.y / (cracks + 2)
				draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 3, y - 4), Color("16283a"), 1.0)
		Mat.CRACKED_FLOOR:
			draw_rect(r, Color("4a3a30"))
			draw_polyline(PackedVector2Array([r.position + Vector2(2, 3), r.position + Vector2(9, 8), r.position + Vector2(15, 4), r.position + Vector2(22, 10)]), Color("1a1210"), 1.0)
