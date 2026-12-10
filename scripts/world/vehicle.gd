@tool
class_name Vehicle
extends Interactable
## Band transport on the world map. BIKES: the whole band rides (1.6x walking
## speed), get on and off anywhere; parked bikes wait where you left them.
## VAN: 2.2x walking speed, but you can only get in and out at a P parking spot.
## The WorldMap drives it; position persists in Game.
## Driving model: the engine (or pedalling) pulls hard from standstill and
## fades toward top speed, letting go coasts with rolling resistance + drag,
## steering the other way brakes. The van brakes clumsily: the wheels lock,
## the tyres smoke and leave skid marks, the nose dives. Above the speed
## limit it eases down by itself (the city limit). The body pitches on a
## spring, bounces a little when it stops, and puffs exhaust smoke.

enum Kind { BIKES, VAN }

@export var kind := Kind.BIKES:
	set(value):
		kind = value
		queue_redraw()
@export var save_id: StringName             ## Game flag key for the parked position

const VAN_SHEET := preload("res://public/assets/vehicles/band_van.png")
const VAN_FRAME := Vector2(112, 56)
const VAN_GROUND := 50.0                    # tyre bottoms in the frame
const VAN_FRAMES := 4
const VAN_SCALE := 0.75                     # the sheet is drawn bigger than the world's car scale (docs/city-layout.md)

# Speeds, pull/brake/rolling/drag, skids and body pitch: resources/config/vehicle_config.tres
const EXHAUST := Vector2(-39, -7)           # tailpipe (world px, facing right)
# Who you see through the windows (sheet px, facing right): the driver in the
# cab, the others two to a rear window, nearest the front first.
const VAN_WINDOWS := [Rect2(75, 11, 12, 10), Rect2(31, 12, 18, 9), Rect2(9, 12, 18, 9)]
const VAN_SEATS := [Vector2(80, 0), Vector2(43, 1), Vector2(35, 1), Vector2(21, 2), Vector2(13, 2)]   # head x, window
const HEAD := Vector2(48, 41)               # top of the head in a member's 96 px cell
const DRIVER_HEAD := Vector2(48, 34)        # Geordie's (under his hair), so the cab shows his face
# With Geordie driving, the five sit in the back: two at the front window, three at the rear one.
const BACK_SEATS := [Vector2(45, 1), Vector2(36, 1), Vector2(24, 2), Vector2(18, 2), Vector2(12, 2)]
const HEAD_SCALE := 0.56                    # sheet px per cell px: a head fills a window
const HEAD_TOP := 11.5                      # sheet y of the tops of their heads
const SMOKE_LIFE := 1.4

var velocity := Vector2.ZERO
var accel := 0.0                            # last frame's acceleration, px/s^2
var _odometer := 0.0
var _pedal := 0.0                           # pedal stroke phase (bikes pull in pulses)
var _pitch := 0.0
var _pitch_vel := 0.0
var _smoke: Array = []                      # [global pos, age, size, drift]
var _smoke_timer := 0.0
var skidding := false
var _skids: Array = []                      # [world x from, world x to, age]
var facing := 1.0
var _glow: NightGlow                        # the van's lights at night (game only)
var occupied := false:
	set(value):
		occupied = value
		queue_redraw()
var riders: Array[SpriteFrames] = []        # in the van: the band (the leader first)
var driver: SpriteFrames                    # at the wheel (Geordie); none: the leader drives
var _idle_t := 0.0


func _ready() -> void:
	area_size = Vector2(76, 34) if kind == Kind.VAN else Vector2(40, 24)
	super()
	if kind == Kind.VAN:
		_glow = NightGlow.attach(self)
		add_to_group(&"band_van")           # traffic keeps its distance and draws around it


func interact(_member: BandMember, map: Node) -> void:
	if map.has_method("board"):
		map.board(self)


## The tuning numbers (shared by bikes and van; edit the .tres in the inspector).
static func cfg() -> VehicleConfig:
	return VehicleConfig.current()


func top_speed() -> float:
	return cfg().van_top_speed if kind == Kind.VAN else cfg().bikes_top_speed


func display_name() -> String:
	return "band van" if kind == Kind.VAN else "bikes"


