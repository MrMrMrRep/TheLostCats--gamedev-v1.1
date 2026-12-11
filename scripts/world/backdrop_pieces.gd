@tool
class_name BackdropPieces
extends Node2D
## Single pieces in a WorldParallax layer, each standing at its own world x:
## the city's landmarks over the roofs (a crowned church tower, the station,
## the museum, the old gate tower, a new high-rise), or the smoking factories
## out in the fields by the east motorway. SpriteCook art in
## assets/sprites/world/scenery/ (sources: tools/spritecook/canal_kit_src/
## sky_landmarks.png, factory_a.png, factory_b.png), `texel` world px a texel.
## Hazy by day, dark against the night sky (as CanalBackdrop). The factories'
## chimneys (SMOKE) puff thick smoke that drifts off with the wind.
## Origin: x 0 of the layer, y 0; `base` = the pieces' feet (world y).

const DIR := "res://assets/sprites/world/scenery/"
## Chimney tops (texels from the piece's top-left): where the smoke comes out.
const SMOKE := {
	&"factory_a": [Vector2(186, 52), Vector2(156, 94), Vector2(231, 82), Vector2(334, 131), Vector2(391, 129), Vector2(431, 123)],
	&"factory_b": [Vector2(146, 56), Vector2(174, 47), Vector2(198, 90), Vector2(333, 134)],
}
const SMOKE_DARK := Color(0.29, 0.26, 0.25)  # sooty
const SMOKE_LIGHT := Color(0.52, 0.48, 0.44) # its lit top-left side
const PUFFS := 7                             # per chimney, spread over one rise
const RISE_TIME := 9.0                       # seconds a puff takes to fade out
const NIGHT := Color(0.42, 0.44, 0.56)

@export var pieces: Array[StringName] = []:  ## the art, one per x
	set(value):
		pieces = value
		queue_redraw()
@export var xs: PackedFloat32Array = []:     ## world x of each piece's middle (where it stands as the camera passes)
	set(value):
		xs = value
		queue_redraw()
@export var lifts: PackedFloat32Array = []:  ## per piece, world px it stands higher than `base` (a low one still shows over the roofs)
	set(value):
		lifts = value
		queue_redraw()
@export var base := 230.0:                   ## world y of their feet
	set(value):
		base = value
		queue_redraw()
@export var texel := 1.0:                    ## world px per texel (0.5: as far off again)
	set(value):
		texel = value
		queue_redraw()
@export var day_tint := Color(0.86, 0.92, 0.98)  ## the haze of distance
@export var wind := Vector2(26.0, -34.0)     ## world px a puff drifts over one rise (right and up)

var _tex := {}


func _factor() -> float:
	var p := get_parent()
	return p.factor if p is WorldParallax else 1.0


func _texture(n: StringName) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load(DIR + String(n) + ".png")
	return _tex[n]


func _process(_delta: float) -> void:
	var c := day_tint.lerp(NIGHT, WorldDayCycle.night_now)
	if self_modulate != c:
		self_modulate = c
	if not Engine.is_editor_hint() and _smokes():
		queue_redraw()


func _smokes() -> bool:
	for n in pieces:
		if SMOKE.has(n):
			return true
	return false


func _draw() -> void:
	var f := _factor()
	var t := 0.0 if Engine.is_editor_hint() else Time.get_ticks_msec() / 1000.0
	for i in mini(pieces.size(), xs.size()):
		var n := pieces[i]
		var tex := _texture(n)
		if tex == null:
			continue
		var at := Vector2(roundf(xs[i] * f - tex.get_width() * texel * 0.5), base - tex.get_height() * texel - (lifts[i] if i < lifts.size() else 0.0))
		draw_set_transform(at, 0.0, Vector2(texel, texel))
		draw_texture(tex, Vector2.ZERO)
		for k in SMOKE.get(n, []).size():
			_smoke(SMOKE[n][k], t + i * 3.1 + k * 1.7)
	draw_set_transform(Vector2.ZERO)


## A chimney's plume: puffs that swell, drift off with the wind and thin out.
## Blocky (whole texels), so they sit with the pixel art.
func _smoke(vent: Vector2, t: float) -> void:
	for p in PUFFS:
		var age := fmod(t / RISE_TIME + float(p) / PUFFS, 1.0)
		var r := roundf(2.0 + age * 9.0)
		var wobble := sin(t * 0.7 + p * 2.3) * 2.0 * age
		var c := vent + Vector2(wind.x * age * age + wobble, wind.y * age)
		var a := 0.75 * (1.0 - age) * minf(age * 8.0, 1.0)
		var dark := Color(SMOKE_DARK, a)
		var lit := Color(SMOKE_LIGHT, a * 0.8)
		_blob(c.round(), r, dark)
		_blob((c + Vector2(-r * 0.3, -r * 0.3)).round(), roundf(r * 0.6), lit)


func _blob(c: Vector2, r: float, col: Color) -> void:
	# A pixel disc: one rect per row.
	var ri := int(r)
	for dy in range(-ri, ri + 1):
		var w := floorf(sqrt(r * r - dy * dy))
		draw_rect(Rect2(c.x - w, c.y + dy, w * 2.0 + 1.0, 1.0), col)
