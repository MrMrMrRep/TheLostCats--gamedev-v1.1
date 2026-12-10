class_name UiStyle
extends RefCounted
## One look for the game's UI, in the world palette: navy panels with a thin
## teal edge and a soft drop shadow (the HUD), the dialogue frame (gold, with a
## name plate), key caps ("E" as a little key) and speech bubbles (cream, navy
## ink, a tail pointing at whoever speaks). Pixel-crisp: whole-px borders,
## 2 px corners.

const NAVY := WorldPalette.T0
const INK := WorldPalette.W5                ## text on navy
const DIM := WorldPalette.T6                ## secondary text on navy
const GOLD := WorldPalette.O2
const EDGE := WorldPalette.T2
const PAPER := WorldPalette.W4              ## bubbles and key caps
const PAPER_EDGE := WorldPalette.W2
const PANEL_BG := Color(0.114, 0.157, 0.220, 0.82)   ## T0, see-through
const SHADOW := Color(0.114, 0.157, 0.220, 0.45)


## A flat box: `bg`, a `border` px edge, 2 px corners, a 1 px drop shadow.
static func box(bg: Color, border: Color, border_w := 1, radius := 2, margins := Vector4(5, 2, 5, 3)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 2                    # a pixel corner, not a smooth arc
	sb.anti_aliasing = false
	sb.shadow_color = SHADOW
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(1, 1)
	sb.content_margin_left = margins.x
	sb.content_margin_top = margins.y
	sb.content_margin_right = margins.z
	sb.content_margin_bottom = margins.w
	return sb


## The HUD's panels.
static func panel() -> StyleBoxFlat:
	return box(PANEL_BG, EDGE)


## A key: cream cap, navy letter, a deeper bottom edge so it reads as pressed-in.
static func key_cap(key: String) -> PanelContainer:
	var cap := PanelContainer.new()
	var sb := box(PAPER, PAPER_EDGE, 1, 1, Vector4(2, 0, 2, 0))
	sb.border_width_bottom = 2
	sb.shadow_size = 0
	cap.add_theme_stylebox_override("panel", sb)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(NAVY, false)
	l.text = key
	l.name = "Key"
	cap.add_child(l)
	return cap


## A label in the UI font (size 8 = 1x); `shadow` false: no drop shadow (on paper).
static func label(color: Color, shadow := true) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 8)
	if not shadow:
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## "E  talk" -> ["E", "talk"]; "E" -> ["E", ""]; text without a key -> ["", text].
static func split_prompt(text: String) -> PackedStringArray:
	var t := text.strip_edges()
	var i := t.find("  ")
	if i > 0 and i <= 5:
		return PackedStringArray([t.substr(0, i), t.substr(i).strip_edges()])
	if t.length() <= 5 and not t.contains(" "):
		return PackedStringArray([t, ""])
	return PackedStringArray(["", t])
