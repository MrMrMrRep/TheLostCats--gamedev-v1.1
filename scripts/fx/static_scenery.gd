@tool
class_name StaticScenery
extends Node2D
## The Static's scenery: the SpriteCook layers (assets/static/) laid out back to
## front with parallax, clipped to `rect` (world px). One per Sync Signal room,
## one along the whole Static map. The layer lists are presets
## (StaticSceneryPresets). Front layers (flowers, rocks) draw over the band from
## a child at a high z. Keep the node at the origin: `rect` is in world px.
##
## A layer (Dictionary):
##   tex      texture path            tex2   a second frame (blink)
##   at       where its bottom-left sits at the start view: x from the rect's
##            left, y from the rect's bottom (negative = up)
##   f        parallax, Vector2: 0 = stuck to the view (sky), 1 = the world
##   s        scale (default 1)        rep    repeat every this many px (0: once)
##   mod      modulate                flip   mirrored
##   front    over the band           bob    Vector2(px, period s): floats up and down
##   drift    px per s sideways       blink  Vector2(every s, shut s): shows tex2
##   watch    Vector2(x0, x1): while the view's middle is in this range a
##            blinking layer holds its first frame (the eye stares)
##   lights   [[Vector2 texture px, Color, period s], ...]: blinking beacons
##   grad     [top Color, bottom Color] with h: a gradient band (no tex)
##   src      Rect2: only this part of the texture (the sky's top, above the sky)
##   zone     Vector2(x0, x1): only where the view's middle is in this world x
##            range (needs base_view). Each copy is laid out so it is in the
##            middle of the view when the view's middle is at its spot: a
##            zone's far layers belong to it (StaticStrip, the Kingdom-style
##            strip east of the tower)
##   scatter  Vector3(min gap, max gap, seed): with zone, copies a seeded
##            random distance apart instead of every `rep` px
##   span     Vector2(x0, x1): only drawn between these world x (a zone's
##            ground, f 1). Its west edge is ragged (rows of SEAM_ROW px, each
##            up to SEAM px either side of x0) and it runs SEAM px past x1, so
##            the next zone's ground (drawn after it) covers the join
##
## Parallax is measured from the bottom-left of the view, or with `base_view`
## set (the Static map) from the view's middle: then zooming (the pause
## menu's zoom, the arrival's close-ups) crops or widens one fixed picture
## instead of sliding the layers against the road.

const SEAM := 20.0                          # px a span's ragged west edge reaches either side of its start
const SEAM_ROW := 2.0                       # px high: one step of that edge
const VIEW := Vector2(320, 180)             # in the editor: a level's 2x view (the Static map's is 640 x 360)

@export var rect := Rect2(0, 0, 640, 360):
	set(value):
		rect = value
		queue_redraw()
@export var preset: StringName = &"r1":
	set(value):
		preset = value
		_layers = []
		queue_redraw()
## The view the layers are laid out for (the map: 640 x 360 at 1x). Set: the
## parallax follows the view's middle, so every zoom shows the same picture.
@export var base_view := Vector2.ZERO
## px drawn past the rect's top (x) and bottom (y): what a zoomed-out view sees.
@export var overscan := Vector2.ZERO

var _layers: Array = []
var _front: Node2D
var _t := 0.0
var _last_cam := Vector2.INF

static var _tex := {}                       # path(+flip) -> Texture2D


class Front:
	extends Node2D
	var back: StaticScenery

	func _draw() -> void:
		back._draw_layers(self, true)


func _ready() -> void:
	_front = Front.new()
	_front.back = self
	_front.z_index = 40
	_front.z_as_relative = false
	add_child(_front, false, Node.INTERNAL_MODE_FRONT)


func layers() -> Array:
	if _layers.is_empty():
		_layers = StaticSceneryPresets.layers(preset, rect.size)
	return _layers


func _process(delta: float) -> void:
	_t += delta
	var cam := _view().position
	if not _view().intersects(rect):
		return
	if cam != _last_cam or _animated():
		_last_cam = cam
		queue_redraw()
		_front.queue_redraw()


func _animated() -> bool:
	for l: Dictionary in layers():
		if l.has("bob") or l.has("drift") or l.has("blink") or l.has("lights"):
			return true
	return false


