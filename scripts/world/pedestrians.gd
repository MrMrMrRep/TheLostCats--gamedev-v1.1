@tool
class_name WorldPedestrians
extends Node2D
## People walking along the street, at band scale (an adult is ~27 world px,
## like Joep; kids ~19). Adults are the SpriteCook passers-by (PeopleKit:
## eleven walk cycles, no two the same in a row); kids and the odd dog are
## drawn here. Kept around the
## camera only. Two sides of the street, for depth:
##   BACK   the pavement by the facades: behind the band, 0.94 size, a touch hazy
##   FRONT  the quay side: in front of the band (they walk past/through us);
##          kept few (PeopleConfig.front_share) so the band stays readable
## How busy each district is comes from the Zone nodes (WorldZone, "people
## per screen"); speeds etc. from resources/config/people_config.tres. Never in
## the countryside. Origin = street line.

enum Side { BACK, FRONT }

const SIDE_Y := {Side.BACK: 1.0, Side.FRONT: 5.0}   # both on the pavement (the band walks between, at 3)
const SKIN := [WorldPalette.W3, WorldPalette.B4, WorldPalette.B3, WorldPalette.W1, WorldPalette.W0]
const HAIR := [WorldPalette.T0, WorldPalette.W0, WorldPalette.W2, WorldPalette.B1, WorldPalette.G4, WorldPalette.T0]
const SHIRTS := [WorldPalette.B2, WorldPalette.T1, WorldPalette.W5, WorldPalette.G0, WorldPalette.O2, WorldPalette.P0, WorldPalette.W0, WorldPalette.B3, WorldPalette.R2]
const PANTS := [WorldPalette.T0, WorldPalette.W0, WorldPalette.P0, WorldPalette.T0, WorldPalette.R2]
## Kids' own things (drawn in code): 0 none, 1 a cap, 2 a beanie, 3 a bow, 4 a bucket hat.
const HAT_SHARE := 0.55
const HAT_COLS := [WorldPalette.B2, WorldPalette.O2, WorldPalette.T3, WorldPalette.G2, WorldPalette.P0, WorldPalette.W5]
const SCARF_SHARE := 0.35
const SCARF_COLS := [WorldPalette.O1, WorldPalette.B2, WorldPalette.T3, WorldPalette.G2, WorldPalette.P0]
const TOY_SHARE := 0.3                       ## of the kids: 1 a balloon, 2 an ice cream
## In the rain a share of the people carry an umbrella (drawn over them).
const UMBRELLA_SHARE := 0.7
const UMBRELLA_COLS := [WorldPalette.B2, WorldPalette.T3, WorldPalette.O1, WorldPalette.G2, WorldPalette.P0, WorldPalette.W5]

@export var side := Side.BACK
var busy: Array[Vector3] = []               # (x0, x1, people per screen width), from the zones
var red_light: Array[Vector2] = []          # world x ranges of the red light district: at night its own people (RedLightNight)

const STRIDE := 3.2                         # world px walked per walk frame (8 frames = two steps)
const STAND_FRAME := 2                      # the walk frame with the feet together: standing still

var _people: Array = []                     # dictionaries: x, dir, speed, look, phase, kid, extra, sprite
var _rng := RandomNumberGenerator.new()
var _last_sprite := ""


func _ready() -> void:
	_rng.seed = 21 + side
	busy.clear()
	red_light.clear()
	for z in WorldZone.all(self):
		var r := z.span()
		busy.append(Vector3(r.x, r.y, z.people_per_screen))
		if z.red_light:
			red_light.append(r)


func density_at(x: float) -> float:
	for b in busy:
		if x >= b.x and x <= b.y:
			var cfg := PeopleConfig.current()
			var d := b.z * cfg.busy_scale * (cfg.front_share if side == Side.FRONT else 1.0)
			for r in red_light:             # after dark the night people stand here; only a few tourists walk through
				if x >= r.x and x <= r.y and WorldDayCycle.night_now > RedLightNight.NIGHT_FROM:
					d *= 0.25
			return d
	return 0.0


