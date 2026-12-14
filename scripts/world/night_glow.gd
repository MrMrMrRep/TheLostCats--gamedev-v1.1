class_name NightGlow
extends Node2D
## Light that shows at night: lit windows and the glow of lamps. Added by a
## building, the street furniture or a WorldLight as a child at runtime (never
## saved). Drawn unshaded and additive, so the night tint doesn't darken it,
## and the canal reflects it. Each light switches on when the night is deeper
## than its own `threshold`, so they don't all come on at once. After midnight
## people go to bed: the homes' windows go dark one by one (`awake`,
## DayConfig.awake); shop windows, neon and lamps stay on.

const GLASS_ON := Color(0.85, 0.55, 0.22, 0.42)  # 2026-12-11: subtle (was 0.8); the canal mirrors it brighter (Water.light_gain)
const HALO := Color(1.0, 0.82, 0.5, 0.55)
const SPILL := Vector2(0.1, 0.03)          # a window's light round its frame, near and further (of its own alpha)
# Street light by area (lamp_colour): warm white in town, orange sodium on the
# motorway and in the industry, a cool white at the airport.
const LAMP_WARM := Color(1.0, 0.84, 0.58)
const LAMP_SODIUM := Color(1.0, 0.6, 0.26)
const LAMP_COOL := Color(0.8, 0.9, 1.0)
const BUCKET := 256.0                       # world px per bucket of the lamp register
const LIT_GAIN := 1.9                        # how much a lamp lights someone standing under it

# Life behind some lit windows (by a stable hash of the window): a TV flickering
# blue, someone moving behind the curtain, a light switched off now and then.
enum { WINDOW_PLAIN, WINDOW_TV, WINDOW_PERSON, WINDOW_SWITCH, WINDOW_LADY }
const TV_SHARE := 0.05
const PERSON_SHARE := 0.07
const SWITCH_SHARE := 0.1
const TV := Color(0.55, 0.72, 1.0, 0.75)
const BEDTIME_FADE := 0.06                  # awake span over which one window dims out
const ALWAYS_ON := 0.05                     # windows with a threshold this low (shops, neon, lit by day) never go dark
# A red window with a woman standing in it, backlit (art px rows, # = her shape;
# two stances: she shifts her weight now and then).
const LADY := [
	["...##....", "..####...", "..#####..", "..#####..", "..####...", "...##....", "..####...", ".######..",
	 ".#.####..", ".#.###.#.", ".#.###..#", ".#.###.#.", "...####..", "..#####..", "..######.", "..######.",
	 "..#####..", "...####..", "...##.#..", "...##.#..", "...##.#..", "...#..#..", "...#..#..", "...#..#..",
	 "..##..##."],
	["....##...", "...####..", "..#####..", "..#####..", "...####..", "....##...", "...####..", "..######.",
	 "..####.#.", ".#.###.#.", "#..###.#.", ".#.###.#.", "..####...", "..#####..", ".######..", ".######..",
	 "..#####..", "..####...", "..#.##...", "..#.##...", "..#.##...", "..#..#...", "..#..#...", "..#..#...",
	 ".##..##.."],
]
const LIFE_STEP := 0.12                     # seconds between redraws of the windows with life (near the camera)

# Every lamp's light in world space, so people under it get lit (light_at):
# NightGlow instance id -> [[head, floor y, reach, threshold, colour]], and
# the same entries by x bucket (rebuilt when a glow changes its lamps).
static var _lamps := {}
static var _buckets := {}
static var _buckets_dirty := true

static var _material: CanvasItemMaterial
static var _halo: GradientTexture2D

var rects: Array = []                       # [Rect2, threshold, Color, life (WINDOW_*), seed 0..1]
var halos: Array = []                       # [centre Vector2, radius, threshold, Color, y squash]
var cones: Array = []                       # [head Vector2, floor y, radius, threshold, Color]: a lamp's light falling to the ground
var night := 0.0:
	set(value):
		if absf(value - night) < 0.002:
			return
		night = value
		visible = night > 0.001
		queue_redraw()
var awake := 1.0:
	set(value):
		if absf(value - awake) < 0.002:
			return
		awake = value
		queue_redraw()


## A glow child for `owner_node` (internal: not shown in the editor, never
## saved). Only in the game, not in the editor.
static func attach(owner_node: Node) -> NightGlow:
	if Engine.is_editor_hint():
		return null
	var g := NightGlow.new()
	g.name = "NightGlow"
	owner_node.add_child(g, false, Node.INTERNAL_MODE_BACK)
	return g


## Threshold for a window: lit-by-day ones first, then a share of the rest
## (DayConfig.night_windows) one by one as the night deepens.
static func window_threshold(x: float, y: float, lit_by_day: bool) -> float:
	if lit_by_day:
		return 0.02
	return 0.1 + spot_hash(x, y) * 0.9 / maxf(DayConfig.current().night_windows, 0.01)


