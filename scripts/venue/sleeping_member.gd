class_name SleepingMember
extends Node2D
## "Where is Geoff?": when the band comes into this room, `member_id` (Geoff)
## has wandered off and lies asleep here (in the drum case on the stage rig).
## Asleep he can't be switched to and nothing lures him. He wakes up when
## someone carrying `wake_item` (the rolling papers) reaches him, and from then
## on follows whoever carries them. Origin = where he sleeps.
## `from_start` (The International): he's up here from the moment the level
## starts, not just when the band comes into the room; with no `wake_item`
## anyone who reaches him wakes him (and he's just one of the band again).

signal woke_up

@export var member_id: StringName = &"geoff"
@export var wake_item: StringName = &"rolling_papers"
@export var wake_radius := 40.0
@export var from_start := false
@export var wake_line := "Rolling papers?! ...right behind you."
@export var idle_line := "Zzz..."           ## what he mutters while he waits (The International: his flip-flop)
@export var take_item := false              ## he keeps the wake item (the flip-flop goes back on his foot)

var _level: Level
var _member: BandMember
var _room: Room
var _asleep := false
var _done := false
var _zzz := 0.0


func _ready() -> void:
	_hook.call_deferred()                   # the Level registers itself after its children


func _hook() -> void:
	_level = Level.of(self)
	var n: Node = get_parent()
	while n and not n is Room:
		n = n.get_parent()
	_room = n as Room
	if _level:
		_level.room_changed.connect(_on_room_changed)
		if _level.current_room == _room or from_start:   # the level started in here (or he's lost up here)
			_fall_asleep.call_deferred()


func is_asleep() -> bool:
	return _asleep


func _on_room_changed(room: Room) -> void:
	if room != _room or _done:
		return
	_fall_asleep.call_deferred()            # after the level has placed the band


func _fall_asleep() -> void:
	_member = _level.band.member_by_id(member_id)
	if _member == null:
		return                              # he didn't come along
	_done = true
	_asleep = true
	Audio.sfx(&"sleep", 0.0)
	_level.move_member(_member, _room, global_position)
	_level.band.asleep[_member] = true
	if _level.band.active == _member:      # you were him: now someone else
		_level.band.switch_to(_level.band.members.find(_level.band.members.filter(func(m): return m != _member)[0]))


func _process(delta: float) -> void:
	if not _asleep:
		return
	if _member.global_position.distance_to(global_position) > 2.0:   # he stays put while he waits (a respawn elsewhere can't move him)
		_member.global_position = global_position
		_member.velocity = Vector2.ZERO
	_zzz -= delta
	if _zzz <= 0.0:
		_zzz = 2.2
		_member.show_text(idle_line, Color(0.75, 0.8, 1.0))
	for m in _level.band.members:
		if m == _member or m.is_dead or (wake_item != &"" and not m.inventory.has(wake_item)):
			continue
		if m.global_position.distance_to(_member.global_position) < wake_radius:
			_asleep = false
			_level.band.asleep.erase(_member)
			if take_item and wake_item != &"":
				m.inventory.take(wake_item)
			_member.show_text(wake_line, Color("ffd36b"))
			woke_up.emit()
			return