func _view() -> Vector2:
	var cam := get_viewport().get_camera_2d() if is_inside_tree() else null
	if cam == null:
		return Vector2(0, 640)
	var half := ScreenFit.width(self) / 2.0 / cam.zoom.x + 60.0
	var cx := cam.get_screen_center_position().x
	return Vector2(cx - half, cx + half)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var view := _view()
	var span := view.y - view.x
	var cfg := PeopleConfig.current()
	for p in _people:
		p.x += p.dir * p.speed * delta
		p.phase += p.speed * delta
		if p.pause > 0.0:                    # window shopping
			p.pause -= delta
			p.x -= p.dir * p.speed * delta
			p.phase -= p.speed * delta
		elif _rng.randf() < delta * cfg.stop_chance:
			p.pause = _rng.randf_range(cfg.stop_length.x, cfg.stop_length.y)
	_people = _people.filter(func(p: Dictionary) -> bool:
		return p.x > view.x - span * 0.5 and p.x < view.y + span * 0.5 and density_at(p.x) > 0.0)
	var want := int(round(span / 640.0 * density_at((view.x + view.y) / 2.0)))
	if _people.size() < want:
		_spawn(view)
	queue_redraw()


func _spawn(view: Vector2) -> void:
	var dir := 1.0 if _rng.randf() < 0.5 else -1.0
	var x := view.x - 20.0 if dir > 0.0 else view.y + 20.0
	if _people.is_empty() or _rng.randf() < 0.3:
		x = _rng.randf_range(view.x, view.y)
	if density_at(x) <= 0.0:
		return
	var cfg := PeopleConfig.current()
	var kid := _rng.randf() < cfg.kids
	var dog := 0
	if not kid and _rng.randf() < cfg.dogs:   # a dog on the lead (now and then two)
		dog = _rng.randi_range(1, 3)
	_people.append({
		"x": x, "dir": dir, "speed": _rng.randf_range(cfg.walk_speed.x, cfg.walk_speed.y) * (cfg.kid_speed if kid else 1.0),
		"phase": _rng.randf() * 10.0, "pause": 0.0, "kid": kid, "dog": dog,
		"skin": SKIN[_rng.randi_range(0, SKIN.size() - 1)], "hair": HAIR[_rng.randi_range(0, HAIR.size() - 1)],
		"shirt": SHIRTS[_rng.randi_range(0, SHIRTS.size() - 1)], "pants": PANTS[_rng.randi_range(0, PANTS.size() - 1)],
		"extra": _rng.randi_range(0, 5), "sprite": "" if kid else _pick_sprite(),
		# kids: their own look, so no two read alike (all drawn in _person)
		"kid_scale": _rng.randf_range(0.85, 1.12) if kid else 1.0,
		"hair_len": _rng.randi_range(0, 3),
		"hat": _rng.randi_range(0, 4) if kid and _rng.randf() < HAT_SHARE else 0,
		"hat_col": HAT_COLS[_rng.randi_range(0, HAT_COLS.size() - 1)],
		"scarf": _rng.randi_range(0, SCARF_COLS.size() - 1) if kid and _rng.randf() < SCARF_SHARE else -1,
		"toy": _rng.randi_range(1, 2) if kid and _rng.randf() < TOY_SHARE else 0,
		"skip": kid and _rng.randf() < 0.22,
		"umbrella": _rng.randf() < UMBRELLA_SHARE,
		"umb_col": _rng.randi_range(0, UMBRELLA_COLS.size() - 1),
	})


## A walk cycle, never the same as the one before (eight looks, so a crowd
## doesn't read as twins).
func _pick_sprite() -> String:
	var names: Array = PeopleKit.WALKERS.keys()
	var n: String = names[_rng.randi_range(0, names.size() - 1)]
	if n == _last_sprite:
		n = names[(names.find(n) + 1 + _rng.randi_range(0, names.size() - 2)) % names.size()]
	_last_sprite = n
	return n


func _draw() -> void:
	var back := side == Side.BACK
	var y: float = SIDE_Y[side]
	var s := (0.94 if back else 1.0) * 0.5
	for p in _people:
		var k: float = 0.7 * float(p.kid_scale) if p.kid else 1.0
		var hop := -absf(sin(p.phase * 0.35)) * 3.0 if p.skip and p.pause <= 0.0 else 0.0
		var lit := NightGlow.light_at(global_position + Vector2(p.x, y))
		SoftShadow.ellipse(self, Vector2(p.x, y + 0.5), 14.0 * k)
		if p.sprite != "":
			var fx := roundf(p.x * 2.0) * 0.5         # on the art px grid: the sprite's pixels don't swim
			draw_set_transform(Vector2(fx, y), 0.0, Vector2(p.dir * 0.5, 0.5))
			_walker(p, back, lit)
		else:
			draw_set_transform(Vector2(p.x, y + hop), 0.0, Vector2(p.dir * s * k, s * k))
			_person(p, back, lit)
	draw_set_transform(Vector2.ZERO)


