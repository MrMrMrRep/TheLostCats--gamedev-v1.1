class_name HazardArea
extends Area2D
## A box of trouble (Soundcheck map `^ _ ~`):
##   WATER  slows (speed x0.5, jump x0.8); crates float in it
##   LIVE   water or a wire with current: 1 dmg every 0.5 s (and it slows)
##   KO     spikes, a bottomless drop: out at once
## `disabled_by_flag`: a level flag turns LIVE into plain water for good (the
## T chunk shorts the cable, the breaker latches the wire). trigger() flips the
## current (a hack panel; `HackPanel.timed` flips it back). Origin = top-left.

enum Mode { WATER, LIVE, KO }

const TICK := 0.5
const WATER_COLOR := Color(0.24, 0.42, 0.62, 0.55)
const LIVE_COLOR := Color(0.55, 0.85, 1.0, 0.65)

@export var mode := Mode.WATER
@export var size := Vector2(48, 24)
@export var live := true                     ## LIVE: current on
@export var disabled_by_flag: StringName
@export var drained_by_flag: StringName      ## WATER/LIVE: a level flag drains it (gone for good: the pump)
@export var damage := 1

var _members := {}                           # BandMember -> seconds to next tick
var _was_live := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = (1 << 2) | (1 << 6)    # player + pushable (crates)
	if mode == Mode.KO:
		collision_mask |= 1 << 3            # enemies fall in too
	monitorable = false
	var col := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	col.shape = r
	col.position = size / 2.0
	add_child(col)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	add_to_group(&"hazard_area")
	if drained_by_flag != &"":
		_watch_drain.call_deferred()


func _watch_drain() -> void:
	var level := Level.of(self)
	if level == null:
		return
	if level.flag(drained_by_flag):
		_drain()
	level.flag_changed.connect(func(f: StringName, v: Variant) -> void:
		if v and f == drained_by_flag:
			_drain())


func is_drained() -> bool:
	var level := Level.of(self)
	return drained_by_flag != &"" and level != null and level.flag(drained_by_flag)


## The pump empties it: no water, no current, crates settle on the floor.
func _drain() -> void:
	for b in _members.keys():
		if is_instance_valid(b) and b is BandMember and is_wet():
			b.water = maxi(b.water - 1, 0)
	_members.clear()
	for b in get_overlapping_bodies():
		if b is FlightCase:
			b.water_surface = INF
	set_deferred("monitoring", false)
	queue_redraw()


func is_live() -> bool:
	if mode != Mode.LIVE or not live:
		return false
	var level := Level.of(self)
	return not (level and disabled_by_flag != &"" and level.flag(disabled_by_flag))


func trigger() -> void:
	live = not live
	queue_redraw()


func is_wet() -> bool:
	return mode != Mode.KO


func _on_enter(body: Node) -> void:
	if is_drained():
		return
	if body is Enemy:
		if mode == Mode.KO and body.has_method(&"defeat"):
			body.defeat.call_deferred()
		return
	if body is BandMember:
		if is_wet():
			body.water += 1
		_members[body] = 0.0
		if mode == Mode.KO:
			_ko(body)
	elif body is FlightCase and is_wet():
		body.water_surface = global_position.y


func _on_exit(body: Node) -> void:
	if body is BandMember:
		if is_wet():
			body.water = maxi(body.water - 1, 0)
		_members.erase(body)
	elif body is FlightCase:
		body.water_surface = INF


func _ko(m: BandMember) -> void:
	var level := Level.of(self)
	if level and not m.is_dead:
		level.kill.call_deferred(m, &"hazard")


func _physics_process(delta: float) -> void:
	var live_now := is_live()
	if live_now or live_now != _was_live:   # only the current's sparks move
		queue_redraw()
	_was_live = live_now
	if mode == Mode.KO:
		for m in _members.keys():
			if is_instance_valid(m) and not m.is_dead:
				_ko(m)
		return
	if not is_live():
		return
	for m in _members.keys():
		if not is_instance_valid(m):
			_members.erase(m)
			continue
		_members[m] -= delta
		if _members[m] <= 0.0:
			_members[m] = TICK
			if m.hurt(damage, m.global_position + Vector2(0, 8)):
				m.velocity.y = -120.0


func _draw() -> void:
	if is_drained():
		draw_rect(Rect2(0, size.y - 2, size.x, 2), Color(0.3, 0.36, 0.42, 0.6))
		return
	var r := Rect2(Vector2.ZERO, size)
	match mode:
		Mode.KO:
			var n := int(size.x / 6.0)
			for i in n:
				var x := i * 6.0
				draw_colored_polygon(PackedVector2Array([Vector2(x, size.y), Vector2(x + 3, size.y - 8), Vector2(x + 6, size.y)]), Color("c84a4a"))
		_:
			draw_rect(r, WATER_COLOR)
			draw_line(Vector2(0, 1), Vector2(size.x, 1), Color(0.7, 0.85, 1.0, 0.6), 1.0)
			if is_live():
				var t := Time.get_ticks_msec() / 80
				for i in int(size.x / 12.0):
					if (i + t) % 3 == 0:
						var x := i * 12.0 + 4.0
						draw_polyline(PackedVector2Array([Vector2(x, 2), Vector2(x + 3, 6), Vector2(x, 9), Vector2(x + 4, 13)]), LIVE_COLOR, 1.0)
