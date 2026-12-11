class_name QuestCase
extends Area2D
## One of the stage hand's six flight cases (map `o`): counts the moment a
## band member touches it (not an inventory item). Level counter "cases".

@export var case_index := 1

var collected := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 16)
	col.shape = r
	col.position = Vector2(0, -8)
	add_child(col)
	body_entered.connect(_on_body)
	add_to_group(&"quest_case")


func _on_body(b: Node) -> void:
	if collected or not b is BandMember:
		return
	collected = true
	var level := Level.of(self)
	if level:
		level.set_flag(StringName("case_%d" % case_index))
		level.set_flag(&"cases", int(level.flags.get(&"cases", 0)) + 1)
		FloatText.spawn(level, global_position + Vector2(0, -24), "Flight case %d/6" % level.flags[&"cases"], Color("ffd36b"))
	Audio.sfx(&"coin")
	visible = false


func _draw() -> void:
	draw_rect(Rect2(-10, -16, 20, 16), Color("2b2b33"))
	draw_rect(Rect2(-10, -16, 20, 16), Color("c8ccd4"), false, 1.0)
	draw_rect(Rect2(-4, -10, 8, 2), Color("ffd36b"))