## A PeopleKit walk cycle in art px, facing right, feet on y 0. The far
## pavement is a touch hazy; at night the street lamps light them (`lit`).
func _walker(p: Dictionary, back: bool, lit: Color) -> void:
	var w: Array = PeopleKit.WALKERS[p.sprite]
	var tex: Texture2D = w[0]
	var size: Vector2 = Vector2(w[1])
	var f := STAND_FRAME if p.pause > 0.0 else int(p.phase / STRIDE) % PeopleKit.FRAMES
	var tint := lit
	if back:
		tint = Color(lit.r * 0.93 + 0.03, lit.g * 0.93 + 0.035, lit.b * 0.93 + 0.05)   # ~12% towards the haze
	draw_texture_rect_region(tex, Rect2(Vector2(-roundf(size.x / 2.0), -size.y), size),
		Rect2(Vector2(f * size.x, 0.0), size), tint)
	if int(p.dog) > 0:                      # a dog on the lead (or two)
		_dog(p, lit, back)
	if _in_rain(p):
		_umbrella(p, -size.y - 7.0, back, lit)


## The dog beside its walker, in art px, facing right: it trots while they
## walk and sits while they stop at a window. `p.dog` picks its coat and size
## (1 white, 2 black big, 3 brown, 4 ginger); 2 means two dogs.
func _dog(p: Dictionary, lit: Color, back: bool) -> void:
	var haze := 0.12 if back else 0.0
	var o := PixelArt.OUTLINE * lit
	var coat: Color = [WorldPalette.W5, WorldPalette.T0, WorldPalette.W1, WorldPalette.O1][(int(p.dog) - 1) % 4]
	coat = coat.lerp(WorldPalette.HAZE, haze) * lit
	var big := int(p.dog) % 2 == 0
	var sitting: bool = p.pause > 0.0
	var trot := 1.0 if not sitting and (int(p.phase / STRIDE) % 4) < 2 else 0.0
	var wag := 0.0 if sitting else float(int(p.phase / STRIDE) % 2)
	for n in (2 if int(p.dog) == 2 else 1):  # two dogs now and then
		var dx := 20.0 + n * (18.0 if big else 14.0)
		var bh := 8.0 if big else 6.0       # body height
		var bl := 16.0 if big else 12.0     # body length
		var head := Vector2(dx + bl - 2.0, -bh - (5.0 if big else 4.0))
		draw_line(Vector2(6, -24 - n * 3), head + Vector2(2, 2), o, 1.0)   # the lead, hand to collar
		draw_rect(Rect2(dx - 1, -bh, bl + 2, bh + 1), o)                    # body, outlined
		draw_rect(Rect2(dx, -bh + 1, bl, bh - 1), coat)
		draw_rect(Rect2(dx, -bh + 1, bl, 1), coat.lightened(0.15))          # lit back
		if sitting:                                                        # on its haunches, tail wagging
			draw_rect(Rect2(dx + bl - 4.0, -bh - 5.0, 7, 7), o)
			draw_rect(Rect2(dx + bl - 3.0, -bh - 4.0, 5, 5), coat)
			draw_rect(Rect2(dx + bl + 2.0, -bh - 2.0, 2, 2), o)            # nose
			draw_rect(Rect2(dx - 3.0, -2.0 + wag, 3, 2), coat)              # tail
		else:
			draw_rect(Rect2(head.x - 1, head.y - 1, 9, 8), o)               # head
			draw_rect(Rect2(head.x, head.y, 7, 6), coat)
			draw_rect(Rect2(head.x + 6, head.y + 2, 2, 2), o)               # nose
			draw_rect(Rect2(head.x + 1, head.y - 2, 2, 2), coat)            # ears
			draw_rect(Rect2(dx - 4.0, -bh - 1.0 + wag, 4, 2), coat)         # tail up
			draw_rect(Rect2(dx + trot, -4, 2, 4), o)                        # legs
			draw_rect(Rect2(dx + bl - 3.0 - trot, -4, 2, 4), o)


