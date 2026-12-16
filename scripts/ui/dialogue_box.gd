class_name DialogueBox
extends CanvasLayer
## Bottom-of-screen dialogue with a typewriter effect. play() shows the lines
## one by one: E / Space / A finishes the current line, or goes to the next.
## Await play() to know when the conversation is over.

signal finished

const CHARS_PER_SECOND := 45.0
## A breath after punctuation, in seconds: the typewriter's pacing. A full
## stop lands, a question waits, a comma barely lifts.
const BEAT_AFTER := {
	",": 0.05, ";": 0.07, ":": 0.06, ".": 0.10, "!": 0.14, "?": 0.14, "…": 0.22,
}
const DONE_HOLD := 0.15                     # the arrow waits a moment after the last letter
const ADVANCE_ACTIONS := ["interact", "jump", "action_a"]

var is_open := false

var _lines: Array[String] = []
var _index := 0
var _shown := 0.0
var _pause := 0.0                           # the breath after punctuation
var _hold := 0.0                            # since the line finished
var _opened_frame := -1                     # the E that opened it must not advance it
var _panel: Panel
var _name_label: Label
var _text_label: Label
var _next_label: Label
var _plate: PanelContainer                  # the speaker's name plate
var _next: HBoxContainer                    # "[E] v" when the line is done
var _arrow: _Arrow


func _ready() -> void:
	layer = 50
	# A navy frame: a gold outer line, a teal inner line (UiStyle), the speaker
	# on a gold plate over the top edge, the text in cream, a bouncing arrow
	# and the key when the line is done.
	_panel = Panel.new()
	_panel.position = Vector2(48, 266)
	_panel.size = Vector2(544, 78)
	var style := UiStyle.box(Color(UiStyle.NAVY, 0.95), UiStyle.GOLD, 1, 3)
	style.shadow_size = 2
	style.shadow_offset = Vector2(0, 2)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	ScreenFit.pin(_panel, 0.5)
	var inner := Panel.new()
	inner.position = Vector2(2, 2)
	inner.size = _panel.size - Vector2(4, 4)
	var ist := UiStyle.box(Color(0, 0, 0, 0), Color(UiStyle.EDGE, 0.8), 1, 2)
	ist.shadow_size = 0
	inner.add_theme_stylebox_override("panel", ist)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(inner)
	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.GOLD, UiStyle.NAVY, 1, 2, Vector4(5, 1, 5, 1)))
	_plate.position = Vector2(10, -7)
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_plate)
	_name_label = UiStyle.label(UiStyle.NAVY, false)
	_plate.add_child(_name_label)
	_text_label = _label(Vector2(12, 14), Vector2(520, 52), 9, UiStyle.INK)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_constant_override("line_spacing", 2)
	_next_label = _label(Vector2(0, 0), Vector2(0, 0), 8, UiStyle.DIM)    # kept for the API: the key + arrow below
	_next_label.visible = false
	_next = HBoxContainer.new()
	_next.add_theme_constant_override("separation", 3)
	_next.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_next.add_child(UiStyle.key_cap("E"))
	_arrow = _Arrow.new()
	_next.add_child(_arrow)
	_next.position = Vector2(_panel.size.x - 30, _panel.size.y - 15)
	_panel.add_child(_next)
	_panel.visible = false


func play(speaker: String, lines: Array[String]) -> void:
	_lines = lines
	_index = 0
	_name_label.text = speaker
	_plate.visible = speaker != ""
	_plate.size = Vector2.ZERO
	is_open = true
	_opened_frame = Engine.get_process_frames()
	_panel.visible = true
	_show_line()
	await finished


func _process(delta: float) -> void:
	if not is_open:
		return
	var line := _lines[_index]
	if _shown < line.length():
		if _pause > 0.0:
			_pause = maxf(_pause - delta, 0.0)   # a beat: the letters wait
		else:
			_type(delta, line)
		_next.visible = false
	else:
		_hold += delta
		_next.visible = _hold >= DONE_HOLD
	if _next.visible:
		var bob := roundf(absf(sin(Time.get_ticks_msec() / 160.0)) * 2.0)
		if bob != _arrow.bob:
			_arrow.bob = bob
			_arrow.queue_redraw()
	if _advance_pressed() and Engine.get_process_frames() > _opened_frame + 1:
		if _shown < line.length():
			_shown = line.length()          # finish the line first
			_text_label.visible_characters = -1
		elif _index + 1 < _lines.size():
			_index += 1
			_show_line()
		else:
			_close()


## One frame of typing: reveal the letters, then take the beat after any
## punctuation just revealed.
func _type(delta: float, line: String) -> void:
	var before := int(_shown)
	_shown = minf(_shown + CHARS_PER_SECOND * delta, line.length())
	_text_label.visible_characters = int(_shown)
	for i in range(before, int(_shown)):
		_pause = maxf(_pause, BEAT_AFTER.get(line[i], 0.0))


func _show_line() -> void:
	Audio.sfx(&"talk", 0.15)
	_shown = 0.0
	_pause = 0.0
	_hold = 0.0
	_text_label.text = _lines[_index]
	_text_label.visible_characters = 0


func _close() -> void:
	is_open = false
	_panel.visible = false
	finished.emit()


func _advance_pressed() -> bool:
	for a in ADVANCE_ACTIONS:
		if Input.is_action_just_pressed(a):
			return true
	return false


func _label(pos: Vector2, size_px: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size_px
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	_panel.add_child(l)
	return l


## The "more" arrow: a small cream triangle pointing down, pixel by pixel.
class _Arrow extends Control:
	var bob := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(5, 8)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := UiStyle.INK
		draw_rect(Rect2(0, 1 + bob, 5, 1), c)
		draw_rect(Rect2(1, 2 + bob, 3, 1), c)
		draw_rect(Rect2(2, 3 + bob, 1, 1), c)
