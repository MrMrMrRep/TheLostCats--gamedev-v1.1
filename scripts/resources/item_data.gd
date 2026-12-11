class_name ItemData
extends Resource
## One kind of item (beer, keycard, rolling papers...). Members carry as many
## as their profile's slots. Placeholder icons are drawn in code from `shape` +
## `color`. Food and drink have `heal` (R eats or drinks it).

enum Shape { BOTTLE, CARD, PAPERS, BOX, STICK, FOOD, FUSE, TOKEN }

@export var id: StringName
@export var display_name := ""
@export_multiline var description := ""     ## shown when used without an effect
@export var shape := Shape.BOX
@export var color := Color.WHITE
@export var consumable := false
@export var heal := 0                       ## HP back when eaten or drunk (beer 1, wine 2, pizza 2)
@export var only_for: StringName            ## member id that can use it ("" = anyone)
@export var lures: StringName               ## member id that follows whoever carries it
@export var weapon := false                 ## selected in the inventory: punches use it
@export var weapon_reach := 36.0            ## px in front of the member a weapon hit reaches
@export var icon: Texture2D                 ## drawn art instead of the shape (also on the floor, at the band's density)

@export_group("Gun")
## A gun (the frequency gun): carried in the holster; R draws / holsters it,
## drawn, the attack button fires it in 8 directions (FreqShot).
@export var gun := false
@export var shot_damage := 1
@export var shot_stun := 0.8                ## s an enemy it hits is stunned
@export var shot_speed := 420.0             ## px/s
@export var shot_range_tiles := 12.0
@export var shot_cooldown := 0.22           ## s between two shots (hold the button: it keeps firing)
@export var grip := Vector2(6, 12)          ## icon px the hand holds
@export var muzzle := Vector2(31, 7)        ## icon px the shot leaves from


## Draw the icon centred on `c`, about 8 px tall.
func draw_icon(ci: CanvasItem, c: Vector2) -> void:
	if icon:
		var sz := icon.get_size()
		var k := minf(10.0 / sz.x, 8.0 / sz.y)
		ci.draw_texture_rect(icon, Rect2(c - sz * k / 2.0, sz * k), false)
		return
	match shape:
		Shape.BOTTLE:
			ci.draw_rect(Rect2(c + Vector2(-1.5, -3), Vector2(3, 6)), color)
			ci.draw_rect(Rect2(c + Vector2(-0.5, -4.5), Vector2(1, 2)), color)
			ci.draw_rect(Rect2(c + Vector2(-1.5, -1), Vector2(3, 1.5)), Color("f0e0b0"))
		Shape.CARD:
			ci.draw_rect(Rect2(c + Vector2(-3, -2), Vector2(6, 4)), color)
			ci.draw_rect(Rect2(c + Vector2(-3, -1), Vector2(6, 1)), Color(0.1, 0.1, 0.1))
		Shape.PAPERS:
			ci.draw_rect(Rect2(c + Vector2(-3, -2), Vector2(6, 4)), color)
			ci.draw_line(c + Vector2(-2, 0), c + Vector2(2, 0), Color(0.6, 0.5, 0.4), 1.0)
		Shape.STICK:
			ci.draw_line(c + Vector2(-3, 3), c + Vector2(3, -3), color, 1.5)
			ci.draw_circle(c + Vector2(3, -3), 1.5, Color(0.25, 0.25, 0.3))
		Shape.FOOD:
			ci.draw_circle(c, 3.0, color)
			ci.draw_circle(c + Vector2(-1, -1), 1.0, color.lightened(0.4))
		Shape.FUSE:
			ci.draw_rect(Rect2(c + Vector2(-1.5, -3.5), Vector2(3, 7)), color)
			ci.draw_rect(Rect2(c + Vector2(-2, -3.5), Vector2(4, 1.5)), Color("c8ccd4"))
			ci.draw_rect(Rect2(c + Vector2(-2, 2), Vector2(4, 1.5)), Color("c8ccd4"))
		Shape.TOKEN:
			ci.draw_circle(c, 3.2, color)
			ci.draw_circle(c, 1.6, Color("fff7df"))
		_:
			ci.draw_rect(Rect2(c + Vector2(-2.5, -2.5), Vector2(5, 5)), color)
