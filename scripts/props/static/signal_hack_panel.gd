@tool
class_name SignalHackPanel
extends Interactable
## A hack panel of the Static (group `hack_panel`): only Joep can use it. E or
## his hack (A) runs his 1 s channel, then the Signal Rewire minigame opens with
## this panel's `puzzle`. Solved: the permanent effect (level flag `sets_flag`,
## and on_hacked(panel) on each of `targets`), a burst and the carrier chord.
## Backed out: it closes and the panel stays as it was, ready for another go.
## Anyone else gets "Needs Joep".
##   live_time  > 0: is_live() for this long after each hack (the finale's
##              power node counts in the four-way sync)
##   repatch    once solved, Joep re-arms it with the plain 1 s channel (no
##              second puzzle): the finale's "simultaneous hack"
## Origin = the floor in front of it.

signal hacked(panel: SignalHackPanel)

const JOEP := &"joep"

@export var puzzle: RewirePuzzle
@export var sets_flag: StringName
@export var targets: Array[NodePath] = []
@export var mandatory := false:
	set(value):
		mandatory = value
		queue_redraw()
@export var effect_text := "Signal rewired!"
@export var live_time := 0.0
@export var repatch := false

var solved := false:
	set(value):
		solved = value
		queue_redraw()
var minigame: SignalRewireMinigame          # open right now (else null)
var _live_left := 0.0
var _t := 0.0


func _ready() -> void:
	area_size = Vector2(30, 40)
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"hack_panel")
		add_to_group(&"hackable")


func is_joep(member: BandMember) -> bool:
	return member != null and member.profile != null and member.profile.id == JOEP


func can_interact(_member: BandMember) -> bool:
	return minigame == null and (not solved or repatch)


func set_highlighted(on: bool) -> void:
	super(on)
	if on and not Engine.is_editor_hint():
		_update_prompt()


## The prompt follows whoever is active: "E  hack" for Joep, "E  needs Joep" for the rest.
func _update_prompt() -> void:
	var level := Level.of(self)
	var who: BandMember = level.band.active if level and level.band else null
	if not is_joep(who):
		set_prompt_text("E  needs Joep")
	else:
		set_prompt_text("E  re-patch" if solved else "E  hack")


func interact(member: BandMember, _level: Node) -> void:
	if not is_joep(member):
		say("Needs Joep")
		member.show_text("Needs Joep", MemberAbility.HINT)
		return
	if member.ability and member.ability.has_method(&"start_hack"):
		member.ability.start_hack(self)     # the 1 s channel, then hack()
	else:
		hack(member)


func can_hack(member: BandMember) -> bool:
	return is_joep(member) and minigame == null and (not solved or repatch)


## The end of Joep's channel. Opens the minigame (or re-arms a solved repatch panel).
func hack(by: BandMember = null) -> bool:
	if by != null and not is_joep(by):
		return false
	if minigame != null:
		return false
	if solved:
		if not repatch:
			return false
		_fire(by, false)
		say("Re-patched!", 1.0)
		return true
	_open.call_deferred(by)
	return true


func _open(by: BandMember) -> void:
	if not is_inside_tree() or minigame != null:
		return
	var host := Level.of(self) if Level.of(self) else get_tree().current_scene
	minigame = SignalRewireMinigame.open(host, puzzle)
	var ok: bool = await minigame.hack_completed
	minigame = null
	if not is_inside_tree():
		return
	if ok:
		solve(by)
	else:
		say("Signal lost. Try again.", 1.6)
		if by:
			by.show_text("Later...", MemberAbility.HINT)


## Solved (the minigame, or a test): the permanent effect.
func solve(by: BandMember = null) -> void:
	if solved:
		return
	solved = true
	var level := Level.of(self)
	if level and sets_flag != &"":
		level.set_flag(sets_flag)
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method(&"on_hacked"):
			t.on_hacked(self)
	_fire(by, true)


func _fire(by: BandMember, first: bool) -> void:
	_live_left = live_time
	Audio.sfx(&"hack_success" if first else &"wire_click", 0.0)
	SignalBurst.spawn(get_parent(), global_position + Vector2(0, -20), 72.0 if first else 40.0, StaticPalette.GREEN if first else StaticPalette.CYAN)
	if first and effect_text != "":
		FloatText.spawn(get_parent(), global_position + Vector2(0, -52), effect_text, StaticPalette.GREEN)
	if by:
		by.bark(&"hack", true)
	hacked.emit(self)
	queue_redraw()


## Counts in a sync: solved, and (live_time) recently hacked.
func is_live() -> bool:
	return solved and (live_time <= 0.0 or _live_left > 0.0)


func live_left() -> float:
	return _live_left


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	_t += delta
	if _prompt.visible:
		_update_prompt()
	if _live_left > 0.0:
		_live_left = maxf(_live_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var frame := StaticPalette.MAGENTA if mandatory else StaticPalette.CYAN_DIM
	draw_rect(Rect2(-10, -32, 20, 24), StaticPalette.NIGHT)
	draw_rect(Rect2(-10, -32, 20, 24), frame, false, 1.0)
	draw_rect(Rect2(-2, -8, 4, 8), StaticPalette.SCAN_DARK)        # the post
	var screen := Rect2(-7, -29, 14, 10)
	var lit := StaticPalette.GREEN if solved else StaticPalette.CYAN
	var flick := 0.75 + 0.25 * sin(_t * 9.0)
	draw_rect(screen, Color(lit, 0.25 * flick))
	if solved:
		draw_polyline(PackedVector2Array([screen.position + Vector2(2, 5), screen.position + Vector2(5, 8), screen.position + Vector2(12, 2)]), lit, 1.0)
	else:
		for i in 3:                         # a tiny wiring sketch
			var y := screen.position.y + 2 + i * 3
			draw_line(Vector2(screen.position.x + 2, y), Vector2(screen.position.x + 6 + i * 2, y), Color(lit, flick), 1.0)
	if _live_left > 0.0 and live_time > 0.0:
		var k := _live_left / live_time
		draw_rect(Rect2(-10, -36, 20.0 * k, 2), StaticPalette.GREEN)
	if mandatory and not solved:
		draw_string(ThemeDB.fallback_font, Vector2(-3, -35), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, StaticPalette.MAGENTA)
