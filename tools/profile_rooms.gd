extends SceneTree
## Frame-time profile of a level, room by room. Rendered (on Xvfb, as below)
## or headless (no draws; frames don't go under ~7 ms there).
##   DISPLAY=:97 godot --display-driver x11 --rendering-driver opengl3 \
##     --rendering-method gl_compatibility --audio-driver Dummy --path . \
##     --script res://tools/profile_rooms.gd -- [--scene=res://...] [--frames=180] [--only=R4] [--attribute]
## For each start of the title's level selection in that scene (default: the
## soundcheck): load the level there, settle 60 frames, then measure the
## wall-clock frame time (average and worst), physics ticks a second (60 =
## keeping up; less = physics falling behind), draw calls, canvas items drawn
## and nodes. The first start also lists the scripts running _process /
## _physics_process; with --attribute it switches each script off in turn and
## prints how much frame time that saves (the biggest first).
## Wall clock only: Performance.TIME_PROCESS / TIME_PHYSICS_PROCESS read
## wrong here (2026-12-11), so they aren't used.

var scene := "res://scenes/levels/soundcheck.tscn"
var frames := 180
var only := ""                  # --only=R4: just the starts whose label has this
var attribute := false          # --attribute: each script's share of the frame


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene = a.trim_prefix("--scene=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=")
		elif a == "--attribute":
			attribute = true
		elif a.begins_with("--frames="):
			frames = int(a.trim_prefix("--frames="))
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var title = load("res://scripts/ui/title_screen.gd")
	var game = root.get_node("Game")
	var router = root.get_node("SceneRouter")
	var starts: Array = []
	for l: Array in title.LEVELS:
		if l[1] == scene and (only == "" or String(l[0]).contains(only)):
			starts.append(l)
	if starts.is_empty():
		starts.append(["(start)", scene, &"", "", {}])
	print("%-38s %8s %8s %7s %6s %6s %6s" % ["start", "frame ms", "worst", "ticks/s", "draws", "items", "nodes"])
	var first := true
	for l: Array in starts:
		game.clear_flags()
		var story: Dictionary = title.story_flags(l[3])
		for f in story:
			game.set_flag(f, story[f])
		game.party.assign(game.MEMBERS)
		game.level_flags = (l[4] as Dictionary).duplicate()
		router.pending_spawn = l[2]
		paused = false                      # a death in the last level paused the tree
		var lv = load(scene).instantiate()
		root.add_child(lv)
		for i in 60:
			await process_frame
		var worst := 0.0
		var draws := 0.0
		var items := 0.0
		var t0 := Time.get_ticks_usec()
		var last := t0
		var ticks0 := Engine.get_physics_frames()
		for i in frames:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			items += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var secs := (last - t0) / 1e6
		print("%-38s %8.2f %8.1f %7.1f %6d %6d %6d%s" % [String(l[0]).left(38), secs * 1000.0 / frames, worst,
			(Engine.get_physics_frames() - ticks0) / secs, int(draws / frames), int(items / frames),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "  (paused)" if paused else ""])
		if first:
			first = false
			_busy(lv)
			if attribute:
				await _attribute(lv)
		lv.queue_free()
		for i in 3:
			await process_frame
	quit()


## Which scripts run every frame, and how many of each.
func _busy(lv: Node) -> void:
	var proc := {}
	var phys := {}
	for n in lv.find_children("*", "", true, false):
		var key := _key(n)
		if n.is_processing():
			proc[key] = proc.get(key, 0) + 1
		if n.is_physics_processing():
			phys[key] = phys.get(key, 0) + 1
	for pair in [["_process", proc], ["_physics_process", phys]]:
		var d: Dictionary = pair[1]
		var keys := d.keys()
		keys.sort_custom(func(a, b): return d[a] > d[b])
		var total := 0
		for k in keys:
			total += d[k]
		print("%s: %d nodes  %s" % [pair[0], total, ", ".join(keys.slice(0, 14).map(func(k): return "%s %d" % [k, d[k]]))])


func _key(n: Node) -> String:
	var s: Script = n.get_script()
	return s.resource_path.get_file() if s else n.get_class()


## Average wall-clock frame ms over `n` frames.
func _measure(n: int) -> float:
	await process_frame
	var t0 := Time.get_ticks_usec()
	for i in n:
		await process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0 / n


## Each script's share: its nodes' processing off, measure, back on. The
## level node itself counts as one more script.
func _attribute(lv: Node) -> void:
	var by := {}
	for n in [lv] + lv.find_children("*", "", true, false):
		if n.is_processing() or n.is_physics_processing():
			var key := _key(n) + (" (the level)" if n == lv else "")
			if not by.has(key):
				by[key] = []
			by[key].append(n)
	var base := await _measure(30)
	print("baseline: %.2f ms a frame" % base)
	var rows := []
	for key in by:
		var state := []
		for n in by[key]:
			state.append([n.is_processing(), n.is_physics_processing()])
			n.set_process(false)
			n.set_physics_process(false)
		var m := await _measure(20)
		for i in by[key].size():
			by[key][i].set_process(state[i][0])
			by[key][i].set_physics_process(state[i][1])
		await _measure(5)                   # settle before the next
		rows.append([key, base - m, by[key].size()])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	for r in rows.slice(0, 15):
		print("  %-34s saves %7.2f ms a frame  (%d nodes)" % r)
