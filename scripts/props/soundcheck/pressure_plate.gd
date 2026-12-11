class_name PressurePlate
extends Area2D
## A plate in the floor (map `P` heavy, `p` light). Pressed while someone with
## Power >= `min_power` stands on it (a parked member counts: Jay holds it for
## as long as you like). `latch_after` > 0: stays down for good after that
## many seconds (R0's teaching plate). Tells `targets` on_plate(pressed) and
## sets the level flag `sets_flag` while pressed. Origin = floor surface, centre.

signal pressed
signal released

@export var min_power := 4
@export var latch_after := 0.0
@export var width := 24.0
@export var targets: Array[NodePath] = []
@export var sets_flag: StringName

var is_pressed := false
var latched := false
var _held := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(width - 4.0, 10)
	col.shape = r
	col.position = Vector2(0, -5)
	add_child(col)
	add_to_group(&"pressure_plate")


func _physics_process(delta: float) -> void:
	var down := latched
	if not down:
		for b in get_overlapping_bodies():
			if b is BandMember and not b.is_dead and b.profile.power >= min_power and b.is_on_floor():
				down = true
				break
	if down and latch_after > 0.0 and not latched:
		_held += delta
		if _held >= latch_after:
			latched = true
			FloatText.spawn(get_parent(), global_position + Vector2(0, -30), "Click!", Color("ffd36b"))
	elif not down:
		_held = 0.0
	if down != is_pressed:
		is_pressed = down
		queue_redraw()
		Audio.sfx(&"switch", 0.0)
		var level := Level.of(self)
		if level and sets_flag != &"":
			level.set_flag(sets_flag, down)
		for p in targets:
			var t := get_node_or_null(p)
			if t and t.has_method(&"on_plate"):
				t.on_plate(down)
		if down:
			pressed.emit()
			for b in get_overlapping_bodies():
				if b is BandMember and b.profile.power >= min_power:
					b.bark(&"plate")
		else:
			released.emit()


## A SyncLock's source (the Static's sync gates): pressed counts as live.
func is_live() -> bool:
	return is_pressed


func _draw() -> void:
	var h := 2.0 if is_pressed else 4.0
	draw_rect(Rect2(-width / 2.0, -h, width, h), Color("d9a441") if min_power >= 4 else Color("9fb4c8"))
	draw_rect(Rect2(-width / 2.0, -h, width, h), Color("5a4020"), false, 1.0)
	if min_power >= 4:
		draw_string(ThemeDB.fallback_font, Vector2(-3, -6), "4", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("fff7df"))
