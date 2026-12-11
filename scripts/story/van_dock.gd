@tool
class_name VanDock
extends Area2D
## The band van backed into the storage yard (chapter A). Walk up to its back
## doors carrying your instrument and it goes in (flag `loaded_<member>`).
## With all four in (Story.INSTRUMENTS; Geoff has his mic with him), Geordie
## (a LevelNpc whose `dock` is this) sends everyone to the van, all together:
## Story.finish_loading(), and the world map starts with the band on the street
## beside the van (flag `by_the_van`), to get in (Story.boarded_van).
## After that the yard is the band's garage-to-be: the van and Geordie are
## out on the road, and `garage_sign` shows up instead.

const VAN_SHEET := preload("res://public/assets/vehicles/band_van.png")
const VAN_FRAME := Vector2(112, 56)
const VAN_GROUND := 50.0
const SCALE := 1.5
const MAP := "res://scenes/world/world_map.tscn"

@export var geordie: NodePath
@export var garage_sign: NodePath
@export var doors_x := 70.0                 ## the back doors, px right of the van's middle

var _leaving := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << 2                 # the band
	monitorable = false
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 40)
	col.shape = rect
	col.position = Vector2(doors_x + 10.0, -20)
	add_child(col)
	if Engine.is_editor_hint():
		return
	var done: bool = Game.get_flag(&"van_loaded")
	visible = not done
	monitoring = not done
	var g := get_node_or_null(geordie) as Node2D
	if g:
		g.visible = not done
		if done:
			g.process_mode = Node.PROCESS_MODE_DISABLED
	var sign := get_node_or_null(garage_sign) as Node2D
	if sign:
		sign.visible = done


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or not monitoring:
		return
	for body in get_overlapping_bodies():
		if not (body is BandMember) or body.is_dead or body.profile == null:
			continue
		var id: StringName = Story.instrument_id(body.profile.id)
		if id != &"" and body.inventory.has(id):
			body.inventory.take(id)
			Game.set_flag(StringName("loaded_" + String(body.profile.id)), true)
			Audio.sfx(&"pound")
			var n := Story.loaded_count()
			body.show_text("In the van! (%d/%d)" % [n, Story.INSTRUMENTS.size()])
			queue_redraw()


## Geordie's turn to talk (LevelNpc.dock). True when he had something to say.
func talk(member: BandMember, level: Node, npc: Interactable) -> bool:
	if _leaving:
		return true
	if not Story.all_loaded():
		var n := Story.loaded_count()
		if n == 0:
			npc.say("Instruments are up in unit 13. One each, into the back here.", 3.0)
		else:
			npc.say("%d down, %d to go! One each, lads." % [n, Story.INSTRUMENTS.size() - n], 2.6)
		return true
	var group: Array = level.door_group(member)
	if group.size() < level.band.members.size():
		npc.say("That's the lot! Get everyone over here.", 2.6)
		return true
	_leaving = true
	npc.say("That's everything! Everybody in the van!", 2.0)
	Audio.sfx(&"door")
	level.is_busy = true
	Story.finish_loading()
	Game.set_flag(&"by_the_van")
	_drive_off()
	return true


func _drive_off() -> void:
	await get_tree().create_timer(1.4).timeout
	SceneRouter.go_to(MAP, &"StorageGate", "Everybody in the van!")


func _draw() -> void:
	# The van, nose to the gate (left), back doors open toward the dock.
	SoftShadow.ellipse(self, Vector2(0, 0.5), VAN_FRAME.x * SCALE * 0.95)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-SCALE, SCALE))
	draw_texture_rect_region(VAN_SHEET, Rect2(Vector2(-VAN_FRAME.x / 2.0, -VAN_GROUND), VAN_FRAME),
		Rect2(Vector2.ZERO, VAN_FRAME))
	draw_set_transform(Vector2.ZERO)
	# The open back doors and the dark inside.
	var dx := doors_x
	draw_rect(Rect2(dx - 6, -62, 8, 52), WorldPalette.T0)
	draw_rect(Rect2(dx + 2, -64, 5, 56), WorldPalette.W4)
	draw_rect(Rect2(dx + 3, -60, 3, 12), WorldPalette.T2)
	# What's in so far: cases stacked by the doors.
	if Engine.is_editor_hint():
		return
	var i := 0
	for id: StringName in Story.INSTRUMENTS:
		if Game.get_flag(StringName("loaded_" + String(id))):
			var item: ItemData = load(Story.INSTRUMENTS[id])
			var x := dx - 50.0 + (i % 3) * 15.0
			var y := -22.0 - (i / 3) * 22.0
			draw_rect(Rect2(x, y, 13, 21), WorldPalette.R0)
			draw_rect(Rect2(x + 1, y + 1, 11, 3), item.color)
			i += 1
