class_name Level
extends Node2D
## A level: Rooms, the Band, HUD. The band can be split over rooms: a door takes
## everyone in the room along when they all stand together (within
## `group_radius_tiles` of the member using it), otherwise just that member. The camera shows the
## active member's room. Each room has its own checkpoint (its entry door or a
## flag). Death resets only the dying member's room: the members in it respawn
## at that room's checkpoint (about 1.2 s); members elsewhere stay where they are.

signal room_changed(room: Room)
signal member_died(member: BandMember, cause: StringName)
signal respawned
signal flag_changed(flag: StringName, value: Variant)
signal showstopper_changed(charges: int, fill: float)

const TILE := 24.0
const DEATH_ANIM_TIME := 0.5
const PIT_MARGIN := 16.0                    # px below the room before a fall kills
const RESPAWN_GRACE := 1.0                  # i-frames after a respawn

@export var start_room: NodePath
@export var start_spawn: NodePath           ## Marker2D or Door where the band starts
@export var group_radius_tiles := 3.0       ## "together" for doors: this far horizontally
@export var group_height_tiles := 1.0       ## ... and at most this far vertically
@export var party_only := true              ## only the party chosen at the base comes in (off: the base itself)
@export var hide_missing := false           ## leave out who's lost in the story (Game.missing: Geoff at the base)
@export var music: StringName = &""         ## the level's music (empty: tense in levels, calm at the base)
@export var camera_zoom := Vector2.ZERO     ## the camera's zoom here (zero: the band camera's own, 2x)
@export var camera_fixed_y := -1.0          ## >= 0: the camera holds this world y (a map: one fixed picture, zoom crops it)
@export var camera_min_zoom := 0.0          ## > 0: the pause menu's zoom goes no wider than this here
@export_group("Skills v3 rules")
@export var solo_respawn := false           ## only the dead member respawns (their checkpoint, full HP); the world doesn't reset
@export var doors_move_active_only := false ## a door takes just the active member (Lost Vikings style)
@export var showstopper_start := 1          ## Geoff's Showstopper charges at the start
@export var showstopper_max := 2            ## ...and the most he can have (one more fills over time)
@export var checkpoint_radius_tiles := 6.0  ## solo_respawn: a flag saves everyone this close
@export var shows_missing := false          ## the HUD shows a MISSING card for who isn't here (Geoff)

var current_room: Room                      # the active member's room
var is_busy := false                        # dying or going through a door

var showstopper_charges := 1
var showstopper_fill := 0.0                 # 0..1 towards the next charge
var flags := {}                             # this level's own flags (fuse_installed, breaker_on...)

var _member_room := {}                      # BandMember -> Room
var _member_checkpoint := {}                # solo_respawn: BandMember -> Vector2
var _checkpoints := {}                      # Room -> {position, hp: {BandMember: int}, node}
var _highlighted: Interactable
var _rooms: Array[Room] = []                # room_at(): every Room, collected once

@onready var band: Band = $Band
@onready var hud: CanvasLayer = $HUD
@onready var debug_overlay: CanvasLayer = get_node_or_null("DebugOverlay")


## The Level a node belongs to.
static func of(node: Node) -> Level:
	return node.get_tree().get_first_node_in_group(&"level") as Level


