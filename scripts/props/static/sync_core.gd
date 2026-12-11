@tool
class_name SyncCore
extends Area2D
## Echo Sync's Core: a 6-tile pad. `cats` cats standing on it together for
## `hold` seconds straight (SyncSignalConfig r3_core_cats, r3_core_time) fill
## the meter; anyone stepping off empties it. Full: a beam goes up, the level
## flag `sets_flag` is set and `targets` open(). Origin = floor surface, centre.

signal synced

@export var width := 144.0:
	set(value):
		width = value
		_update_shape()
		queue_redraw()
@export var cats := 3
@export var hold := 3.0
@export var sets_flag: StringName = &"core_synced"
@export var targets: Array[NodePath] = []

var fill := 0.0                             # 0..1
var done := false
var _shape: CollisionShape2D
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2
	monitorable = false
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()
	if not Engine.is_editor_hint():
		add_to_group(&"sync_core")
		add_to_group(&"resettable")
		_watch.call_deferred()


func _watch() -> void:
	var level := Level.of(self)
	if level and sets_flag != &"" and level.flag(sets_flag):
		done = true
		fill = 1.0


func _update_shape() -> void:
	if _shape:
		(_shape.shape as RectangleShape2D).size = Vector2(width, 30)
		_shape.position = Vector2(0, -15)


## Cats standing on it now.
func cats_on() -> int:
	var n := 0
	for b in get_overlapping_bodies():
		if b is BandMember and not b.is_dead:
			n += 1
	return n


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if not done:
		if cats_on() >= cats:
			var before := fill
			fill = minf(fill + delta / maxf(hold, 0.05), 1.0)
			if int(before * 3.0) != int(fill * 3.0):
				Audio.sfx(&"wire_click", 0.0)
			if fill >= 1.0:
				_sync()
		elif fill > 0.0:
			fill = 0.0
			Audio.sfx(&"wire_error", 0.0)
	queue_redraw()


func _sync() -> void:
	done = true
	Audio.sfx(&"sync_chord", 0.0)
	GameFeel.shake(get_tree(), 4.0, 0.4)
	SignalBurst.spawn(get_parent(), global_position + Vector2(0, -20), width * 0.8, StaticPalette.GREEN, 1.0)
	var level := Level.of(self)
	if level and sets_flag != &"":
		level.set_flag(sets_flag)
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"open"):
			t.open()
	FloatText.spawn(get_parent(), global_position + Vector2(0, -60), "CORE IN SYNC", StaticPalette.GREEN)
	synced.emit()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	if not done:
		fill = 0.0


func _draw() -> void:
	var w := width
	var on := 0 if Engine.is_editor_hint() else cats_on()
	draw_rect(Rect2(-w / 2.0, -4, w, 4), StaticPalette.INDIGO)
	draw_rect(Rect2(-w / 2.0, -4, w, 1), StaticPalette.GREEN if done else StaticPalette.CYAN)
	for i in cats:                          # one light per cat it needs
		var x := -((cats - 1) * 10.0) / 2.0 + i * 10.0
		draw_rect(Rect2(x - 2, -10, 4, 4), StaticPalette.GREEN if (done or i < on) else StaticPalette.RED)
	# the meter: a ring over the pad
	var c := Vector2(0, -48)
	draw_arc(c, 14.0, 0.0, TAU, 32, StaticPalette.CYAN_DEEP, 3.0)
	if fill > 0.0:
		draw_arc(c, 14.0, -PI / 2.0, -PI / 2.0 + TAU * fill, 32, StaticPalette.GREEN if done else StaticPalette.CYAN, 3.0)
	draw_circle(c, 6.0 + sin(_t * 4.0) * 1.0, Color(StaticPalette.CYAN, 0.25 + 0.5 * fill))
	if done:
		var flick := 0.7 + 0.3 * sin(_t * 18.0)
		draw_rect(Rect2(-4, -400, 8, 352), Color(StaticPalette.GREEN, 0.18 * flick))   # the beam
		draw_rect(Rect2(-1, -400, 2, 352), Color(StaticPalette.HOT, 0.6 * flick))
