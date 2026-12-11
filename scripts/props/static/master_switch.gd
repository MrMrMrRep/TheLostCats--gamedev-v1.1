@tool
class_name MasterSwitch
extends Interactable
## The Master Switch on top of the tower (Master Sync). Locked until the level
## flag `unlock_flag` (the four-way sync). Then any cat throws it (E): the
## level flag "master_thrown". Geoff throwing it after he's used his
## Showstopper in this level ("showstopper_used") also sets
## "geoff_final_switch": his own line, and one more residual voice. The level
## (SyncSignalLevel) plays the clearing wave. Origin = the floor in front of it.

signal thrown(by: BandMember)

@export var unlock_flag: StringName = &"master_unlocked"

var is_thrown := false
var _t := 0.0


func _ready() -> void:
	area_size = Vector2(34, 48)
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"master_switch")
		prompt = "E  throw"
		set_prompt_text(prompt)


func is_unlocked() -> bool:
	var level := Level.of(self) if is_inside_tree() else null
	return level != null and level.flag(unlock_flag)


func can_interact(_member: BandMember) -> bool:
	return not is_thrown


func set_highlighted(on: bool) -> void:
	super(on)
	if on and not Engine.is_editor_hint():
		set_prompt_text(prompt if is_unlocked() else "E  locked")


func interact(member: BandMember, level: Node) -> void:
	if not is_unlocked():
		say("Locked. All four in sync first.", 2.0)
		Audio.sfx(&"wire_error", 0.0)
		return
	is_thrown = true
	var lv := level as Level
	if lv:
		lv.set_flag(&"master_thrown")
		if member.profile.id == &"geoff" and lv.flag(&"showstopper_used"):
			lv.set_flag(&"geoff_final_switch")
			member.show_text("And THAT'S the encore.", StaticPalette.GREEN)
	member.bark(&"hack", true)
	Audio.sfx(&"master_switch", 0.0)
	thrown.emit(member)
	queue_redraw()


func _process(delta: float) -> void:
	super(delta)
	_t += delta
	queue_redraw()


func _draw() -> void:
	var unlocked := not Engine.is_editor_hint() and is_unlocked()
	var c := StaticPalette.GREEN if is_thrown else (StaticPalette.CYAN if unlocked else StaticPalette.RED)
	draw_rect(Rect2(-14, -44, 28, 44), StaticPalette.NIGHT)
	draw_rect(Rect2(-14, -44, 28, 44), StaticPalette.RUST, false, 2.0)
	draw_rect(Rect2(-10, -40, 20, 10), Color(c, 0.25 + 0.15 * sin(_t * 5.0)))
	draw_string(ThemeDB.fallback_font, Vector2(-10, -32), "MASTER", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, c)
	var a := deg_to_rad(-40.0 if is_thrown else -140.0)
	var pivot := Vector2(0, -16)
	draw_line(pivot, pivot + Vector2.from_angle(a) * 14.0, StaticPalette.SCAN, 3.0)
	draw_circle(pivot + Vector2.from_angle(a) * 14.0, 3.5, c)
	draw_circle(pivot, 3.0, StaticPalette.RUST)
	if not unlocked and not is_thrown:     # the lock bar
		draw_rect(Rect2(-12, -20, 24, 3), Color(StaticPalette.RED, 0.8))
