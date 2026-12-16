class_name StaticZone
extends CanvasLayer
## Zone transitions and ambience for the Static overworld map.
##
## The map is one 28,800 px room cut into ten zones by StaticStrip. This node
## watches the band, names the zone when they cross a border, and plays a soft
## wind cue — so the zones read as authored places rather than one long tiled
## road. It stays quiet during the arrival and only names a zone once.

const WIND := &"static_wind"

@export var enabled := true
@export var announce := true
@export var ambience_seconds := 24.0

var _level
var _game
var _label: Label
var _zone := ""
var _shown := 0.0
var _amb := 0.0


func _ready() -> void:
	layer = 5
	_level = get_parent()
	_game = get_node_or_null("/root/Game")
	_label = Label.new()
	_label.position = Vector2(120, 58)
	_label.size = Vector2(400, 14)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 8)
	_label.modulate = Color(StaticPalette.SCAN, 0.85)
	_label.modulate.a = 0.0
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	ScreenFit.pin(_label, 0.5)


func _process(delta: float) -> void:
	if not enabled or not is_instance_valid(_level):
		return
	# The arrival film drives the camera itself; don't talk over it.
	if _game and not _game.get_flag(&"static_map_arrived", false):
		return
	var band = _level.get_node_or_null("Band")
	if not band or not band.active:
		return
	var zone := StaticStrip.zone_at(band.active.global_position.x)
	if zone == "":
		return
	if zone != _zone:
		_zone = zone
		_label.text = zone.to_upper()
		_shown = 2.6
		_amb = ambience_seconds * 0.4
		if announce and Audio:
			Audio.sfx(WIND, 0.08)
	_shown = maxf(_shown - delta, 0.0)
	_label.modulate.a = clampf(_shown / 0.6, 0.0, 1.0) * 0.85
	_amb -= delta
	if _amb <= 0.0:
		_amb = ambience_seconds + randf_range(-4.0, 6.0)
		if Audio:
			Audio.sfx(WIND, 0.18)