func _ready() -> void:
	add_to_group(&"level")
	if party_only:
		band.keep_only(Game.party)
	if hide_missing:
		band.keep_only(Game.MEMBERS.filter(func(id: StringName) -> bool: return not Game.missing(id)))
	if music != &"":
		Audio.music(music)
	else:
		Audio.music(&"level_tense" if party_only else &"map_calm")   # the base is calm
	for m in band.members:
		m.health.died.connect(kill.bind(m, &"hurt"))
		GameFeel.hook_member(m, self)
	if camera_fixed_y >= 0.0:
		band.camera.fixed_y = camera_fixed_y
	band.camera.min_zoom = camera_min_zoom
	if camera_zoom != Vector2.ZERO:
		band.camera.set_scene_zoom(camera_zoom)
	band.active_changed.connect(func(_m: BandMember, _i: int) -> void: Audio.sfx(&"switch"))
	band.gather_filter = func(m: BandMember) -> bool: return room_of_member(m) == room_of_member(band.active)
	band.same_room = func(a: BandMember, b: BandMember) -> bool: return room_of_member(a) == room_of_member(b)
	band.active_changed.connect(_on_active_changed)
	hud.bind_band(band)
	if debug_overlay:
		debug_overlay.player = band.active
		band.active_changed.connect(func(member: BandMember, _i: int) -> void: debug_overlay.player = member)

	var spawn := _spawn_from_router()
	if spawn == null:
		spawn = get_node(start_spawn)
	var room: Room = _room_of(spawn) if _room_of(spawn) else get_node(start_room) as Room
	for m in band.members:
		_member_room[m] = room
	_enter_room(room)
	band.place_at(spawn.global_position)
	_set_checkpoint(room, spawn.global_position, null)
	showstopper_charges = showstopper_start
	for m in band.members:
		_member_checkpoint[m] = m.global_position
	for f: StringName in Game.level_flags:       # level selection: start part-way in
		set_flag(f, Game.level_flags[f])
	Game.level_flags = {}


# --- Level flags and the Showstopper -------------------------------------------

func set_flag(flag: StringName, value: Variant = true) -> void:
	if flags.get(flag) == value:
		return
	flags[flag] = value
	flag_changed.emit(flag, value)


func flag(name: StringName) -> bool:
	return bool(flags.get(name, false))


## Geoff lets one go: false if there's no charge.
func use_showstopper() -> bool:
	if showstopper_charges <= 0:
		return false
	showstopper_charges -= 1
	showstopper_changed.emit(showstopper_charges, showstopper_fill)
	return true


func _process(delta: float) -> void:
	if showstopper_charges >= showstopper_max or showstopper_start <= 0 and not flag(&"singer_found"):
		return
	var geoff := band.member_by_id(&"geoff")
	if geoff == null or band.asleep.has(geoff) or geoff.is_dead:
		return
	var t := LevelTuning.get_default()
	showstopper_fill += delta / (t.showstopper_boost_recharge if geoff.is_boosted() else t.showstopper_recharge)
	if showstopper_fill >= 1.0:
		showstopper_fill = 0.0
		showstopper_charges += 1
		showstopper_changed.emit(showstopper_charges, showstopper_fill)


## The room a point is in (by bounds), or null. Called by every enemy for
## every member each tick: the rooms are collected once (they don't change
## while the level runs), not searched for in the whole tree each call.
func room_at(pos: Vector2) -> Room:
	for r in rooms():
		if r.has_point(pos):
			return r
	return null


## Every Room of the level (cached).
func rooms() -> Array[Room]:
	if _rooms.is_empty() or not is_instance_valid(_rooms[0]):
		_rooms.clear()
		for r in find_children("*", "Room", true, false):
			_rooms.append(r as Room)
	return _rooms


func _physics_process(_delta: float) -> void:
	if is_busy:
		return
	for m in band.members:
		if m.global_position.y > room_of_member(m).bounds.end.y + PIT_MARGIN:
			kill(m, &"pit")
			return
		if m.health.hp <= 0 and not m.is_dead:   # hit while a transition was running
			kill(m, &"hurt")
			return
	_update_interactables()


func room_of_member(member: BandMember) -> Room:
	return _member_room.get(member)


## Put `member` in `room` at `pos` (a story moment, e.g. Geoff wandered off).
func move_member(member: BandMember, room: Room, pos: Vector2) -> void:
	_member_room[member] = room
	member.respawn(pos, member.health.hp)


func members_in(room: Room) -> Array[BandMember]:
	var out: Array[BandMember] = []
	for m in band.members:
		if _member_room[m] == room:
			out.append(m)
	return out


