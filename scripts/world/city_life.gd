class_name WorldCityLife
extends Node2D
## The town's life on and in front of the facades (SpriteCook props, PropKit):
## - terraces in front of the cafés, bars and restaurants: parasols, chairs
##   and people at the tables (they take a sip now and then), a heater that
##   glows at night, an olive tree, a menu board,
## - kiosks with papers and magazines, vending machines, flower and fries
##   carts and ad columns on the pavement, more of them in the city centre,
## - poster ads on the walls (AdSpots) and billboards on the flat roofs of the
##   lower houses, lit like lightboxes at night,
## - strings of warm white lights draped from house to house in the city
##   centre and its trendy edges (the Wallen have their red bulbs: RedLightNight).
## Everything stands at the back of the pavement, behind the band and the
## street furniture; it keeps clear of doors and the people you talk to.
## Added by the world map at runtime. Origin: x 0, y = the street line.

const TERRACE_FACADES := ["cafe", "italian", "pizza", "brasserie", "kroeg", "coffee", "ramen", "bakery", "cocktail", "bar"]
const PARASOLS: Array[StringName] = [&"parasol_red", &"parasol_green", &"parasol_red2"]
const PATRONS: Array[StringName] = [&"p_wine", &"p_beer", &"p_coffee", &"p_laugh", &"p_paper", &"p_tourist"]
const SEATS := [0.16, 0.84]                 # across a parasol set: its two chairs
const TERRACE_SHARE := 0.6                  # of the cafés and restaurants
const PATRON_SHARE := 0.75                  # of the chairs
const POSTERS := {Vector2i(33, 51): [&"ad_live", &"ad_casino"], Vector2i(14, 46): [&"ad_hotel"]}
const BILLBOARDS: Array[StringName] = [&"ad_cola", &"ad_friet", &"ad_stroop"]
const AD_SHARE := Vector2(0.35, 0.85)       # of the facades with room for a poster: far out .. at the red light
const BILLBOARD_SHARE := 0.6                # of the low flat roofs
const BILLBOARD_LEGS := 6                   # art px between a roof and its billboard
const LIGHTS_SHARE := Vector2(0.25, 0.55)   # of the gaps between two houses in the centre: its edges .. its middle
const LIGHTS_Y := Vector2(54.0, 66.0)       # world px over the street: the light strings, over the shop signs
const LIGHTS_SAG := 6.0
const BULB_STEP := 3.5
const KEEP_CLEAR := 24.0                    # world px either side of a door or someone you talk to
const PROP_GAP := 4.0                       # world px between two things on the pavement
const STREET := {                           # district -> [prop, share per facade]: pavement things away from the terraces
	&"centre": [[&"kiosk", 0.06], [&"vend_red", 0.07], [&"vend_blue", 0.05], [&"flower_cart", 0.05],
		[&"fries_cart", 0.06], [&"ad_column", 0.05], [&"menu_board", 0.05], [&"olive", 0.04]],
	&"trendy": [[&"kiosk", 0.07], [&"vend_blue", 0.05], [&"flower_cart", 0.06], [&"ad_column", 0.05],
		[&"menu_board2", 0.06], [&"olive2", 0.08]],
	&"canal": [[&"flower_cart", 0.03], [&"ad_column", 0.03], [&"olive", 0.04], [&"kiosk", 0.015]],
	&"hotels": [[&"vend_red", 0.08], [&"ad_column", 0.08], [&"olive2", 0.1], [&"kiosk", 0.05]],
	&"flats": [[&"vend_red", 0.12], [&"vend_blue", 0.1], [&"ad_column", 0.05]],
}
const LIGHTBOX := Color(1.0, 0.92, 0.78)
const VEND_GLOW := {&"vend_red": Color(1.0, 0.5, 0.45), &"vend_blue": Color(0.6, 0.8, 1.0)}
const HEAT := Color(1.0, 0.45, 0.15)

@export var seed_value := 17

var props: Array = []                       # [x (centre, local), name, flip]: on the pavement, front to back by x
var patrons: Array = []                     # [x, name, flip, phase]
var ads: Array = []                         # [top-left (local), name, billboard]
var lights: Array = []                      # [x0, x1, y (up is negative)]
var _glow: Node2D
var _drawn := Vector2.ZERO                  # the x range drawn last (ViewWindow)
var _t := 0.0
var _step := 0.0


func _ready() -> void:
	_glow = Node2D.new()
	_glow.name = "Glow"
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.draw.connect(_draw_glow)
	add_child(_glow, false, Node.INTERNAL_MODE_BACK)
	_setup.call_deferred()


