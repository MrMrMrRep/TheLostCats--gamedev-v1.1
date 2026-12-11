class_name SyncSignalLevel
extends Level
## "Static Between Stations": Sync Signal (scenes/levels/sync_signal.tscn,
## docs/level-sync-signal.md). The van radio glitched and dropped the band
## into the Static; Geordie waits with the van. Five rooms, every major gate a
## simultaneous action (SyncLock, SyncCore): Split Frequency, Carrier Lock,
## Echo Sync, Phase Gauntlet, Master Sync. The rules (Level exports): the
## room resets on a death, doors take whoever stands together.
## This script runs what belongs to the level rather than one prop:
##   - Echo Sync's Echo Doubles: one cat active longer than echo_spawn_after
##     in the open (`echo_room`, outside `echo_safe`) brings an echo out of a
##     free EchoSpawner (echo_max at a time); switching cats breaks them all.
##     None once the Core is in sync.
##   - Master Sync: the Elite Hunter (`elite_hunter`, lurking) comes out
##     elite_spawn_delay after the first of the four sync sources goes live
##     (`finale_lock`) or the power-node hack opens.
##   - Geordie on the van radio: nobody touches the controls for
##     geordie_idle seconds and he chips in (`radio_lines`, per room).
##   - The Master Switch ("master_thrown"): the clearing wave. "static_cleared"
##     shuts the lasers and brings up the solid path out, the hunters and
##     echoes fade, the victory sting.
##   - The exit: present_result() (Level.go_through), Finished or Completed.

const CLEARED := &"static_cleared"
const RESULT_SUB := "Static Between Stations - Sync Signal"

@export var echo_room: NodePath
@export var echo_safe: Array[Rect2] = []    ## world rects in the echo room where a cat isn't "in the open"
@export var elite_hunter: NodePath
@export var finale_lock: NodePath
@export var finale_panel: NodePath
@export var master_switch: NodePath
## Geordie on the radio, by room name: a few lines each.
@export var radio_lines := {
	&"SplitFrequency": ["Geordie: Static's thick here. The gate wants three things at once.", "Geordie: Lever up top, lever on the platform, someone heavy on the plate. Together."],
	&"CarrierLock": ["Geordie: Three levers, short fuse. Pull one, switch, pull the next.", "Geordie: Germ, that floor sounds hollow."],
	&"EchoSync": ["Geordie: Those echoes copy whoever's moving. Switch often.", "Geordie: Three on the Core. Keep 'em still for three seconds."],
	&"PhaseGauntlet": ["Geordie: Two levers, both held, and the lasers blink off for a bit.", "Geordie: Jay, that wall's all bass. Slap it."],
	&"MasterSync": ["Geordie: Four at once, lads. Plate, cable, stomp and Joep's patch.", "Geordie: Joep, the power node's up the tower. Wall-jump it.", "Geordie: You've got this. I'll keep the engine warm."],
}

var echoes: Array[EchoDouble] = []
var elite_out := false
var cleared := false
var _echo_t := 0.0
var _elite_t := -1.0
var _idle := 0.0
var _radio_i := {}
var _radio: Label
var _radio_t := 0.0


func _ready() -> void:
	super()
	band.active_changed.connect(func(_m: BandMember, _i: int) -> void: break_echoes())
	flag_changed.connect(_on_flag)
	_make_radio()
	if flag(&"master_thrown"):
		_clear(false)


func _cfg() -> SyncSignalConfig:
	return SyncSignalConfig.get_default()


# --- Echo Sync ---------------------------------------------------------------------

func _echo_room() -> Room:
	return get_node_or_null(echo_room) as Room


func in_open(m: BandMember) -> bool:
	for r in echo_safe:
		if r.has_point(m.global_position):
			return false
	return true


func live_echoes() -> Array[EchoDouble]:
	var out: Array[EchoDouble] = []
	for e in echoes:
		if is_instance_valid(e) and e.alive:
			out.append(e)
	return out


## Switching cats breaks every echo (and a death, a restart).
func break_echoes() -> void:
	for e in live_echoes():
		e.dissolve()
	echoes.clear()
	_echo_t = 0.0


func _echoes(delta: float) -> void:
	var room := _echo_room()
	var m := band.active
	if room == null or m == null or m.is_dead or is_busy or flag(&"core_synced"):
		_echo_t = 0.0
		return
	if room_of_member(m) != room or not in_open(m):
		_echo_t = 0.0
		return
	_echo_t += delta
	if _echo_t < _cfg().echo_spawn_after:
		return
	_echo_t = 0.0
	if live_echoes().size() >= _cfg().echo_max:
		return
	spawn_echo(m)


## An echo of `m` from the free spawner nearest them (or null).
func spawn_echo(m: BandMember) -> EchoDouble:
	var best: EchoSpawner
	for s in get_tree().get_nodes_in_group(&"echo_spawner"):
		if not s.is_free() or room_at(s.global_position) != _echo_room():
			continue
		if best == null or s.global_position.distance_to(m.global_position) < best.global_position.distance_to(m.global_position):
			best = s
	if best == null:
		return null
	var e := best.spawn_echo(m)
	if e:
		echoes.append(e)
	return e


# --- Master Sync -------------------------------------------------------------------

