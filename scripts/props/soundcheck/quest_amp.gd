class_name QuestAmp
extends Interactable
## One of the sound engineer's three amps (map `A`): Joep or Nikki
## calibrates it with E. Level counter "amps".

@export var amp_index := 1

var calibrated := false


func _ready() -> void:
	area_size = Vector2(28, 36)
	prompt = "E  calibrate"
	super()


func can_interact(_member: BandMember) -> bool:
	return not calibrated


func interact(member: BandMember, level: Node) -> void:
	if not (member.profile.id in [&"joep", &"nikki"]):
		say("Needs an ear. Joep or Nikki?")
		return
	calibrated = true
	Audio.sfx(&"switch")
	if level is Level:
		level.set_flag(&"amps", int(level.flags.get(&"amps", 0)) + 1)
		say("Calibrated (%d/3)" % level.flags[&"amps"])
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-12, -24, 24, 24), Color("2b2b33"))
	draw_rect(Rect2(-10, -22, 20, 14), Color("4a4a52"))
	draw_circle(Vector2(0, -15), 5.0, Color("1a1a20"))
	draw_circle(Vector2(8, -4), 1.5, Color("3ddc97") if calibrated else Color("c84a4a"))