## Drive toward `dir` (-1..1) with top speed `top` px/s; stays within [min_x, max_x].
func drive(dir: float, top: float, delta: float, min_x: float, max_x: float) -> void:
	var c := cfg()
	var f := c.feel(kind == Kind.VAN)
	var v := velocity.x
	var before_v := v
	var was_skidding := skidding
	skidding = false
	if dir != 0.0 and v != 0.0 and signf(dir) != signf(v):
		v = move_toward(v, 0.0, f[1] * delta)          # braking
		skidding = kind == Kind.VAN and absf(v) > c.skid_from * (0.4 if was_skidding else 1.0)
	elif absf(v) > top + 2.0:
		v = move_toward(v, signf(v) * top, c.limit_ease * delta)   # speed limit: ease off
	elif dir != 0.0:
		facing = signf(dir)
		var frac := clampf(absf(v) / top, 0.0, 1.0)
		var pull: float = f[0] * (1.0 - frac * frac)    # strong low down, fades near top
		if kind == Kind.BIKES:
			_pedal += delta * (4.0 + frac * 6.0)
			pull *= 0.75 + 0.35 * absf(sin(_pedal * PI))
		v += dir * pull * delta
		if absf(v) > top - 1.5:
			v = dir * minf(absf(v), top)
	else:
		v = move_toward(v, 0.0, (f[2] + f[3] * absf(v)) * delta)   # coasting
	velocity.x = v
	accel = (v - before_v) / delta if delta > 0.0 else 0.0
	var before := position.x
	position.x = clampf(position.x + velocity.x * delta, min_x, max_x)
	if skidding:                            # locked wheels: they slide, marks on the road
		for wx: float in [-26.0, 26.0]:
			var a := before + wx * facing
			var b := position.x + wx * facing
			if was_skidding and not _skids.is_empty():
				_skids[-1 if wx > 0 else -2][1] = b
			else:
				_skids.append([a, b, 0.0])
	else:
		_odometer += absf(position.x - before)
	if position.x <= min_x or position.x >= max_x:
		velocity.x = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or kind != Kind.VAN:
		return
	# Body pitch: accelerating squats the rear (nose up), braking dips the nose.
	var c := cfg()
	var target := clampf(accel * facing * c.pitch_per_accel, -c.pitch_max, c.pitch_max)   # forward accel lifts the nose
	if skidding:                            # stamping on the brake: a deep nose dive with a shudder
		target = -c.pitch_max * 1.5 * signf(velocity.x * facing) + randf_range(-0.006, 0.006)
	if not occupied:
		target = 0.0
	_pitch_vel += ((target - _pitch) * c.pitch_spring - _pitch_vel * c.pitch_damp) * delta
	_pitch += _pitch_vel * delta
	# Exhaust: a lazy puff now and then with the engine on, more under load.
	if occupied:
		_smoke_timer -= delta
		var strain := absf(accel) / 700.0
		if _smoke_timer <= 0.0:
			_smoke_timer = lerpf(0.45, 0.08, clampf(strain, 0.0, 1.0))
			var pipe := global_position + Vector2(EXHAUST.x * facing, EXHAUST.y)
			_smoke.append([pipe, 0.0, randf_range(1.5, 2.5) + strain * 1.5, Vector2(-facing * randf_range(4, 10), randf_range(-14, -8))])
	for sk in _skids:
		sk[2] += delta
	_skids = _skids.filter(func(sk: Array) -> bool: return sk[2] < c.skid_marks_last)
	if skidding and randf() < 0.6:          # tyre smoke at both wheels
		for wx: float in [-26.0, 26.0]:
			_smoke.append([global_position + Vector2(wx * facing, -2), 0.0, randf_range(2.0, 3.5),
				Vector2(-velocity.x * 0.05 + randf_range(-6, 6), randf_range(-10, -4))])
	for puff in _smoke:
		puff[1] += delta
		puff[0] += puff[3] * delta - Vector2(velocity.x * 0.15 * delta, 0)
	_smoke = _smoke.filter(func(puff: Array) -> bool: return puff[1] < SMOKE_LIFE)
	_idle_t += delta
	if occupied or not _smoke.is_empty() or not _skids.is_empty() or absf(_pitch) > 0.0005:
		queue_redraw()


func save_position() -> void:
	if save_id != &"":
		Game.set_flag(save_id, position.x)


func restore_position() -> void:
	if save_id != &"":
		position.x = Game.get_flag(save_id, position.x)


func _draw() -> void:
	if kind == Kind.VAN:
		_draw_van()
	elif not occupied:                      # parked: the band's five bikes on their kickstands
		var ids: Array = JTCBike.PARKED_ORDER if Engine.is_editor_hint() \
			else Game.party.filter(func(id: StringName) -> bool: return not Game.missing(id))
		BikeRiders.draw_parked(self, Vector2.ZERO, facing, ids)   # the party's bikes (the rest are at the base)


