@tool
class_name Npc
extends Interactable
## A person on the world map you can talk to (E). Place as many as you like:
## duplicate one in the editor, drag it, and set its name, look and `talk_lines`
## lines in the inspector. Only the one with `tour_quest` on (Geordie) gives
## the story's quests (Story): "where's Geoff?" (chapter A), the gate code
## (chapter B; the loading itself is in the storage level), then the gig
## (chapter C, Café De Kat, `quest_cafe`). He shows "!" when he has a quest
## for you and "?" when you've done it. While the band loads the van he waits
## in the storage yard (hidden here).

const MARKER_COLOR := WorldPalette.O3

@export var speaker := "Geordie"            ## name shown in the dialogue box
@export var tint := Color(0.75, 0.6, 0.45):  ## colour of the placeholder sprite
	set(value):
		tint = value
		if _sprite:
			_sprite.modulate = value
@export var sprite_frames: SpriteFrames = preload("res://resources/sprites/char_blue_frames.tres")
@export var face_left := true:
	set(value):
		face_left = value
		if _sprite:
			_sprite.flip_h = value
@export var tour_quest := false             ## on for Geordie: gives the tour quest (his lines are in npc.gd)
## What they say, one box per line (when `tour_quest` is off).
@export_multiline var talk_lines: PackedStringArray = ["Lovely day for it."]
## Now and then, instead of breathing, one of these plays once (a sheet in the
## band's format, e.g. Geordie's: idle_drinking, idle_smoking, rock_out).
@export var idle_extras: PackedStringArray = []
@export var idle_extra_every := Vector2(5.0, 9.0)   ## seconds between them (min, max)

# A sheet in the band's format (96 px cells, feet at 95, `idle_breathing`) is
# drawn at the band's size; the placeholder sheet (56 px cells, `idle`) as before.
const BAND_SCALE := 0.5
const BAND_OFFSET := Vector2(0, -48)
const PLACEHOLDER_OFFSET := Vector2(0, -28)

var _sprite: AnimatedSprite2D
var away := false                           # Geordie: off driving the van
var _idle_anim := &"idle"
var _extra_in := 0.0


func _ready() -> void:
	area_size = Vector2(36, 36)
	super()
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = sprite_frames
	var band_sheet := sprite_frames != null and sprite_frames.has_animation(&"idle_breathing")
	_idle_anim = &"idle_breathing" if band_sheet else &"idle"
	_sprite.animation = _idle_anim
	_sprite.scale = Vector2.ONE * (BAND_SCALE if band_sheet else 1.0)
	_sprite.offset = BAND_OFFSET if band_sheet else PLACEHOLDER_OFFSET
	_sprite.flip_h = face_left
	_sprite.modulate = tint
	add_child(_sprite)
	if not Engine.is_editor_hint():
		_sprite.play(_idle_anim)
		_sprite.animation_finished.connect(func() -> void: _sprite.play(_idle_anim))
		_extra_in = randf_range(idle_extra_every.x, idle_extra_every.y)
		Game.flag_changed.connect(func(_f: StringName, _v: Variant) -> void:
			_update_presence()
			queue_redraw())
		_update_presence()


## Geordie is in the storage yard with the van while the band loads it.
func _update_presence() -> void:
	visible = not away and not (tour_quest and Game.get_flag(&"storage_gate_open") and not Game.get_flag(&"van_loaded"))


func can_interact(_member: BandMember) -> bool:
	return visible


## The animation playing now (tests, and what a scene wants to know).
func current_animation() -> StringName:
	return _sprite.animation if _sprite else &""


## Play one of `idle_extras` (or `anim`) once, then back to breathing.
func play_extra(anim: StringName = &"") -> bool:
	if _sprite == null or idle_extras.is_empty() and anim == &"":
		return false
	if anim == &"":
		anim = StringName(idle_extras[randi() % idle_extras.size()])
	if not sprite_frames.has_animation(anim):
		return false
	_sprite.play(anim)
	return true


## What they say right now.
func lines() -> Array[String]:
	if not tour_quest:
		var out: Array[String] = []
		out.assign(talk_lines)
		return out
	if Game.get_flag(&"quest_geoff", "") != "done":
		return _geoff_lines()
	match Game.get_flag(&"quest_cafe", ""):
		"":
			return [
				"Morning! Van's loaded, coffee's... somewhere.",
				"First gig of the tour: Café De Kat, back in the centre. Soundcheck's soon!",
				"Take the van, but it only stops at the P signs. The bikes by the studio are handy for short hops.",
			]
		"active":
			if Game.get_flag(&"cafe_finished"):
				return [
					"You played Café De Kat?! The whole street is talking about it.",
					"Tour day 1: done. Get some sleep, legends. Tomorrow we do it all again.",
				]
			return ["Café De Kat is west of here, in the centre past the studio. Go on, go!"]
	return ["Rest up. Big day tomorrow."]