# --- Death and respawn -----------------------------------------------------

func kill(member: BandMember, cause: StringName = &"hazard") -> void:
	if is_busy:
		return
	is_busy = true
	member_died.emit(member, cause)
	Audio.sfx(&"death", 0.0)
	get_tree().paused = true
	member.play_death()
	await get_tree().create_timer(DEATH_ANIM_TIME, true).timeout
	await SceneRouter.fade_out()
	if solo_respawn:
		_respawn_one(member)
	else:
		_respawn(room_of_member(member))
	get_tree().paused = false
	await SceneRouter.fade_in()
	is_busy = false
	respawned.emit()


## solo_respawn: just `member`, at their own checkpoint, full HP.
func _respawn_one(member: BandMember) -> void:
	var pos: Vector2 = _member_checkpoint.get(member, member.global_position)
	var room := room_at(pos)
	if room:
		_member_room[member] = room
	member.respawn(pos, member.health.max_hp, RESPAWN_GRACE)
	member.bark(&"death", true)
	_enter_room(room_of_member(band.active))
	band.camera.snap()


## Pause menu: put the active member's room back to how it was and everyone
## in it at the room's checkpoint.
func restart_room() -> void:
	if is_busy:
		return
	is_busy = true
	get_tree().paused = true
	await SceneRouter.fade_out()
	if solo_respawn:
		_respawn_one(band.active)
	else:
		_respawn(room_of_member(band.active))
	get_tree().paused = false
	await SceneRouter.fade_in()
	is_busy = false


func _respawn(room: Room) -> void:
	var cp: Dictionary = _checkpoints[room]
	room.reset_state()
	var group := members_in(room)
	var hp: Array = group.map(func(m: BandMember) -> int: return cp.hp.get(m, m.health.hp))
	band.place_group(group, cp.position, hp, RESPAWN_GRACE)
	_enter_room(room_of_member(band.active))
	band.camera.snap()


func activate_checkpoint(checkpoint: Checkpoint) -> void:
	_set_checkpoint(_room_of(checkpoint), checkpoint.global_position, checkpoint)
	if solo_respawn:                        # the active member and everyone within 6 tiles
		for m in band.members:
			if m == band.active or (room_of_member(m) == room_of_member(band.active) and (checkpoint.rally \
					or m.global_position.distance_to(checkpoint.global_position) <= checkpoint_radius_tiles * TILE)):
				_member_checkpoint[m] = checkpoint.global_position


func _set_checkpoint(room: Room, pos: Vector2, node: Checkpoint) -> void:
	var old: Dictionary = _checkpoints.get(room, {})
	if old.get("node"):
		old.node.is_current = false
	var hp := {}
	for m in members_in(room):
		hp[m] = m.health.hp
	_checkpoints[room] = {"position": pos, "hp": hp, "node": node}
	if node:
		node.is_current = true


# --- Doors and rooms -------------------------------------------------------

## Who goes through a door used by `member`: everyone in their room if they all
## stand together around `member`, otherwise only `member` (plus a lured member
## following them who is close enough, e.g. Geoff after the rolling papers).
func door_group(member: BandMember) -> Array[BandMember]:
	if doors_move_active_only:
		var only: Array[BandMember] = [member]
		return only
	var room_mates: Array[BandMember] = []
	for m in members_in(room_of_member(member)):
		if m == member or not band.asleep.has(m):   # someone asleep or waiting (Geoff) stays behind
			room_mates.append(m)
	var together := room_mates.all(func(m: BandMember) -> bool: return _close_to(m, member))
	if together:
		return room_mates
	var group: Array[BandMember] = [member]
	for f: BandMember in band.following:
		if band.following[f] == member and _close_to(f, member):
			group.append(f)
	return group