## Where the red light district's middle is (NAN: none).
func _centre() -> float:
	for z in WorldZone.all(self):
		if z.red_light:
			var s := z.span()
			return (s.x + s.y) * 0.5
	return NAN


## Doors, gates and people to talk to: world x to keep clear.
func _clear_spots(root: Node) -> Array[float]:
	var out: Array[float] = []
	var places := root.get_node_or_null("Places")
	if places:
		for n in places.find_children("*", "Node2D", true, false):
			out.append((n as Node2D).global_position.x)
	return out


func _setup() -> void:
	props.clear()
	patrons.clear()
	ads.clear()
	lights.clear()
	var root: Node = get_parent()
	if root == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var centre := _centre()
	var clear := _clear_spots(root)
	var blocks: Array = root.find_children("*", "CityBlock", true, false).filter(func(b): return (b as CityBlock).kit)
	blocks.sort_custom(func(p, q): return p.global_position.x < q.global_position.x)
	var last_end := -INF                    # right edge of the last thing on the pavement
	for b: CityBlock in blocks:
		if CanalRow.OPEN_JOINTS.has(b.district):
			continue
		var row: Array = b.kit_row().duplicate()
		row.sort_custom(func(p, q): return p[1] < q[1])
		for i in row.size():
			var it: Array = row[i]
			var n: StringName = it[0]
			var w := CanalRow.width(n) * 0.5
			var x0 := b.global_position.x + float(it[1]) * 0.5 - global_position.x
			var wx := x0 + global_position.x
			var near := 0.0 if is_nan(centre) else clampf(1.0 - absf(wx + w * 0.5 - centre) / CanalRow.CENTRE_EDGE, 0.0, 1.0)
			var central := CanalRow.CENTRE_DISTRICTS.has(b.district) and near > 0.0
			_add_ads(n, x0, near if central else 0.0, b.district == &"hotels", rng)
			if central and b.district != &"wallen" and i + 1 < row.size() and rng.randf() < lerpf(LIGHTS_SHARE.x, LIGHTS_SHARE.y, near):
				var n2: StringName = row[i + 1][0]
				var x2 := b.global_position.x + float(row[i + 1][1]) * 0.5 - global_position.x
				lights.append([x0 + w * rng.randf_range(0.2, 0.45), x2 + CanalRow.width(n2) * 0.5 * rng.randf_range(0.55, 0.8),
					-rng.randf_range(LIGHTS_Y.x, LIGHTS_Y.y)])
			if String(n).begins_with("door_"):
				continue
			var mid := x0 + w * 0.5
			if _terrace_facade(n) and rng.randf() < TERRACE_SHARE:
				var p: StringName = PARASOLS[rng.randi_range(0, PARASOLS.size() - 1)]
				var pw: float = PropKit.SIZES[p].x * 0.5
				if mid - pw * 0.5 > last_end + PROP_GAP and _free(mid, pw * 0.5, clear):
					props.append([mid, p, false])
					for k in SEATS.size():
						if rng.randf() < PATRON_SHARE:
							patrons.append([mid - pw * 0.5 + pw * SEATS[k], PATRONS[rng.randi_range(0, PATRONS.size() - 1)],
								k == 1, rng.randf() * TAU])
					last_end = mid + pw * 0.5
					var side := mid + pw * 0.5 + 3.0
					var extra: StringName = [&"heater", &"olive", &"menu_board"][rng.randi_range(0, 2)]
					var ew: float = PropKit.SIZES[extra].x * 0.5
					if side + ew <= x0 + w + 4.0 and _free(side + ew * 0.5, ew * 0.5, clear):
						props.append([side + ew * 0.5, extra, false])
						last_end = side + ew
					continue
			var kind := &"trendy" if String(n).begins_with("trd_") else b.district
			if central and near > 0.45:
				kind = &"centre"
			for e: Array in STREET.get(kind, []):
				if rng.randf() >= e[1]:
					continue
				var pn: StringName = e[0]
				var hw: float = PropKit.SIZES[pn].x * 0.25
				var px := x0 + rng.randf_range(hw, maxf(w - hw, hw))
				if px - hw > last_end + PROP_GAP and _free(px, hw, clear):
					props.append([px, pn, rng.randf() < 0.5 and not pn.begins_with("ad_") and not pn.begins_with("vend")])
					last_end = px + hw
				break
	_drawn = Vector2.ZERO
	queue_redraw()


