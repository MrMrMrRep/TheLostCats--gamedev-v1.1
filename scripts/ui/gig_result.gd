class_name GigResult
extends CanvasLayer
## After the soundcheck at Café De Kat: Finished if you only played the gig,
## Completed if you also did every side quest (the level's flags: QUESTS).
## Enter (or the button) goes back to the world map.

signal finished

## The soundcheck's side quests (level flags set by the Hub's NPCs).
const QUESTS: Array[StringName] = [&"quest_driver", &"quest_engineer", &"quest_stagehand", &"vip", &"tour_shirt"]

var flags := {}                               # the level's flags when the band left


static func present(host: Node) -> void:
	var layer := GigResult.new()
	var f = host.get("flags")
	layer.flags = f if f is Dictionary else {}
	host.add_child(layer)
	await layer.finished


## title / quests / blurb for the level flags `f`. Pure, so the headless test can read it.
static func verdict(f: Dictionary) -> Dictionary:
	var done := 0
	for q in QUESTS:
		if f.get(q, false):
			done += 1
	var all := done >= QUESTS.size()
	return {
		"title": "COMPLETED" if all else "FINISHED",
		"npcs": "%d/%d" % [done, QUESTS.size()],
		"blurb": "Every favour done: the whole venue's singing along." if all else "The gig's played. Some of the crew still need a hand.",
	}


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.07, 0.12, 0.88)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var frame := Control.new()
	frame.size = ScreenFit.BASE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(frame)
	ScreenFit.pin(frame, 0.5)
	var v := verdict(flags)
	var title := _label(v.title, Vector2(0, 78), 28, Color("f2bc58"))
	title.size.x = 640
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(title)
	var sub := _label("Café De Kat", Vector2(0, 118), 16, Color("fff7df"))
	sub.size.x = 640
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(sub)
	var npcs := _label("Side quests  " + v.npcs, Vector2(0, 156), 14, Color("b0dcc9"))
	npcs.size.x = 640
	npcs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(npcs)
	var blurb := _label(v.blurb, Vector2(40, 190), 12, Color("fff7df"))
	blurb.size = Vector2(560, 24)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.add_child(blurb)
	var menu := MenuList.new()
	menu.position = Vector2(170, 240)
	menu.size = Vector2(300, 28)
	menu.font_size = 14
	frame.add_child(menu)
	menu.set_options(["Back to the map"])
	menu.chosen.connect(func(_i: int) -> void:
		finished.emit()
		queue_free())


func _label(text: String, pos: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("1d2838"))
	l.add_theme_constant_override("outline_size", 4)
	return l
