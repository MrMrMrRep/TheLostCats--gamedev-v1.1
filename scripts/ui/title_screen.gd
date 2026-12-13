extends Node2D
## The title screen: sky, the band lined up, the name, and a small menu
## (start the tour on the world map, go to the base, the level selection
## for testing, quit).
## The five of them hang about, each on their own: breathing, a drink, a
## smoke, picked at random. At INSTRUMENT_AT seconds (the song's drop) they
## all pick up their instruments at the same moment and play.
## (Picking who leads is off for now: the tour starts with Joep.)

const MAP := "res://scenes/world/world_map.tscn"
const BASE := "res://scenes/levels/base.tscn"
const STORAGE := "res://scenes/levels/storage.tscn"
const INTERNATIONAL := "res://scenes/levels/the_international.tscn"
const SOUNDCHECK := "res://scenes/levels/soundcheck.tscn"
const PRACTICE := "res://scenes/levels/abilities_test.tscn"
const STATIC_FILM := "res://scenes/story/static_transition.tscn"
const SYNC_SIGNAL := "res://scenes/levels/sync_signal.tscn"
const STATIC_MAP := "res://scenes/world/static_map.tscn"
## The story so far at the start of each chapter (Game flags, cumulative).
const CHAPTER_FLAGS := {
	"A": {&"intro_pending": true},
	"A2": {&"intro_seen": true, &"gate_code": true, &"storage_gate_open": true},
	"B": {&"loaded_joep": true, &"loaded_jay": true, &"loaded_nikki": true, &"loaded_germ": true,
		&"van_loaded": true, &"storage_unlocked": true, &"quest_geoff": "searching"},
	"C": {&"geoff_found": true, &"quest_geoff": "done", &"quest_cafe": "active"},
	"D": {&"cafe_finished": true},
	# The Lost Cats (Chapter D's camp): Sync Signal's escalation is over, Joep is alone with the gun
	"D2": {&"static_map_arrived": true, &"static_map_walked": true, &"lost_cats": true, &"gun_holder": &"joep"},
}
const CHAPTER_ORDER := ["A", "A2", "B", "C", "D", "D2"]
## Level selection (for testing): label, scene, spawn node, chapter (story
## flags up to and including it), level flags to start with.
const LEVELS := [
	["Chapter A: the intro (map)", MAP, &"StorageGate", "A", {}],
	["Chapter A: the storage", STORAGE, &"", "A2", {}],
	["Chapter B: to the International (map)", MAP, &"StorageGate", "B", {}],
	["Chapter B: The International", INTERNATIONAL, &"", "B", {}],
	["Chapter C: to Café De Kat (map)", MAP, &"InternationalDoor", "C", {}],
	["Soundcheck R0: the alley", SOUNDCHECK, &"", "C", {}],
	["Soundcheck R1: the hub", SOUNDCHECK, &"C1", "C", {&"alley_cable_off": true}],
	["Soundcheck R2: the loading bay", SOUNDCHECK, &"C2a", "C", {&"alley_cable_off": true}],
	["Soundcheck R3: the basement", SOUNDCHECK, &"C3", "C", {&"alley_cable_off": true, &"fuse_installed": true}],
	["Soundcheck R4: the cellar", SOUNDCHECK, &"C4", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true}],
	["Soundcheck R5a: the fire escape", SOUNDCHECK, &"C5", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true, &"pump_running": true}],
	["Soundcheck R5b: the neon roof", SOUNDCHECK, &"C5b", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true, &"pump_running": true}],
	["Soundcheck R6: the green rooms", SOUNDCHECK, &"C6", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true, &"pump_running": true, &"sign_fixed": true}],
	["Soundcheck R7: the rig", SOUNDCHECK, &"C7", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true, &"pump_running": true, &"sign_fixed": true, &"case_dropped": true, &"singer_found": true, &"corridor_cleared": true}],
	["Soundcheck R7G: the gallery", SOUNDCHECK, &"C7G", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true, &"pump_running": true, &"sign_fixed": true, &"case_dropped": true, &"singer_found": true, &"corridor_cleared": true}],
	["Soundcheck R8: the stage", SOUNDCHECK, &"C8", "C", {&"alley_cable_off": true, &"fuse_installed": true, &"breaker_on": true, &"pump_running": true, &"sign_fixed": true, &"case_dropped": true, &"singer_found": true, &"corridor_cleared": true, &"pin_out": true, &"truss_lowered": true, &"gallery_plate": true}],
	["Chapter D: into the Static (film)", STATIC_FILM, &"", "D", {}],
	["Chapter D: the Static (map)", STATIC_MAP, &"", "D", {}],
	["Sync Signal R1: split frequency", SYNC_SIGNAL, &"", "D", {}],
	["Sync Signal R2: carrier lock", SYNC_SIGNAL, &"C2", "D", {}],
	["Sync Signal R3: echo sync", SYNC_SIGNAL, &"C3", "D", {}],
	["Sync Signal R4: phase gauntlet", SYNC_SIGNAL, &"FromR3", "D", {}],
	["Sync Signal R5: master sync", SYNC_SIGNAL, &"C5", "D", {}],
	["The Lost Cats: Joep wakes (map)", STATIC_MAP, &"Wake", "D2", {}],
	["The Lost Cats: the camp, day 1", STATIC_MAP, &"CampStart", "D2", {&"camp_found": true}],
	["The base", BASE, &"BaseEntry", "C", {}],
	["The practice hall", PRACTICE, &"", "", {}],
]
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
var _levels: MenuList                        # the level selection (hidden till picked)
var _levels_panel: ColorRect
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
	_menu.set_options(["Start the tour", "Go to the base", "Level selection", "Quit"])
	_menu.chosen.connect(_on_chosen)
	_build_levels(ui)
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
			Game.active_member = Game.MEMBERS.find(&"joep")   # Joep leads (picking is off for now)
			if not Game.get_flag(&"intro_seen"):
				# The story starts: the band meets up at the storage (WorldIntro).
				Game.party.assign(Game.MEMBERS)
				Game.set_flag(&"intro_pending")
				SceneRouter.go_to(MAP, &"StorageGate", "Chapter A: the gear")
			else:
				SceneRouter.go_to(MAP, &"", "Loading the tour")
		1: SceneRouter.go_to(BASE, &"BaseEntry", "Loading the base")
		2: show_levels(true)
		_: get_tree().quit()