func _terrace_facade(n: StringName) -> bool:
	var s := String(n)
	for k: String in TERRACE_FACADES:
		if s.contains(k):
			return true
	return false


func _free(x: float, half: float, clear: Array[float]) -> bool:
	for c in clear:
		if absf(c - global_position.x - x) < half + KEEP_CLEAR:
			return false
	return true


## A poster on the wall where AdSpots has room, a billboard on a low flat roof.
func _add_ads(n: StringName, x0: float, near: float, hotels: bool, rng: RandomNumberGenerator) -> void:
	var top := -(CanalRow.height(n) + CanalRow.LIFT) * 0.5
	var spots: Array = AdSpots.SPOTS.get(n, [])
	if not spots.is_empty() and rng.randf() < lerpf(AD_SHARE.x, AD_SHARE.y, near):
		var r: Rect2i = spots[0]
		var names: Array = POSTERS[r.size]
		var ad: StringName = names[rng.randi_range(0, names.size() - 1)] if near > 0.3 else names[0]
		if ad != &"ad_hotel" or hotels or near > 0.2:   # a hotel's banner: on the hotels and in the centre
			var size := Vector2(PropKit.SIZES[ad])
			ads.append([Vector2(x0 + (r.position.x + (r.size.x - size.x) * 0.5) * 0.5, top + r.position.y * 0.5), ad, false])
	var w := CanalRow.width(n)
	if CanalRow.height(n) > 310 or w < 58 or rng.randf() >= BILLBOARD_SHARE * (0.4 + near):
		return
	var tops := CanalRow.column_tops(n)
	var roof := tops[0]
	var flat := 0
	for t in tops:
		roof = mini(roof, t)
	for t in tops:
		if t - roof <= 3:
			flat += 1
	if flat < w * 0.6:
		return                              # a gable: no billboard
	var ad: StringName = BILLBOARDS[rng.randi_range(0, BILLBOARDS.size() - 1)]
	var size := Vector2(PropKit.SIZES[ad])
	if size.x > w - 4:
		return
	ads.append([Vector2(x0 + (w - size.x) * 0.25, top + (roof - BILLBOARD_LEGS - size.y) * 0.5), ad, true])


func _process(delta: float) -> void:
	_t += delta
	_step += delta
	var night := WorldDayCycle.night_now
	if ViewWindow.stale(self, _drawn) or _step >= (0.1 if night > 0.01 else 0.25):
		_step = 0.0
		queue_redraw()
		if night > 0.01:
			_glow.queue_redraw()


func _draw() -> void:
	_drawn = ViewWindow.range_for(self)
	var win := _drawn
	for a: Array in ads:
		var p: Vector2 = a[0]
		var tex := PropKit.texture(a[1])
		if not ViewWindow.overlaps(win, p.x, tex.get_width() * 0.5):
			continue
		if a[2]:                            # the billboard's legs
			for f: float in [0.2, 0.8]:
				var lx := p.x + tex.get_width() * 0.5 * f
				draw_rect(Rect2(lx - 0.5, p.y + tex.get_height() * 0.5, 1.0, BILLBOARD_LEGS * 0.5), WorldPalette.T0)
		_tex(tex, p)
	for l: Array in lights:
		if not ViewWindow.overlaps(win, l[0], l[1] - l[0]):
			continue
		var pts := _wire(l)
		for i in pts.size() - 1:
			draw_line(pts[i], pts[i + 1], Color(WorldPalette.T0, 0.8), 0.5)
		for b: Vector2 in _bulbs(l):
			draw_rect(Rect2(b - Vector2(0.5, 0.0), Vector2(1, 1)), WorldPalette.W3)
	for pr: Array in props:
		var tex := PropKit.texture(pr[1])
		var hw := tex.get_width() * 0.25
		if not ViewWindow.overlaps(win, pr[0] - hw, hw * 2.0):
			continue
		_tex(tex, Vector2(pr[0] - hw, -tex.get_height() * 0.5 - 1.0), pr[2])
	for p: Array in patrons:
		if not ViewWindow.overlaps(win, p[0] - 6.0, 12.0):
			continue
		var tex := PropKit.texture(p[1])
		var sip := 1.0 if fposmod(_t * 0.18 + p[3], 1.0) < 0.12 else 0.0   # a sip, a laugh: now and then
		_tex(tex, Vector2(p[0] - tex.get_width() * 0.25, -tex.get_height() * 0.5 - 2.0 - sip * 0.5), p[2])