## The view's world rect (in the editor: the start view, bottom-left of the rect).
func _view() -> Rect2:
	if Engine.is_editor_hint() or not is_inside_tree():
		return Rect2(_ref(VIEW), VIEW)
	var ct := get_viewport().get_canvas_transform()
	var sc := ct.get_scale()
	var size := get_viewport().get_visible_rect().size / sc
	return Rect2(-ct.origin / sc, size)


## The start view's top-left: the rect's bottom-left corner.
func _ref(view: Vector2) -> Vector2:
	return Vector2(rect.position.x, rect.end.y - minf(view.y, rect.size.y))


func _draw() -> void:
	_draw_layers(self, false)


func _draw_layers(on: CanvasItem, front: bool) -> void:
	var view := _view()
	var clip := view.intersection(rect.grow_individual(0.0, overscan.x, 0.0, overscan.y))
	if clip.size.x <= 0.0 or clip.size.y <= 0.0:
		return
	var d := view.position - _ref(view.size)
	if base_view != Vector2.ZERO:           # from the middle: zoom-proof
		d = view.get_center() - Vector2(rect.position.x + base_view.x / 2.0, rect.end.y - base_view.y / 2.0)
	for l: Dictionary in layers():
		if bool(l.get("front", false)) != front:
			continue
		var f: Vector2 = l.get("f", Vector2.ONE)
		var at: Vector2 = l.get("at", Vector2.ZERO)
		var x := rect.position.x + at.x + d.x * (1.0 - f.x) + float(l.get("drift", 0.0)) * _t
		var bottom := rect.end.y + at.y + d.y * (1.0 - f.y)
		if l.has("bob"):
			var b: Vector2 = l["bob"]
			bottom += sin(_t * TAU / b.y + at.x * 0.01) * b.x
		if l.has("grad"):
			var h: float = l.get("h", 40.0)
			var g: Array = l["grad"]
			_band(on, Rect2(clip.position.x, bottom - h, clip.size.x, h), g[0], g[1], clip)
			continue
		var tex := _texture(l)
		if tex == null:
			continue
		var s: float = l.get("s", 1.0)
		var src: Rect2 = l.get("src", Rect2(Vector2.ZERO, tex.get_size()))
		var size := src.size * s
		var top := bottom - size.y
		var rep: float = l.get("rep", 0.0)
		var mod: Color = l.get("mod", Color.WHITE)
		if l.has("zone"):
			for spot: float in _spots(l):
				var p := spot - size.x / 2.0 - (spot - rect.position.x - base_view.x / 2.0) * (1.0 - f.x)
				var zx := p + d.x * (1.0 - f.x) + float(l.get("drift", 0.0)) * _t
				if zx > clip.end.x or zx + size.x < clip.position.x:
					continue
				_blit(on, tex, Rect2(zx, top, size.x, size.y), clip, mod, s, src.position)
				if l.has("lights"):
					for li: Array in l["lights"]:
						var lp: Vector2 = Vector2(zx, top) + (Vector2(li[0]) - src.position) * s
						if clip.has_point(lp):
							_light(on, lp, li[1], li[2], int(spot))
			continue
		if l.has("span"):
			var sp: Vector2 = l["span"]
			if sp.x - SEAM > clip.end.x or sp.y + SEAM < clip.position.x:
				continue
			var body := Rect2(sp.x + SEAM, clip.position.y, sp.y - sp.x, clip.size.y).intersection(clip)
			if body.size.x > 0.0:
				_tiles(on, l, tex, x, top, size, rep, body, mod, s, src.position)
			# the ragged west edge: a row at a time, each starting somewhere else
			var row := top
			var i := 0
			while row < top + size.y:
				var h := fposmod(sin(sp.x * 0.013 + i * 12.9898) * 43758.5453, 1.0)
				var x0 := sp.x - SEAM + floorf(h * 2.0 * SEAM)
				var r := Rect2(x0, row, sp.x + SEAM - x0, SEAM_ROW).intersection(clip)
				if r.size.x > 0.0 and r.size.y > 0.0:
					_tiles(on, l, tex, x, top, size, rep, r, mod, s, src.position)
				row += SEAM_ROW
				i += 1
			continue
		_tiles(on, l, tex, x, top, size, rep, clip, mod, s, src.position)


