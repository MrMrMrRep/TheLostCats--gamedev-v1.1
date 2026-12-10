class_name SpeechBubble
extends PanelContainer
## A short line said out loud (Interactable.say): navy ink on a cream bubble
## with a tail pointing down at the speaker. Lives in the world; its owner
## scales it to stay one size on screen.

const WRAP := 26                            # letters a row: longer lines wrap

var label: Label


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PAPER, UiStyle.NAVY, 1, 2, Vector4(4, 2, 4, 3)))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label = UiStyle.label(UiStyle.NAVY, false)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)


func set_text(text: String) -> void:
	label.text = wrap_words(text, WRAP)
	size = Vector2.ZERO
	queue_redraw()


## Breaks a line between words so no row is longer than `cols` letters.
static func wrap_words(text: String, cols: int) -> String:
	var rows: PackedStringArray = []
	var row := ""
	for w in text.split(" ", false):
		if row != "" and row.length() + 1 + w.length() > cols:
			rows.append(row)
			row = w
		else:
			row = w if row == "" else row + " " + w
	if row != "":
		rows.append(row)
	return "\n".join(rows)


## Centred on x, the tail's tip on `bottom`, at `s` (world px per screen px).
func place(bottom: float, s: float) -> void:
	scale = Vector2(s, s)
	var m := get_combined_minimum_size()
	size = m
	position = Vector2(roundf(-m.x * s / 2.0), bottom - (m.y + 4.0) * s)


## The tail: a little stepped triangle under the middle, joined to the border.
func _draw() -> void:
	var cx := floorf(size.x / 2.0)
	var h := size.y
	var bg := UiStyle.PAPER
	var o := UiStyle.NAVY
	draw_rect(Rect2(cx - 3, h - 1, 7, 1), bg)
	for i in 4:
		var y := h + i
		var half := 3 - i
		draw_rect(Rect2(cx - half, y, 1, 1), o)
		draw_rect(Rect2(cx + half, y, 1, 1), o)
		if half > 1:
			draw_rect(Rect2(cx - half + 1, y, half * 2 - 1, 1), bg)
		elif half == 1:
			draw_rect(Rect2(cx, y, 1, 1), bg)
	draw_rect(Rect2(cx, h + 3, 1, 1), o)
