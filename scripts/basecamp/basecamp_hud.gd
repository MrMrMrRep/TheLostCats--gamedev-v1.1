class_name BasecampHud
extends CanvasLayer
## Chapter D's camp HUD (Basecamp): top middle the day and the time left (or
## the goal before the camp is found) with the shield's bar under it; top
## right what's in the stash (scrap, wire, tubes, fragments); a banner for
## DAY / DUSK / NIGHT; the story's lines as subtitles at the bottom.

const ICON := "res://assets/static/camp/icon_%s.png"   # scrap, wire, tubes, fragment
const BAR := Vector2(150, 5)
const SUB_TIME := 3.2

var camp: Basecamp
var _phase: Label
var _goal: Label
var _bar: Control
var _counts := {}
var _banner: Label
var _banner_sub: Label
var _banner_t := 0.0
var _sub: Label
var _sub_t := 0.0


func _ready() -> void:
	layer = 6
	_phase = _label(Vector2(220, 4), Vector2(200, 12), 8, HORIZONTAL_ALIGNMENT_CENTER, StaticPalette.PAPER)
	ScreenFit.pin(_phase, 0.5)
	_bar = Control.new()
	_bar.position = Vector2(320 - BAR.x / 2.0, 18)
	_bar.size = BAR + Vector2(0, 8)
	_bar.draw.connect(_draw_bar)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)
	ScreenFit.pin(_bar, 0.5)
	_goal = _label(Vector2(170, 38), Vector2(300, 12), 8, HORIZONTAL_ALIGNMENT_CENTER, Color(StaticPalette.SCAN, 0.9))
	ScreenFit.pin(_goal, 0.5)
	var x := 640.0 - 4.0
	for k in [&"fragments", &"tubes", &"wire", &"scrap"]:
		var n := _label(Vector2(x - 24, 5), Vector2(24, 12), 8, HORIZONTAL_ALIGNMENT_LEFT, StaticPalette.PAPER)
		ScreenFit.pin(n, 1.0)
		_counts[k] = n
		var path := ICON % String(k).trim_suffix("s") if k == &"fragments" else ICON % k
		var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
		if tex:
			var icon := TextureRect.new()
			icon.texture = tex
			icon.position = Vector2(x - 24 - tex.get_size().x - 2, 4)
			icon.size = tex.get_size()
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(icon)
			ScreenFit.pin(icon, 1.0)
		x -= 46.0
	_banner = _label(Vector2(120, 120), Vector2(400, 24), 16, HORIZONTAL_ALIGNMENT_CENTER, StaticPalette.HOT)
	_banner_sub = _label(Vector2(120, 146), Vector2(400, 12), 8, HORIZONTAL_ALIGNMENT_CENTER, StaticPalette.SCAN)
	ScreenFit.pin(_banner, 0.5)
	ScreenFit.pin(_banner_sub, 0.5)
	_sub = _label(Vector2(80, 300), Vector2(480, 30), 8, HORIZONTAL_ALIGNMENT_CENTER, StaticPalette.HOT)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ScreenFit.pin(_sub, 0.5)
	_banner.modulate.a = 0.0
	_banner_sub.modulate.a = 0.0
	_sub.modulate.a = 0.0
	if camp:
		camp.said.connect(_on_said)
		camp.banner.connect(_on_banner)


func _label(pos: Vector2, size: Vector2, font: int, align: HorizontalAlignment, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", StaticPalette.VOID)
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _on_said(who: String, text: String) -> void:
	_sub.text = ("%s: %s" % [who, text]) if who != "" else text
	_sub.add_theme_color_override("font_color", StaticPalette.HOT if who != "" else StaticPalette.GREEN)
	_sub_t = SUB_TIME + text.length() * 0.03


func _on_banner(text: String, sub: String) -> void:
	_banner.text = text
	_banner_sub.text = sub
	_banner_t = 3.0


func _process(delta: float) -> void:
	if camp == null:
		return
	_banner_t = maxf(_banner_t - delta, 0.0)
	_banner.modulate.a = clampf(_banner_t / 0.6, 0.0, 1.0)
	_banner_sub.modulate.a = _banner.modulate.a
	_sub_t = maxf(_sub_t - delta, 0.0)
	_sub.modulate.a = clampf(_sub_t / 0.5, 0.0, 1.0)
	var found := camp.phase != Basecamp.Phase.NONE
	_bar.visible = found
	for k in _counts:
		_counts[k].visible = found
		_counts[k].text = str(camp.res.get(k, 0))
	for c in get_children():
		if c is TextureRect:
			c.visible = found
	if not found:
		_phase.text = "THE STATIC"
		_goal.text = "Find shelter: follow the road east"
		return
	var left := maxi(int(ceil(camp.phase_left)), 0)
	_phase.text = "%s %d   %d:%02d" % [Basecamp.PHASE_NAMES[camp.phase], camp.day, left / 60, left % 60]
	_goal.text = _goal_text()
	_bar.queue_redraw()


func _goal_text() -> String:
	if camp.phase == Basecamp.Phase.NIGHT:
		return "Shield down: guard the Desk!" if not camp.shield_up() else "%d raiders out there" % camp.raiders.size()
	if camp.desk_tier() == 0:
		return "Goal: stabilise the Satellite Desk (40 scrap)"
	if not Game.get_flag(Basecamp.SALLY_FREED):
		return "Someone is calling on the radio, far to the east"
	if not camp.sally_on_air():
		return "Build a Signal Cot for Static Sally"
	return ""


func _draw_bar() -> void:
	var k := clampf(camp.shield_hp / maxf(camp.shield_max(), 1.0), 0.0, 1.0)
	_bar.draw_rect(Rect2(Vector2.ZERO, BAR), StaticPalette.NIGHT)
	var c := StaticPalette.MAGENTA if not camp.shield_up() else StaticPalette.CYAN
	_bar.draw_rect(Rect2(Vector2.ZERO, Vector2(BAR.x * k, BAR.y)), c)
	_bar.draw_rect(Rect2(Vector2.ZERO, BAR), Color(StaticPalette.SCAN, 0.6), false, 1.0)
	var t := "SHIELD %d/%d" % [int(camp.shield_hp), int(camp.shield_max())]
	if not camp.shield_up():
		t = "SHIELD DOWN"
	_bar.draw_string(ThemeDB.fallback_font, Vector2(0, BAR.y + 8), t, HORIZONTAL_ALIGNMENT_CENTER, BAR.x, 8, StaticPalette.PAPER)
