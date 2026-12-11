class_name Enemy
extends CharacterBody2D
## One enemy of the Soundcheck catalogue (E1-E13), all on one state machine:
##   SLEEP / PATROL -> ALERT (0.5 s "!") -> CHASE / ATTACK -> STUNNED -> RETURN
## Noise (NoisePulse.emit_pulse) wakes sleepers and alerts patrols, walls block it.
## Awake enemies go for the nearest band member in their room, active or not.
## Hits come in through take_hit(dmg, from, stun, kind) (kind: poke, slap,
## stomp, melee, combo, headbop, showstopper); head-bops only work on small
## ones. Each kind (below) sets HP, damage, speed and how it attacks.
## Placeholder graybox art is drawn in code.

signal defeated
signal woke

enum Kind { ALLEY_CAT, BOUNCER, DRONE, RAT, PIPE_CRAWLER, GATOR, PIGEON, ROOF_GUARD, ROADIE, RIGGER, THROWER, SECURITY }
enum State { SLEEP, PATROL, ALERT, CHASE, STUNNED, RETURN, FLEE, FAN, DEAD }

const TILE := 24.0
const GRAVITY := 900.0
const ALERT_TIME := 0.5
const AGGRO_LOSE := 16.0 * TILE              # gives up beyond this
const NAMES := ["Alley cat", "Bouncer", "Security drone", "Rat", "Pipe crawler", "Sewer gator", "Pigeon",
	"Rooftop security", "Roadie", "Rigger", "Balcony thrower", "Venue security"]
## hp, contact damage, speed (px/s), small (head-bop), flying
const STATS := {
	Kind.ALLEY_CAT: [1, 1, 70.0, true, false],
	Kind.BOUNCER: [3, 1, 60.0, false, false],
	Kind.DRONE: [2, 1, 60.0, true, true],
	Kind.RAT: [1, 1, 55.0, true, false],
	Kind.PIPE_CRAWLER: [2, 1, 40.0, true, true],
	Kind.GATOR: [4, 2, 40.0, false, true],
	Kind.PIGEON: [1, 1, 150.0, true, true],
	Kind.ROOF_GUARD: [3, 1, 35.0, false, false],
	Kind.ROADIE: [3, 1, 30.0, false, false],
	Kind.RIGGER: [2, 1, 0.0, false, false],
	Kind.THROWER: [2, 1, 0.0, false, false],
	Kind.SECURITY: [2, 1, 55.0, false, false],
}
const COLORS := {
	Kind.ALLEY_CAT: Color("8a7f9c"), Kind.BOUNCER: Color("3a3440"), Kind.DRONE: Color("9aa4b4"),
	Kind.RAT: Color("4a4448"), Kind.PIPE_CRAWLER: Color("5f8a5a"), Kind.GATOR: Color("4f6b3a"),
	Kind.PIGEON: Color("8c94a8"), Kind.ROOF_GUARD: Color("2f3e5c"), Kind.ROADIE: Color("6b4a35"),
	Kind.RIGGER: Color("7a5a2a"), Kind.THROWER: Color("7a3a4a"), Kind.SECURITY: Color("26304a"),
}

@export var kind := Kind.RAT:
	set(value):
		kind = value
		queue_redraw()
@export var asleep := false                  ## starts asleep (noise or a member close by wakes it)
@export var patrol_tiles := 0.0              ## walks / flies this far right of its start and back
@export var start_dir := 1.0
@export var sight_tiles := 5.0               ## wakes / aggroes when a member is this close (and visible)
@export var loop := Rect2()                  ## pipe crawler: the wall loop it crawls (local px)
@export var lurking := false                 ## not there until appear() (rats out of a pipe when a hack starts)

var hp := 1
var state := State.PATROL
var dir := 1.0
var target: BandMember
var stunned_left := 0.0
var hearing_bonus := 0.0                     # px on top of a noise's radius (pigeons)
var alive: bool:
	get:
		return state != State.DEAD

