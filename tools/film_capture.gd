extends SceneTree
## Frames of a film scene at chosen times, for judging it by eye
## (.claude/skills/screenshot-testing). Needs a window:
##   DISPLAY=:97 godot --display-driver x11 --rendering-driver opengl3 \
##     --rendering-method gl_compatibility --audio-driver Dummy --path . \
##     --script res://tools/film_capture.gd -- --scene=res://scenes/story/static_transition.tscn \
##     --times=3,12,25 --out=$PWD/.shots
## The film's clock (`t`) is set to each time; one PNG per time.

var scene := "res://scenes/story/static_transition.tscn"
var times: Array[float] = []
var out := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="):
			scene = a.trim_prefix("--scene=")
		elif a.begins_with("--times="):
			for s in a.trim_prefix("--times=").split(","):
				times.append(float(s))
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	var film = load(scene).instantiate()
	film.go_on = false
	root.add_child(film)
	for i in 5:
		await process_frame
	for at in times:
		film.t = at
		for i in 3:
			await process_frame
		var path := "%s/film_%05.1f.png" % [out, at]
		root.get_texture().get_image().save_png(path)
		print("captured ", path)
	quit()
