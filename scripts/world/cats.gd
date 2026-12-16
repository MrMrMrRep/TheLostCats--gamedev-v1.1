class_name WorldCats
extends Node2D
## Street cats along the town, drawn in code at the band sprites' density
## (1 unit = half a world px), in the 32-colour palette, light from the
## top-left. Seeded along the zones (they sit, wash, nap and patrol a little
## stretch of pavement), only drawn near the camera (`ViewWindow`, 30 Hz).
## They watch the band when it comes close (`LOOK`) and slink off when it
## walks right into them (`SCAT`). At night their eyes catch the light.
## Two instances, like the pedestrians: one at the back of the pavement
## (behind the band, 1) and one on the quay side (in front, 5).
## Origin = the street line. Numbers: the constants below.
##
## Cost: one Node2D per side, about forty small dictionaries seeded per side,
## and at most a handful of cats drawn (each ~25 draw commands) at 30 Hz.

enum Side { BACK, FRONT }
enum Pose { SIT, WASH, WALK, LIE }

const SIDE_Y := {Side.BACK: 1.0, Side.FRONT: 5.0}
const SPACING := Vector2(180.0, 420.0)      # world px between two cats' spots
const FRONT_EVERY := 2                     # the quay side keeps every other one (the band stays readable)
const LOOK := 40.0                        # world px: the band this close, a cat stops and watches
const SCAT := 16.0                        # ... this close, it gets up and walks off
const WALK_SPEED := 6.0                   # world px/s, a cat's slow patrol
const HOME_RANGE := 46.0                  # world px it wanders from its spot
const REDRAW_HZ := 30.0
## body, shade, light: the palette's ramps (no pure black: the dark cat is navy).
const COATS := [
	[WorldPalette.W2, WorldPalette.W1, WorldPalette.W3],   # tabby
	[WorldPalette.T0, WorldPalette.T1, WorldPalette.T2],   # black (navy)
	[WorldPalette.O1, WorldPalette.B2, WorldPalette.O2],   # ginger
	[WorldPalette.W5, WorldPalette.W4, WorldPalette.W5],   # white
	[WorldPalette.R2, WorldPalette.R1, WorldPalette.R3],   # grey
	[WorldPalette.W0, WorldPalette.P0, WorldPalette.W2],   # tortie
]
const STRIPED := [0, 2, 5]                # COATS with tabby stripes

@export var side := Side.BACK
@export var seed_value := 4
var focus_x := NAN                       # the band leader's x, set by the WorldMap

var _cats: Array = []                    # {x, home, dir, coat, pose, timer, phase, phase0, look}
var _t := 0.0
var _clock := [0.0]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = seed_value + side * 101
	_setup.call_deferred()


func _setup() -> void:
	_cats.clear()
	for z in WorldZone.all(self):
		if z.people_per_screen <= 0.0:      # no street out in the polder
			continue
		var sp := z.span()
		var x := sp.x + _rng.randf_range(40.0, 160.0)
		var n := 0
		while x < sp.y - 40.0:
			if side == Side.BACK or n % FRONT_EVERY == 0:
				_cats.append(_make(x))
			x += _rng.randf_range(SPACING.x, SPACING.y)
			n += 1


func _make(x: float) -> Dictionary:
	var walk := _rng.randf() < 0.3
	return {
		"x": x, "home": x, "dir": 1.0 if _rng.randf() < 0.5 else -1.0,
		"coat": _rng.randi_range(0, COATS.size() - 1),
		"pose": Pose.WALK if walk else _idle_pose(),
		"timer": _rng.randf_range(2.0, 6.0), "phase": _rng.randf() * 10.0,
		"phase0": _rng.randf() * 10.0, "look": false,
	}


func _idle_pose() -> int:
	var r := _rng.randf()
	return Pose.SIT if r < 0.5 else (Pose.WASH if r < 0.75 else Pose.LIE)


