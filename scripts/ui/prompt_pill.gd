class_name PromptPill
extends PanelContainer
## What the interact key does here, over a door or a person: a key cap and a
## few words on a small navy pill ("[E] talk"). Lives in the world, so its
## owner scales it to stay one size on screen (Interactable.set_label_scale).
## It bobs a pixel now and then so the eye finds it.

var label: Label                            # the words ("talk"); the key is in the cap
var _cap: PanelContainer
var _key: Label
var _t := 0.0
var _base_y := 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.box(UiStyle.PANEL_BG, UiStyle.GOLD, 1, 2, Vector4(2, 2, 4, 2)))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_cap = UiStyle.key_cap("E")
	_key = _cap.get_node("Key")
	row.add_child(_cap)
	label = UiStyle.label(UiStyle.INK)
	row.add_child(label)


## "E  talk" (key, two spaces, words), "E", or just words.
func set_text(text: String) -> void:
	var parts := UiStyle.split_prompt(text)
	_key.text = parts[0]
	_cap.visible = parts[0] != ""
	label.text = parts[1]
	label.visible = parts[1] != ""
	size = Vector2.ZERO                     # hug the new text


## Where it sits: centred on x, its bottom on `bottom`, at `s` (world px per screen px).
func place(bottom: float, s: float) -> void:
	scale = Vector2(s, s)
	var m := get_combined_minimum_size()
	position.x = roundf(-m.x * s / 2.0)
	_base_y = bottom - m.y * s
	position.y = _base_y


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var up := 1.0 if fmod(_t, 1.6) < 0.18 else 0.0  # a short hop every 1.6 s
	position.y = _base_y - up * scale.y
