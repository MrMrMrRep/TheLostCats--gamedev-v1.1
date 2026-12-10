class_name CanalRow
## Flat canal-house terraces from the SpriteCook kit (CanalKit): picks
## facades to fill a stretch exactly, then draws them at 1 texel = 1 art px
## (scale 0.5, never stretched) with their lit windows at night.
## A row is an Array of [name, art x, joint]: the facade's left edge and, when
## the next facade doesn't quite meet it, the width of the dark party-wall
## joint after it (negative: the next one stands a few px over its edge).
## The houses stand shoulder to shoulder: no steegjes between them.

## Facades for an ordinary terrace (door houses are only placed on purpose).
const POOL: Array[StringName] = [
	&"res_blue", &"res_cream", &"res_brown", &"res_red",
	&"res_blue2", &"res_cream2", &"res_ochre", &"res_wine",
	&"shop_orange", &"shop_cream", &"shop_brown", &"shop_red",
	&"merchant", &"spout_green", &"bakery",
]
## Facades per district (CityBlock.district): which houses a row is made of.
const POOLS := {
	&"canal": POOL,
	&"oldtown": [&"ot_cheese", &"ot_cafe", &"ot_bike", &"ot_antique", &"ot_cheese2", &"ot_cafe2", &"ot_bike2", &"ot_curio",
		&"ot_res_a", &"ot_res_b", &"ot_res_c", &"ot_res_d"],
	&"wallen": [&"wal_kroeg", &"wal_neon_a", &"wal_coffee", &"wal_neon_b", &"wal_kroeg2", &"wal_coffee2", &"wal_neon_c", &"wal_neon_d",
		&"ot_res_a", &"ot_res_d"],
	&"flats": [&"flat_shop", &"flat_cafe", &"flat_laund", &"flat_shop2", &"flat_cafe2", &"flat_laund2"],
	&"hotels": [&"hot_boutique", &"hot_hostel", &"hot_cafe", &"res_cream", &"res_blue2", &"shop_cream"],
	&"park": [&"park_fence", &"park_gate", &"park_pond"],
	&"industry": [&"ind_workshop", &"ind_shed", &"ind_office", &"ind_warehouse"],
}
## Districts whose pieces stand apart (sheds on their yards, the park's
## trees): the gaps between them are open, wider and show the back layers.
## [between two pieces, at either end] in art px; elsewhere JOINT, END_JOINT.
const OPEN_JOINTS := {
	&"park": Vector2i(6, 6),
	&"industry": Vector2i(56, 40),
}
const JOINT := 3                            # art px of dark party wall allowed between two facades
const END_JOINT := 2                        # and at either end of a stretch
const OVERLAP := 4                          # art px a facade may stand over its neighbour's edge (the rows close up)
const STRETCH := 16                         # a short stretch whole houses can't fill: up to this per seam, either way
const TRIES := 600
const NEON_RED := Color(1.0, 0.04, 0.1, 0.6)     # deep red: over the lit glass it still reads red, not pink
const NEON_HALO := Color(1.0, 0.06, 0.16, 0.4)
const NEON_TUBE := Color(1.0, 0.3, 0.42, 0.95)   # the red tube light over a red window
const RED_FLOOR := Vector2i(145, 200)       # art px from the top: the first floor (the rooms above the bars)
const RED_SHARE := 0.75                     # ... of which this share has red curtains in the red light district
const LIFT := 16                            # art px: the facades stand at the back of the pavement, the band walks on it

static var _tex := {}


static func texture(name: StringName) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(CanalKit.DIR + String(name) + ".png")
	return _tex[name]


static func width(name: StringName) -> int:
	return CanalKit.SIZES[name].x


static func height(name: StringName) -> int:
	return CanalKit.SIZES[name].y


## Facades filling exactly `length` art px from art x `x0`, shoulder to
## shoulder: what whole facades leave over goes into thin party-wall joints
## (JOINT px at most, between two houses or at the ends), and when they're a
## touch too wide a facade stands up to OVERLAP px over its neighbour's edge.
## No steegjes: a stretch that no row fits that closely (a short one between
## two landmarks) spreads the difference over its seams, up to STRETCH px
## each (a wider party wall, or a house a little in front of the next). `avoid_left` / `avoid_right`: the gables of the neighbours
## outside the stretch. OPEN_JOINTS districts get wider open gaps (and never
## overlap). Returns [] only when the stretch is empty.
static func fill(x0: int, length: int, rng: RandomNumberGenerator, avoid_left := -1, avoid_right := -1, district := &"canal") -> Array:
	var pool: Array = POOLS.get(district, POOL)
	var joints: Vector2i = OPEN_JOINTS.get(district, Vector2i(JOINT, END_JOINT))
	var overlap := 0 if OPEN_JOINTS.has(district) else OVERLAP
	if length <= 0:
		return []
	var best: Array = []
	var best_score := 1 << 30
	var near: Array = []                    # the closest miss, if nothing fits (a very short stretch)
	var near_score := 1 << 30
	for t in TRIES:
		var seq: Array[StringName] = []
		var total := 0
		var last := avoid_left
		while total < length - 110:
			var n := _pick(rng, last, -1, pool)
			seq.append(n)
			total += width(n)
			last = CanalKit.GABLES[n]
		var longer := seq.duplicate()
		longer.append(_pick(rng, last, avoid_right, pool))
		for opt: Array in [seq, longer]:
			if opt.is_empty():
				continue
			var sum := 0
			for n: StringName in opt:
				sum += width(n)
			var seams: int = opt.size() - 1
			var diff := length - sum
			if diff > joints.x * seams + joints.y * 2 or diff < -overlap * seams:
				var miss := int(ceil(absf(diff) / float(maxi(seams, 1))))
				if miss < near_score and (seams > 0 or diff >= 0):
					near_score = miss
					near = _place(x0, length, opt, maxi(joints.x, STRETCH), STRETCH if overlap > 0 else 0)
				continue
			var score := diff if diff >= 0 else 4 - diff   # flush or thin joints first, then a slight overlap
			score += 3 * _repeats(opt)              # and as varied a row as the pool allows
			if score < best_score:
				best_score = score
				best = _place(x0, length, opt, joints.x, overlap)
		if best_score <= 2:
			break
	return best if not best.is_empty() else near


