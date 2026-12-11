extends SceneTree
## Headless checks for the van radio (VanRadio, resources/radio/stations.json,
## audio/stations/): the four stations and off on the dial, ChillX's two
## broadcasts one after the other, the stations running live against the
## clock (tuning in finds them where they are now, not at the start), only one
## piece playing at a time, the next piece after the last, the radio heard
## from the parked van (quieter, muffled, gone past the hearing distance and
## back live when you return), off is silent, the intro's tape.
## Run: godot --headless --path . --script res://tests/test_radio.gd
## Game classes stay untyped (see test_level.gd).

const EXPECTED_CHECKS := 16

var failures := 0
var checks := 0
var radio_script


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = root.get_node("Game")
	game.radio_channel = 0
	radio_script = load("res://scripts/world/van_radio.gd")
	_test_stations()
	await _test_dial()
	await _test_from_the_van()
	if checks != EXPECTED_CHECKS:
		print("  FAIL ran %d of %d checks (script error?)" % [checks, EXPECTED_CHECKS])
		failures += 1
	print("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)


func _test_stations() -> void:
	var st: Array = radio_script.stations()
	_check(st.map(func(s): return s.name) == ["ChillX 69.7 FM", "Pixel FM", "Space FM", "Dance Dance Retribution (DDR)"],
		"four stations, in dial order: %s" % [st.map(func(s): return s.name)])
	_check(st[0].broadcasts.map(func(b): return b.title) == ["The Slow Lane", "8-bit"] and st.slice(1).all(func(s): return s.broadcasts.size() == 1),
		"ChillX has its two broadcasts, the others one each")
	var missing := []
	for s in st:
		for b in s.broadcasts.size():
			for p in s.broadcasts[b].pieces.size():
				var path := ProjectSettings.globalize_path("res://audio/stations/%s/%d_%03d.ogg" % [s.id, b, p])
				if not FileAccess.file_exists(path):
					missing.append(path.get_file())
	_check(missing.is_empty(), "every piece is there (%d missing)" % missing.size())
	# live: against the clock, its own start per station, looping
	var t0 := 1_800_000_000.0
	var a: Array = radio_script.live(0, t0)
	var b: Array = radio_script.live(0, t0 + 25.0)
	var at := func(l: Array, s: int) -> float:
		var x := 0.0
		for i in l[0]:
			x += float(st[s].broadcasts[i].seconds)
		for i in l[1]:
			x += float(st[s].broadcasts[l[0]].pieces[i])
		return x + l[2]
	var moved: float = fposmod(at.call(b, 0) - at.call(a, 0), radio_script.loop_seconds(0))
	_check(absf(moved - 25.0) < 0.01, "live: 25 s later it's 25 s further on (%.2f)" % moved)
	var loop: float = radio_script.loop_seconds(0)
	var again: Array = radio_script.live(0, t0 + loop)
	_check(again[0] == a[0] and again[1] == a[1] and absf(again[2] - a[2]) < 0.01, "a station loops: all its broadcasts, then from the top (%.0f s)" % loop)
	var where := []
	for s in 4:
		where.append(at.call(radio_script.live(s, t0), s) / radio_script.loop_seconds(s))
	_check(where.all(func(w): return where.count(w) == 1), "the stations aren't all at the same point %s" % [where])
	var r = radio_script.new()
	_check(r._next_piece([0, 0, st[0].broadcasts[0].pieces.size() - 1]) == [0, 1, 0]
		and r._next_piece([0, 1, st[0].broadcasts[1].pieces.size() - 1]) == [0, 0, 0],
		"ChillX: after The Slow Lane its 8-bit broadcast, then The Slow Lane again")
	r.free()


func _test_dial() -> void:
	var radio = radio_script.new()
	root.add_child(radio)
	await _frames(2)
	radio.power(true)
	await _until(func(): return radio.playing())
	await _frames(5)
	var l: Array = radio_script.live(0)
	_check(radio.playing() and radio._now == [0, l[0], l[1]] and absf(radio._player.get_playback_position() - l[2]) < 1.5,
		"in the van: 1 ChillX, live (%.1f s into piece %d, live %.1f)" % [radio._player.get_playback_position(), l[1], l[2]])
	var names := []
	var plays := []
	for i in 5:
		radio.next_channel()
		await _seconds(0.6)
		names.append(radio.now_playing())
		plays.append(radio.playing())
	_check(names[0].begins_with("2  Pixel FM") and names[1].begins_with("3  Space FM") and names[2].begins_with("4  Dance Dance")
		and names[3] == "5  Off" and names[4].begins_with("1  ChillX"), "R: 2, 3, 4, 5 off, back to 1 %s" % [names])
	_check(plays == [true, true, true, false, true], "4 stations play, 5 (off) is silent %s" % [plays])
	var p: Array = radio_script.live(radio.channel)
	_check(radio._cache.size() <= 2 and absf(radio._player.get_playback_position() - p[2]) < 1.5,
		"back on 1 it's where it is now, not at the start; one piece in memory (%d)" % radio._cache.size())
	radio.free()
	await _frames(2)


func _test_from_the_van() -> void:
	var van := Node2D.new()
	var me := Node2D.new()
	root.add_child(van)
	root.add_child(me)
	var radio = radio_script.new()
	radio.van = van
	radio.listener = me
	root.add_child(radio)
	await _frames(2)
	radio.power(true)
	await _seconds(0.6)
	radio.power(false)                      # out of the van, standing next to it
	me.global_position = Vector2(20, 0)
	await _seconds(0.3)
	var bus := AudioServer.get_bus_index(&"Radio")
	_check(radio.playing() and radio.heard > 0.9 and radio._player.volume_db < radio.config.volume_db
		and AudioServer.is_bus_effect_enabled(bus, 0), "out next to the van: it plays on, quieter and muffled")
	me.global_position = Vector2(radio.config.near_px + (radio.config.hear_px - radio.config.near_px) / 2.0, 0)
	await _frames(3)
	_check(radio.heard > 0.3 and radio.heard < 0.7, "further away: fainter (%.2f)" % radio.heard)
	me.global_position = Vector2(radio.config.hear_px + 50.0, 0)
	await _frames(3)
	_check(not radio.playing() and radio.heard == 0.0, "out of earshot: nothing plays")
	await _seconds(1.0)
	me.global_position = Vector2(10, 0)
	await _seconds(0.3)
	var l: Array = radio_script.live(radio.channel)
	_check(radio.playing() and absf(radio._player.get_playback_position() - l[2]) < 1.5,
		"back at the van: live again, where the station is now")
	_check(radio.play_title("Drums Motif") and radio.now_playing().contains("Drums Motif") and radio.playing(),
		"the intro's tape: the band's Drums Motif")
	radio.free()
	van.free()
	me.free()


## Up to `max_s` seconds of frames, until `cond` holds (the first frames can stall headless).
func _until(cond: Callable, max_s := 3.0) -> void:
	var t := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t < max_s * 1000.0:
		await process_frame


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _check(ok: bool, label: String) -> void:
	checks += 1
	print(("  ok   " if ok else "  FAIL ") + label)
	if not ok:
		failures += 1