## The level selection: a dark panel over the band with every level (and each
## room of the soundcheck), then Back.
func _build_levels(ui: CanvasLayer) -> void:
	_levels_panel = ColorRect.new()
	_levels_panel.color = Color(INK, 0.97)
	_levels_panel.position = Vector2(120, 24)
	_levels_panel.size = Vector2(400, 314)
	_levels_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_levels_panel.visible = false
	ui.add_child(_levels_panel)
	ScreenFit.pin(_levels_panel, 0.5)
	var head := Label.new()
	head.text = "Level selection (testing)"
	head.position = Vector2(0, 4)
	head.size = Vector2(400, 16)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 10)
	head.add_theme_color_override("font_color", NAME_COLOR)
	_levels_panel.add_child(head)
	_levels = MenuList.new()
	_levels.position = Vector2(0, 22)
	_levels.size = Vector2(400, 300)
	_levels.spacing = 11.0                   # 27 lines in the 300 px panel
	_levels.font_size = 9
	_levels_panel.add_child(_levels)
	var names: Array = []
	for l: Array in LEVELS:
		names.append(l[0])
	names.append("Back")
	_levels.set_options(names)
	_levels.chosen.connect(_on_level_chosen)


func show_levels(on: bool) -> void:
	_levels_panel.visible = on
	_menu.visible = not on
	if on:
		_levels.select(0)


func _unhandled_input(event: InputEvent) -> void:
	if _levels_panel and _levels_panel.visible and event.is_action_pressed("ui_cancel"):
		show_levels(false)
		get_viewport().set_input_as_handled()


func _on_level_chosen(i: int) -> void:
	if i >= LEVELS.size():
		show_levels(false)
		return
	start_level(i)


## Start level `i` of LEVELS with the story as it would be by then.
func start_level(i: int) -> void:
	var l: Array = LEVELS[i]
	Game.clear_flags()
	var story := story_flags(l[3])
	for f: StringName in story:
		Game.set_flag(f, story[f])
	Game.party.assign(Game.MEMBERS)
	Game.active_member = Game.MEMBERS.find(&"joep")
	Game.level_flags = (l[4] as Dictionary).duplicate()
	SceneRouter.go_to(l[1], l[2], "Loading: " + String(l[0]))


## The Game flags at the start of `chapter` (CHAPTER_ORDER; "" = none).
static func story_flags(chapter: String) -> Dictionary:
	var out := {}
	if chapter == "":
		return out
	for c: String in CHAPTER_ORDER:
		if c != "A" or chapter == "A":      # past the intro: no intro_pending
			out.merge(CHAPTER_FLAGS[c], true)
		if c == chapter:
			break
	return out