func _draw_van() -> void:
	for sk in _skids:                       # skid marks first, under the wheels
		var a := to_local(Vector2(sk[0], global_position.y)).x
		var b := to_local(Vector2(sk[1], global_position.y)).x
		draw_rect(Rect2(minf(a, b), -1.5, absf(b - a), 1.5), Color(0.08, 0.08, 0.09, 0.55 * (1.0 - sk[2] / cfg().skid_marks_last)))
	SoftShadow.ellipse(self, Vector2(0, 0.5), VAN_FRAME.x * VAN_SCALE * 0.95)   # on the road under it
	var frame := int(_odometer / 3.0) % VAN_FRAMES
	var src := Rect2(Vector2(frame * VAN_FRAME.x, 0), VAN_FRAME)
	# Pitch around the axle under load: rear axle when the nose lifts, front when it dips.
	var axle := Vector2(-34.0 if _pitch > 0.0 else 34.0, -6.0)
	var xf := Transform2D(0.0, Vector2(facing * VAN_SCALE, VAN_SCALE), 0.0, Vector2.ZERO)
	xf = xf * Transform2D(-_pitch, axle) * Transform2D(0.0, -axle)
	draw_set_transform_matrix(xf)
	draw_texture_rect_region(VAN_SHEET, Rect2(Vector2(-VAN_FRAME.x / 2.0, -VAN_GROUND), VAN_FRAME), src)
	if occupied:
		_draw_riders(src.position)
	draw_set_transform(Vector2.ZERO)
	for puff in _smoke:
		var t: float = puff[1] / SMOKE_LIFE
		var r: float = puff[2] + t * 5.0
		var c := Color(0.85, 0.85, 0.88, 0.75 * (1.0 - t))
		draw_circle(to_local(puff[0]), r, c)
	_van_lights()


## The band inside: each rider's head and shoulders (their idle animation)
## behind a window, then the glass again, faintly, over them. With a `driver`
## (Geordie) he has the cab and the band all sit in the back.
func _draw_riders(frame_at: Vector2) -> void:
	var origin := Vector2(-VAN_FRAME.x / 2.0, -VAN_GROUND)
	var seats: Array = VAN_SEATS
	var far: Array = [2, 4]
	if driver:
		_draw_head(driver, VAN_SEATS[0], DRIVER_HEAD, 0, Color.WHITE, origin)
		seats = BACK_SEATS
		far = [1, 3]
	for i in mini(riders.size(), seats.size()):
		var shade := Color(0.78, 0.8, 0.88) if i in far else Color.WHITE   # the far seats, in the van's shade
		_draw_head(riders[i], seats[i], HEAD, i + (1 if driver else 0), shade, origin)
	for w: Rect2 in VAN_WINDOWS:            # the glass with its glare over them
		draw_texture_rect_region(VAN_SHEET, Rect2(origin + w.position, w.size), Rect2(frame_at + w.position, w.size), Color(1, 1, 1, 0.3))


## One rider's head through a window: `seat` = (head x, window), `head` = the
## top of the head in their 96 px cell, `phase` staggers the breathing.
func _draw_head(frames: SpriteFrames, seat: Vector2, head: Vector2, phase: int, shade: Color, origin: Vector2) -> void:
	if frames == null or not frames.has_animation(&"idle_breathing"):
		return
	var n := frames.get_frame_count(&"idle_breathing")
	var tex := frames.get_frame_texture(&"idle_breathing", int(_idle_t * 6.0 + phase * 3) % n) as AtlasTexture
	if tex == null:
		return
	var clip: Rect2 = VAN_WINDOWS[int(seat.y)]
	var at := Vector2(seat.x, HEAD_TOP) - head * HEAD_SCALE    # the cell's corner, sheet px
	var cell := Rect2(at, Vector2(96, 96) * HEAD_SCALE)
	var dest := clip.intersection(cell)
	if dest.size.x <= 0.0:
		return
	var from := Rect2((dest.position - at) / HEAD_SCALE, dest.size / HEAD_SCALE)
	draw_texture_rect_region(tex.atlas, Rect2(origin + dest.position, dest.size),
		Rect2(tex.region.position + from.position, from.size), shade)


## Head and tail lights while someone drives it, at night.
func _van_lights() -> void:
	if _glow == null:
		return
	_glow.clear()
	if occupied and WorldDayCycle.night_now > 0.0:
		var f := facing
		_glow.add_halo(Vector2(f * 41.0, -12.0), 5.0, 0.0, Color(1.0, 0.95, 0.8, 0.85))
		_glow.add_halo(Vector2(f * 70.0, 2.0), 40.0, 0.0, Color(1.0, 0.92, 0.7, 0.32), 0.25)
		_glow.add_halo(Vector2(-f * 41.0, -12.0), 4.0, 0.0, Color(1.0, 0.15, 0.1, 0.75))
	_glow.queue_redraw()
