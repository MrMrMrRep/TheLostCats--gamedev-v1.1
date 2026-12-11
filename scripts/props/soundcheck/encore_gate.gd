class_name EncoreGate
extends StaticBody2D
## The stage exit: shut until every CueMark in `marks` is lit (all five on
## their marks). Then it opens and sets the level flag `sets_flag`.
## Origin = bottom-centre.

signal all_present

@export var marks: Array[NodePath] = []
@export var size := Vector2(16, 72)
@export var sets_flag: StringName = &"encore"

var open := false
var _col: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 0
	collision_mask = 0
	_col = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_col.shape = r
	_col.position = Vector2(0, -size.y / 2.0)
	add_child(_col)


func lit_count() -> int:
	var n := 0
	for p in marks:
		var m := get_node_or_null(p) as CueMark
		if m and m.lit:
			n += 1
	return n


func _physics_process(_delta: float) -> void:
	if open:
		return
	if marks.size() > 0 and lit_count() == marks.size():
		open = true
		_col.set_deferred("disabled", true)
		Audio.sfx(&"door")
		var level := Level.of(self)
		if level and sets_flag != &"":
			level.set_flag(sets_flag)
		all_present.emit()
	queue_redraw()


func _draw() -> void:
	if open:
		return
	draw_rect(Rect2(-size.x / 2.0, -size.y, size.x, size.y), Color("3a3440"))
	for i in marks.size():
		draw_circle(Vector2(0, -size.y + 8 + i * 9), 3.0, Color("ffd36b") if i < lit_count() else Color(0.3, 0.3, 0.35))
