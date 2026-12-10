extends Node2D
## The title screen: sky, the band lined up, the name, and a small menu
## (start the tour on the world map, go to the base, quit).
## The five of them hang about, each on their own: breathing, a drink, a
## smoke, picked at random. At INSTRUMENT_AT seconds (the song's drop) they
## all pick up their instruments at the same moment and play.
## (Picking who leads is off for now: the tour starts with Joep.)

const MAP := "res://scenes/world/world_map.tscn"
const BASE := "res://scenes/levels/base.tscn"
const PROFILES := ["nikki", "joep", "geoff", "germ", "jay"]   # left to right
const INSTRUMENT_AT := 36.0                 # seconds: everyone starts playing together
const HOLD := Vector2(3.0, 7.0)             # seconds a looping idle (breathing, a smoke) lasts
const STEP := 108.0
const FEET_Y := 250.0
const CENTER_X := 320.0
const NAME_COLOR := Color("ffd36b")
const INK := Color("1d2838")
## Commit time of this build (day/month and 24h), so a browser load can be checked.
## The deploy workflow (.github/workflows/web.yml) writes it before exporting.
const BUILT := "dev"

var _menu: MenuList
var _sprites: Array[AnimatedSprite2D] = []
var _names: PackedStringArray = []
var _left: Array[float] = []                # per cat: seconds left in a looping idle (INF: until it ends)
var _t := 0.0
var playing := false                        # the band plays (from INSTRUMENT_AT)


func _ready() -> void:
	Audio.music(&"drums_motif")              # the band's own song (also on Kat FM in the van)
	add_child(WorldSky.new())
	var cam := Camera2D.new()                    # keeps the scene centred on wide screens
	cam.position = ScreenFit.BASE / 2.0
	add_child(cam)
	_backdrop()
	_line_up()
	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(_text("THE LOST CATS", Vector2(0, 30), 32, Color("f2bc58")))
	ui.add_child(_text("Nine Lives on the Road", Vector2(0, 70), 16, Color("fff7df")))
	ui.add_child(_built_stamp())
	_menu = MenuList.new()
	_menu.position = Vector2(170, 282)
	_menu.size = Vector2(300, 70)
	_menu.spacing = 22.0
	_menu.font_size = 16
	ui.add_child(_menu)
	ScreenFit.pin(_menu, 0.5)
	_menu.set_options(["Start the tour", "Go to the base", "Quit"])
	_menu.chosen.connect(_on_chosen)
	queue_redraw()


## The five of them, feet on the quay, each starting on a random idle.
func _line_up() -> void:
	for i in PROFILES.size():
		var prof: MovementProfile = load("res://resources/profiles/%s.tres" % PROFILES[i])
		var s := AnimatedSprite2D.new()
		s.sprite_frames = prof.sprite_frames
		s.scale = Vector2.ONE * prof.sprite_scale * 2.0
		s.offset = prof.sprite_offset
		s.position = _slot(i)
		s.animation_finished.connect(_on_anim_finished.bind(s))
		add_child(s)
		_sprites.append(s)
		_names.append(prof.display_name)
		_left.append(0.0)
		_idle(i)
		_left[i] *= randf()                 # not all in step
		if s.sprite_frames and s.sprite_frames.has_animation(s.animation):
			s.frame = randi() % maxi(s.sprite_frames.get_frame_count(s.animation), 1)


func _slot(i: int) -> Vector2:
	return Vector2(CENTER_X + (i - 2) * STEP, FEET_Y)


## A random idle for cat `i`: breathing, a drink, or a smoke (lighting up
## first where the sheet has it).
func _idle(i: int) -> void:
	var s := _sprites[i]
	var f := s.sprite_frames
	if f == null:
		return
	var pool: Array[StringName] = [&"idle_breathing"]
	if f.has_animation(&"idle_drinking"):
		pool.append(&"idle_drinking")
	if f.has_animation(&"idle_smoking_in") or f.has_animation(&"idle_smoking"):
		pool.append(&"idle_smoking")
	var pick: StringName = pool[randi() % pool.size()]
	if pick == &"idle_smoking" and f.has_animation(&"idle_smoking_in"):
		pick = &"idle_smoking_in"
	_play(i, pick)


## Play `anim` on cat `i`: a loop runs for a while (HOLD), a one-shot to its end.
func _play(i: int, anim: StringName) -> void:
	var s := _sprites[i]
	if not s.sprite_frames.has_animation(anim):
		anim = &"idle_breathing"
	s.play(anim)
	_left[i] = randf_range(HOLD.x, HOLD.y) if s.sprite_frames.get_animation_loop(anim) else INF


## What comes after an animation: the smoke goes in -> loop -> out, the
## instrument in -> loop; anything else, a new random idle.
func _next(i: int) -> void:
	var s := _sprites[i]
	if playing and not String(s.animation).begins_with("idle_instrument"):
		_play_instrument(i)                 # (a one-shot that ended after the band started)
		return
	match s.animation:
		&"idle_smoking_in":
			_play(i, &"idle_smoking_loop")
		&"idle_smoking_loop":
			_play(i, &"idle_smoking_out")
		&"idle_instrument_in":
			_play(i, &"idle_instrument_loop")
			_left[i] = INF
		_:
			if playing:
				_play_instrument(i)
			else:
				_idle(i)


