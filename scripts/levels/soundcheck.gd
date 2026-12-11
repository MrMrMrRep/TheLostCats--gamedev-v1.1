class_name SoundcheckLevel
extends Level
## Level 1, chapter C: "Soundcheck Gone Wrong" (scenes/levels/soundcheck.tscn,
## behind the Café De Kat door). Four of the band arrive in the rain; Geoff is
## asleep somewhere in the green rooms (a MISSING card on the HUD). The rules
## (Level exports): solo respawn, doors take the active member only.
##   - Geoff: asleep at `geoff_spot` until the green-room gate (`green_gate`)
##     opens. Then he's found ("singer_found"), gets one Showstopper charge.
##     He's in his gig clothes ("geoff_dressed"): black shirt half open, grey
##     baggy trousers, sunglasses (the profile's gig_frames).
##   - The pump: breaking the clog ("broken_pump_clog") sets "pump_running":
##     the cellar drains, the gators calm down, the service lift works.
##   - The stage: the first member past `stage_x` brings on security, in waves
##     of three (`wave_kinds`, at `wave_spawns`). "wave_cleared" when they're
##     all down or fans.

const PUMP_FLAG := &"pump_running"

@export var geoff_spot: NodePath
@export var green_gate: NodePath
@export var stage_x := 0.0
@export var wave_spawns: Array[NodePath] = []
@export var wave_kinds: PackedInt32Array = PackedInt32Array([Enemy.Kind.SECURITY, Enemy.Kind.SECURITY, Enemy.Kind.BOUNCER,
	Enemy.Kind.SECURITY, Enemy.Kind.SECURITY, Enemy.Kind.BOUNCER])
@export var wave_size := 3

var geoff: BandMember
var _gate: Gate
var _wave_index := -1                        # -1: not started
var _wave: Array[Enemy] = []


func _ready() -> void:
	super()
	Game.set_flag(&"geoff_dressed")         # he got here first and changed for the gig (Story.dressed_for_gig)
	geoff = band.member_by_id(&"geoff")
	_gate = get_node_or_null(green_gate) as Gate
	if geoff and not flag(&"singer_found"):
		_hide_geoff()
	elif geoff:
		showstopper_charges = maxi(showstopper_charges, 1)   # (level selection: started after he's found)
	flag_changed.connect(_on_flag)


## Geoff starts asleep in the green room: not playable, not on the HUD.
func _hide_geoff() -> void:
	var spot := get_node_or_null(geoff_spot) as Node2D
	if spot == null:
		return
	band.asleep[geoff] = true
	if band.active == geoff:
		band.switch_to(band.members.find(band.member_by_id(band.start_id)), true)
	var room := room_at(spot.global_position)
	if room:
		move_member(geoff, room, spot.global_position)
	_member_checkpoint[geoff] = spot.global_position
	geoff.velocity = Vector2.ZERO
	hud.rebind(band)


## The green-room gate opens: Geoff's found.
func wake_geoff() -> void:
	if geoff == null or not band.asleep.has(geoff):
		return
	band.asleep.erase(geoff)
	set_flag(&"singer_found")
	showstopper_charges = maxi(showstopper_charges, 1)
	showstopper_changed.emit(showstopper_charges, showstopper_fill)
	hud.rebind(band)
	geoff.bark(&"select", true)
	FloatText.spawn(geoff.get_parent(), geoff.global_position + Vector2(0, -44), "Geoff: you might want this later...", Color("ff5c8a"))


func _on_flag(f: StringName, v: Variant) -> void:
	if not v:
		return
	if f == &"broken_pump_clog" and not flag(PUMP_FLAG):
		set_flag(PUMP_FLAG)
		FloatText.spawn(self, band.active.global_position + Vector2(0, -44), "The pump's running!", Color("9cc4e4"))


func _physics_process(delta: float) -> void:
	super(delta)
	if _gate and not _gate.solid and geoff and band.asleep.has(geoff):
		wake_geoff()
	if _wave_index < 0:
		if stage_x > 0.0 and not wave_spawns.is_empty():
			var stage := _room_of(get_node(wave_spawns[0]))
			for m in band.members:
				if not m.is_dead and m.global_position.x > stage_x and room_of_member(m) == stage:
					_next_wave()
					break
	elif not flag(&"wave_cleared"):
		var left := _wave.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and e.alive and e.state != Enemy.State.FAN)
		if left.is_empty():
			_next_wave()


func _next_wave() -> void:
	_wave_index += 1
	_wave.clear()
	var from := _wave_index * wave_size
	if from >= wave_kinds.size():
		set_flag(&"wave_cleared")
		return
	if _wave_index == 0:
		set_flag(&"wave_started")
		FloatText.spawn(self, band.active.global_position + Vector2(0, -44), "Security!", Color("e07a2e"))
	for i in range(from, mini(from + wave_size, wave_kinds.size())):
		var at := get_node_or_null(wave_spawns[i % wave_spawns.size()]) as Node2D
		if at == null:
			continue
		var e := Enemy.new()
		e.kind = wave_kinds[i] as Enemy.Kind
		e.patrol_tiles = 3.0
		e.sight_tiles = 12.0
		at.get_parent().add_child(e)
		e.global_position = at.global_position
		_wave.append(e)