var _start := Vector2.ZERO
var _t := 0.0                                # state timer
var _attack_cd := 0.0
var _hit_cd := 0.0
var _flinch := 0.0
var _loop_t := 0.0
var _fast_left := 0.0
var _alarmed := false


var _room: Room
var _room_tick := -1


func _ready() -> void:
	collision_layer = 1 << 3                 # enemy
	collision_mask = 0 if _flying() else ((1 << 0) | (1 << 1))
	floor_snap_length = 4.0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _size()
	col.shape = rect
	col.position = Vector2(0, -_size().y / 2.0)
	add_child(col)
	hp = STATS[kind][0]
	dir = start_dir
	_start = position
	state = State.SLEEP if asleep else State.PATROL
	if kind == Kind.PIGEON:
		hearing_bonus = 4.0 * TILE
	if kind == Kind.SECURITY:
		state = State.CHASE
	add_to_group(&"enemy")
	add_to_group(&"hears_noise")
	add_to_group(&"resettable")
	if kind == Kind.RAT:
		add_to_group(&"rat")
	if lurking:
		visible = false
		collision_layer = 0
		process_mode = Node.PROCESS_MODE_DISABLED


## Out of the pipe (a SwitchPanel's `wakes`).
func appear() -> void:
	lurking = false
	visible = true
	collision_layer = 1 << 3
	process_mode = Node.PROCESS_MODE_INHERIT
	if kind != Kind.RAT:
		_wake()


func is_small() -> bool:
	return STATS[kind][3]


func is_awake() -> bool:
	return state in [State.ALERT, State.CHASE, State.STUNNED] or (state == State.PATROL and target != null)


func display_name() -> String:
	return NAMES[kind]


# --- Senses -----------------------------------------------------------------

## A noise reached it (NoisePulse.emit_pulse checked range and walls).
func hear(origin: Vector2, _source: Node = null) -> void:
	match kind:
		Kind.RAT:
			return                           # always awake anyway
		Kind.GATOR:
			return                           # deaf
		Kind.PIPE_CRAWLER:
			_fast_left = 5.0
			return
	if state in [State.DEAD, State.FAN, State.FLEE]:
		return
	if state == State.SLEEP or state == State.PATROL or state == State.RETURN:
		dir = signf(origin.x - global_position.x) if origin.x != global_position.x else dir
		_wake()


func _wake() -> void:
	if state == State.SLEEP or state == State.PATROL or state == State.RETURN:
		state = State.ALERT
		_t = ALERT_TIME
		woke.emit()
		queue_redraw()


# --- Hits ---------------------------------------------------------------------

## A band member's hit. Returns true when it landed.
func take_hit(dmg: int, from: Vector2, stun_time := 0.0, how: StringName = &"") -> bool:
	if state == State.DEAD or state == State.FAN:
		return false
	if how == &"headbop" and not is_small():
		return false
	if kind == Kind.GATOR:
		if how == &"poke" or how == &"headbop" or how == &"melee":
			return false                     # stun only: slap, stomp, the combo
		dmg = 0
	if how == &"showstopper":
		showstopper()
		return true
	hp -= dmg
	GameFeel.hit_stop(get_tree())
	if hp <= 0:
		defeat()
		return true
	if stun_time > 0.0:
		stunned_left = maxf(stunned_left, stun_time)
		state = State.STUNNED
	if how == &"poke":                       # flinch: a tile back
		_flinch = 0.25
		velocity.x = signf(global_position.x - from.x) * TILE / 0.25
		if not _flying():
			velocity.y = -60.0
	if state == State.SLEEP or state == State.PATROL:
		_wake()
	queue_redraw()
	return true


func stun(seconds: float) -> void:
	if state == State.DEAD or state == State.FAN:
		return
	stunned_left = maxf(stunned_left, seconds)
	state = State.STUNNED


## Geoff's Showstopper: the people turn into fans, the animals freeze.
func showstopper() -> void:
	match kind:
		Kind.BOUNCER, Kind.ROOF_GUARD, Kind.ROADIE, Kind.RIGGER, Kind.THROWER, Kind.SECURITY:
			state = State.FAN
			velocity = Vector2.ZERO
			collision_layer = 0
			_t = 0.0
		_:
			stun(4.0)
	queue_redraw()


