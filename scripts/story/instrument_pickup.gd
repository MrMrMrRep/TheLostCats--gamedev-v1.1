@tool
class_name InstrumentPickup
extends ItemPickup
## A band member's instrument in the storage unit (chapter B): only its owner
## (`item.only_for`) picks it up, one each. Gone once it's in the van.

var _told := 0.0


func _ready() -> void:
	super()
	if not Engine.is_editor_hint() and item and Game.get_flag(StringName("loaded_" + String(item.only_for))):
		collected = true                    # already in the van
		visible = false
		monitoring = false


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or collected or item == null:
		return
	_told = maxf(_told - delta, 0.0)
	for body in get_overlapping_bodies():
		if not (body is BandMember) or body.is_dead or body.profile == null:
			continue
		if body.profile.id != item.only_for:
			if _told <= 0.0 and body.is_active:
				body.show_text("That's %s's" % _owner_name())
				_told = 3.0
			continue
		if body.add_item(item):
			Audio.sfx(&"pickup")
			collected = true
			visible = false
			set_deferred("monitoring", false)
			return


func _owner_name() -> String:
	match item.only_for:
		&"germ": return "The Germ"
		&"joep": return "Joep"
		&"jay": return "Jay"
		&"nikki": return "Nikki"
		&"geoff": return "Geoff"
	return "someone else"


func _draw() -> void:
	if item == null:
		return
	# A flight case on its end: dark shell, metal corners, the owner's colour
	# on the lid, and the instrument's icon floating over it.
	SoftShadow.ellipse(self, Vector2(0, 0.5), 22.0)
	draw_rect(Rect2(-10, -32, 20, 32), WorldPalette.R0)
	draw_rect(Rect2(-9, -31, 18, 30), WorldPalette.T1)
	draw_rect(Rect2(-9, -31, 18, 5), item.color)
	for c: Vector2 in [Vector2(-10, -32), Vector2(7, -32), Vector2(-10, -3), Vector2(7, -3)]:
		draw_rect(Rect2(c, Vector2(3, 3)), WorldPalette.R3)
	draw_rect(Rect2(-3, -17, 6, 2), WorldPalette.R2)
	var bob := sin(Time.get_ticks_msec() / 300.0) * 1.5 if not Engine.is_editor_hint() else 0.0
	draw_set_transform(Vector2(0, -42 + bob), 0.0, Vector2(1.6, 1.6))
	item.draw_icon(self, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO)


func _process(_delta: float) -> void:
	if visible and not Engine.is_editor_hint():
		queue_redraw()
