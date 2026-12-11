extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _scan(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(d), out)

func _run() -> void:
	await process_frame
	var files := []
	_scan("res://scripts", files)
	var bad := 0
	for f in files:
		var s = load(f)
		if s == null or not s.can_instantiate():
			print("BAD ", f); bad += 1
	print("PARSE_BAD=", bad)
	var lv: Node = load("res://scenes/levels/soundcheck.tscn").instantiate()
	root.add_child(lv)
	for i in 240:
		await physics_frame
	var band = lv.band
	print("members=", band.members.size(), " active=", band.active.profile.id, " asleep=", band.asleep.size())
	print("geoff room=", lv.room_of_member(band.member_by_id(&"geoff")).name)
	for m in band.members:
		print(m.profile.id, " pos=", m.global_position, " floor=", m.is_on_floor())
	print("cards=", lv.hud.cards_box.get_child_count())
	quit()
