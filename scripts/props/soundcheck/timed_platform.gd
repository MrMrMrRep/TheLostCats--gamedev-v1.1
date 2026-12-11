class_name TimedPlatform
extends StaticBody2D
## A neon letter (R5b's sign): a one-way platform that's solid only while lit,
## `on_time` on and `off_time` off, `offset` into its cycle (a marquee).
## `force_on_flag`: lit for good once the level flag is set (a hacked
## junction box), `dead` letters stay dark until then. Origin = top-left.

@export var size := Vector2(24, 8)
@export var letter := "A"
@export var on_time := 2.0
@export var off_time := 1.5
@export var offset := 0.0
@export var dead := false
@export var force_on_flag: StringName

var _t := 0.0
var _col: CollisionShape2D
var _lit := true


func _ready() -> void:
	collision_layer = 1 << 1
	collision_mask = 0
	_col = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_col.shape = r
	_col.position = size / 2.0
	_col.one_way_collision = true
	add_child(_col)
	_t = offset
	add_to_group(&"timed_platform")


func is_lit() -> bool:
	var level := Level.of(self)
	if level and force_on_flag != &"" and level.flag(force_on_flag):
		return true
	if dead:
		return false
	return fmod(_t, on_time + off_time) < on_time


func _physics_process(delta: float) -> void:
	_t += delta
	var lit := is_lit()
	if lit != _lit:
		_lit = lit
		_col.set_deferred("disabled", not lit)
	queue_redraw()


func _draw() -> void:
	var c := Color("ff5c8a") if _lit else Color("4a2a3a")
	draw_rect(Rect2(Vector2.ZERO, size), c)
	draw_string(ThemeDB.fallback_font, Vector2(size.x / 2.0 - 3, -3), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, c.lightened(0.3) if _lit else c)
