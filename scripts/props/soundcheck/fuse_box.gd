class_name FuseBox
extends Interactable
## The Hub's fuse box: E with the `item_id` (the main fuse) in your pockets
## puts it in and sets `sets_flag` (fuse_installed).

@export var item_id: StringName = &"fuse"
@export var sets_flag: StringName = &"fuse_installed"

var installed := false


func _ready() -> void:
	area_size = Vector2(28, 40)
	prompt = "E  fuse box"
	super()


func interact(member: BandMember, level: Node) -> void:
	if installed:
		say("Humming nicely.")
		return
	var i := member.inventory.index_of(item_id)
	if i < 0:
		say("The main fuse is missing. Loading bay?")
		return
	member.inventory.remove_at(i)
	installed = true
	Audio.sfx(&"switch")
	say("Fuse in. Now the breaker.")
	if level is Level:
		level.set_flag(sets_flag)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-10, -34, 20, 26), Color("4a5060"))
	draw_rect(Rect2(-10, -34, 20, 26), Color("1e2230"), false, 1.0)
	draw_rect(Rect2(-3, -28, 6, 12), Color("d9a441") if installed else Color(0.1, 0.1, 0.12))
