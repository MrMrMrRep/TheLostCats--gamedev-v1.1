extends SceneTree
## One-off (2026-12-11), kept for the record: Nikki's bridge is 6 tiles now
## (skills v3), so the storage's broken floor on the second floor shrinks from
## 8 tiles (columns 21-28) to 6 (21-26): the floor comes back at column 27.
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_storage_six_gap.gd

const PATH := "res://scenes/levels/storage.tscn"


func _initialize() -> void:
	var scene: Node = load(PATH).instantiate()
	var tm := scene.get_node("Ground") as TileMapLayer
	for c in [77, 78]:                      # Floor2 starts at column 50
		tm.set_cell(Vector2i(c, 12), 0, Vector2i(12, 0))
	var block := scene.get_node("Rooms/Floor2/Block79_12") as Node2D
	block.position.x -= 48
	block.set("size", block.get("size") + Vector2(48, 0))
	var ps := PackedScene.new()
	var err := ps.pack(scene)
	if err == OK:
		err = ResourceSaver.save(ps, PATH)
	print("saved %s: %s" % [PATH, error_string(err)])
	scene.free()
	quit(0 if err == OK else 1)