func _init() -> void:
	if _material == null:
		_material = CanvasItemMaterial.new()
		_material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _material
	visible = false


func _enter_tree() -> void:
	add_to_group(&"night_glow")
	night = WorldDayCycle.night_now
	awake = WorldDayCycle.awake_now


func set_night(amount: float) -> void:
	night = amount


func set_awake(amount: float) -> void:
	awake = amount


## How far window `r` (an entry of `rects`) is lit: the night, and whether its
## people are still up (each home has its own bedtime: its seed).
func window_level(r: Array) -> float:
	var a := level(r[1])
	if a <= 0.0 or float(r[1]) <= ALWAYS_ON:
		return a
	var bedtime: float = r[4] if r.size() > 4 else 0.0
	return a * clampf((awake * (1.0 + BEDTIME_FADE) - bedtime) / BEDTIME_FADE, 0.0, 1.0)


var _life := false                          # some of the windows have life (redraw now and then)
var _life_span := Vector2(INF, -INF)        # local x range of those
var _life_t := 0.0


## A lit window (local rect), coming on at `threshold`. A few get life
## (WINDOW_*): only ordinary warm windows, not neon or shop light.
## `lady`: a red window with a woman standing in it (WINDOW_LADY).
func add_window(r: Rect2, threshold: float, color := GLASS_ON, lady := false) -> void:
	var h := spot_hash(r.position.x + 0.37, r.position.y + 1.91)
	var life := WINDOW_LADY if lady else WINDOW_PLAIN
	if color == GLASS_ON and r.size.x >= 3.0 and r.size.y >= 4.0:
		if h < TV_SHARE:
			life = WINDOW_TV
		elif h < TV_SHARE + PERSON_SHARE:
			life = WINDOW_PERSON
		elif h < TV_SHARE + PERSON_SHARE + SWITCH_SHARE:
			life = WINDOW_SWITCH
	if life != WINDOW_PLAIN:
		_life = true
		_life_span = Vector2(minf(_life_span.x, r.position.x), maxf(_life_span.y, r.end.x))
	rects.append([r, threshold, color, life, spot_hash(r.position.y + 5.3, r.position.x)])


## The colour of a street lamp at world x (the area it stands in), with `alpha`.
static func lamp_colour(world_x: float, alpha := 0.55) -> Color:
	var c := LAMP_WARM
	if world_x < RoadLanes.WEST.y or (world_x > 17276.0 and world_x < 19386.0):
		c = LAMP_SODIUM                     # the motorway, the industry and the storage
	elif world_x >= 19386.0:
		c = LAMP_COOL                       # the airport
	return Color(c, alpha)


## How the street lamps light a person at world `pos` (their feet) right now:
## white when no lamp reaches them (or by day), up to LIT_GAIN in the lamp's
## colour right under it. Multiply their colours (or modulate) by it.
static func light_at(pos: Vector2) -> Color:
	var night := WorldDayCycle.night_now
	if night <= 0.01 or _lamps.is_empty():
		return Color.WHITE
	if _buckets_dirty:
		_rebuild_buckets()
	var add := Color(0, 0, 0, 0)       # no light yet: an accumulator, never drawn (only r/g/b are read)
	var b := int(floorf(pos.x / BUCKET))
	for k in [b - 1, b, b + 1]:
		for l: Array in _buckets.get(k, []):
			var head: Vector2 = l[0]
			if pos.y < head.y:
				continue
			var on := clampf((night - float(l[3])) * 5.0, 0.0, 1.0)
			if on <= 0.0:
				continue
			var reach: float = l[2]
			var dx := absf(pos.x - head.x) / reach
			if dx >= 1.0:
				continue
			var f := (1.0 - dx * dx) * on
			var c: Color = l[4]
			add += Color(c.r * f, c.g * f, c.b * f)
	if add.r <= 0.0 and add.g <= 0.0:
		return Color.WHITE
	var g := (LIT_GAIN - 1.0) * night
	return Color(1.0 + minf(add.r, 1.0) * g, 1.0 + minf(add.g, 1.0) * g, 1.0 + minf(add.b, 1.0) * g)


static func _rebuild_buckets() -> void:
	_buckets.clear()
	for list: Array in _lamps.values():
		for l: Array in list:
			var head: Vector2 = l[0]
			var k := int(floorf(head.x / BUCKET))
			if not _buckets.has(k):
				_buckets[k] = []
			_buckets[k].append(l)
	_buckets_dirty = false


