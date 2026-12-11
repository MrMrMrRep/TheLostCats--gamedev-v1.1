extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var lv: Node = load("res://scenes/levels/soundcheck.tscn").instantiate()
	root.add_child(lv)
	for i in 30:
		await physics_frame
	var cam: Camera2D = lv.band.camera
	cam.set_physics_process(false)
	cam.set_process(false)
	var vs := root.get_visible_rect().size
	for r in lv.get_node("Rooms").get_children():
		var b: Rect2 = Rect2(r.bounds)
		cam.limit_left = -100000; cam.limit_right = 100000; cam.limit_top = -100000; cam.limit_bottom = 100000
		var z := minf(vs.x / b.size.x, vs.y / b.size.y)
		cam.zoom = Vector2(z, z)
		cam.position_smoothing_enabled = false
		cam.global_position = b.get_center()
		cam.offset = Vector2.ZERO
		cam.force_update_scroll()
		for i in 4:
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png("/tmp/claude-0/s/931619976713/scratchpad/t/%s.png" % r.name)
	quit()