func _finale(delta: float) -> void:
	if elite_out:
		return
	if _elite_t < 0.0:
		var lock := get_node_or_null(finale_lock) as SyncLock
		var panel := get_node_or_null(finale_panel) as SignalHackPanel
		if (lock and lock.live_count() > 0) or (panel and (panel.minigame != null or panel.solved)):
			_elite_t = _cfg().elite_spawn_delay
		return
	_elite_t -= delta
	if _elite_t <= 0.0:
		spawn_elite()


func spawn_elite() -> void:
	if elite_out:
		return
	elite_out = true
	var e := get_node_or_null(elite_hunter) as Enemy
	if e == null:
		return
	e.appear()
	SignalBurst.spawn(e.get_parent(), e.global_position + Vector2(0, -12), 80.0, StaticPalette.RED, 1.0)
	Audio.sfx(&"elite_hunter", 0.0)
	radio("Geordie: Big one on the scope! Keep moving!")


func _on_flag(f: StringName, v: Variant) -> void:
	if f == &"master_thrown" and v and not cleared:
		_clear(true)


## The clearing wave: the static lifts.
func _clear(show: bool) -> void:
	cleared = true
	set_flag(CLEARED)
	break_echoes()
	for h in get_tree().get_nodes_in_group(&"frequency_hunter"):
		if h.state != Enemy.State.DEAD:
			h.defeat()
	if not show:
		return
	var sw := get_node_or_null(master_switch) as Node2D
	var at: Vector2 = sw.global_position if sw else band.active.global_position
	for i in 3:
		SignalBurst.spawn(self, at + Vector2(0, -20), 220.0 + i * 180.0, StaticPalette.GREEN if i != 1 else StaticPalette.CYAN, 1.2 + i * 0.3)
	GameFeel.shake(get_tree(), 8.0, 0.8)
	Audio.sfx(&"victory_sting", 0.0)
	FloatText.spawn(self, at + Vector2(0, -70), "SIGNAL CLEAR", StaticPalette.GREEN)
	if flag(&"geoff_final_switch"):
		var g := band.member_by_id(&"geoff")
		if g:
			g.bark(&"release", true)
	radio("Geordie: ...there you are! Clear as a bell. Path's open, come home.")


# --- Geordie on the radio -------------------------------------------------------------

func _make_radio() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_radio = Label.new()
	_radio.position = Vector2(12, 322)
	_radio.size = Vector2(420, 16)
	_radio.add_theme_font_size_override("font_size", 9)
	_radio.add_theme_color_override("font_color", StaticPalette.WARM)
	_radio.add_theme_color_override("font_outline_color", StaticPalette.VOID)
	_radio.add_theme_constant_override("outline_size", 4)
	_radio.visible = false
	layer.add_child(_radio)


## A line from Geordie on the radio (bottom-left, a few seconds).
func radio(text: String) -> void:
	if _radio == null:
		return
	_radio.text = "[RADIO] " + text
	_radio.visible = true
	_radio_t = 4.5
	Audio.sfx(&"radio_blip", 0.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton or event is InputEventScreenTouch:
		_idle = 0.0


func _radio_tick(delta: float) -> void:
	if _radio_t > 0.0:
		_radio_t -= delta
		if _radio_t <= 0.0:
			_radio.visible = false
	if get_tree().paused or is_busy:
		return
	_idle += delta
	if _idle < _cfg().geordie_idle:
		return
	_idle = 0.0
	var room := current_room
	if room == null:
		return
	var lines: Array = radio_lines.get(StringName(room.name), [])
	if lines.is_empty():
		return
	var i: int = _radio_i.get(room.name, 0)
	radio(lines[i % lines.size()])
	_radio_i[room.name] = i + 1


func _physics_process(delta: float) -> void:
	super(delta)
	_echoes(delta)
	_finale(delta)
	_radio_tick(delta)


func kill(member: BandMember, cause: StringName = &"hazard") -> void:
	break_echoes()
	await super(member, cause)


# --- The result -------------------------------------------------------------------

## The residual voices that count for Completed (the lore ones, not the
## persuasion nodes nor the one after Geoff's switch).
func voice_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for v in get_tree().get_nodes_in_group(&"residual_voice"):
		if not v.node and v.hidden_until == &"" and v.id != &"":
			out.append(v.id)
	return out


## Finished, or Completed: every residual voice heard, the Clear Signal
## Fragment, and Geoff throwing the switch after his Showstopper. Pure.
static func ranking(f: Dictionary, voices: Array) -> Dictionary:
	var heard := 0
	for id in voices:
		if f.get(StringName("voice_%s" % id), false):
			heard += 1
	var fragment: bool = f.get(&"clear_fragment", false)
	var geoff: bool = f.get(&"geoff_final_switch", false)
	var all := heard >= voices.size() and fragment and geoff
	return {
		"title": "COMPLETED" if all else "FINISHED",
		"sub": RESULT_SUB,
		"line": "Voices %d/%d   Fragment %s   Geoff's switch %s" % [heard, voices.size(), "yes" if fragment else "no", "yes" if geoff else "no"],
		"blurb": "Every voice heard, the signal clear: the band's back on the air." if all else "Through the static. Some voices are still out there.",
		"button": "Back to the map",
	}


func present_result(_door: Door) -> void:
	await GigResult.present(self, ranking(flags, voice_ids()))
