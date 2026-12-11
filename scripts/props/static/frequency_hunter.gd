class_name FrequencyHunter
extends Enemy
## A Frequency Hunter: a floating tuner-head that lives in the static. It
## sleeps (dormant, `asleep`) or patrols (`patrol_tiles`), looking ahead along
## a cone (SyncSignalConfig hunter_cone_tiles x hunter_cone_half_tiles). A cat
## in the cone, or one of Nikki's bridges up in its room longer than
## hunter_bridge_wake (Split Frequency's rule), wakes it: then it hunts with
## a tracking beam that swings onto its target (hunter_beam_speed) and hurts
## every hunter_damage_every while it's on them. Out of reach for a while, it
## goes back to sleep / its patrol.
##   Jay's slap pushes it back (hunter_knockback_tiles) and stuns it; stomps
##   and the combo hit it (hunter_hp); Geoff's Showstopper stuns it; Geoff's
##   persuasion makes it listen to him instead (hunter_distract seconds).
##   `trail_flag`: once that level flag is set its patrol trail shows (Carrier
##   Lock's hack). `elite`: the finale's Elite Hunter, wider cone, faster
##   beam, more HP. Origin = under its body (like the other enemies).

@export var elite := false
@export var trail_flag: StringName
@export var hover_tiles := 0.0              ## awake: it may drift this far from home toward its target

var beam_angle := 0.0                       # radians, world
var beam_on := false
var beam_end := Vector2.ZERO                # world (clipped by walls)
var persuaded := false
var _bridge_t := 0.0
var _lost_t := 0.0
var _hit_t := {}                            # BandMember -> seconds to the next hit
var _kick := 0.0                            # knockback left (px/s)
var _distract := 0.0


func _ready() -> void:
	kind = Kind.DRONE
	super()
	hp = _max_hp()
	beam_angle = 0.0 if dir > 0.0 else PI
	add_to_group(&"frequency_hunter")
	add_to_group(&"persuadable")


func _cfg() -> SyncSignalConfig:
	return SyncSignalConfig.get_default()


func _max_hp() -> int:
	return _cfg().elite_hp if elite else _cfg().hunter_hp


func _size() -> Vector2:
	return Vector2(26, 22) if elite else Vector2(18, 16)


func cone_tiles() -> float:
	return _cfg().elite_cone_tiles if elite else _cfg().hunter_cone_tiles


func cone_half_tiles() -> float:
	return _cfg().elite_cone_half_tiles if elite else _cfg().hunter_cone_half_tiles


func beam_speed() -> float:
	return _cfg().elite_beam_speed if elite else _cfg().hunter_beam_speed


func eye() -> Vector2:
	return global_position + Vector2(0, -_size().y * 0.55)


## A cat in its cone (ahead of it, near its height, in sight)?
func in_cone(m: BandMember) -> bool:
	if m.is_dead or not _same_room(m):
		return false
	var to := m.global_position + Vector2(0, -12) - eye()
	if signf(to.x) != dir or absf(to.x) > cone_tiles() * TILE:
		return false
	if absf(to.y) > cone_half_tiles() * TILE * (0.35 + 0.65 * absf(to.x) / (cone_tiles() * TILE)):
		return false
	return _can_see(m)


func _bridge_up(delta: float) -> bool:
	var level := Level.of(self)
	var mine := level.room_at(global_position) if level else null
	for b in get_tree().get_nodes_in_group(&"note_bridge"):
		if mine == null or level.room_at(b.global_position) == mine:
			_bridge_t += delta
			return _bridge_t >= _cfg().hunter_bridge_wake
	_bridge_t = 0.0
	return false


func _physics_process(delta: float) -> void:
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	_t -= delta
	_distract = maxf(_distract - delta, 0.0)
	if persuaded and _distract <= 0.0:
		persuaded = false
	var v := Vector2.ZERO
	match state:
		State.SLEEP:
			beam_on = false
			_look_for_cats(delta)
		State.PATROL:
			beam_on = false
			v.x = _patrol_x()
			_look_for_cats(delta)
		State.ALERT:
			beam_on = false
			if _t <= 0.0:
				target = _nearest_member(_cfg().hunter_track_tiles * TILE)
				state = State.CHASE if target else State.RETURN
		State.CHASE:
			v.x = _hunt(delta)
		State.STUNNED:
			beam_on = false
			stunned_left -= delta
			if stunned_left <= 0.0:
				state = State.CHASE if target and not target.is_dead else State.RETURN
		State.FAN:                           # listening to Geoff
			beam_on = false
			if _distract <= 0.0:
				state = State.RETURN
		State.RETURN:
			beam_on = false
			var home := _start.x - position.x
			v.x = signf(home) * _speed() if absf(home) > 2.0 else 0.0
			if absf(home) <= 2.0:
				position.x = _start.x
				state = State.SLEEP if asleep else State.PATROL
			_look_for_cats(delta)
	if _kick != 0.0:
		v.x += _kick
		_kick = move_toward(_kick, 0.0, 600.0 * delta)
	position += v * delta
	position.y = _start.y + sin(Time.get_ticks_msec() / 400.0 + _start.x) * 2.0
	queue_redraw()