## Put a lamp (local head, floor y) in the world register.
func _register(head: Vector2, floor_y: float, radius: float, threshold: float, color: Color) -> void:
	if not is_inside_tree():
		return
	var g := global_position
	var id := get_instance_id()
	if not _lamps.has(id):
		_lamps[id] = []
	_lamps[id].append([head + g, floor_y + g.y, radius * 1.4 + 6.0, threshold, Color(color, 1.0)])
	_buckets_dirty = true


func _exit_tree() -> void:
	if _lamps.erase(get_instance_id()):
		_buckets_dirty = true


## A lamp's halo around `centre`, plus (unless `floor_y` is NAN) the cone of
## its light falling to the ground and a warm pool where it lands, at
## `floor_y` (local).
func add_lamp(centre: Vector2, radius: float, floor_y: float, threshold: float, color := HALO) -> void:
	halos.append([centre, radius, threshold, color, 1.0])
	if not is_nan(floor_y):                 # NAN: no pool on the ground
		add_cone(centre, floor_y, radius, threshold, color)
		halos.append([Vector2(centre.x, floor_y), radius * 2.0, threshold, Color(color, color.a * 0.75), 0.2])
		halos.append([Vector2(centre.x, floor_y), radius * 0.9, threshold, Color(color, color.a * 0.5), 0.18])


## The soft cone of a lamp's light from its head at `head` down to `floor_y`.
func add_cone(head: Vector2, floor_y: float, radius: float, threshold: float, color := HALO) -> void:
	if floor_y > head.y + 4.0:
		cones.append([head, floor_y, radius, threshold, color])
		_register(head, floor_y, radius, threshold, color)


## A free halo (car lights, a sign): `squash` < 1 flattens it.
func add_halo(centre: Vector2, radius: float, threshold: float, color: Color, squash := 1.0) -> void:
	halos.append([centre, radius, threshold, color, squash])


func clear() -> void:
	_life = false
	_life_span = Vector2(INF, -INF)
	rects.clear()
	halos.clear()
	cones.clear()
	if _lamps.erase(get_instance_id()):
		_buckets_dirty = true


static func halo_texture() -> GradientTexture2D:
	if _halo == null:
		var g := Gradient.new()
		# A soft, round falloff (close to light's own 1/d²): bright core, long faint tail.
		g.offsets = PackedFloat32Array([0.0, 0.08, 0.22, 0.42, 0.65, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.45),
			Color(1, 1, 1, 0.2), Color(1, 1, 1, 0.07), Color(1, 1, 1, 0)])
		_halo = GradientTexture2D.new()
		_halo.gradient = g
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(1.0, 0.5)
		_halo.width = 128
		_halo.height = 128
	return _halo


## How far a light with `threshold` is on at this night amount (0..1).
func level(threshold: float) -> float:
	return clampf((night - threshold) * 5.0, 0.0, 1.0)


## The windows with life change now and then: redraw them (only near the camera).
func _process(delta: float) -> void:
	if not _life or not visible:
		return
	_life_t += delta
	if _life_t < LIFE_STEP:
		return
	_life_t = 0.0
	var win := ViewWindow.range_for(self, 0.3)
	if ViewWindow.overlaps(win, _life_span.x, _life_span.y - _life_span.x):
		queue_redraw()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for r in rects:
		var a := window_level(r)
		if a > 0.0:
			var c: Color = r[2]
			var rr: Rect2 = r[0]
			var life: int = r[3] if r.size() > 3 else WINDOW_PLAIN
			var sd: float = r[4] if r.size() > 4 else 0.0
			if life == WINDOW_SWITCH and fposmod(t / (25.0 + sd * 50.0) + sd, 1.0) < 0.22:
				continue                    # someone switched the light off for a while
			if life == WINDOW_TV:           # the blue light of a TV, flickering with the picture
				var f := 0.55 + 0.25 * sin(t * 7.0 + sd * 40.0) + 0.2 * sin(t * 2.3 + sd * 9.0)
				c = Color(TV, TV.a * clampf(f, 0.25, 1.0))
			if life == WINDOW_PERSON:
				_window_with_person(rr, Color(c, c.a * a), t, sd)
			elif life == WINDOW_LADY:
				_window_with_lady(rr, Color(c, c.a * a), t, sd)
			else:
				draw_rect(rr, Color(c, c.a * a))
			if life == WINDOW_LADY:          # the light spills round the window, not over her
				_frame(rr.grow(1.5), 1.5, Color(c, c.a * a * SPILL.x))
				_frame(rr.grow(3.5), 2.0, Color(c, c.a * a * SPILL.y))
				continue
			draw_rect(rr.grow(1.5), Color(c, c.a * a * SPILL.x))
			draw_rect(rr.grow(3.5), Color(c, c.a * a * SPILL.y))   # the room's light spilling out (faint)
	for k in cones:                         # a lamp's light falling to the ground (under its halo)
		var a := level(k[3])
		if a > 0.0:
			var head: Vector2 = k[0]
			var fy: float = k[1]
			var rad: float = k[2]
			var c: Color = k[4]
			var top := Color(c, c.a * a * 0.32)
			var bottom := Color(c, c.a * a * 0.05)
			draw_polygon(PackedVector2Array([head + Vector2(-rad * 0.22, 2.0), head + Vector2(rad * 0.22, 2.0),
				Vector2(head.x + rad * 1.3, fy), Vector2(head.x - rad * 1.3, fy)]),
				PackedColorArray([top, top, bottom, bottom]))
	var tex := halo_texture()
	for h in halos:
		var a := level(h[2])
		if a > 0.0:
			var rad: float = h[1]
			var sq: float = h[4]
			var c: Color = h[3]
			draw_texture_rect(tex, Rect2(h[0] - Vector2(rad, rad * sq), Vector2(rad * 2.0, rad * 2.0 * sq)), false, Color(c, c.a * a))