func _close_to(m: BandMember, member: BandMember) -> bool:
	return absf(m.global_position.x - member.global_position.x) <= group_radius_tiles * TILE \
		and absf(m.global_position.y - member.global_position.y) <= group_height_tiles * TILE


func go_through(door: Door, member: BandMember) -> void:
	if is_busy:
		return
	if door.target_scene != "":
		is_busy = true
		if door.set_flag == &"cafe_finished":
			get_tree().paused = true
			await GigResult.present(self)
			get_tree().paused = false
		elif door.set_flag == &"geoff_found":   # found him: the whole band goes back out together
			Game.party.assign(Game.MEMBERS)
		elif has_method(&"present_result"):     # a level with its own result screen (Sync Signal)
			get_tree().paused = true
			await call(&"present_result", door)
			get_tree().paused = false
		SceneRouter.go_to(door.target_scene, door.target_spawn)
		return
	var target := door.get_node_or_null(door.target_door) as Door
	if target == null:
		push_warning("Door %s has no target" % door.get_path())
		return
	var group := door_group(member)
	var room := _room_of(target)
	Audio.sfx(&"door")
	is_busy = true
	get_tree().paused = true
	await SceneRouter.fade_out()
	for m in group:
		_member_room[m] = room
		_member_checkpoint[m] = target.global_position
	band.place_group(group, target.global_position, [], 0.0)
	_set_checkpoint(room, target.global_position, null)   # entering a room = checkpoint
	_enter_room(room_of_member(band.active))
	band.camera.snap()
	get_tree().paused = false
	await SceneRouter.fade_in()
	is_busy = false


func _group_text(group: Array[BandMember], member: BandMember) -> String:
	if group.size() == band.members.size():
		return "whole band"
	if group.size() == 1:
		return "%s alone" % member.profile.display_name
	if group.size() == 2 and group[0] == member:
		return "%s + %s" % [member.profile.display_name, group[1].profile.display_name]
	return "group of %d" % group.size()


func _enter_room(room: Room) -> void:
	if room == current_room:
		return
	current_room = room
	band.camera.set_bounds(room.bounds)
	room_changed.emit(room)


func _on_active_changed(member: BandMember, _index: int) -> void:
	var room := room_of_member(member)
	if room and room != current_room:
		_enter_room(room)
		band.camera.snap()                  # cut to the other room


func _room_of(node: Node) -> Room:
	var n := node
	while n and not n is Room:
		n = n.get_parent()
	return n as Room


## Spawn requested by the scene we came from (SceneRouter.pending_spawn).
func _spawn_from_router() -> Node2D:
	if SceneRouter.pending_spawn == &"":
		for arg in OS.get_cmdline_user_args():     # dev: start at a node, -- --spawn=Bouncer
			if arg.begins_with("--spawn="):
				return find_child(arg.trim_prefix("--spawn="), true, false) as Node2D
		return null
	var node := find_child(String(SceneRouter.pending_spawn), true, false) as Node2D
	SceneRouter.pending_spawn = &""
	return node


# --- Interact --------------------------------------------------------------

func _update_interactables() -> void:
	var active := band.active
	var best: Interactable = null
	var best_d := INF
	for node in get_tree().get_nodes_in_group(&"interactable"):
		var it := node as Interactable
		if it.overlaps_body(active) and it.can_interact(active):
			var d := it.global_position.distance_squared_to(active.global_position)
			if d < best_d:
				best = it
				best_d = d
	if best != _highlighted:
		if _highlighted:
			_highlighted.set_highlighted(false)
		_highlighted = best
		if best:
			best.set_highlighted(true)
	if best is Door and best.locked and active.inventory.has(best.key_id):
		best.set_prompt_text("E  use keycard")
	elif best is Door and not best.locked and best.target_scene == "":
		best.set_prompt_text("E  " + _group_text(door_group(active), active))
	if Input.is_action_just_pressed("interact"):
		if best:
			best.interact(active, self)
		else:                               # nothing to interact with: use the selected item
			active.use_current_item()