## Chapters A and B (Story): Geoff's gone missing; then the gate code, and
## the van waits to be loaded.
func _geoff_lines() -> Array[String]:
	if Game.get_flag(&"geoff_found"):
		if not Game.in_party(&"geoff"):
			return ["You found Geoff? Then bring him along: we load the van together."]
		if not Game.get_flag(&"gate_code"):
			return [
				"There he is! Flip-flop and all. Morning, Geoff.",
				"Right: the instruments are upstairs in our unit, number 13. One each, down into the van.",
				"Gate code's 4-0-2-5. Mind you, that keypad's been playing up all week...",
				"If it won't take the code, Joep can hack it. Select him and press E at the keypad.",
			]
		if not Game.get_flag(&"storage_gate_open"):
			return ["Keypad being difficult? Joep, work your magic. E at the keypad."]
		return ["Instruments, unit 13, one each, into the van. I'll be in the yard. Go go go!"]
	if Game.get_flag(&"quest_geoff", "") == "searching":
		return ["Still no Geoff? The International: west, on the Warmoesstraat, by the red lights."]
	return [
		"Morning! Anyone seen or heard anything from Geoff?",
		"We gotta get going! Can you guys get Geoff? I talked to him this morning.",
		"He was at the International. He's probably still there: west, on the Warmoesstraat, by the red lights.",
	]


## Called after the conversation: advance the quest.
func talked() -> void:
	if not tour_quest:
		return
	if Game.get_flag(&"quest_geoff", "") != "done":
		if not Game.get_flag(&"geoff_found"):
			Game.set_flag(&"quest_geoff", "searching")
		elif Game.in_party(&"geoff"):     # back with Geoff: the code for the gate
			Game.set_flag(&"gate_code")
		return
	match Game.get_flag(&"quest_cafe", ""):
		"":
			Game.set_flag(&"quest_cafe", "active")
		"active":
			if Game.get_flag(&"cafe_finished"):
				Game.set_flag(&"quest_cafe", "done")


func marker() -> String:
	if not tour_quest:
		return ""
	if Engine.is_editor_hint():
		return "!"
	var g: String = Game.get_flag(&"quest_geoff", "")
	if g != "done":
		if Game.get_flag(&"geoff_found"):
			return "?" if Game.in_party(&"geoff") and not Game.get_flag(&"gate_code") else ""
		return "!" if g == "" else ""
	var q: String = Game.get_flag(&"quest_cafe", "")
	if q == "":
		return "!"
	if q == "active" and Game.get_flag(&"cafe_finished"):
		return "?"
	return ""


func interact(_member: BandMember, map: Node) -> void:
	if map.has_method("talk_to"):
		map.talk_to(self)


func _draw() -> void:
	SoftShadow.ellipse(self, Vector2(0, 1), 15.0)
	var m := marker()
	if m != "" and not (_prompt and _prompt.visible):   # the "[E] talk" pill takes its place
		var bob := roundf(sin(Time.get_ticks_msec() / 250.0) * 1.5) if not Engine.is_editor_hint() else 0.0
		_badge(Vector2(0, -50 + bob), m)


## The quest mark: a little gold plate with a navy "!" or "?", pixel by pixel.
func _badge(at: Vector2, m: String) -> void:
	var o := WorldPalette.T0
	var r := Rect2(at.x - 4, at.y - 11, 9, 11)
	draw_rect(r.grow(1), o)
	draw_rect(r, MARKER_COLOR)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), MARKER_COLOR.lightened(0.35))
	draw_rect(Rect2(at.x - 2, at.y + 1, 5, 1), o)  # a little point under it, at the speaker
	draw_rect(Rect2(at.x - 1, at.y + 2, 3, 1), o)
	draw_rect(Rect2(at.x, at.y + 3, 1, 1), o)
	draw_rect(Rect2(at.x - 1, at.y, 3, 1), MARKER_COLOR)
	draw_rect(Rect2(at.x, at.y + 1, 1, 1), MARKER_COLOR)
	if m == "!":
		draw_rect(Rect2(at.x - 1, at.y - 9, 3, 5), o)
		draw_rect(Rect2(at.x - 1, at.y - 3, 3, 2), o)
	else:                                   # "?"
		draw_rect(Rect2(at.x - 2, at.y - 9, 5, 1), o)
		draw_rect(Rect2(at.x + 2, at.y - 8, 1, 2), o)
		draw_rect(Rect2(at.x, at.y - 6, 2, 1), o)
		draw_rect(Rect2(at.x, at.y - 5, 1, 1), o)
		draw_rect(Rect2(at.x, at.y - 3, 1, 2), o)


func _process(delta: float) -> void:
	super(delta)
	if marker() != "":
		queue_redraw()
	if _sprite and not Engine.is_editor_hint():   # under a street lamp at night: lit by it
		_sprite.modulate = tint * NightGlow.light_at(global_position)
		if not idle_extras.is_empty() and _sprite.animation == _idle_anim:
			_extra_in -= delta
			if _extra_in <= 0.0:
				_extra_in = randf_range(idle_extra_every.x, idle_extra_every.y)
				play_extra()