## How often a facade comes back within a few doors of itself.
static func _repeats(seq: Array) -> int:
	var n := 0
	for i in seq.size():
		for j in range(i + 1, mini(i + 4, seq.size())):
			if seq[i] == seq[j]:
				n += 1
	return n


static func _pick(rng: RandomNumberGenerator, not_gable: int, not_gable2: int, pool: Array = POOL) -> StringName:
	for i in 20:
		var n: StringName = pool[rng.randi_range(0, pool.size() - 1)]
		if n == &"merchant" and rng.randf() < 0.8:
			continue                        # a double-wide house now and then, not every few doors
		var g: int = CanalKit.GABLES[n]
		if g != not_gable and g != not_gable2:
			return n
	return pool[0]


## Lay out `seq` and spread what's left over the joints: first between the
## houses (up to `joint_max` each, or up to `overlap` each when they're too
## wide), then at the two ends.
static func _place(x0: int, length: int, seq: Array, joint_max := JOINT, overlap := OVERLAP) -> Array:
	var total := 0
	for n: StringName in seq:
		total += width(n)
	var rest := length - total
	var seams := seq.size() - 1
	var per := []
	for i in seams:
		var share := 0
		if rest > 0:
			share = mini(int(ceil(float(rest) / float(seams - i))), joint_max)
		elif rest < 0:
			share = -mini(int(ceil(float(-rest) / float(seams - i))), overlap)
		per.append(share)
		rest -= share
	var lead := maxi(rest, 0) / 2           # what's left: the two end joints
	var out := []
	var x := x0 + lead
	for i in seq.size():
		var joint: int = per[i] if i < seams else 0
		out.append([seq[i], x, joint])
		x += width(seq[i]) + joint
	return out


## Width of a row item (a facade), art px.
static func item_width(it: Array) -> int:
	return width(it[0])


## Draw a row (art px, origin on the street line). Call between
## draw_set_transform(…, Vector2(0.5, 0.5)) and its reset.
static func draw(ci: CanvasItem, row: Array) -> void:
	for it: Array in row:
		var n: StringName = it[0]
		var x: int = it[1]
		var joint: int = it[2]
		ci.draw_texture(texture(n), Vector2(x, -height(n) - LIFT))
		if joint > 0 and not _stands_apart(n):   # a dark sliver of party wall where two facades don't touch
			var nh := mini(height(n), 240)
			ci.draw_rect(Rect2(x + width(n), -nh + 30 - LIFT, joint, nh - 30), WorldPalette.T0)


## A shed or a stretch of park: no party wall to its neighbour (OPEN_JOINTS).
static func _stands_apart(n: StringName) -> bool:
	for d: StringName in OPEN_JOINTS:
		if POOLS[d].has(n):
			return true
	return false


## Its windows into a NightGlow (world px, relative to the row's origin). In
## the red light district (`red_light`) most first-floor windows of the
## houses without red windows of their own get red curtains too.
static func add_glow(glow: NightGlow, row: Array, at := Vector2.ZERO, red_light := false) -> void:
	if glow == null:
		return
	for it: Array in row:
		var n: StringName = it[0]
		var x: int = it[1]
		var top := -height(n) - LIFT
		var own_neon: Array = CanalKit.NEON.get(n, [])
		for r: Rect2i in CanalKit.WINDOWS.get(n, []):
			var rr := Rect2(at + Vector2(x + r.position.x, top + r.position.y) * 0.5, Vector2(r.size) * 0.5)
			if red_light and own_neon.is_empty() and r.position.y >= RED_FLOOR.x and r.position.y < RED_FLOOR.y \
					and NightGlow.spot_hash(rr.position.x + 3.1, rr.position.y) < RED_SHARE:
				_red_window(glow, rr.grow(-0.5), at.y)
			else:
				glow.add_window(rr.grow(-0.5), NightGlow.window_threshold(rr.position.x, rr.position.y, false))
		for r: Rect2i in own_neon:          # red light district: the red windows come on first, with a halo
			_red_window(glow, Rect2(at + Vector2(x + r.position.x, top + r.position.y) * 0.5, Vector2(r.size) * 0.5), at.y)


## A red window: the curtains glowing red, the tube light along its top, the
## red halo, and its light on the wet pavement below (`street_y`).
static func _red_window(glow: NightGlow, rr: Rect2, street_y: float) -> void:
	glow.add_window(rr, 0.02, NEON_RED)
	glow.add_window(Rect2(rr.position.x - 0.5, rr.position.y - 1.0, rr.size.x + 1.0, 0.5), 0.02, NEON_TUBE)
	glow.add_halo(rr.get_center(), maxf(rr.size.x, rr.size.y) * 1.6, 0.02, NEON_HALO)
	if street_y - rr.end.y < 40.0:          # a ground-floor window: a red sheen on the pavement
		glow.add_halo(Vector2(rr.get_center().x, street_y - 1.0), rr.size.x * 1.5, 0.02, Color(NEON_HALO, 0.3), 0.22)
