extends SceneTree
## Headless checks for Level 1, "Soundcheck Gone Wrong" (scenes/levels/soundcheck.tscn)
## and the title menu's level selection (exits 1 on failure): the start (four
## awake, Geoff asleep in the green rooms with a MISSING card), the pump, Geoff
## found when the green-room gate opens, the Café De Kat door leads here, and
## every soundcheck entry of the level selection starts in its own room with
## the level flags it needs; and the performance guards (the rooms are
## looked up from a cache, the level keeps its 60 physics ticks a second, the
## back walls are a few tiled textures and don't rebuild every frame).
## Run: godot --headless --path . --script res://tests/test_soundcheck.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 42
const SOUNDCHECK := "res://scenes/levels/soundcheck.tscn"
const TITLE := "res://scripts/ui/title_screen.gd"
## LEVELS spawn -> the room it should start in.
const ROOMS := {
	&"": "Alley", &"C1": "Hub", &"C2a": "LoadingBay", &"C3": "Basement", &"C4": "Cellar",
	&"C5": "FireEscape", &"C5b": "NeonRoof", &"C6": "GreenRooms", &"C7": "Rig", &"C7G": "Gallery", &"C8": "Stage",
}

var failures := 0
var checks := 0
var game
var router


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = root.get_node("Game")
	router = root.get_node("SceneRouter")
	await _test_start()
	await _test_performance()
	_test_title_menu()
	await _test_level_selection()

	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _test_start() -> void:
	var lv = await _load(&"", {})
	var band = lv.band
	var geoff = band.member_by_id(&"geoff")
	_check(band.members.size() == 5, "all five in the level")
	_check(band.active.profile.id == &"joep", "Joep leads")
	_check(band.asleep.has(geoff), "Geoff starts asleep")
	_check(lv.room_of_member(geoff).name == "GreenRooms", "Geoff is in the green rooms")
	_check(lv.room_of_member(band.active).name == "Alley", "the others start in the alley")
	_check(lv.hud.cards_box.get_child_count() == 5, "five HUD cards (Geoff's MISSING)")
	_check(lv.showstopper_charges == 0, "no Showstopper charge yet")
	var water = lv.get_node("Rooms/Cellar/WaterR")
	_check(not water.is_drained(), "the cellar starts flooded")
	lv.set_flag(&"broken_pump_clog")
	await _frames(2)
	_check(lv.flag(&"pump_running"), "breaking the clog runs the pump")
	_check(water.is_drained(), "the pump drains the cellar")
	lv.get_node("Rooms/GreenRooms/GreenGate").open()
	await _frames(3)
	_check(not band.asleep.has(geoff) and lv.flag(&"singer_found"), "the green-room gate open: Geoff's found")
	_check(lv.showstopper_charges >= 1, "Geoff brings a Showstopper charge")
	var gig: SpriteFrames = geoff.profile.gig_frames
	var old: SpriteFrames = geoff.profile.sprite_frames
	_check(gig != null and geoff.sprite.sprite_frames == gig and geoff.sprite_data != null,
		"Geoff's in his gig clothes (black shirt, grey trousers, shades)")
	_check(Array(old.get_animation_names()).all(func(a): return gig.has_animation(a)),
		"the gig outfit has all his animations")
	load("res://scripts/world/bike_riders.gd").ensure(geoff)
	_check(geoff.sprite.sprite_frames.has_animation(&"bike_pedal")
		and (geoff.sprite.sprite_frames.get_frame_texture(&"bike_pedal", 0) as AtlasTexture).atlas.resource_path.ends_with("bike_ride_geoff_gig.png"),
		"on a bike he rides in the gig clothes too")
	lv.queue_free()
	await _frames(2)


