extends Node
## Global game state: active band member, quest flags and coins.
## Registered as the `Game` autoload.

signal member_switched(index: int)
signal flag_changed(flag: StringName, value: Variant)
signal coins_changed(amount: int)
signal view_zoom_changed(zoom: float)     # the player picked a new zoom (the menu label)
signal view_zoom_moved(zoom: float)       # every step of the eased zoom on the way there

const MEMBERS: Array[StringName] = [&"geoff", &"nikki", &"jay", &"joep", &"germ"]   # hotkeys 1-5
const CHARM_DISCOUNT := 0.7                 # Geoff selected: everything costs 30% less
const VIEW_ZOOMS: Array[float] = [0.5, 0.65, 0.8, 1.0, 1.2, 1.4, 1.6]   # the pause menu's zoom (+ / -): 50% .. 160%
const VIEW_ZOOM_TIME := 0.9                 # seconds one + / - step glides (eased in and out, no jump)

var active_member: int = 3                 # Joep leads (MEMBERS index)
var coins: int = 0
var party: Array[StringName] = MEMBERS.duplicate()   # who goes out on the world map (chosen at the base)
var base_level := 1                         # the base (storage) upgrades: 1 = one room with a couch
var view_zoom := 1.0                        # the player's zoom on top of the camera's own (VIEW_ZOOMS): where it's going
var view_zoom_shown := 1.0                  # ...and where the glide is now (what the cameras use)
var _zoom_tween: Tween
var radio_channel := 0                      # the van radio's dial: 0-3 the stations, 4 off (VanRadio)
var time_of_day := -1.0                     # clock hour 0..24 on the world map (-1: not started, uses DayConfig.start_hour)
var _flags: Dictionary = {}
## Level selection (title menu, for testing): level flags the next level starts
## with (Level._ready applies them once, then clears this).
var level_flags: Dictionary = {}


func _ready() -> void:
	preload("res://scripts/ui/ui_font.gd").install()   # the pixel UI font for every Control
	# Browser and phone: scale by any amount so the game fills the whole screen
	# (the width follows the screen, no stretching). Desktop keeps whole-pixel scaling.
	if OS.has_feature("web") or OS.has_feature("mobile"):
		get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL


func switch_member(index: int) -> void:
	index = wrapi(index, 0, MEMBERS.size())
	if index == active_member:
		return
	active_member = index
	member_switched.emit(index)


func set_flag(flag: StringName, value: Variant = true) -> void:
	if _flags.get(flag) == value:
		return
	_flags[flag] = value
	flag_changed.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return _flags.get(flag, default)


## Forget the whole story so far (the title menu's level selection starts
## each level from a known state).
func clear_flags() -> void:
	_flags.clear()


## Zoom in (`step` 1) or out (-1) one step of VIEW_ZOOMS; returns the new zoom.
func zoom_view(step: int) -> float:
	var i := VIEW_ZOOMS.find(view_zoom)
	if i < 0:
		i = 2
	i = clampi(i + step, 0, VIEW_ZOOMS.size() - 1)
	if VIEW_ZOOMS[i] != view_zoom:
		view_zoom = VIEW_ZOOMS[i]
		view_zoom_changed.emit(view_zoom)
		_glide_view_zoom()
	return view_zoom


## One slow, smooth glide to the new zoom (also behind the paused menu). A
## press during a glide carries on from where it is, without stopping first.
func _glide_view_zoom() -> void:
	var gliding := _zoom_tween != null and _zoom_tween.is_running()
	if _zoom_tween:
		_zoom_tween.kill()
	_zoom_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_zoom_tween.tween_method(_show_view_zoom, view_zoom_shown, view_zoom, VIEW_ZOOM_TIME) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if gliding else Tween.EASE_IN_OUT)


func _show_view_zoom(z: float) -> void:
	view_zoom_shown = z
	view_zoom_moved.emit(z)


## Skip to the end of the glide (tests, scene changes).
func settle_view_zoom() -> void:
	if _zoom_tween:
		_zoom_tween.kill()
		_zoom_tween = null
	_show_view_zoom(view_zoom)


func in_party(id: StringName) -> bool:
	return party.has(id)


## Lost (the story): at the start of the tour Geoff is missing. The others
## find him on the top floor of Hotel-Café International (the level
## The International, flag `geoff_found`). Till then he's not on the map, not
## at the base and can't be picked for the party.
func missing(id: StringName) -> bool:
	return id == &"geoff" and not get_flag(&"geoff_found")


func add_coins(amount: int) -> void:
	coins = max(coins + amount, 0)
	coins_changed.emit(coins)


## What `base` coins costs for the member buying (Geoff's charm: better prices).
func price(base: int, buyer: StringName) -> int:
	return ceili(base * CHARM_DISCOUNT) if buyer == &"geoff" else base