func defeat() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	Audio.sfx(&"squeak" if is_small() else &"punch")
	visible = false
	collision_layer = 0
	set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	defeated.emit()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return                               # enemies don't reset when one member respawns
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	collision_layer = 1 << 3
	position = _start
	velocity = Vector2.ZERO
	hp = STATS[kind][0]
	dir = start_dir
	stunned_left = 0.0
	target = null
	_alarmed = false
	state = State.SLEEP if asleep else (State.CHASE if kind == Kind.SECURITY else State.PATROL)


# --- Brain --------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	_fast_left = maxf(_fast_left - delta, 0.0)
	_t -= delta
	match state:
		State.SLEEP:
			velocity.x = 0.0
			if _member_seen(sight_tiles * 0.6):
				_wake()
		State.ALERT:
			velocity.x = 0.0
			if _t <= 0.0:
				target = _nearest_member(AGGRO_LOSE)
				state = State.CHASE if target else State.RETURN
				if kind == Kind.ALLEY_CAT and target:
					_pounce()
		State.PATROL:
			_patrol(delta)
			if kind != Kind.PIPE_CRAWLER and kind != Kind.GATOR and _member_seen(sight_tiles):
				_wake()
		State.CHASE:
			_chase(delta)
		State.STUNNED:
			stunned_left -= delta
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			if stunned_left <= 0.0:
				state = State.CHASE if target else State.RETURN
		State.RETURN:
			_go_home(delta)
		State.FLEE:
			velocity.x = dir * 120.0
			if _t <= 0.0:
				defeat()
		State.FAN:
			velocity.x = 0.0
	if _flinch > 0.0:
		_flinch -= delta
	if _gator_drained():
		velocity = Vector2.ZERO
	_move(delta)
	_contact()
	queue_redraw()


func _move(delta: float) -> void:
	if kind == Kind.PIPE_CRAWLER and loop.size != Vector2.ZERO:
		_crawl(delta)
		return
	if not _flying():
		if not is_on_floor():
			velocity.y = minf(velocity.y + GRAVITY * delta, 420.0)
		move_and_slide()
	else:
		global_position += velocity * delta


func _speed() -> float:
	var s: float = STATS[kind][2]
	if _fast_left > 0.0:
		s *= 1.5
	return s


func _patrol(_delta: float) -> void:
	if kind == Kind.RAT or kind == Kind.SECURITY:
		target = _nearest_member(AGGRO_LOSE)
		if target:
			state = State.CHASE
			return
	if patrol_tiles <= 0.0 or kind == Kind.RIGGER or kind == Kind.THROWER:
		velocity.x = 0.0
		if _flying() and kind != Kind.GATOR:
			velocity = Vector2.ZERO
		return
	var lo := _start.x
	var hi := _start.x + patrol_tiles * TILE
	if position.x >= hi:
		dir = -1.0
	elif position.x <= lo:
		dir = 1.0
	if not _flying() and _flinch <= 0.0 and is_on_floor() and (_blocked() or _ledge_ahead()):
		dir = -dir
	velocity.x = dir * _speed() * 0.6
	if _flying():
		velocity.y = (_start.y - position.y) * 2.0


