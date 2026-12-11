class_name MemberCard
extends Control
## HUD card for one band member: portrait (head and shoulders from the
## member's own idle frame; the old placeholder if they have no sheet yet),
## key number, HP pips (2-5, the profile's HP), stamina bar
## (only while below max), the item slots (2-5, the profile's slots; the
## selected slot outlined on the active member's card) and name, with a
## purple edge while boosted and the member's colour while armed.
## The active member's card is highlighted, the others are dimmed.
## Tap it (finger or mouse): `tapped`; hold it HOLD seconds: `held` (the HUD
## switches members on a tap and opens the inventory on a hold).

signal tapped
signal held

const HOLD := 0.45

const SIZE := Vector2(52, 32)
const SHEET := preload("res://public/assets/amwoods/character/char_blue.png")
const PORTRAIT_REGION := Rect2(18, 24, 22, 32)   # idle frame 0 body (assets.json body_bounds)
const ITEM_SLOTS := 5                       # the most any member carries (the Germ)
const ACTIVE_COLOR := Color("ffd36b")
const HP_COLOR := Color("e05a4f")
const BOOST_COLOR := Color("c77dff")
const SLOT := 5.0
const SLOT_X := 20.0
const SLOT_Y := 15.0
const PIP_STEP := 5.0

var member: BandMember
var missing_id: StringName = &""            # a MISSING card (no member)
var active := false
var _press := -1.0                          # seconds held, -1: not pressed
var _was_lit := false


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = 0.0
		elif _press >= 0.0:
			_press = -1.0
			tapped.emit()
		accept_event()


func _process(delta: float) -> void:
	if member and (member.is_boosted() or member.armed_left > 0.0 or _was_lit):
		_was_lit = member.is_boosted() or member.armed_left > 0.0
		queue_redraw()
	if _press < 0.0:
		return
	_press += delta
	if _press >= HOLD:
		_press = -1.0
		held.emit()


func bind(m: BandMember, index: int) -> void:
	member = m
	var portrait := TextureRect.new()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var own := portrait_texture(m.profile)
	if own:
		portrait.texture = own
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.position = Vector2(2, 1)
		portrait.size = Vector2(16, 20)
	else:
		var atlas := AtlasTexture.new()
		atlas.atlas = SHEET
		atlas.region = PORTRAIT_REGION
		portrait.texture = atlas
		portrait.position = Vector2(2, 2)
		portrait.modulate = m.profile.tint
	add_child(portrait)
	add_child(_label(str(index + 1), Vector2(46, 0), Vector2(6, 8)))
	var name_label := _label(m.profile.display_name, Vector2(0, 22), Vector2(SIZE.x, 10))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(name_label)
	var bar := StaminaBar.new()
	bar.bar_size = Vector2(20, 2)
	bar.position = Vector2(20, 11)
	add_child(bar)
	bar.bind(m.stamina)
	m.health.health_changed.connect(func(_hp: int, _max: int) -> void: queue_redraw())
	m.inventory.changed.connect(queue_redraw)
	queue_redraw()


## A member who isn't in the band yet (Geoff wandered off): dim, "MISSING".
func bind_missing(id: StringName, index: int) -> void:
	missing_id = id
	add_child(_label(str(index + 1), Vector2(46, 0), Vector2(6, 8)))
	var l := _label("MISSING", Vector2(0, 8), Vector2(SIZE.x, 10))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", Color("ff5c8a"))
	add_child(l)
	var name_label := _label(String(id).capitalize(), Vector2(0, 22), Vector2(SIZE.x, 10))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(name_label)
	modulate = Color(1, 1, 1, 0.45)
	queue_redraw()


## Head and shoulders cropped from the first idle frame of the profile's sheet.
static func portrait_texture(profile: MovementProfile) -> Texture2D:
	if profile == null or profile.sprite_frames == null:
		return null
	var frames := profile.sprite_frames
	for anim in [&"idle_breathing", &"idle_fists", &"idle"]:
		if frames.has_animation(anim) and frames.get_frame_count(anim) > 0:
			var tex := frames.get_frame_texture(anim, 0)
			var img := tex.get_image()
			if img == null:
				return null
			var used := img.get_used_rect()
			var h := int(used.size.y * 0.62)                # head to belt
			var w := mini(used.size.x, int(h * 0.8))
			var x := used.position.x + (used.size.x - w) / 2
			var crop := img.get_region(Rect2i(x, used.position.y, w, h))
			return ImageTexture.create_from_image(crop)
	return null


func set_active(value: bool) -> void:
	active = value
	if missing_id != &"":
		return
	modulate = Color.WHITE if active else Color(1, 1, 1, 0.6)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.08, 0.06, 0.1, 0.75))
	draw_rect(Rect2(Vector2.ZERO, SIZE), ACTIVE_COLOR if active else Color(1, 1, 1, 0.25), false, 1.0)
	if member == null:
		return
	if member.is_boosted():
		draw_rect(Rect2(Vector2(1, 1), SIZE - Vector2(2, 2)), BOOST_COLOR, false, 1.0)
	if member.armed_left > 0.0:
		draw_rect(Rect2(Vector2(0, SIZE.y - 2), Vector2(SIZE.x * member.armed_left / LevelTuning.get_default().arm_duration, 2)), member.profile.tint)
	for i in member.health.max_hp:
		var filled := i < member.health.hp
		draw_rect(Rect2(20 + i * PIP_STEP, 3, 3, 4), HP_COLOR if filled else Color(1, 1, 1, 0.15))
	for i in mini(member.inventory.size, ITEM_SLOTS):
		var r := Rect2(SLOT_X + i * (SLOT + 1), SLOT_Y, SLOT, SLOT)
		draw_rect(r, Color(0, 0, 0, 0.35))
		var item := member.inventory.slots[i]
		if item:
			item.draw_icon(self, r.get_center())
		var picked := active and i == member.inventory.selected
		draw_rect(r, ACTIVE_COLOR if picked else Color(1, 1, 1, 0.3), false, 1.0)


func _label(text: String, pos: Vector2, size_px: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size_px
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
