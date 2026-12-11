class_name EchoDouble
extends Node2D
## An Echo Double (Echo Sync): a magenta ghost of the cat that's playing,
## replaying where they were `echo_lag` seconds ago. It comes out of its
## spawner, catches up with the trail and keeps copying: stand still and it
## walks into you (a hit, echo_attack_reach_tiles). Switching cats breaks every
## echo (the Level does it); any hit dissolves one; Geoff's residual voice
## calms them (calm(): harmless and frozen). One standing on a trap floor
## when it gives way (group "echo_trap", traps(pos)) falls into the void.
## Spawned by SyncSignalLevel; in the "enemy" group so the band's hits reach it.

signal gone(echo: EchoDouble)

const CATCH_UP_SPEED := 150.0
const HIT_EVERY := 0.8

var source: BandMember
var spawner: Node2D
var alive := true
var calm_left := 0.0
var _trail: Array = []                      # [time, pos, anim, frame, flip]
var _clock := 0.0
var _hit_cd := 0.0
var _fall := -1.0                           # >= 0: falling into the void
var _fade := -1.0                           # >= 0: dissolving
var _ghost: AnimatedSprite2D


static func spawn(parent: Node, at: Vector2, copy: BandMember, from: Node2D = null) -> EchoDouble:
	var e := EchoDouble.new()
	e.source = copy
	e.spawner = from
	parent.add_child(e)
	e.global_position = at
	return e


func _cfg() -> SyncSignalConfig:
	return SyncSignalConfig.get_default()


func _ready() -> void:
	z_index = 4
	add_to_group(&"enemy")
	add_to_group(&"echo")
	add_to_group(&"resettable")
	_ghost = AnimatedSprite2D.new()
	if source and is_instance_valid(source) and source.sprite:
		_ghost.sprite_frames = source.sprite.sprite_frames
		_ghost.offset = source.sprite.offset
		_ghost.position = source.sprite.position
		_ghost.scale = source.sprite.scale
		_ghost.animation = source.sprite.animation
	_ghost.modulate = Color(StaticPalette.MAGENTA, 0.7)
	add_child(_ghost)
	Audio.sfx(&"echo_spawn", 0.0)


func _physics_process(delta: float) -> void:
	_clock += delta
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	if _fade >= 0.0:
		_fade += delta
		modulate.a = 1.0 - _fade / 0.4
		if _fade >= 0.4:
			queue_free()
		return
	if _fall >= 0.0:
		_fall += delta
		position.y += (80.0 + 500.0 * _fall) * delta
		modulate.a = 1.0 - _fall / 0.9
		if _fall >= 0.9:
			queue_free()
		return
	if source == null or not is_instance_valid(source):
		dissolve()
		return
	_record()
	_check_trap()
	if not alive:
		return
	calm_left = maxf(calm_left - delta, 0.0)
	if calm_left > 0.0:
		_ghost.modulate = Color(StaticPalette.SCAN, 0.35)
		queue_redraw()
		return
	_ghost.modulate = Color(StaticPalette.MAGENTA, 0.7)
	var snap := _snapshot(_clock - _cfg().echo_lag)
	if not snap.is_empty():
		var want: Vector2 = snap[1]
		global_position = global_position.move_toward(want, CATCH_UP_SPEED * delta * (2.0 if global_position.distance_to(want) < 12.0 else 1.0))
		if _ghost.sprite_frames and _ghost.sprite_frames.has_animation(snap[2]):
			_ghost.animation = snap[2]
			_ghost.frame = snap[3]
		_ghost.flip_h = snap[4]
	_attack()
	queue_redraw()


func _record() -> void:
	var anim: StringName = source.sprite.animation if source.sprite else &""
	var frame: int = source.sprite.frame if source.sprite else 0
	var flip: bool = source.sprite.flip_h if source.sprite else false
	_trail.append([_clock, source.global_position, anim, frame, flip])
	while _trail.size() > 2 and _trail[1][0] < _clock - _cfg().echo_lag - 0.5:
		_trail.pop_front()


func _snapshot(t: float) -> Array:
	if _trail.is_empty():
		return []
	for s in _trail:
		if s[0] >= t:
			return s
	return _trail[-1]


func _attack() -> void:
	if _hit_cd > 0.0:
		return
	var level := Level.of(self)
	if level == null:
		return
	var reach := SyncSignalConfig.px(_cfg().echo_attack_reach_tiles) * 0.5
	for m in level.band.members:
		if m.is_dead:
			continue
		if absf(m.global_position.x - global_position.x) <= reach and absf(m.global_position.y - global_position.y) <= 18.0:
			if m.hurt(1, global_position):
				_hit_cd = HIT_EVERY
				Audio.sfx(&"echo_hit", 0.0)
			return


func _check_trap() -> void:
	for t in get_tree().get_nodes_in_group(&"echo_trap"):
		if t.traps(global_position):
			fall()
			return


## Calmed (Geoff's residual voice): harmless and still for `seconds`.
func calm(seconds: float) -> void:
	calm_left = maxf(calm_left, seconds)


## Into the void (a trap floor gave way under it).
func fall() -> void:
	if not alive:
		return
	alive = false
	_fall = 0.0
	remove_from_group(&"enemy")
	FloatText.spawn(get_parent(), global_position + Vector2(0, -40), "echo lost", StaticPalette.MAGENTA)
	gone.emit(self)


## Broken up (a switch, a hit).
func dissolve() -> void:
	if not alive:
		return
	alive = false
	_fade = 0.0
	remove_from_group(&"enemy")
	gone.emit(self)


func take_hit(_dmg: int, _from: Vector2, _stun_time := 0.0, _how: StringName = &"") -> bool:
	if not alive:
		return false
	SignalBurst.spawn(get_parent(), global_position + Vector2(0, -14), 24.0, StaticPalette.MAGENTA, 0.4)
	dissolve()
	return true


func stun(seconds: float) -> void:
	calm(seconds)


func showstopper() -> void:
	dissolve()


func reset_state() -> void:
	dissolve()


func _draw() -> void:
	if not alive:
		return
	# glitch slices over the ghost
	var t := Time.get_ticks_msec() / 1000.0
	for i in 3:
		var y := -6.0 - fmod(t * 40.0 + i * 11.0, 34.0)
		var w := 10.0 + float((int(t * 20.0) + i * 7) % 9)
		draw_rect(Rect2(-w / 2.0 + sin(t * 30.0 + i) * 3.0, y, w, 1), Color(StaticPalette.MAGENTA if calm_left <= 0.0 else StaticPalette.SCAN, 0.5))
	if calm_left > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-3, -46), "~", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, StaticPalette.SCAN)
