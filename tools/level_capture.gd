extends SceneTree
## Screenshots of a level at chosen spots, for judging art by eye
## (.claude/skills/screenshot-testing). Needs a window:
##   DISPLAY=:97 godot --display-driver x11 --rendering-driver opengl3 \
##     --rendering-method gl_compatibility --audio-driver Dummy --path . \
##     --script res://tools/level_capture.gd -- --scene=res://scenes/levels/sync_signal.tscn \
##     --at=start,start+600,C2,C2+300:-200,FromR3 --out=$PWD/.shots [--chapter=D] [--wait=40]
## A spot is a spawn (a checkpoint, door or marker name; "start" = the level's
## own start), optionally +dx[:dy] world px from it: the level is loaded at
## that spawn, the band placed there. One PNG per spot (<scene>_<spot>.png).
## Prints "captured <path>" for each, then quits.

var scene := ""
var spots: PackedStringArray = []
var out := ""
var chapter := "D"
var wait := 40


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene = a.trim_prefix("--scene=")
		elif a.begins_with("--at="):
			spots = a.trim_prefix("--at=").split(",")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--chapter="):
			chapter = a.trim_prefix("--chapter=")
		elif a.begins_with("--wait="):
			wait = int(a.trim_prefix("--wait="))
	_run.call_deferred()


func _run() -> void:
	var title = load("res://scripts/ui/title_screen.gd")
	var game = root.get_node("Game")
	var router = root.get_node("SceneRouter")
	DirAccess.make_dir_recursive_absolute(out)
	var tag := scene.get_file().get_basename()
	for spot in spots:
		var spawn := spot.get_slice("+", 0)
		var off := Vector2.ZERO
		if spot.contains("+"):
			var d := spot.get_slice("+", 1).split(":")
			off = Vector2(float(d[0]), float(d[1]) if d.size() > 1 else 0.0)
		game.clear_flags()
		var story: Dictionary = title.story_flags(chapter)
		for f in story:
			game.set_flag(f, story[f])
		game.party.assign(game.MEMBERS)
		router.pending_spawn = StringName("" if spawn == "start" else spawn)
		paused = false
		var lv = load(scene).instantiate()
		root.add_child(lv)
		for i in 10:
			await process_frame
		var band = lv.get_node_or_null("Band")
		if band and off != Vector2.ZERO:
			band.place_at(band.active.global_position + off)
		for i in wait:
			await process_frame
		var path := "%s/%s_%s.png" % [out, tag, spot.replace("+", "_").replace(":", "_")]
		root.get_texture().get_image().save_png(path)
		print("captured ", path)
		lv.queue_free()
		for i in 3:
			await process_frame
	quit()
