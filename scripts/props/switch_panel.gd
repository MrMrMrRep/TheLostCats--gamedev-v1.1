@tool
class_name SwitchPanel
extends Interactable
## Lever or hack panel that triggers its targets (Gate.trigger(),
## Hazard.trigger(), Lift.trigger()...). A hack panel only works for Joep:
## his hack (A: a 1 s channel), E, or a wall plug wired to it. A lever works
## for anyone with Power >= `required_power` ("Too stiff!" otherwise: the
## breaker needs Jay or the Germ). Extras for the Soundcheck:
##   sets_flag       a level flag when used
##   requires_flag   won't work until that level flag is set (`fail_message`)
##   timed           > 0: the targets flip back after that many seconds and
##                   the panel can be used again (R3's live wire, 6 s)
##   wakes           Enemy nodes that turn up when the hack starts (R3's rats)
##   freeze          > 0: freezes Lift targets for that long instead
##   reusable        can be used again (the winch: hack, poke, hack)
## One use until the room resets, otherwise.

enum Kind { LEVER, HACK_PANEL }

@export var kind := Kind.LEVER:
	set(value):
		kind = value
		queue_redraw()
@export var targets: Array[NodePath] = []
@export var required_power := 0
@export var sets_flag: StringName
@export var requires_flag: StringName
@export var fail_message := ""
@export var timed := 0.0
@export var wakes: Array[NodePath] = []
@export var freeze := 0.0
@export var reusable := false

var used := false:
	set(value):
		used = value
		queue_redraw()


func _ready() -> void:
	area_size = Vector2(28, 36)
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"resettable")
		if kind == Kind.HACK_PANEL:
			add_to_group(&"hackable")


## Joep's hack (the end of his channel, a wall plug). Levers aren't electric.
func hack(_by: BandMember = null) -> bool:
	if kind != Kind.HACK_PANEL or used:
		return false
	if not _flag_ok():
		say(fail_text(), 1.6)
		return false
	activate()
	say("Hacked!", 1.0)
	return true


func can_hack(_member: BandMember) -> bool:
	return kind == Kind.HACK_PANEL and not used


func fail_text() -> String:
	return fail_message if fail_message != "" else "Nothing happens."


## The channel started: whatever was waiting in the pipes comes out.
func hack_started(_by: BandMember) -> void:
	for p in wakes:
		var e := get_node_or_null(p)
		if e and e.has_method(&"appear"):
			e.appear()
	wakes.clear()


func _flag_ok() -> bool:
	if requires_flag == &"":
		return true
	var level := Level.of(self) if is_inside_tree() else null
	return level != null and level.flag(requires_flag)


func can_interact(_member: BandMember) -> bool:
	return not used


func interact(member: BandMember, _level: Node) -> void:
	if kind == Kind.HACK_PANEL:
		if not (member.ability and member.ability.can_hack):
			say("Needs a hacker... Joep?")
			return
		if member.ability.has_method(&"start_hack"):
			member.ability.start_hack(self)  # the 1 s channel
			return
		hack(member)
		return
	if member.profile.power < required_power:
		say("Too stiff!", 1.2)
		member.show_text("Too stiff!", MemberAbility.HINT)
		return
	if not _flag_ok():
		say(fail_text(), 1.6)
		return
	activate()
	say("*clunk*", 1.0)


func activate() -> void:
	if used:
		return
	used = not reusable
	queue_redraw()
	Audio.sfx(&"hack" if kind == Kind.HACK_PANEL else &"lever")
	var level := Level.of(self) if is_inside_tree() else null
	if level and sets_flag != &"":
		level.set_flag(sets_flag)
	for path in targets:
		var t := get_node_or_null(path)
		if t == null:
			continue
		if freeze > 0.0 and t.has_method(&"freeze"):
			t.freeze(freeze)
		elif t.has_method("trigger"):
			t.trigger()
	if timed > 0.0:
		get_tree().create_timer(timed, false).timeout.connect(_time_up)


## A timed panel: the targets flip back, and it can be used again.
func _time_up() -> void:
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("trigger"):
			t.trigger()
	used = false
	say("*bzzt*", 0.8)


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	used = false


func _draw() -> void:
	if kind == Kind.LEVER:
		draw_rect(Rect2(-6, -6, 12, 6), Color("5a4a3a"))
		var tip := Vector2(7, -16) if used else Vector2(-7, -16)
		draw_line(Vector2(0, -6), tip, Color("c8ccd4"), 2.0)
		draw_circle(tip, 2.5, Color("c94a3d"))
	else:
		draw_rect(Rect2(-8, -26, 16, 18), Color("2a2a34"))
		draw_rect(Rect2(-6, -24, 12, 9), Color("4fe07a") if used else Color("e0544f"))
		for i in 3:
			draw_rect(Rect2(-6 + i * 4.5, -13, 3, 3), Color("8a8a96"))