## A walking person in art px, ~54 tall, facing right, feet on y 0.
## `lit`: the street lamps' light on them (NightGlow.light_at), white by day.
func _person(p: Dictionary, back: bool, lit := Color.WHITE) -> void:
	var haze := 0.12 if back else 0.0
	var o := PixelArt.OUTLINE * lit
	var skin: Color = (p.skin as Color).lerp(WorldPalette.HAZE, haze) * lit
	var shirt: Color = (p.shirt as Color).lerp(WorldPalette.HAZE, haze) * lit
	var pants: Color = (p.pants as Color).lerp(WorldPalette.HAZE, haze) * lit
	var hair: Color = (p.hair as Color).lerp(WorldPalette.HAZE, haze) * lit
	var walking: bool = p.pause <= 0.0
	var swing := sin(p.phase * 0.35) * 7.0 if walking else 0.0
	# legs (far leg darker), shoes
	draw_line(Vector2(0, -24), Vector2(-swing, -2), pants.darkened(0.25), 6.0)
	draw_line(Vector2(0, -24), Vector2(swing, -2), pants, 6.0)
	draw_rect(Rect2(-swing - 3, -3, 8, 3), o)
	draw_rect(Rect2(swing - 3, -3, 8, 3), o)
	# far arm, torso, near arm
	draw_line(Vector2(0, -42), Vector2(swing * 0.7, -26), shirt.darkened(0.25), 4.0)
	draw_rect(Rect2(-7, -45, 14, 23), o)
	draw_rect(Rect2(-6, -44, 12, 21), shirt)
	draw_rect(Rect2(-6, -44, 3, 21), shirt.lightened(0.15))
	draw_line(Vector2(0, -42), Vector2(-swing * 0.7, -26), shirt, 4.0)
	draw_rect(Rect2(-swing * 0.7 - 2, -27, 4, 4), skin)
	# head and hair (four styles: short, long, a bun, a ponytail)
	draw_rect(Rect2(-6, -56, 12, 12), o)
	draw_rect(Rect2(-5, -55, 10, 10), skin)
	draw_rect(Rect2(2, -52, 2, 2), o)                     # eye
	draw_rect(Rect2(-6, -57, 12, 4), hair)
	var hl := int(p.hair_len)
	draw_rect(Rect2(-6, -55, 3, 12 if hl == 1 else 4), hair)
	if hl == 2:                                          # a bun
		draw_rect(Rect2(-10, -59, 5, 5), o)
		draw_rect(Rect2(-9, -58, 3, 3), hair)
	elif hl == 3:                                        # a ponytail, swinging as they walk
		draw_rect(Rect2(-10, -53 + roundf(sin(p.phase * 0.35) * 1.5), 3, 8), hair)
	_hat(p, o, haze, lit)
	if int(p.scarf) >= 0:                                 # a scarf at the neck, its tail behind
		var sc: Color = (SCARF_COLS[int(p.scarf)] as Color).lerp(WorldPalette.HAZE, haze) * lit
		draw_rect(Rect2(-6, -46, 12, 3), sc)
		draw_rect(Rect2(-8, -46, 3, 9), sc.darkened(0.15))
	# one small story each
	match int(p.extra):
		0:                                  # shopping bag
			draw_rect(Rect2(-swing * 0.7 - 4, -24, 9, 10), WorldPalette.W4.lerp(WorldPalette.HAZE, haze))
		1:                                  # backpack
			draw_rect(Rect2(-11, -44, 6, 14), WorldPalette.P0.lerp(WorldPalette.HAZE, haze))
		2:                                  # phone in hand, looking down
			draw_rect(Rect2(6, -36, 3, 5), o)
		3:                                  # a dog on a lead
			var dx := 22.0
			draw_line(Vector2(-swing * 0.7, -26), Vector2(dx, -10), o, 1.0)
			draw_rect(Rect2(dx - 2, -12, 14, 7), WorldPalette.W1)
			draw_rect(Rect2(dx + 10, -16, 6, 6), WorldPalette.W1)
			draw_rect(Rect2(dx, -5, 2, 5), o); draw_rect(Rect2(dx + 9, -5, 2, 5), o)
		_:
			pass
	_toy(p, o, haze, lit, swing)
	if _in_rain(p):
		_umbrella(p, -63.0, back, lit)


