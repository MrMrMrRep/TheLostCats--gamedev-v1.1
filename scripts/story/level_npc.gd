@tool
class_name LevelNpc
extends Interactable
## A person in a level you can talk to (E): says `lines` one at a time. Can
## hand over an item once (`gives_item`, Game flag `given_flag`), and can want
## one (`wants_item`: taken from whoever brings it, `thanks_line`, plus
## `reward_coins`; flag `<wants_item>_given`). `counting`: mutters numbers to
## herself while nobody talks to her (Beth and her t-shirts).
## A VanDock (`dock`) speaks for Geordie once the instruments are in.

@export var speaker := "Beth"
@export var tint := Color(1, 1, 1):
	set(value):
		tint = value
		if _sprite:
			_sprite.modulate = value
@export var frames: SpriteFrames = preload("res://resources/sprites/char_blue_frames.tres")
@export var face_left := false
@export_multiline var lines: PackedStringArray = ["Hello!"]
@export var gives_item: ItemData
@export var given_flag: StringName
@export_multiline var given_line := ""      ## said when handing the item over
@export var wants_item: StringName
@export_multiline var thanks_line := ""
@export var reward_coins := 0
@export var counting := false
@export var dock: NodePath

var _sprite: AnimatedSprite2D
var _line := 0
var _count := 312
var _count_t := 0.0


func _ready() -> void:
	area_size = Vector2(40, 40)
	super()
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = frames
	var band_sheet := frames != null and frames.has_animation(&"idle_breathing")   # like Npc
	_sprite.animation = &"idle_breathing" if band_sheet else &"idle"
	_sprite.scale = Vector2.ONE * (Npc.BAND_SCALE if band_sheet else 1.0)
	_sprite.offset = Npc.BAND_OFFSET if band_sheet else Npc.PLACEHOLDER_OFFSET
	_sprite.flip_h = face_left
	_sprite.modulate = tint
	add_child(_sprite)
	if not Engine.is_editor_hint():
		_sprite.play(_sprite.animation)


func interact(member: BandMember, level: Node) -> void:
	if wants_item != &"" and member.inventory.has(wants_item):
		member.inventory.take(wants_item)
		Game.set_flag(StringName(String(wants_item) + "_given"))
		if reward_coins > 0:
			Game.add_coins(reward_coins)
		Audio.sfx(&"coin")
		say(thanks_line, 2.6)
		return
	var d := get_node_or_null(dock)
	if d and d.has_method("talk") and d.talk(member, level, self):
		return
	if gives_item and not Game.get_flag(given_flag):
		if member.inventory.is_full():
			say("Your hands are full, love.", 2.0)
			return
		member.add_item(gives_item)
		Game.set_flag(given_flag)
		say(given_line if given_line != "" else "Here you go.", 2.8)
		return
	if lines.is_empty():
		return
	say(lines[mini(_line, lines.size() - 1)], 2.6)
	_line = (_line + 1) % lines.size()


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or not counting or not visible:
		return
	_count_t += delta
	if _count_t > 1.6 and not _say_label.visible:
		_count_t = 0.0
		_count += 1
		say("...%d, %d..." % [_count, _count + 1], 1.2)
		_count += 1
