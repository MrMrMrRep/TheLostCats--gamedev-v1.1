@tool
class_name ScrapPile
extends Interactable
## A heap of junk in the Static (Chapter D, Basecamp): E and Joep digs (a short
## channel, BasecampConfig.scavenge_time; walking off stops it), and bits fly
## out to him (ResourceDrop): scrap, copper wire, vacuum tubes, per `kind`
## (BasecampConfig.pile_yield; the Scavenger Bench adds to the scrap). A pile
## has `pile_stock` hauls a day and fills up again at dawn.
## Origin = on the road, the middle of it.

const ART := "res://assets/static/camp/pile_%s.png"
const REACH := 36.0                         # px: walk further off and the dig stops

@export var kind: StringName = &"scrap":
	set(value):
		kind = value
		_tex = null
		queue_redraw()

var camp: Basecamp
var stock := 4
var _dig := -1.0                            # s into the dig (-1: not digging)
var _who: BandMember
var _tex: Texture2D
var _shake := 0.0


func _ready() -> void:
	area_size = Vector2(maxf(_texture().get_size().x * 0.8 if _texture() else 30.0, 24.0), 32)
	super()
	if not Engine.is_editor_hint():
		stock = BasecampConfig.current().pile_stock


func _texture() -> Texture2D:
	if _tex == null:
		var p := ART % kind
		_tex = load(p) if ResourceLoader.exists(p) else null
	return _tex


func can_interact(_member: BandMember) -> bool:
	return camp != null and camp.phase != Basecamp.Phase.NONE and stock > 0 and _dig < 0.0


func set_highlighted(on: bool) -> void:
	super(on)
	if on:
		set_prompt_text("E  scavenge (%d left)" % stock)


func interact(member: BandMember, _level: Node) -> void:
	if stock <= 0:
		say("Picked clean. More tomorrow.", 1.6)
		return
	_dig = 0.0
	_who = member
	Audio.sfx(&"lever")


func refill() -> void:
	stock = camp.cfg.pile_stock if camp else BasecampConfig.current().pile_stock
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	_shake = maxf(_shake - delta, 0.0)
	if _dig < 0.0:
		return
	if _who == null or not is_instance_valid(_who) or _who.is_dead \
			or _who.global_position.distance_to(global_position) > REACH:
		_dig = -1.0
		queue_redraw()
		return
	_dig += delta
	_shake = 0.1
	if _dig >= camp.cfg.scavenge_time:
		_dig = -1.0
		_haul()
	queue_redraw()


func _haul() -> void:
	stock -= 1
	var got := {}
	var y: Dictionary = camp.cfg.pile_yield.get(String(kind), {"scrap": 1})
	for k in y:
		var n := int(y[k])
		if String(k) == "scrap":
			n = camp.pile_scrap(n)
		if n > 0:
			got[k] = n
	camp.spill(got, global_position + Vector2(0, -10))
	Audio.sfx(&"break")
	if stock <= 0:
		say("That's all of it.", 1.4)


func _draw() -> void:
	var tex := _texture()
	if tex == null:
		return
	var s := tex.get_size()
	var k := 0.55 + 0.45 * (float(stock) / maxf(BasecampConfig.current().pile_stock, 1.0))
	var size := Vector2(s.x, s.y * k)
	var off := Vector2(randf_range(-1, 1) if _shake > 0.0 else 0.0, 0)
	var col := Color.WHITE if stock > 0 else Color(0.55, 0.55, 0.6)
	draw_texture_rect(tex, Rect2(Vector2(-s.x / 2.0, -size.y + 1.0) + off, size), false, col)
	if _dig >= 0.0 and camp:
		var w := 20.0
		var p := clampf(_dig / camp.cfg.scavenge_time, 0.0, 1.0)
		draw_rect(Rect2(-w / 2.0, -size.y - 6.0, w, 2), StaticPalette.NIGHT)
		draw_rect(Rect2(-w / 2.0, -size.y - 6.0, w * p, 2), StaticPalette.WARM)
