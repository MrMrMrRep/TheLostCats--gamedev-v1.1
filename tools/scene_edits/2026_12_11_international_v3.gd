extends SceneTree
## One-off (2026-12-11), kept for the record: new puzzles in
## scenes/levels/the_international.tscn for skills v3 (chapter B, get Geoff).
## Everyone's needed now, not just Joep:
##   BAR       the HOTEL key is in a glass key cabinet by the stairs door:
##             Jay's slap (A).
##   STAIRS    the luggage is piled solid to the beam: too much for one slap.
##             Four + Slap (arm Jay or the Germ, fire the other), or Joep
##             boosts Jay's slap.
##   CORRIDOR  the camera: Joep hacks its wall plug (as before). The lift's
##             call button is up on the wall, out of everyone's reach: Nikki
##             pokes it straight up (hold up + A) once the camera's off (its
##             alarm slams the fire door).
##   ATTIC     unchanged: the flip-flop on the bed (Joep jumps, or a heavy
##             pushes the suitcase over as a step).
## Run: godot --headless --path . --script res://tools/scene_edits/2026_12_11_international_v3.gd

const PATH := "res://scenes/levels/the_international.tscn"


func _initialize() -> void:
	var scene: Node = (load(PATH) as PackedScene).instantiate()
	var bar := scene.get_node("Rooms/Bar")
	var key := bar.get_node("HotelKey") as Node2D
	key.position = Vector2(468, 288)
	var cab := StaticBody2D.new()
	cab.set_script(load("res://scripts/props/breakable.gd"))
	cab.position = Vector2(468, 288)
	cab.set("substance", 0)                     # glass
	cab.set("size", Vector2(30, 40))
	_add(scene, bar, cab, "KeyCabinet")
	bar.get_node("Sign").set("hint", "Geoff lost his flip-flop upstairs.\nThe HOTEL key's in the glass cabinet\nby the stairs: Jay's slap (A).")
	var stairs := scene.get_node("Rooms/Stairs")
	stairs.get_node("Luggage").set("substance", 4)   # thick: Four + Slap, or a boosted slap
	stairs.get_node("Sign").set("hint", "Luggage piled solid to the beam: Four + Slap\n(hold K on Jay or the Germ, switch, fire the\nother), or Joep boosts Jay's slap (K).")
	var corridor := scene.get_node("Rooms/Corridor")
	var old := corridor.get_node("LiftButton")
	corridor.remove_child(old)
	old.free()
	var pin := Node2D.new()
	pin.set_script(load("res://scripts/props/soundcheck/poke_target.gd"))
	pin.position = Vector2(2780, 100)
	pin.set("label", "pin")
	var t: Array[NodePath] = [NodePath("../LiftGate")]
	pin.set("targets", t)
	_add(scene, corridor, pin, "LiftButton")
	corridor.get_node("Sign").set("hint", "Seen by the camera? The fire door slams.\nJoep: hack its wall plug (A).\nThe lift's button is up high: Nikki pokes\nit (hold up + A).")
	var ps := PackedScene.new()
	var err := ps.pack(scene)
	if err == OK:
		err = ResourceSaver.save(ps, PATH)
	print("saved %s: %s" % [PATH, error_string(err)])
	scene.free()
	quit(0 if err == OK else 1)


func _add(scene: Node, parent: Node, n: Node, node_name: String) -> void:
	n.name = node_name
	parent.add_child(n, true)
	n.owner = scene