func _chase(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.is_dead \
			or target.global_position.distance_to(global_position) > AGGRO_LOSE or not _same_room(target):
		target = _nearest_member(AGGRO_LOSE)
		if target == null:
			state = State.RETURN
			return
	var to := target.global_position - global_position
	match kind:
		Kind.ALLEY_CAT:
			if is_on_floor() and _t < -0.4:      # landed after the pounce: run off
				state = State.FLEE
				dir = -signf(to.x) if to.x != 0.0 else -1.0
				_t = 2.5
		Kind.DRONE:
			var hover := target.global_position + Vector2(0, -4.0 * TILE)
			velocity = (hover - global_position).limit_length(_speed() * 1.4) if global_position.distance_to(hover) > 4.0 else Vector2.ZERO
			if _attack_cd <= 0.0 and absf(to.x) < 1.5 * TILE:
				_attack_cd = 2.0
				_fire(target.global_position + Vector2(0, -12), 0.0, 0.5, Color("8fd8ff"))
		Kind.PIGEON:
			if _t <= 0.0:                    # dive straight at them
				velocity = (target.global_position + Vector2(0, -12) - global_position).normalized() * _speed()
				_t = 0.8
			elif _t < 0.0 or global_position.y > target.global_position.y:
				velocity = velocity.move_toward(Vector2(dir * 40.0, -80.0), 300.0 * delta)
				if _t < -1.6:
					_t = 0.0
		Kind.GATOR:
			var lo := _start.x - 2.0 * TILE
			var hi := _start.x + maxf(patrol_tiles, 2.0) * TILE
			var tx := clampf(target.global_position.x, lo, hi)
			velocity = Vector2(signf(tx - global_position.x) * _speed() if absf(tx - global_position.x) > 2.0 else 0.0, 0.0)
		Kind.RIGGER, Kind.THROWER:
			velocity.x = 0.0
			dir = signf(to.x) if to.x != 0.0 else dir
			if _attack_cd <= 0.0 and _can_see(target):
				_attack_cd = 2.0 if kind == Kind.RIGGER else 2.5
				_fire(target.global_position + Vector2(0, -14), 520.0, 0.9, Color("c8ccd4") if kind == Kind.RIGGER else Color("6fbf73"))
		Kind.ROOF_GUARD:
			dir = signf(to.x) if to.x != 0.0 else dir
			velocity.x = dir * _speed()
			if not _alarmed and _in_cone(target):
				_raise_alarm()
		_:
			if _flinch > 0.0:
				return
			dir = signf(to.x) if absf(to.x) > 2.0 else dir
			var spd := _speed()
			if kind == Kind.BOUNCER:
				spd *= 1.8                   # charges
			velocity.x = dir * spd
			if is_on_floor() and _ledge_ahead() and kind != Kind.SECURITY:
				velocity.x = 0.0             # don't walk off the beam by itself
			elif is_on_floor() and _blocked() and kind == Kind.SECURITY:
				velocity.y = -300.0          # hops up steps


func _go_home(_delta: float) -> void:
	var to := _start - position
	if to.length() < 4.0 or (not _flying() and absf(to.x) < 4.0):
		state = State.SLEEP if asleep else State.PATROL
		velocity = Vector2.ZERO
		target = null
		return
	if _flying():
		velocity = to.normalized() * _speed() * 0.6
	else:
		dir = signf(to.x)
		velocity.x = dir * _speed() * 0.6
		if is_on_floor() and _ledge_ahead():
			velocity.x = 0.0
			state = State.PATROL
	if _member_seen(sight_tiles):
		_wake()


func _pounce() -> void:
	var to := target.global_position - global_position
	velocity = Vector2(clampf(to.x / 0.55, -4.0 * TILE / 0.55, 4.0 * TILE / 0.55), -260.0)
	_t = 0.0


func _crawl(delta: float) -> void:
	# Round and round the loop's edge (clockwise), at its speed.
	var per := 2.0 * (loop.size.x + loop.size.y)
	if state == State.STUNNED:
		return
	_loop_t = fposmod(_loop_t + _speed() * delta, per)
	var d := _loop_t
	var p: Vector2
	if d < loop.size.x:
		p = loop.position + Vector2(d, 0)
	elif d < loop.size.x + loop.size.y:
		p = loop.position + Vector2(loop.size.x, d - loop.size.x)
	elif d < 2.0 * loop.size.x + loop.size.y:
		p = loop.position + Vector2(loop.size.x - (d - loop.size.x - loop.size.y), loop.size.y)
	else:
		p = loop.position + Vector2(0, loop.size.y - (d - 2.0 * loop.size.x - loop.size.y))
	position = _start + p


func _fire(at: Vector2, arc_gravity: float, time: float, col: Color) -> void:
	var level := Level.of(self)
	var p := Projectile.launch(level if level else get_parent(), global_position + Vector2(0, -_size().y), at, arc_gravity, time, col, self)
	p.damage = 1


func _raise_alarm() -> void:
	_alarmed = true
	say("ALARM!")
	var level := Level.of(self)
	for i in 2:
		var d := Enemy.new()
		d.kind = Kind.DRONE
		d.patrol_tiles = 4.0
		(level if level else get_parent()).add_child(d)
		d.global_position = global_position + Vector2((i * 2 - 1) * 3.0 * TILE, -4.0 * TILE)
		d.state = State.ALERT
		d._t = ALERT_TIME


## Flashlight: 6 tiles ahead, ±1.5 tiles high.
func _in_cone(m: BandMember) -> bool:
	var to := m.global_position - global_position
	return signf(to.x) == dir and absf(to.x) <= 6.0 * TILE and absf(to.y) <= 1.5 * TILE and _can_see(m)


func _contact() -> void:
	if state in [State.SLEEP, State.STUNNED, State.FAN, State.DEAD, State.ALERT] or _hit_cd > 0.0 or _gator_drained():
		return
	if kind == Kind.RIGGER or kind == Kind.THROWER:
		return
	var box := Rect2(global_position - Vector2(_size().x / 2.0 + 2.0, _size().y), _size() + Vector2(4, 0))
	for m in _members():
		if m.is_dead:
			continue
		var mb := Rect2(m.global_position - Vector2(6, 26), Vector2(12, 26))
		if not box.intersects(mb):
			continue
		# Landing on a small enemy is Joep's head-bop, not a bite.
		if is_small() and m.velocity.y > 0.0 and m.global_position.y < global_position.y - _size().y * 0.4:
			continue
		if kind == Kind.GATOR and m.water <= 0 and m.global_position.y < global_position.y - 30.0:
			continue
		if m.hurt(STATS[kind][1], global_position):
			_hit_cd = 0.6
			if kind == Kind.BOUNCER or kind == Kind.ROADIE:
				m.shove(global_position, 3.0)
			if kind == Kind.ALLEY_CAT:
				state = State.FLEE
				dir = -signf(m.global_position.x - global_position.x)
				_t = 2.5


# --- Helpers ------------------------------------------------------------------

func _flying() -> bool:
	return STATS[kind][4]


func _size() -> Vector2:
	match kind:
		Kind.RAT: return Vector2(14, 8)
		Kind.ALLEY_CAT: return Vector2(16, 10)
		Kind.DRONE: return Vector2(16, 8)
		Kind.PIGEON: return Vector2(10, 8)
		Kind.PIPE_CRAWLER: return Vector2(14, 10)
		Kind.GATOR: return Vector2(36, 10)
		Kind.BOUNCER, Kind.SECURITY, Kind.ROOF_GUARD: return Vector2(14, 28)
		Kind.ROADIE: return Vector2(16, 26)
	return Vector2(12, 26)


func _members() -> Array:
	var level := Level.of(self)
	if level:
		return level.band.members
	var out := []
	for m in get_tree().get_nodes_in_group(&"band_member"):
		out.append(m)
	return out


func _same_room(m: BandMember) -> bool:
	var level := Level.of(self)
	if level == null:
		return true
	var mine := _my_room(level)
	return mine == null or level.room_of_member(m) == mine


## The room this enemy is in, looked up at most once per physics tick.
func _my_room(level: Level) -> Room:
	var tick := Engine.get_physics_frames()
	if tick != _room_tick:
		_room_tick = tick
		_room = level.room_at(global_position)
	return _room


func _nearest_member(radius: float) -> BandMember:
	var best: BandMember
	var best_d := radius
	for m in _members():
		if m.is_dead or not _same_room(m):
			continue
		var d: float = m.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = m
	return best


func _member_seen(tiles: float) -> bool:
	for m in _members():
		if m.is_dead or not _same_room(m):
			continue
		var to: Vector2 = m.global_position - global_position
		if to.length() <= tiles * TILE and absf(to.y) <= 2.0 * TILE and _can_see(m):
			return true
	return false


## Line of sight: no wall and no ShadowZone around the member.
func _can_see(m: BandMember) -> bool:
	for z in get_tree().get_nodes_in_group(&"shadow_zone"):
		if z.covers(m.global_position):
			return false
	var space := get_world_2d().direct_space_state
	return not NoisePulse.blocked(space, global_position + Vector2(0, -_size().y * 0.6), m.global_position + Vector2(0, -14), self)


func _blocked() -> bool:
	return test_move(global_transform, Vector2(dir * 2.0, 0))


func _ledge_ahead() -> bool:
	return not test_move(global_transform.translated(Vector2(dir * (_size().x / 2.0 + 2.0), 0)), Vector2(0, 8))


func _gator_drained() -> bool:
	if kind != Kind.GATOR:
		return false
	var level := Level.of(self)
	return level != null and level.flag(&"pump_running")


func say(text: String) -> void:
	FloatText.spawn(get_parent(), global_position + Vector2(0, -_size().y - 12), text, Color(1.0, 0.85, 0.5))


func _draw() -> void:
	var s := _size()
	var c: Color = COLORS[kind]
	if state == State.STUNNED:
		c = c.lightened(0.25)
	if state == State.FAN:
		c = Color("ffd36b").darkened(0.3)
	var r := Rect2(-s.x / 2.0, -s.y, s.x, s.y)
	match kind:
		Kind.DRONE:
			draw_rect(Rect2(-8, -6, 16, 4), c)
			draw_line(Vector2(-10, -8), Vector2(-4, -8), Color("dfe6ee"), 1.0)
			draw_line(Vector2(4, -8), Vector2(10, -8), Color("dfe6ee"), 1.0)
			draw_rect(Rect2(-1, -2, 2, 2), Color("ff5c5c") if is_awake() else Color("3d6f8f"))
		Kind.PIGEON:
			draw_circle(Vector2(0, -4), 4.0, c)
			draw_rect(Rect2(dir * 3.0 - 1.0, -6, 2, 2), Color("ffb020"))
		Kind.GATOR:
			draw_rect(Rect2(-18, -6, 36, 6), c if not _gator_drained() else c.darkened(0.3))
			draw_rect(Rect2(dir * 12.0 - 4.0, -9, 8, 4), c)
			draw_rect(Rect2(dir * 14.0 - 1.0, -9, 2, 2), Color("ffd36b"))
		Kind.ALLEY_CAT, Kind.RAT, Kind.PIPE_CRAWLER:
			draw_rect(r, c)
			draw_rect(Rect2(dir * (s.x / 2.0 - 2.0) - 1.0, -s.y + 2, 2, 2), Color("ff5050"))
		_:
			draw_rect(r, c)
			draw_rect(Rect2(-s.x / 2.0, -s.y, s.x, 7), c.lightened(0.2))       # head
			draw_rect(Rect2(dir * 3.0 - 1.0, -s.y + 3, 2, 2), Color("f2efe6"))
			if kind == Kind.ROOF_GUARD and state != State.FAN:
				var tip := Vector2(dir * 6.0 * TILE, -14)
				draw_colored_polygon(PackedVector2Array([Vector2(dir * 6, -16), tip + Vector2(0, -24), tip + Vector2(0, 24)]), Color(1.0, 0.95, 0.6, 0.12))
	match state:
		State.SLEEP:
			draw_string(ThemeDB.fallback_font, Vector2(2, -s.y - 2), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.85, 1.0))
		State.ALERT:
			draw_string(ThemeDB.fallback_font, Vector2(-2, -s.y - 2), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("ffd36b"))
		State.STUNNED:
			draw_string(ThemeDB.fallback_font, Vector2(-4, -s.y - 2), "*", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ffd36b"))
		State.FAN:
			draw_string(ThemeDB.fallback_font, Vector2(-4, -s.y - 2), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("ff5c8a"))