## A prop texture at world px `pos` (its top-left), at 1 texel = 1 art px.
func _tex(tex: Texture2D, pos: Vector2, flip := false) -> void:
	var w := tex.get_width() * 0.5
	if flip:
		draw_set_transform(Vector2(pos.x + w, pos.y), 0.0, Vector2(-0.5, 0.5))
	else:
		draw_set_transform(pos, 0.0, Vector2(0.5, 0.5))
	draw_texture(tex, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)


## A light string's wire from house to house, sagging.
func _wire(l: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 9:
		var k := i / 8.0
		pts.append(Vector2(lerpf(l[0], l[1], k), l[2] + LIGHTS_SAG * 4.0 * k * (1.0 - k)))
	return pts


func _bulbs(l: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := maxi(int((l[1] - l[0]) / BULB_STEP), 1)
	for i in range(1, n):
		var k := float(i) / n
		out.append(Vector2(lerpf(l[0], l[1], k), l[2] + LIGHTS_SAG * 4.0 * k * (1.0 - k) + 0.5))
	return out


func _draw_glow() -> void:
	var night := WorldDayCycle.night_now
	if night <= 0.01:
		return
	var on := clampf((night - 0.15) * 3.0, 0.0, 1.0)
	var halo := NightGlow.halo_texture()
	var win := _drawn
	for a: Array in ads:                    # lightboxes
		var p: Vector2 = a[0]
		var tex := PropKit.texture(a[1])
		var size := Vector2(tex.get_size()) * 0.5
		if not ViewWindow.overlaps(win, p.x, size.x):
			continue
		_glow.draw_texture_rect(halo, Rect2(p - size * 0.5, size * 2.0), false, Color(LIGHTBOX, 0.22 * on))
		_glow.draw_set_transform(p, 0.0, Vector2(0.5, 0.5))
		_glow.draw_texture(tex, Vector2.ZERO, Color(LIGHTBOX, 0.35 * on))
		_glow.draw_set_transform(Vector2.ZERO)
	var j := 0
	for l: Array in lights:
		if not ViewWindow.overlaps(win, l[0], l[1] - l[0]):
			continue
		for b: Vector2 in _bulbs(l):
			j += 1
			var tw := 0.8 + 0.2 * sin(_t * 2.3 + j * 1.7)
			_glow.draw_rect(Rect2(b - Vector2(0.5, 0.0), Vector2(1, 1)), Color(1.0, 0.88, 0.6, 0.9 * on * tw))
			_glow.draw_texture_rect(halo, Rect2(b - Vector2(3, 2.5), Vector2(6, 6)), false, Color(1.0, 0.75, 0.4, 0.3 * on * tw))
	for pr: Array in props:
		if not ViewWindow.overlaps(win, pr[0] - 30.0, 60.0):
			continue
		var n: StringName = pr[1]
		var size := Vector2(PropKit.SIZES[n]) * 0.5
		var base := Vector2(pr[0], -1.0)
		if VEND_GLOW.has(n):                # a lit machine: its front glows, light on the pavement
			_glow.draw_texture_rect(halo, Rect2(base - Vector2(size.x * 1.2, size.y * 1.5), Vector2(size.x * 2.4, size.y * 2.0)), false, Color(VEND_GLOW[n], 0.35 * on))
			_glow.draw_set_transform(base - Vector2(size.x * 0.5, size.y), 0.0, Vector2(0.5, 0.5))
			_glow.draw_texture(PropKit.texture(n), Vector2.ZERO, Color(VEND_GLOW[n], 0.45 * on))
			_glow.draw_set_transform(Vector2.ZERO)
		elif n.begins_with("heater"):
			var head := base - Vector2(0, size.y - 3.0)
			_glow.draw_texture_rect(halo, Rect2(head - Vector2(8, 6), Vector2(16, 14)), false, Color(HEAT, (0.45 + 0.08 * sin(_t * 3.0 + pr[0])) * on))
		elif n == &"kiosk":
			_glow.draw_texture_rect(halo, Rect2(base - Vector2(size.x * 0.9, size.y * 1.1), Vector2(size.x * 1.8, size.y * 1.3)), false, Color(NightGlow.HALO, 0.3 * on))
		elif n.begins_with("parasol"):         # a little lamp under the parasol
			_glow.draw_texture_rect(halo, Rect2(base - Vector2(size.x * 0.6, size.y * 0.75), Vector2(size.x * 1.2, size.y * 0.9)), false, Color(NightGlow.HALO, 0.25 * on))
