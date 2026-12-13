@tool
class_name ClearFragment
extends Node2D
## A Clear Signal Fragment lying out in the Static (Chapter D): a shard of
## clean signal, glowing green. Walk over it: one more for the Desk (each
## adds BasecampConfig.fragment_shield to the shield's max HP).

const ICON := preload("res://assets/static/camp/icon_fragment.png")
const PICK := 14.0

var camp: Basecamp
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if Engine.is_editor_hint() or camp == null or camp.phase == Basecamp.Phase.NONE:
		return
	var j := camp.joep()
	if j and j.global_position.distance_to(global_position + Vector2(0, -8)) < PICK + 10.0:
		camp.gain(&"fragments", 1)
		camp.say("", "A Clear Signal Fragment. The Desk drinks it up: +%d shield." % int(camp.cfg.fragment_shield))
		SignalBurst.spawn(get_parent(), global_position + Vector2(0, -10), 40.0, StaticPalette.GREEN)
		Audio.sfx(&"fragment")
		queue_free()


func _draw() -> void:
	var y := -12.0 + sin(_t * 2.4) * 2.0
	var k := 0.5 + 0.5 * sin(_t * 4.0)
	draw_circle(Vector2(0, y), 9.0, Color(StaticPalette.GREEN, 0.10 + 0.08 * k))
	draw_circle(Vector2(0, y), 5.0, Color(StaticPalette.GREEN, 0.15 + 0.1 * k))
	var s := ICON.get_size()
	draw_texture_rect(ICON, Rect2(Vector2(-s.x / 2.0, y - s.y / 2.0), s), false)
	draw_rect(Rect2(-3, -1, 6, 1), Color(StaticPalette.GREEN, 0.4))
