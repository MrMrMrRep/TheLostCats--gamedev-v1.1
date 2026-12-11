@tool
class_name Gate
extends StaticBody2D
## Something a switch turns on or off: a gate (solid until opened) or a bridge
## (not there until extended). trigger() flips it. Origin = bottom-left for a
## bridge's walking surface; bottom-centre for a gate. Resets on death.

enum Style { GATE, BRIDGE }

@export var style := Style.GATE:
	set(value):
		style = value
		queue_redraw()
@export var size := Vector2(12, 48):
	set(value):
		size = value
		_update_shape()
		queue_redraw()
@export var solid := true:
	set(value):
		solid = value
		if _shape:
			_shape.set_deferred("disabled", not solid)
		queue_redraw()

@export var open_flag: StringName           ## opens for good when this level flag is set
@export var jam_flag: StringName            ## trigger() only opens it a crack until this level flag is set
@export var hackable := false               ## Joep's hack opens it directly (a hack gate)

var jammed := false
var _start_solid := true
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 0                # world
	collision_mask = 0
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()
	_shape.disabled = not solid
	_start_solid = solid
	if not Engine.is_editor_hint():
		add_to_group(&"resettable")
		if hackable:
			add_to_group(&"hackable")
		if open_flag != &"" or jam_flag != &"":
			_watch_flags.call_deferred()


func _watch_flags() -> void:
	var level := Level.of(self)
	if level == null:
		return
	level.flag_changed.connect(func(f: StringName, v: Variant) -> void:
		if v and f == open_flag:
			open()
		elif v and f == jam_flag and jammed:
			jammed = false
			open())
	if open_flag != &"" and level.flag(open_flag):
		open()


## A hack gate: Joep's hack opens it.
func hack(_by: BandMember = null) -> bool:
	if not hackable or not solid:
		return false
	trigger()
	return true


func can_hack(_member: BandMember) -> bool:
	return hackable and solid and not jammed


func trigger() -> void:
	if solid and jam_flag != &"":
		var level := Level.of(self)
		if level and not level.flag(jam_flag):
			jammed = true
			queue_redraw()
			FloatText.spawn(get_parent(), global_position + Vector2(0, -size.y - 8), "Jammed!", Color(1.0, 0.8, 0.5))
			return
	solid = not solid


## A pressure plate holds it open (R8's stage plate). Once its `open_flag`
## is set (the storage shutter's motor jammed), letting go doesn't shut it.
func on_plate(pressed: bool) -> void:
	if pressed:
		open()
	elif open_flag == &"" or not _flag_set(open_flag):
		close()


func _flag_set(f: StringName) -> bool:
	var level := Level.of(self) if is_inside_tree() else null
	return level != null and level.flag(f)


## A gate opens / a bridge extends (for switches that only ever open).
func open() -> void:
	solid = style == Style.BRIDGE


## An alarm shuts the gate (security camera).
func close() -> void:
	solid = style == Style.GATE


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	if open_flag != &"" and level and level.flag(open_flag):
		return                              # opened for good
	solid = _start_solid


func _rect() -> Rect2:
	if style == Style.BRIDGE:
		return Rect2(0, -size.y, size.x, size.y)
	return Rect2(-size.x / 2.0, -size.y, size.x, size.y)


func _update_shape() -> void:
	if _shape:
		var r := _rect()
		(_shape.shape as RectangleShape2D).size = r.size
		_shape.position = r.get_center()


func _draw() -> void:
	var r := _rect()
	if style == Style.BRIDGE:
		if solid:
			var x := r.position.x
			while x < r.end.x:
				draw_rect(Rect2(x, r.position.y, 7, r.size.y), Color("8a6a42"))
				x += 8.0
			draw_line(r.position, Vector2(r.end.x, r.position.y), Color("4a3420"), 1.0)
		else:
			draw_rect(r, Color(1, 1, 1, 0.12), false, 1.0)
	else:
		if solid:
			draw_rect(r, Color("3a3a44"))
			var x := r.position.x + 2
			while x < r.end.x:
				draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color("8a8a96"), 1.0)
				x += 4.0
		else:
			draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), Color("3a3a44"))