## A kid's hat over the hair: 1 a cap (brim forward), 2 a beanie, 3 a bow,
## 4 a bucket hat; 0 is none.
func _hat(p: Dictionary, o: Color, haze: float, lit: Color) -> void:
	var c: Color = (p.hat_col as Color).lerp(WorldPalette.HAZE, haze) * lit
	match int(p.hat):
		1:
			draw_rect(Rect2(-6, -60, 12, 4), o)
			draw_rect(Rect2(-5, -59, 10, 2), c)
			draw_rect(Rect2(5, -58, 5, 2), o)
			draw_rect(Rect2(5, -58, 4, 1), c.darkened(0.2))
		2:
			draw_rect(Rect2(-6, -61, 12, 5), o)
			draw_rect(Rect2(-5, -60, 10, 3), c)
			draw_rect(Rect2(-5, -57, 10, 2), c.darkened(0.15))
		3:
			draw_rect(Rect2(-3, -60, 7, 3), o)
			draw_rect(Rect2(-2, -59, 2, 1), c)
			draw_rect(Rect2(1, -59, 2, 1), c)
		4:
			draw_rect(Rect2(-8, -59, 16, 2), o)
			draw_rect(Rect2(-7, -59, 14, 1), c)
			draw_rect(Rect2(-5, -62, 10, 3), o)
			draw_rect(Rect2(-4, -61, 8, 2), c)


## A kid's toy: 1 a balloon bobbing on its string, 2 an ice cream in the near
## hand; 0 is none.
func _toy(p: Dictionary, o: Color, haze: float, lit: Color, swing: float) -> void:
	var hx := -swing * 0.7 - 2.0             # the near hand
	match int(p.toy):
		1:
			var by := -66.0 + sin(p.phase * 0.5) * 2.0
			draw_line(Vector2(hx, -27), Vector2(hx, by + 5.0), o, 1.0)
			var c: Color = (WorldPalette.B2 as Color).lerp(WorldPalette.HAZE, haze) * lit
			WorldPalette.disc(self, hx, by, 5, o)
			WorldPalette.disc(self, hx, by, 4, c)
			draw_rect(Rect2(hx - 2, by - 3, 2, 2), c.lightened(0.25))
		2:
			var cone: Color = (WorldPalette.W2 as Color).lerp(WorldPalette.HAZE, haze) * lit
			draw_rect(Rect2(hx - 1, -28, 4, 2), cone)
			draw_rect(Rect2(hx, -26, 2, 4), cone)
			var scoop: Color = (WorldPalette.B4 as Color).lerp(WorldPalette.HAZE, haze) * lit
			WorldPalette.disc(self, hx + 1, -30, 3, o)
			WorldPalette.disc(self, hx + 1, -30, 2, scoop)


## Whether this person's umbrella is out: they carry one and it rains now.
func _in_rain(p: Dictionary) -> bool:
	return p.umbrella and WorldWeather.rain_now > 0.25


## Their umbrella's colour, in the palette (tests read this too).
func umbrella_colour(p: Dictionary) -> Color:
	return UMBRELLA_COLS[int(p.umb_col)]


## An umbrella over a walker in the rain (art px, facing right): a domed
## canopy, its ribs, the shaft down to the near hand and a drip off the rim.
## `top`: the canopy's centre row.
func _umbrella(p: Dictionary, top: float, back: bool, lit: Color) -> void:
	var haze := 0.12 if back else 0.0
	var o := PixelArt.OUTLINE * lit
	var c: Color = umbrella_colour(p).lerp(WorldPalette.HAZE, haze) * lit
	var hand := Vector2(1, -26)
	draw_line(hand, Vector2(1, top + 2.0), o, 1.0)
	for row in 3:                          # the dome, widest at the rim
		var half: float = [5.0, 10.0, 13.0][row]
		var ry := top - 4.0 + row * 2.0
		draw_rect(Rect2(-half - 1.0, ry, half * 2.0 + 2.0, 2.0), o)
		draw_rect(Rect2(-half, ry, half * 2.0, 1.0), c if row < 2 else c.darkened(0.12))
	draw_rect(Rect2(-14.0, top, 28.0, 1.0), o)                  # the rim
	draw_rect(Rect2(-6.0, top, 1.0, 2.0), o)                    # ribs
	draw_rect(Rect2(6.0, top, 1.0, 2.0), o)
	draw_rect(Rect2(-15.0, top + 1.0, 1.0, 3.0), Color(WorldPalette.T5, 0.8))   # a drip
