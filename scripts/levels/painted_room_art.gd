@tool
class_name PaintedRoomArt
extends Node2D
## A room's back wall from a painting (The International: SpriteCook paintings
## of the real bar and hotel, cut by tools/spritecook/international.py). Drawn
## at 1 texel = half a world px (as sharp as the band) from the room's
## top-left; the painted floor sits on the level's floor line (y 288).
## The painted lamps glow (`lights`: x, y and reach in world px from the
## room's top-left), flickering a touch like old bulbs, and dust drifts in
## the light from a window (`dust`, a world px rect; empty: none).
## Purely visual.

@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
@export var lights: PackedVector3Array = []
@export var dust := Rect2()
@export var light_color := Color(1.0, 0.8, 0.5, 0.42)

const DUST_MOTES := 40
var _glow: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if Engine.is_editor_hint() or (lights.is_empty() and dust.size == Vector2.ZERO):
		return
	_glow = Node2D.new()                    # additive light over the painting
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.draw.connect(_draw_light)
	add_child(_glow)


func _process(_delta: float) -> void:
	if _glow:
		_glow.queue_redraw()


func _draw_light() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var tex := NightGlow.halo_texture()
	for i in lights.size():
		var l := lights[i]
		var flick := 0.88 + 0.08 * sin(t * 9.0 + i * 3.1) + 0.04 * sin(t * 23.0 + i)
		var r := l.z
		_glow.draw_texture_rect(tex, Rect2(l.x - r, l.y - r, r * 2.0, r * 2.0), false, Color(light_color, light_color.a * flick))
		_glow.draw_texture_rect(tex, Rect2(l.x - r * 0.35, l.y - r * 0.35, r * 0.7, r * 0.7), false, Color(light_color, light_color.a * flick))
	if dust.size != Vector2.ZERO:           # a slanting beam and the dust drifting in it
		var d := dust
		_glow.draw_colored_polygon(PackedVector2Array([d.position, Vector2(d.end.x * 0.6 + d.position.x * 0.4, d.position.y),
			Vector2(d.end.x + 30.0, d.end.y), Vector2(d.position.x + 20.0, d.end.y)]), Color(1.0, 0.95, 0.8, 0.06))
		for k in DUST_MOTES:
			var h1 := NightGlow.spot_hash(k, 1.0)
			var h2 := NightGlow.spot_hash(k, 2.0)
			var f := fposmod(t * (0.02 + h2 * 0.03) + h1, 1.0)
			var x := d.position.x + h2 * d.size.x + f * 30.0 + sin(t * 0.7 + k) * 3.0
			var y := d.position.y + f * d.size.y
			var tw := 0.5 + 0.5 * sin(t * 2.0 + k * 1.7)
			_glow.draw_rect(Rect2(x, y, 0.5, 0.5), Color(1.0, 0.95, 0.8, 0.5 * tw * sin(f * PI)))


func _draw() -> void:
	if texture:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
		draw_texture(texture, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