func _look_for_cats(delta: float) -> void:
	for m in _members():
		if in_cone(m):
			target = m
			_wake()
			return
	if _bridge_up(delta):
		_bridge_t = 0.0
		target = _nearest_member(_cfg().hunter_track_tiles * TILE * 2.0)
		_wake()


func _patrol_x() -> float:
	if patrol_tiles <= 0.0:
		return 0.0
	var lo := minf(_start.x, _start.x + patrol_tiles * TILE)
	var hi := maxf(_start.x, _start.x + patrol_tiles * TILE)
	if position.x <= lo:
		dir = 1.0
	elif position.x >= hi:
		dir = -1.0
	beam_angle = 0.0 if dir > 0.0 else PI
	return dir * _speed() * 0.6


## Awake: swing the beam onto the target, hurt what it touches.
func _hunt(delta: float) -> float:
	if target == null or target.is_dead or not _same_room(target) \
			or target.global_position.distance_to(eye()) > _cfg().hunter_track_tiles * TILE:
		var other := _nearest_member(_cfg().hunter_track_tiles * TILE)
		if other and _can_see(other):
			target = other
			_lost_t = 0.0
		else:
			_lost_t += delta
			beam_on = false
			if _lost_t >= 2.5:
				_lost_t = 0.0
				target = null
				state = State.RETURN
			return 0.0
	_lost_t = 0.0
	var aim := (target.global_position + Vector2(0, -12) - eye()).angle()
	beam_angle = rotate_toward(beam_angle, aim, beam_speed() * delta)
	dir = 1.0 if cos(beam_angle) >= 0.0 else -1.0
	beam_on = true
	_cast_beam(delta)
	var drift := 0.0
	if hover_tiles > 0.0:
		var want := clampf(target.global_position.x, _start.x - hover_tiles * TILE, _start.x + hover_tiles * TILE)
		drift = clampf(want - position.x, -1.0, 1.0) * _speed() * 0.5
	return drift


func _cast_beam(delta: float) -> void:
	var from := eye()
	var reach := _cfg().hunter_track_tiles * TILE
	var to := from + Vector2.from_angle(beam_angle) * reach
	var q := PhysicsRayQueryParameters2D.create(from, to, 1 << 0)
	q.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	beam_end = hit.position if hit else to
	for k in _hit_t.keys():
		_hit_t[k] -= delta
	for m in _members():
		if m.is_dead:
			continue
		var c: Vector2 = m.global_position + Vector2(0, -12)
		var p := Geometry2D.get_closest_point_to_segment(c, from, beam_end)
		if p.distance_to(c) > 10.0:
			continue
		if _hit_t.get(m, 0.0) > 0.0:
			continue
		_hit_t[m] = _cfg().hunter_damage_every
		if m.hurt(1, global_position):
			Audio.sfx(&"laser_hit", 0.0)


func take_hit(dmg: int, from: Vector2, stun_time := 0.0, how: StringName = &"") -> bool:
	if state == State.DEAD:
		return false
	if how == &"slap" or how == &"slap_boost" or how == &"combo":
		# v0 so that slowing at 600 px/s^2 it slides hunter_knockback_tiles
		_kick = signf(global_position.x - from.x) * sqrt(2.0 * 600.0 * _cfg().hunter_knockback_tiles * TILE)
		stun_time = maxf(stun_time, 1.0)
	var landed := super(dmg, from, stun_time, how)
	if landed and state != State.DEAD and target == null:
		target = _nearest_member(_cfg().hunter_track_tiles * TILE)
	return landed


## Geoff's Showstopper: it reels (the frequency is drowned out).
func showstopper() -> void:
	stun(4.0)
	queue_redraw()