func _process(delta: float) -> void:
	_t += delta
	for c: Dictionary in _cats:
		c.phase += delta
		c.timer -= delta
		var d := absf(focus_x - c.x) if not is_nan(focus_x) else INF
		c.look = d < LOOK
		if d < SCAT and c.pose != Pose.WALK:
			c.pose = Pose.WALK
			c.dir = signf(c.x - focus_x) if c.x != focus_x else 1.0
			c.timer = 2.5
		if c.timer <= 0.0:
			c.timer = _rng.randf_range(3.0, 8.0)
			c.pose = _idle_pose() if _rng.randf() < 0.6 else Pose.WALK
			c.dir = 1.0 if _rng.randf() < 0.5 else -1.0
		if c.pose == Pose.WALK:
			c.x += c.dir * WALK_SPEED * delta
			if absf(c.x - c.home) > HOME_RANGE:
				c.dir = -c.dir
	if ViewWindow.due(_clock, delta, REDRAW_HZ):
		queue_redraw()


func _draw() -> void:
	var win := ViewWindow.range_for(self)
	var night := WorldDayCycle.night_now
	var y: float = SIDE_Y[side]
	for c: Dictionary in _cats:
		if not ViewWindow.overlaps(win, c.x - 12.0, 24.0):
			continue
		var fx := roundf(c.x * 2.0) * 0.5    # on the art px grid: its pixels don't swim
		var lit := NightGlow.light_at(global_position + Vector2(fx, y))
		SoftShadow.ellipse(self, Vector2(fx, y + 0.5), 9.0)
		draw_set_transform(Vector2(fx, y), 0.0, Vector2(c.dir * 0.5, 0.5))
		_cat(c, lit, night)
	draw_set_transform(Vector2.ZERO)


func _cat(c: Dictionary, lit: Color, night: float) -> void:
	var coat: Array = COATS[c.coat]
	var base: Color = (coat[0] as Color) * lit
	var shade: Color = (coat[1] as Color) * lit
	var light: Color = (coat[2] as Color) * lit
	var eye: Color = (WorldPalette.O3 if night > 0.35 else WorldPalette.T0) * lit
	var blink := fposmod(c.phase * 0.35 + c.phase0, 4.0) < 0.12
	var striped: bool = STRIPED.has(c.coat)
	match c.pose:
		Pose.WALK:
			_walk(base, shade, light, eye, c.phase, blink, striped)
		Pose.LIE:
			_lie(base, shade, light, eye, c.phase, blink)
		Pose.WASH:
			_wash(base, shade, light, eye, c.phase, blink)
		_:
			_sit(base, shade, light, eye, c.phase, blink, c.look, striped)


## The seated body (sit and wash share it), facing right, feet on y 0.
func _sit_body(base: Color, shade: Color, light: Color, striped: bool) -> void:
	draw_rect(Rect2(-8, -1, 9, 1), shade)            # tail curled on the ground
	draw_rect(Rect2(-8, -2, 2, 1), base)
	draw_rect(Rect2(-7, -7, 6, 6), base)              # haunch
	draw_rect(Rect2(-7, -8, 5, 1), light)
	draw_rect(Rect2(-2, -7, 1, 6), shade)             # its shaded right edge
	draw_rect(Rect2(-5, -10, 5, 3), base)             # back
	draw_rect(Rect2(-5, -11, 4, 1), light)
	draw_rect(Rect2(-1, -8, 3, 7), base)              # chest and front leg
	draw_rect(Rect2(2, -6, 1, 6), shade)
	draw_rect(Rect2(-1, -1, 4, 1), shade)             # the paws
	if striped:
		draw_rect(Rect2(-6, -7, 1, 3), shade)
		draw_rect(Rect2(-4, -8, 1, 4), shade)