## A lit window with someone in the room: their dark shape (head and
## shoulders) drifts slowly across it. The glow is additive, so the shape is
## the window left unlit: the light is drawn around it.
func _window_with_person(r: Rect2, c: Color, t: float, sd: float) -> void:
	var w := r.size.x
	var h := r.size.y
	var cx := r.position.x + w * (0.5 + 0.28 * sin(t * (0.25 + sd * 0.3) + sd * 20.0))
	var sw := maxf(w * 0.5, 2.0)            # shoulders
	var sh := h * 0.3
	var hw := maxf(w * 0.24, 1.0)           # head
	var hh := h * 0.24
	var s0 := clampf(cx - sw * 0.5, r.position.x, r.end.x)
	var s1 := clampf(cx + sw * 0.5, r.position.x, r.end.x)
	var h0 := clampf(cx - hw * 0.5, r.position.x, r.end.x)
	var h1 := clampf(cx + hw * 0.5, r.position.x, r.end.x)
	var top_sh := r.end.y - sh
	var top_head := top_sh - hh
	draw_rect(Rect2(r.position.x, r.position.y, s0 - r.position.x, h), c)          # left of the shoulders
	draw_rect(Rect2(s1, r.position.y, r.end.x - s1, h), c)                         # right of them
	draw_rect(Rect2(s0, r.position.y, h0 - s0, top_sh - r.position.y), c)         # beside the head
	draw_rect(Rect2(h1, r.position.y, s1 - h1, top_sh - r.position.y), c)
	draw_rect(Rect2(h0, r.position.y, h1 - h0, maxf(top_head - r.position.y, 0.0)), c)   # above it


## A ring `w` wide just inside `r`.
func _frame(r: Rect2, w: float, c: Color) -> void:
	draw_rect(Rect2(r.position, Vector2(r.size.x, w)), c)
	draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), c)
	draw_rect(Rect2(r.position.x, r.position.y + w, w, r.size.y - w * 2.0), c)
	draw_rect(Rect2(r.end.x - w, r.position.y + w, w, r.size.y - w * 2.0), c)


## A red window with a woman in it: her dark shape against the red light,
## a little off-centre, drifting a step now and then and shifting her weight
## (LADY). Drawn as the light around her, row by row (the glow is additive).
func _window_with_lady(r: Rect2, c: Color, t: float, sd: float) -> void:
	var rows: Array = LADY[int(fposmod(t / (5.0 + sd * 6.0) + sd * 3.0, 2.0))]
	var px := r.size.y / (rows.size() + 2.0)   # one art px of her: she fills the window's height
	var fw: float = rows[0].length() * px
	var x0 := r.position.x + (r.size.x - fw) * (0.5 + 0.35 * sin(t * (0.08 + sd * 0.1) + sd * 30.0))
	var y0 := r.end.y - rows.size() * px
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, y0 - r.position.y), c)   # over her head
	for i in rows.size():
		var row: String = rows[i]
		var y := y0 + i * px
		var lit_from := r.position.x
		for j in row.length():
			if row[j] != "#":
				continue
			var fx := x0 + j * px
			if fx > lit_from:
				draw_rect(Rect2(lit_from, y, minf(fx, r.end.x) - lit_from, px), c)
			lit_from = maxf(lit_from, fx + px)
		if lit_from < r.end.x:
			draw_rect(Rect2(lit_from, y, r.end.x - lit_from, px), c)


## A stable 0..1 number for a spot (no RNG calls, so the day art never changes).
static func spot_hash(x: float, y: float) -> float:
	return float(hash(Vector2i(int(x * 4.0), int(y * 4.0))) % 10007) / 10007.0
