@tool
class_name Interactable
extends Area2D
## Something the active member can use with the interact key (E): doors, NPCs.
## The Level (or WorldMap) shows the prompt on the nearest one and calls interact():
## a PromptPill ("[E] talk"). say() shows a short line in a SpeechBubble above it.
## Both stay one size on screen at any camera zoom.

@export var prompt := "E"
@export var area_size := Vector2(24, 40):
	set(value):
		area_size = value
		_update_shape()

var _shape: CollisionShape2D
var _prompt: PromptPill
var _bubble: SpeechBubble
var _prompt_label: Label                    # the pill's words (the key sits in its cap)
var _say_label: Label                       # the bubble's text; visible while it shows
var said := ""                              # the last say() line, as given (the bubble wraps it)
var _say_timer: SceneTreeTimer
var _scale := 0.5
var _prompt_text := "\u0000"


func _ready() -> void:
	collision_layer = 1 << 5                # interactable
	collision_mask = 1 << 2                 # player
	monitorable = false
	_shape = CollisionShape2D.new()
	_shape.shape = RectangleShape2D.new()
	add_child(_shape)
	_update_shape()
	_prompt = PromptPill.new()
	_prompt.visible = false
	_prompt.z_index = 10
	add_child(_prompt)
	_prompt_label = _prompt.label
	_bubble = SpeechBubble.new()
	_bubble.visible = false
	_bubble.z_index = 11
	add_child(_bubble)
	_say_label = _bubble.label
	_say_label.visible = false
	set_prompt_text(prompt)
	add_to_group(&"interactable")


func can_interact(_member: BandMember) -> bool:
	return true


func interact(_member: BandMember, _level: Node) -> void:
	pass


func set_highlighted(on: bool) -> void:
	_prompt.visible = on
	if not on:
		set_prompt_text(prompt)
	_place()


## "E  talk": the key, two spaces, what it does (UiStyle.split_prompt).
func set_prompt_text(text: String) -> void:
	if text == _prompt_text:                # the map sets it every frame
		return
	_prompt_text = text
	_prompt.set_text(text)
	_place()


## Prompt and bubble keep the same on-screen size at any camera zoom.
func set_label_scale(s: float) -> void:
	_scale = s
	_place()


func _place() -> void:
	var top := -area_size.y - 3.0
	_prompt.place(top, _scale)
	# the bubble sits over the prompt when both show
	var up := (_prompt.get_combined_minimum_size().y + 2.0) * _scale if _prompt.visible else 0.0
	_bubble.place(top - up, _scale)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or not (_prompt.visible or _bubble.visible):
		return
	var cam := get_viewport().get_camera_2d()
	var s := 1.0 / cam.zoom.x if cam else 0.5
	if not is_equal_approx(_scale, s):
		set_label_scale(s)


func say(text: String, seconds := 1.6) -> void:
	said = text
	_bubble.set_text(text)
	_bubble.visible = true
	_say_label.visible = true
	_place()
	_say_timer = get_tree().create_timer(seconds)
	var timer := _say_timer
	await timer.timeout
	if _say_timer == timer:
		_bubble.visible = false
		_say_label.visible = false
		_place()


func _update_shape() -> void:
	if _shape:
		(_shape.shape as RectangleShape2D).size = area_size
		_shape.position = Vector2(0, -area_size.y / 2.0)
