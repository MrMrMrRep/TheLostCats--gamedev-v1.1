class_name PokeTarget
extends Node2D
## Something Nikki's poke can hit (group `pokeable`): a rope holding a case,
## a safety pin. A poke sets the level flag `sets_flag`, calls trigger() on
## `targets`, and it's gone. `shape_label` only changes the drawing.

signal poked

@export var sets_flag: StringName
@export var targets: Array[NodePath] = []
@export var label := "pin"
@export var drop := Vector2.ZERO             ## a hanging thing falls this far (drawn)

var hit := false


func _ready() -> void:
	add_to_group(&"pokeable")


func poke_offset() -> Vector2:
	return Vector2.ZERO


func on_poke(_by: BandMember) -> void:
	if hit:
		return
	hit = true
	remove_from_group(&"pokeable")
	Audio.sfx(&"break")
	var level := Level.of(self)
	if level and sets_flag != &"":
		level.set_flag(sets_flag)
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"trigger"):
			t.trigger()
	FloatText.spawn(get_parent(), global_position + Vector2(0, -14), "Ping!", Color("4da3ff"))
	poked.emit()
	queue_redraw()


func _draw() -> void:
	if hit:
		if drop != Vector2.ZERO:
			draw_rect(Rect2(drop + Vector2(-10, -16), Vector2(20, 16)), Color("2b2b33"))
		return
	match label:
		"rope":
			draw_line(Vector2(0, -24), Vector2(0, 12), Color("b08a5a"), 2.0)
			draw_rect(Rect2(-10, 12, 20, 16), Color("2b2b33"))
			draw_rect(Rect2(-10, 12, 20, 16), Color("c8ccd4"), false, 1.0)
		_:
			draw_circle(Vector2.ZERO, 4.0, Color("d9a441"))
			draw_line(Vector2(-6, 0), Vector2(6, 0), Color("fff3b0"), 1.0)
