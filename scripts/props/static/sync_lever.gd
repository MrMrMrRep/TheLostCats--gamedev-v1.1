@tool
class_name SyncLever
extends Interactable
## A lever of the Static's sync gates. E:
##   HOLD   the cat takes hold of it and stays (park them: switch to someone
##          else and they keep holding). Live while they stand here; E again,
##          or walking off, lets go.
##   ARMED  pulled: live for `window` seconds, then it springs back (Carrier
##          Lock, SyncSignalConfig r2_window); `window_flag` set: the longer
##          `window_hacked` (the room's hack).
## A SyncLock reads is_live(). `label` names it on the screen ("A", "B", "1").
## Origin = the floor in front of it.

enum Mode { HOLD, ARMED }

@export var mode := Mode.HOLD:
	set(value):
		mode = value
		queue_redraw()
@export var label := "A":
	set(value):
		label = value
		queue_redraw()
@export var window := 4.0
@export var window_hacked := 5.5
@export var window_flag: StringName

var holder: BandMember
var armed_left := 0.0
var _t := 0.0


func _ready() -> void:
	area_size = Vector2(28, 36)
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"sync_lever")
		add_to_group(&"resettable")
		set_prompt_text("E  hold" if mode == Mode.HOLD else "E  pull")
		prompt = "E  hold" if mode == Mode.HOLD else "E  pull"


func window_time() -> float:
	var level := Level.of(self) if is_inside_tree() else null
	if level and window_flag != &"" and level.flag(window_flag):
		return window_hacked
	return window


func interact(member: BandMember, _level: Node) -> void:
	if mode == Mode.HOLD:
		if holder == member:
			let_go()
			return
		holder = member
		member.velocity.x = 0.0
		member.show_text("Holding " + label, StaticPalette.CYAN)
		Audio.sfx(&"lever", 0.0)
	else:
		armed_left = window_time()
		member.show_text("Armed!", StaticPalette.CYAN)
		Audio.sfx(&"lever", 0.0)
	queue_redraw()


func let_go() -> void:
	if holder and is_instance_valid(holder):
		holder.show_text("Let go", MemberAbility.HINT)
	holder = null
	queue_redraw()


func is_live() -> bool:
	if mode == Mode.ARMED:
		return armed_left > 0.0
	return holder != null


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	if armed_left > 0.0:
		armed_left = maxf(armed_left - delta, 0.0)
		if armed_left == 0.0:
			Audio.sfx(&"switch", 0.0)
	if holder:
		if not is_instance_valid(holder) or holder.is_dead or not overlaps_body(holder):
			holder = null
	queue_redraw()


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	holder = null
	armed_left = 0.0


func _draw() -> void:
	var live := not Engine.is_editor_hint() and is_live()
	var c := StaticPalette.CYAN if live else StaticPalette.SCAN_DARK
	draw_rect(Rect2(-8, -22, 16, 22), StaticPalette.NIGHT)              # the housing
	draw_rect(Rect2(-8, -22, 16, 22), StaticPalette.RUST, false, 1.0)
	var a := deg_to_rad(-60.0 if live else -120.0)                       # the handle
	var pivot := Vector2(0, -12)
	draw_line(pivot, pivot + Vector2.from_angle(a) * 14.0, StaticPalette.SCAN, 2.0)
	draw_circle(pivot + Vector2.from_angle(a) * 14.0, 2.5, c)
	draw_circle(pivot, 2.0, StaticPalette.RUST)
	draw_rect(Rect2(-6, -4, 12, 2), c)                                  # the light strip
	draw_string(ThemeDB.fallback_font, Vector2(-3, -26), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, c)
	if mode == Mode.ARMED and armed_left > 0.0:
		var k := armed_left / maxf(window_time(), 0.1)
		draw_rect(Rect2(-10, -34, 20.0 * k, 2), StaticPalette.GREEN)
	if mode == Mode.HOLD and live and int(_t * 4.0) % 2 == 0:
		draw_rect(Rect2(-10, -2, 20, 1), Color(StaticPalette.CYAN, 0.6))