func _sit(base: Color, shade: Color, light: Color, eye: Color, phase: float, blink: bool,
		look: bool, striped: bool) -> void:
	_sit_body(base, shade, light, striped)
	draw_rect(Rect2(-1, -15, 6, 4), base)             # head
	draw_rect(Rect2(-1, -16, 5, 1), light)
	draw_rect(Rect2(4, -14, 1, 3), shade)
	draw_rect(Rect2(0, -18, 1, 2), base)               # ears
	draw_rect(Rect2(3, -18, 1, 2), base)
	draw_rect(Rect2(4, -13, 2, 1), light)              # muzzle
	if not blink:
		draw_rect(Rect2(2, -14, 1, 1), eye)
	if look:                                          # upright, tail tip flicking
		var up := fposmod(phase * 2.0, 1.0) < 0.5
		draw_rect(Rect2(0, -2, 1, 2 if up else 1), base)


func _wash(base: Color, shade: Color, light: Color, eye: Color, phase: float, blink: bool) -> void:
	_sit_body(base, shade, light, false)
	var lick := fposmod(phase * 1.6, 1.0) < 0.5
	draw_rect(Rect2(0, -13, 5, 4), base)               # head down, licking a paw
	draw_rect(Rect2(0, -14, 4, 1), light)
	draw_rect(Rect2(3, -12, 1, 2), shade)
	draw_rect(Rect2(1, -11, 1, 2 if lick else 1), light)   # the paw
	draw_rect(Rect2(2, -10, 1, 1), WorldPalette.B3)    # tongue
	draw_rect(Rect2(1, -15, 1, 2), base)                # ears
	draw_rect(Rect2(4, -15, 1, 2), base)
	if not blink:
		draw_rect(Rect2(3, -13, 1, 1), eye)


func _walk(base: Color, shade: Color, light: Color, eye: Color, phase: float, blink: bool,
		striped: bool) -> void:
	var step := int(phase * 3.0) % 4
	var swing: int = [1, 0, -1, 0][step]
	draw_rect(Rect2(-11, -11, 1, 5), base)             # tail up
	draw_rect(Rect2(-12 + swing, -12, 2, 1), shade)
	draw_rect(Rect2(-9, -8, 10, 4), base)              # body
	draw_rect(Rect2(-9, -9, 8, 1), light)
	draw_rect(Rect2(-9, -4, 10, 1), shade)
	if striped:
		draw_rect(Rect2(-7, -8, 1, 3), shade)
		draw_rect(Rect2(-4, -8, 1, 4), shade)
	draw_rect(Rect2(0, -12, 4, 4), base)               # head
	draw_rect(Rect2(0, -13, 3, 1), light)
	draw_rect(Rect2(3, -11, 1, 3), shade)
	draw_rect(Rect2(1, -15, 1, 2), base)                # ears
	draw_rect(Rect2(3, -15, 1, 2), base)
	draw_rect(Rect2(3, -9, 2, 1), light)               # muzzle
	if not blink:
		draw_rect(Rect2(2, -11, 1, 1), eye)
	for k in 4:                                        # four legs, swinging in pairs
		var lx: float = [-8.0, -6.0, -2.0, 0.0][k] + (swing if k % 2 == 0 else -swing)
		draw_rect(Rect2(lx, -4, 1, 4), shade if k % 2 == 0 else base)


func _lie(base: Color, shade: Color, light: Color, eye: Color, phase: float, blink: bool) -> void:
	var breath := 1 if fposmod(phase * 0.4, 1.0) < 0.5 else 0
	draw_rect(Rect2(-7, -4 - breath, 11, 4 + breath), base)   # curled up, breathing
	draw_rect(Rect2(-7, -5 - breath, 9, 1), light)
	draw_rect(Rect2(-7, -1, 11, 1), shade)
	draw_rect(Rect2(-2, -2, 8, 1), shade)              # tail wrapped round
	draw_rect(Rect2(3, -6 - breath, 5, 4 + breath), base)     # head resting
	draw_rect(Rect2(3, -7 - breath, 4, 1), light)
	draw_rect(Rect2(4, -9 - breath, 1, 2), base)        # ears
	draw_rect(Rect2(6, -9 - breath, 1, 2), base)
	if not blink:
		draw_rect(Rect2(6, -5 - breath, 1, 1), eye)