func _test_title_menu() -> void:
	var title = load(TITLE)
	var labels: Array = []
	for l: Array in title.LEVELS:
		labels.append(l[0])
	_check(labels.any(func(t): return t.begins_with("Chapter A")) and labels.any(func(t): return t.begins_with("Chapter B"))
		and labels.any(func(t): return t.begins_with("Chapter C")), "level selection lists chapters A, B and C")
	_check(title.LEVELS.all(func(l): return ResourceLoader.exists(l[1])), "every level's scene exists")
	var a: Dictionary = title.story_flags("A")
	var b: Dictionary = title.story_flags("B")
	var c: Dictionary = title.story_flags("C")
	_check(a.get(&"intro_pending", false) and not a.has(&"intro_seen"), "chapter A: the intro to come")
	_check(b.get(&"van_loaded", false) and b.get(&"quest_geoff") == "searching" and not b.has(&"intro_pending"), "chapter B: van loaded, searching for Geoff")
	_check(c.get(&"geoff_found", false) and c.get(&"quest_geoff") == "done", "chapter C: Geoff's found")
	var map := FileAccess.get_file_as_string("res://scenes/world/world_map.tscn")
	var i := map.find("[node name=\"VenueDoor\"")
	_check(i >= 0 and map.find("soundcheck.tscn", i) < map.find("[node name=", i + 10), "Café De Kat's door leads to the soundcheck")
	var gig = load("res://scripts/ui/gig_result.gd")
	var all := {}
	for q in gig.QUESTS:
		all[q] = true
	_check(gig.verdict({}).title == "FINISHED" and gig.verdict(all).title == "COMPLETED", "end screen: FINISHED, or COMPLETED with every side quest")


func _test_level_selection() -> void:
	var title = load(TITLE)
	var n := 0
	for l: Array in title.LEVELS:
		if l[1] != SOUNDCHECK:
			continue
		var lv = await _load(l[2], l[4])
		var want: String = ROOMS.get(l[2], "?")
		var ok: bool = lv.room_of_member(lv.band.active).name == want
		for f: StringName in l[4]:
			ok = ok and lv.flag(f)
		if l[4].get(&"singer_found", false):
			ok = ok and not lv.band.asleep.has(lv.band.member_by_id(&"geoff")) and lv.showstopper_charges >= 1
		_check(ok, "%s: starts in %s with its flags" % [l[0], want])
		n += 1
		lv.queue_free()
		await _frames(2)
	_check(n == 11, "11 soundcheck starts (R0-R8) in the level selection (%d)" % n)
	_check(game.level_flags.is_empty(), "the level flags are used up")


## 2026-12-11: every enemy asked Level.room_at() for every member each
## physics tick, and room_at() searched the whole level tree (~1100 nodes):
## frames of 200+ ms, and physics fell further behind every frame. The
## alley's and the roof's back walls rebuilt ~5000 one-pixel rects a frame.
func _test_performance() -> void:
	var lv = await _load(&"", {})
	var rooms: Array = lv.rooms()
	_check(rooms.size() == 11 and lv.rooms() == rooms, "the level's rooms are collected once (11)")
	_check(lv.room_at(lv.get_node("Rooms/Basement/C3").global_position).name == "Basement"
		and lv.room_at(Vector2(-5000, -5000)) == null, "room_at() finds a point's room, or none")
	await _frames(30)                       # past the load hitch
	var t0 := Time.get_ticks_usec()
	var ticks0 := Engine.get_physics_frames()
	for i in 90:
		await process_frame
	var secs := (Time.get_ticks_usec() - t0) / 1e6
	var frame_ms := secs * 1000.0 / 90.0
	var tps := (Engine.get_physics_frames() - ticks0) / secs
	_check(frame_ms < 40.0, "the alley runs smoothly: %.1f ms a frame (was 200+)" % frame_ms)
	_check(tps > 50.0 and tps < 75.0, "physics keeps up: %.0f ticks a second" % tps)
	var arts: Array = lv.find_children("*", "SoundcheckRoomArt", true, false)
	var layered := arts.size() == 11
	for a in arts:
		layered = layered and a.get_child_count(true) == 1 and a.get_child(0, true).name == "_Weather"
	_check(layered, "the back walls draw once; only their weather layer redraws")
	var hall = load("res://scenes/levels/abilities_test.tscn").instantiate()
	root.add_child(hall)
	await _frames(3)
	_check(hall.get_node("Backdrops/HallWall") is BaseRoomArt and PatternTexture._cache.has("base_bricks"),
		"the practice hall's brick wall is a tiled pattern too (was ~17,000 rects)")
	hall.queue_free()
	_check(lv.get_node("Backdrops/AlleyArt")._t > 0.5 and lv.get_node("Backdrops/NeonRoofArt")._t == 0.0,
		"the rain falls where the camera is, and rests off screen")
	lv.queue_free()
	await _frames(2)


func _load(spawn: StringName, flags: Dictionary):
	router.pending_spawn = spawn
	game.level_flags = flags.duplicate()
	game.active_member = 3
	var lv = load(SOUNDCHECK).instantiate()
	root.add_child(lv)
	await _frames(5)
	return lv


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok   " + label)
	else:
		print("  FAIL " + label)
		failures += 1