## Geoff talks to it: it turns to the voice and forgets the band for a while.
func persuade(_by: BandMember = null) -> bool:
	if state == State.DEAD:
		return false
	persuaded = true
	_distract = _cfg().hunter_distract
	state = State.FAN
	beam_on = false
	FloatText.spawn(get_parent(), global_position + Vector2(0, -_size().y - 14), "...listening", StaticPalette.MAGENTA)
	return true


func defeat() -> void:
	if state != State.DEAD:
		SignalBurst.spawn(get_parent(), eye(), 40.0, StaticPalette.MAGENTA, 0.6)
	super()


func reset_state() -> void:
	super()
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	hp = _max_hp()
	beam_on = false
	persuaded = false
	_distract = 0.0
	_bridge_t = 0.0
	_kick = 0.0
	beam_angle = 0.0 if dir > 0.0 else PI


func _trail_shown() -> bool:
	if trail_flag == &"":
		return false
	var level := Level.of(self) if is_inside_tree() else null
	return level != null and level.flag(trail_flag)


func _draw() -> void:
	var s := _size()
	var e := Vector2(0, -s.y * 0.55)
	var awake := state in [State.ALERT, State.CHASE]
	# the cone (faint) / the trail (after the hack)
	if state in [State.SLEEP, State.PATROL, State.RETURN]:
		var L := cone_tiles() * TILE
		var H := cone_half_tiles() * TILE
		var tip := e + Vector2(dir * L, 0)
		draw_colored_polygon(PackedVector2Array([e, tip + Vector2(0, -H), tip + Vector2(0, H)]),
			Color(StaticPalette.MAGENTA, 0.05 if state == State.SLEEP else 0.08))
	if _trail_shown() and patrol_tiles != 0.0:
		var x0 := _start.x - position.x
		var x1 := x0 + patrol_tiles * TILE
		var x := minf(x0, x1)
		while x < maxf(x0, x1):
			draw_rect(Rect2(x, e.y + s.y * 0.7, 4, 1), Color(StaticPalette.GREEN, 0.7))
			x += 8.0
		draw_string(ThemeDB.fallback_font, Vector2(minf(x0, x1), e.y + s.y * 0.7 - 3), "patrol", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, StaticPalette.GREEN)
	# the beam
	if beam_on:
		var end := beam_end - global_position
		draw_line(e, end, Color(StaticPalette.RED, 0.25), 6.0)
		draw_line(e, end, StaticPalette.RED, 2.0)
		draw_line(e, end, Color(StaticPalette.HOT, 0.8), 1.0)
		draw_circle(end, 3.0, Color(StaticPalette.RED, 0.6))
	# the body: a dish with a tuner needle
	var body := StaticPalette.SCAN_DARK if not elite else StaticPalette.RUST
	if state == State.STUNNED:
		body = StaticPalette.SCAN
	draw_circle(e, s.x * 0.5, StaticPalette.NIGHT)
	draw_arc(e, s.x * 0.5, 0.0, TAU, 20, body, 2.0)
	draw_arc(e, s.x * 0.32, 0.0, TAU, 16, Color(StaticPalette.CYAN_DIM, 0.8), 1.0)
	var needle := Vector2.from_angle(beam_angle if awake else (0.0 if dir > 0.0 else PI)) * s.x * 0.45
	var eye_c := StaticPalette.RED if awake else (StaticPalette.MAGENTA if state == State.FAN else StaticPalette.CYAN)
	draw_line(e, e + needle, eye_c, 2.0)
	draw_circle(e, 2.5, eye_c)
	for i in 3:                              # the antenna fins
		var a := -PI / 2.0 + (i - 1) * 0.5
		draw_line(e + Vector2.from_angle(a) * s.x * 0.5, e + Vector2.from_angle(a) * (s.x * 0.5 + 4.0), body, 1.0)
	if elite:
		draw_arc(e, s.x * 0.5 + 3.0, 0.0, TAU, 24, Color(StaticPalette.RED, 0.6), 1.0)
	match state:
		State.SLEEP:
			draw_string(ThemeDB.fallback_font, Vector2(4, -s.y - 4), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, StaticPalette.SCAN)
		State.ALERT:
			draw_string(ThemeDB.fallback_font, Vector2(-2, -s.y - 4), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, StaticPalette.RED)
		State.STUNNED:
			draw_string(ThemeDB.fallback_font, Vector2(-4, -s.y - 4), "*", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, StaticPalette.HOT)
		State.FAN:
			draw_string(ThemeDB.fallback_font, Vector2(-4, -s.y - 4), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, StaticPalette.MAGENTA)
