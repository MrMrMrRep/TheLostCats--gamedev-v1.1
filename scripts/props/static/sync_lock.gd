@tool
class_name SyncLock
extends Node2D
## The brain of a simultaneous gate: watches its `sources` (anything with
## is_live(): SyncLevers, PressurePlates, a SignalHackPanel, a CableLink, a
## StompTrigger) and fires once they're all live together for `hold_time`
## seconds (0: the same instant; the finale's momentary actions stay live
## finale_overlap seconds, so "within 2.5 s" is "all live at once").
## Firing: the circuit lines race from every source to here, the chord plays,
##   `sets_flag` is set (latched: for good) and each of `targets` gets open();
##   `pulse_time` > 0: instead each target gets suppress(pulse_time) and it can
##   fire again once a source lets go (Phase Gauntlet's 4 s safe corridor);
##   `once_flag` is set the first time either way.
## Draws a little panel with one light per source. Origin = the panel.

signal fired

@export var sources: Array[NodePath] = []
@export var hold_time := 0.0
@export var sets_flag: StringName
@export var once_flag: StringName
@export var targets: Array[NodePath] = []
@export var pulse_time := 0.0
@export var title := "SYNC":
	set(value):
		title = value
		queue_redraw()

var done := false                           # latched (sets_flag)
var _held := 0.0
var _armed := true                          # pulse mode: ready to fire again
var _race := -1.0                           # >= 0: the circuit lines are racing in


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group(&"sync_lock")
		add_to_group(&"resettable")
		_watch.call_deferred()


func _watch() -> void:
	var level := Level.of(self)
	if level and sets_flag != &"" and level.flag(sets_flag):
		done = true                         # (level selection: started past it)


func source_nodes() -> Array:
	var out := []
	for p in sources:
		var n := get_node_or_null(p)
		if n:
			out.append(n)
	return out


func live_count() -> int:
	var n := 0
	for s in source_nodes():
		if s.is_live():
			n += 1
	return n


func all_live() -> bool:
	var s := source_nodes()
	return not s.is_empty() and live_count() == s.size()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _race >= 0.0:
		_race += delta
		if _race > 0.8:
			_race = -1.0
	if done and pulse_time <= 0.0:
		queue_redraw()
		return
	if all_live():
		_held += delta
		if _held >= hold_time and _armed:
			fire()
	else:
		_held = 0.0
		_armed = true
	queue_redraw()


func fire() -> void:
	_armed = false
	_race = 0.0
	Audio.sfx(&"sync_chord", 0.0)
	GameFeel.shake(get_tree(), 2.5, 0.25)
	SignalBurst.spawn(get_parent(), global_position, 64.0, StaticPalette.CYAN, 0.8)
	var level := Level.of(self)
	if level and once_flag != &"":
		level.set_flag(once_flag)
	if pulse_time > 0.0:
		for p in targets:
			var t := get_node_or_null(p)
			if t and t.has_method(&"suppress"):
				t.suppress(pulse_time)
		FloatText.spawn(get_parent(), global_position + Vector2(0, -24), "In sync! %.0f s" % pulse_time, StaticPalette.GREEN)
	else:
		done = true
		if level and sets_flag != &"":
			level.set_flag(sets_flag)
		for p in targets:
			var t := get_node_or_null(p)
			if t and t.has_method(&"open"):
				t.open()
		FloatText.spawn(get_parent(), global_position + Vector2(0, -24), "In sync!", StaticPalette.GREEN)
	fired.emit()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	if done and pulse_time <= 0.0:
		return                              # a gate that opened stays open
	_held = 0.0
	_armed = true


func _draw() -> void:
	var srcs: Array = [] if Engine.is_editor_hint() else source_nodes()
	var n := maxi(srcs.size(), sources.size())
	var w := 10.0 + n * 8.0
	var lit := done and pulse_time <= 0.0
	draw_rect(Rect2(-w / 2.0, -12, w, 12), StaticPalette.NIGHT)
	draw_rect(Rect2(-w / 2.0, -12, w, 12), StaticPalette.CYAN if lit else StaticPalette.CYAN_DIM, false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(-w / 2.0, -15), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, StaticPalette.CYAN_DIM)
	for i in n:
		var on: bool = lit or (i < srcs.size() and srcs[i].is_live())
		draw_rect(Rect2(-w / 2.0 + 6.0 + i * 8.0, -8, 4, 4), StaticPalette.GREEN if on else StaticPalette.RED)
	if Engine.is_editor_hint():
		return
	# the circuit lines: right-angle runs from every source to here
	var a := 0.25 if not lit else 0.5
	if _race >= 0.0:
		a = 1.0
	for s in srcs:
		var from: Vector2 = to_local(s.global_position) + Vector2(0, -8)
		var mid := Vector2(from.x, -6)
		var c := Color(StaticPalette.CYAN, a if (s.is_live() or lit or _race >= 0.0) else 0.08)
		if _race >= 0.0:
			var k := clampf(_race / 0.5, 0.0, 1.0)     # the light races along the run
			var p1 := from.lerp(mid, minf(k * 2.0, 1.0))
			draw_line(from, p1, c, 1.0)
			if k > 0.5:
				draw_line(mid, mid.lerp(Vector2(0, -6), (k - 0.5) * 2.0), c, 1.0)
		else:
			draw_line(from, mid, c, 1.0)
			draw_line(mid, Vector2(0, -6), c, 1.0)