## A layer's copies every `rep` px (or the one), clipped to `clip`.
func _tiles(on: CanvasItem, l: Dictionary, tex: Texture2D, x: float, top: float, size: Vector2, rep: float,
		clip: Rect2, mod: Color, s: float, from: Vector2) -> void:
	var k0 := 0
	var k1 := 0
	if rep > 0.0:
		k0 = floori((clip.position.x - x - size.x) / rep) + 1
		k1 = floori((clip.end.x - x) / rep)
	for k in range(k0, k1 + 1):
		var dest := Rect2(x + k * rep, top, size.x, size.y)
		_blit(on, tex, dest, clip, mod, s, from)
		if l.has("lights"):
			for li: Array in l["lights"]:
				var p: Vector2 = dest.position + (Vector2(li[0]) - from) * s
				if clip.has_point(p):
					_light(on, p, li[1], li[2], k)


## A zone layer's spots: world x where a copy is in the middle of the view.
## Every `rep` px through the zone, or (scatter) a seeded random distance
## apart; worked out once.
func _spots(l: Dictionary) -> Array:
	if l.has("_spots"):
		return l["_spots"]
	var z: Vector2 = l["zone"]
	var out: Array = []
	var x := z.x + float(l.get("at", Vector2.ZERO).x)
	if l.has("scatter"):
		var sc: Vector3 = l["scatter"]
		var rng := RandomNumberGenerator.new()
		rng.seed = int(sc.z)
		while x <= z.y:
			out.append(x)
			x += rng.randf_range(sc.x, sc.y)
	else:
		var rep: float = l.get("rep", 0.0)
		while x <= z.y:
			out.append(x)
			if rep <= 0.0:
				break
			x += rep
	l["_spots"] = out
	return out


func _texture(l: Dictionary) -> Texture2D:
	var path: String = l["tex"]
	if l.has("blink"):
		var b: Vector2 = l["blink"]
		var watching := false
		if l.has("watch"):
			var w: Vector2 = l["watch"]
			var mid := _view().position.x + _view().size.x * 0.5
			watching = mid >= w.x and mid <= w.y
		if not watching and fposmod(_t + float(l.get("at", Vector2.ZERO).x) * 0.003, b.x) < b.y:
			path = l["tex2"]
	var key := path + ("~" if l.get("flip", false) else "")
	if not _tex.has(key):
		var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
		if t and l.get("flip", false):
			var img := t.get_image()
			img.flip_x()
			t = ImageTexture.create_from_image(img)
		_tex[key] = t
	return _tex[key]


## dest clipped to clip, the source cut to match.
func _blit(on: CanvasItem, tex: Texture2D, dest: Rect2, clip: Rect2, mod: Color, s: float, from := Vector2.ZERO) -> void:
	var c := dest.intersection(clip)
	if c.size.x <= 0.0 or c.size.y <= 0.0:
		return
	var src := Rect2(from + (c.position - dest.position) / s, c.size / s)
	on.draw_texture_rect_region(tex, c, src, mod)


func _band(on: CanvasItem, r: Rect2, top: Color, bot: Color, clip: Rect2) -> void:
	var c := r.intersection(clip)
	if c.size.y <= 0.0:
		return
	var k0 := (c.position.y - r.position.y) / r.size.y
	var k1 := (c.end.y - r.position.y) / r.size.y
	var a := top.lerp(bot, k0)
	var b := top.lerp(bot, k1)
	on.draw_polygon(PackedVector2Array([c.position, Vector2(c.end.x, c.position.y), c.end, Vector2(c.position.x, c.end.y)]),
		PackedColorArray([a, a, b, b]))


func _light(on: CanvasItem, p: Vector2, c: Color, period: float, k: int) -> void:
	var on_k := 0.5 + 0.5 * sin((_t + k * 0.37) * TAU / period)
	var a := pow(on_k, 3.0)
	on.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), Color(c, 0.18 * a))
	on.draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(c, 0.4 + 0.6 * a))