## Everybody picks up their instrument at once.
func start_playing() -> void:
	playing = true
	for i in _sprites.size():
		_play_instrument(i)


func _play_instrument(i: int) -> void:
	var f := _sprites[i].sprite_frames
	if f.has_animation(&"idle_instrument_in"):
		_play(i, &"idle_instrument_in")
	else:
		_play(i, &"idle_instrument_loop")
		_left[i] = INF


func _on_anim_finished(s: AnimatedSprite2D) -> void:
	var i := _sprites.find(s)
	if i >= 0 and s.sprite_frames != null:
		_next(i)


func _process(delta: float) -> void:
	if _sprites.is_empty():
		return
	_t += delta
	if not playing and _t >= INSTRUMENT_AT:
		start_playing()
	for i in _sprites.size():
		if _left[i] == INF:
			continue
		_left[i] -= delta
		if _left[i] <= 0.0:
			_left[i] = INF
			_next(i)


func _draw() -> void:
	if _names.is_empty():
		return
	var font := UiFont.font()
	for i in _names.size():
		var x := _sprites[i].position.x
		var y := FEET_Y + 14.0
		draw_string(font, Vector2(x - 46, y + 1), _names[i], HORIZONTAL_ALIGNMENT_CENTER, 92, 8, INK)
		draw_string(font, Vector2(x - 46, y), _names[i], HORIZONTAL_ALIGNMENT_CENTER, 92, 8, NAME_COLOR)


## The world map's look behind the band: hazy skyline and canal houses, the
## v3 street with its quay, then the canal; the map's colour grade on top.
func _backdrop() -> void:
	var lift := 250.0 - WorldScenery.STREET_Y   # the scenery is drawn for the map's street line
	for k: int in [WorldScenery.Kind.SKYLINE, WorldScenery.Kind.BACK_STREET]:
		var sc := WorldScenery.new()
		sc.kind = k
		sc.town = Vector2(-500, 1200)
		sc.centre = Vector2(-500, 1200)
		sc.outskirts = 100000.0
		sc.map_min = -500.0
		sc.map_width = 1200.0
		sc.seed_value = 13 if k == WorldScenery.Kind.BACK_STREET else 5
		sc.position.y = lift
		sc.modulate = Color(1, 1, 1, 0.9) if k == WorldScenery.Kind.BACK_STREET else Color.WHITE
		add_child(sc)
	var street := Node2D.new()
	street.position = Vector2(-320, 250)
	street.draw.connect(func() -> void:
		var tile := V3Cache.art("street_town", func() -> V3Art: return V3Painter.street_tile(1440)).texture()
		if tile:
			street.draw_set_transform(Vector2.ZERO, 0.0, Vector2(0.5, 0.5))
			street.draw_texture_rect(tile, Rect2(0, 0, 2560, WorldStreet.EDGE_H * 2.0), true))
	street.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(street)
	var water := WorldWater.new()
	water.water_color = Color("3a8f9a")
	water.deep_color = Color("1c5560")
	water.street_gap = WorldStreet.EDGE_H
	water.position = Vector2(-640, 250 + WorldStreet.EDGE_H)
	water.size = Vector2(1920, 160)
	water.wobble = 1.5                           # a little livelier than the map's canal: it's the first thing you see
	water.glints = 0.38
	water.z_index = 2                            # after the cats (z 0, the picked one 1): the water mirrors them, as they move
	add_child(water)
	var shine := ColorRect.new()                 # the dark line along the quay
	shine.color = WorldPalette.T0
	shine.position = water.position
	shine.size = Vector2(1280, 1)
	shine.z_index = 2
	add_child(shine)
	preload("res://scripts/world/color_grade.gd").attach(self)


func _text(t: String, pos: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.size = Vector2(640, size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("1d2838"))
	l.add_theme_constant_override("outline_size", 1)    # UiFont: a crisp 1 px outline at any scale
	ScreenFit.full_width(l)
	return l


## Quiet corner stamp: the commitment's day/month and time.
func _built_stamp() -> Label:
	var l := Label.new()
	l.text = BUILT
	l.position = Vector2(8, 4)
	l.size = Vector2(120, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 1)
	return l


func _on_chosen(i: int) -> void:
	match i:
		0:
			Game.active_member = 0          # Joep leads (picking is off for now)
			if not Game.get_flag(&"intro_seen"):
				# The story starts: the band meets up at the storage (WorldIntro).
				Game.party.assign(Game.MEMBERS)
				Game.set_flag(&"intro_pending")
				SceneRouter.go_to(MAP, &"StorageGate", "Chapter A: the get-together")
			else:
				SceneRouter.go_to(MAP, &"", "Loading the tour")
		1: SceneRouter.go_to(BASE, &"BaseEntry", "Loading the base")
		_: get_tree().quit()
