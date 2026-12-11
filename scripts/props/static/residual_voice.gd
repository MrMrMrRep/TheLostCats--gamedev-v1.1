@tool
class_name ResidualVoice
extends Interactable
## A residual voice: what's left of a broadcast, a flickering silhouette in
## the static. Two kinds:
##   lore (default)  E: it says its `lines`, one per talk; the first talk sets
##                   the level flag "voice_<id>" (the Completed ranking counts them)
##   node (`node`)   a persuasion node: only Geoff gets through to it (his
##                   persuade, A). Then it calms the Echo Doubles in its room
##                   (echo_calm seconds) or shuts the nearest of its `targets`
##                   (CarrierLasers, laser_shutoff seconds); it needs that long
##                   again before it listens.
## `hidden_until`: not there until that level flag is set (the extra voice
## after Geoff's final switch). Origin = the floor under it.

@export var id: StringName
@export var node := false
@export_multiline var lines: PackedStringArray = ["...is anyone... receiving..."]
@export var targets: Array[NodePath] = []
@export var hidden_until: StringName

var persuaded := false
var _line := 0
var _cool := 0.0
var _t := 0.0


func _ready() -> void:
	area_size = Vector2(30, 44)
	super()
	if not Engine.is_editor_hint():
		add_to_group(&"residual_voice")
		if node:
			add_to_group(&"persuadable")
		prompt = "E  listen"
		set_prompt_text(prompt)
		if hidden_until != &"":
			_watch.call_deferred()


func _watch() -> void:
	var level := Level.of(self)
	if level == null:
		return
	visible = level.flag(hidden_until)
	level.flag_changed.connect(func(f: StringName, v: Variant) -> void:
		if f == hidden_until and v:
			visible = true
			SignalBurst.spawn(get_parent(), global_position + Vector2(0, -22), 40.0, StaticPalette.GREEN, 0.8))


func flag_name() -> StringName:
	return StringName("voice_%s" % id)


func can_interact(_member: BandMember) -> bool:
	return visible


func interact(member: BandMember, level: Node) -> void:
	if node and member.profile.id != &"geoff":
		say("...a voice only a singer reaches...", 2.0)
		return
	if node:
		if member.ability and member.ability.has_method(&"persuade_nearest"):
			member.ability.persuade_nearest()
		return
	if lines.is_empty():
		return
	say(lines[mini(_line, lines.size() - 1)], 3.0)
	_line = (_line + 1) % lines.size()
	if level is Level and id != &"" and not level.flag(flag_name()):
		level.set_flag(flag_name())
		Audio.sfx(&"voice", 0.0)


## Geoff's persuasion reaches it (a node).
func persuade(_by: BandMember = null) -> bool:
	if not node or persuaded:
		return false
	var c := SyncSignalConfig.get_default()
	persuaded = true
	var level := Level.of(self)
	var calmed := 0
	var mine := level.room_at(global_position) if level else null
	for e in get_tree().get_nodes_in_group(&"echo"):
		if e.alive and (mine == null or level.room_at(e.global_position) == mine):
			e.calm(c.echo_calm)
			calmed += 1
	var best: Node2D
	for p in targets:
		var t := get_node_or_null(p) as Node2D
		if t and t.has_method(&"suppress") and (best == null or t.global_position.distance_to(global_position) < best.global_position.distance_to(global_position)):
			best = t
	if best:
		best.suppress(c.laser_shutoff)
	_cool = maxf(c.echo_calm, c.laser_shutoff) if (best and calmed > 0) else (c.laser_shutoff if best else c.echo_calm)
	say("...yes... I hear you..." if best == null else "...quiet now...", 2.0)
	SignalBurst.spawn(get_parent(), global_position + Vector2(0, -22), 90.0, StaticPalette.MAGENTA, 0.9)
	Audio.sfx(&"voice", 0.0)
	return true


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint():
		return
	_t += delta
	if persuaded:
		_cool -= delta
		if _cool <= 0.0:
			persuaded = false
	queue_redraw()


func _draw() -> void:
	var t := _t
	var c := StaticPalette.MAGENTA if node else StaticPalette.CYAN
	if persuaded:
		c = StaticPalette.SCAN_DARK
	var heard := false
	if not Engine.is_editor_hint() and id != &"" and not node:
		var level := Level.of(self)
		heard = level != null and level.flag(flag_name())
	var a := 0.45 + 0.25 * sin(t * 3.0) + (0.0 if int(t * 13.0) % 7 else -0.3)
	# a silhouette of horizontal scan slices
	for i in 14:
		var y := -6.0 - i * 2.6
		var w := 6.0 + (8.0 if i > 9 else (5.0 if i < 5 else 10.0)) - (6.0 if i == 10 else 0.0)
		var shake := sin(t * 20.0 + i * 1.3) * (1.5 if i % 4 == 0 else 0.3)
		draw_rect(Rect2(-w / 2.0 + shake, y, w, 1.6), Color(c, a * (0.7 if heard else 1.0)))
	if node:                                # the node's dish
		draw_arc(Vector2(0, -22), 16.0, -PI * 0.8, -PI * 0.2, 12, Color(c, 0.6), 1.0)
		draw_arc(Vector2(0, -22), 20.0, -PI * 0.8, -PI * 0.2, 12, Color(c, 0.3), 1.0)
		if persuaded:
			draw_string(ThemeDB.fallback_font, Vector2(-6, -44), "%.0f" % ceil(_cool), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, StaticPalette.SCAN)
