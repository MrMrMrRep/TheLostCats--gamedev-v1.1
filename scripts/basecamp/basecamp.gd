class_name Basecamp
extends Node2D
## Chapter D, "The Lost Cats" (docs/plan-lost-cats-basecamp.md): Joep alone in
## the Static, a camp round a broken Satellite Desk east of the tower. The
## Kingdom loop: by day he scavenges (ScrapPile), builds and upgrades
## (BuildPlot), explores east (Clear Signal Fragments, Static Sally's booth);
## at dusk the rifts open; at night Night Raiders walk in from both sides and
## chew on the Desk's shield (SignalShield), then on the buildings; at dawn
## what's left dissolves and the piles fill up again.
##
## One node in the Static map (scenes/world/static_map.tscn, Rooms/Road/Camp),
## everything of the camp under it. Off (Game flag `lost_cats` unset, chapters
## A-C): the road ends at the tower (the east wall stays, the room's bounds
## stop there) and the camp is freed. On: the van, Geordy and the gun pickup at
## the arrival go, the tower is sealed, the band is Joep alone with the gun, he
## wakes by the tower door (`wake`) until he walks into the village
## (`found_x`: flag `camp_found`), then day 1 starts. The level flag
## `camp_found` (level selection) starts there.
## Numbers: BasecampConfig (resources/config/basecamp_config.tres).

signal phase_changed(phase: int, day: int)
signal resources_changed(res: Dictionary)
signal said(who: String, text: String)
signal banner(text: String, sub: String)

enum Phase { NONE, DAY, DUSK, NIGHT, DAWN }

const LOST_CATS := &"lost_cats"             # Game flag: Chapter D (the camp is on)
const FOUND := &"camp_found"                # Game / level flag: the camp is set up
const SALLY_FREED := &"sally_freed"
const SALLY_HOME := &"sally_home"
const JOEP := &"joep"
const FREQ_GUN := preload("res://resources/items/freq_gun.tres")
const PHASE_NAMES := ["", "DAY", "DUSK", "NIGHT", "DAWN"]
const RES_KINDS: Array[StringName] = [&"scrap", &"wire", &"tubes", &"fragments"]

const WAKE_LINES := [
	[0.6, "Joep", "...ugh. My head."],
	[3.2, "Joep", "What happened? Where's the rest?"],
	[6.0, "Joep", "Nikki? Geoff? Jay?! ...Germ?"],
	[9.0, "Joep", "The door's shut. It won't budge."],
	[11.8, "", "Find shelter. The road goes on east, past the tower."],
]
const VAN_GONE_LINES := [
	[0.0, "Joep", "This is where we parked. The van's gone."],
	[2.8, "Joep", "Geordy's gone too. Just tyre tracks... going east."],
]
const FOUND_LINES := [
	[0.0, "Joep", "Houses. Old ones. Nobody's been here for years."],
	[2.8, "Joep", "...and that's our van! The bonnet's up. Somebody started fixing it."],
	[5.8, "Joep", "Looks like they left in a hurry."],
	[8.4, "Joep", "That dish still hums. Maybe it can keep the static out."],
	[11.0, "", "Set up camp. Scavenge by day (E at a pile), build at the plots, hold the shield at night."],
]

@export var desk: NodePath                  ## the Satellite Desk (a BuildPlot, kind desk)
@export var west_rift: NodePath             ## where the raiders come from (Node2D, west)
@export var east_rift: NodePath             ## ... and east
@export var wake: NodePath                  ## Joep wakes here (by the tower door)
@export var camp_start: NodePath            ## level selection "the basecamp": he starts here
@export var east_wall: NodePath             ## chapters A-C: the road ends at the tower
@export var road: NodePath                  ## the map's room
@export var tower_door: NodePath            ## sealed in Chapter D
@export var hide_in_d: Array[NodePath] = [] ## the arrival's van, Geordy, the gun pickup
@export var sally: NodePath                 ## Static Sally (LevelNpc) in her booth
@export var road_end_before := 9600.0       ## chapters A-C: the room ends here
@export var found_x := 12080.0              ## walking past this: the camp is found
@export var van_spot_x := 2600.0            ## west of this: the arrival's van spot, empty

var cfg: BasecampConfig
var level: Level
var active := false                         # Chapter D
var phase := Phase.NONE
var day := 0
var phase_left := 0.0
var night_t := 0.0
var res := {&"scrap": 0, &"wire": 0, &"tubes": 0, &"fragments": 0}
var shield_hp := 0.0
var shield_broken := false
var nights_lost := 0
var plots: Array = []                       # every BuildPlot
var piles: Array = []                       # every ScrapPile
var raiders: Array = []                     # alive NightRaiders
var desk_plot: BuildPlot
var shield: SignalShield
var hud: BasecampHud

var _spawns: Array = []                     # [t, kind, side], due this night, sorted
var _scrap_carry := 0.0                     # the Bench's bonus, the fractions
var _hp_carry := 0.0
var _lines: Array = []                      # [at, who, text] still to say
var _line_t := 0.0
var _saw_van_gone := false
var _tint: CanvasModulate


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	cfg = BasecampConfig.current()
	level = _level()
	active = bool(Game.get_flag(LOST_CATS))
	var room := get_node_or_null(road) as Room
	if not active:
		if room:                            # the road ends at the tower
			room.bounds = Rect2i(room.bounds.position, Vector2i(int(road_end_before), room.bounds.size.y))
		queue_free()
		return
	var wall := get_node_or_null(east_wall)
	if wall:
		wall.queue_free()
	for p in hide_in_d:
		var n := get_node_or_null(p)
		if n:
			n.queue_free()
	var door := get_node_or_null(tower_door) as Door
	if door:
		door.locked = true
		door.set(&"_start_locked", true)    # a respawn's reset keeps it shut
		door.key_id = &"no_such_key"
		door.locked_text = "Sealed. Something on the other side hums."
	if level:
		var spawn := get_node_or_null(camp_start if Game.get_flag(FOUND) else wake)
		if spawn:
			level.start_spawn = level.get_path_to(spawn)
	for n in find_children("*", "BuildPlot", true, false):
		plots.append(n)
		n.camp = self
		if n.kind == &"desk":
			desk_plot = n
	if get_node_or_null(desk) is BuildPlot:
		desk_plot = get_node(desk)
	for n in find_children("*", "ScrapPile", true, false):
		piles.append(n)
		n.camp = self
	for n in find_children("*", "ClearFragment", true, false):
		n.camp = self
	for n in find_children("*", "StaticRift", true, false):
		n.camp = self
	shield = SignalShield.new()
	shield.name = "Shield"
	shield.camp = self
	add_child(shield)
	if desk_plot:
		shield.position = desk_plot.position
	_begin.call_deferred()


func _level() -> Level:
	var n := get_parent()
	while n and not n is Level:
		n = n.get_parent()
	return n as Level


## After the Level's own _ready: the band is there now.
func _begin() -> void:
	if level == null:
		return
	level.band.keep_only([JOEP])
	level.hud.rebind(level.band)
	var joep := level.band.member_by_id(JOEP)
	if joep and not joep.inventory.has(FREQ_GUN.id):
		joep.add_item(FREQ_GUN)
	level.member_died.connect(_on_member_died)
	_tint = CanvasModulate.new()
	_tint.color = Color.WHITE
	level.add_child(_tint)
	hud = BasecampHud.new()
	hud.camp = self
	level.add_child(hud)
	var start := get_node_or_null(camp_start if Game.get_flag(FOUND) or level.flag(FOUND) else wake) as Node2D
	if start:
		level.band.place_at(start.global_position)
	if Game.get_flag(FOUND) or level.flag(FOUND):
		found(false)
	else:
		if joep:
			joep.health.restore(1)          # hurt: whatever happened at the door
		_say_lines(WAKE_LINES)


func joep() -> BandMember:
	return level.band.member_by_id(JOEP) if level else null


## Who the raiders can hurt.
func cats() -> Array:
	var out := []
	if level:
		for m in level.band.members:
			if not m.is_dead:
				out.append(m)
	return out


# --- The story bits -------------------------------------------------------------------------

func _say_lines(lines: Array) -> void:
	_lines = lines.duplicate()
	_line_t = 0.0


func say(who: String, text: String) -> void:
	said.emit(who, text)


## The village is found: day 1 (story: the lines; level selection: quietly).
func found(story := true) -> void:
	if phase != Phase.NONE:
		return
	Game.set_flag(FOUND)
	for k in cfg.start_res:
		res[StringName(k)] = int(res.get(StringName(k), 0)) + int(cfg.start_res[k])
	resources_changed.emit(res)
	shield_hp = shield_max()
	var j := joep()
	if j:
		j.health.restore(j.health.max_hp)
	if level and desk_plot:                 # knocked out: he wakes at the Desk
		level._set_checkpoint(level.room_of_member(j), desk_plot.global_position + Vector2(-24, 0), null)
		_full_hp_checkpoint()
	if story:
		_say_lines(FOUND_LINES)
	day = 1
	_set_phase(Phase.DAY)


func _full_hp_checkpoint() -> void:
	var j := joep()
	if j == null or level == null:
		return
	var cp: Dictionary = level._checkpoints.get(level.room_of_member(j), {})
	if cp.has("hp"):
		cp.hp[j] = j.health.max_hp


func _on_member_died(member: BandMember, _cause: StringName) -> void:
	if phase == Phase.NONE:
		return
	var lost := int(floor(int(res[&"scrap"]) * cfg.knockout_scrap_loss))
	res[&"scrap"] = int(res[&"scrap"]) - lost
	resources_changed.emit(res)
	if level and desk_plot:
		level._set_checkpoint(level.room_of_member(member), desk_plot.global_position + Vector2(-24, 0), null)
	_full_hp_checkpoint()
	say("", "Joep's knocked out. He comes to at the Desk.%s" % ((" Lost %d scrap." % lost) if lost > 0 else ""))


## Static Sally's panel is rewired (SignalHackPanel target).
func on_hacked(_panel: Node) -> void:
	Game.set_flag(SALLY_FREED)
	var s := get_node_or_null(sally) as LevelNpc
	if cot_ready():
		if s:
			s.say("Free! A camp, with a bed? I'm coming. I'll broadcast for you.", 3.0)
		_move_sally_home.call_deferred()
	else:
		if s:
			s.lines = PackedStringArray(["Free! Thank you, love.",
				"Got a bed at your camp? Build a Signal Cot and I'll come and broadcast for you.",
				"A cot, love. Then I'm all yours."])
			s.say("Free! Got a bed at your camp? Build me a Signal Cot and I'll broadcast for you.", 3.4)


func cot_ready() -> bool:
	return _first(&"cot") != null


func _first(kind: StringName) -> BuildPlot:
	for p: BuildPlot in plots:
		if p.kind == kind and p.tier > 0:
			return p
	return null


func _move_sally_home() -> void:
	var s := get_node_or_null(sally) as LevelNpc
	var cot := _first(&"cot")
	if s == null or cot == null or Game.get_flag(SALLY_HOME):
		return
	Game.set_flag(SALLY_HOME)
	s.global_position = cot.global_position + Vector2(18, 0)
	s.lines = PackedStringArray(["...kssh... this is Static Sally, live from the camp. Keep your heads down out there.",
		"I'm on the air all night, love. The shield heals faster while I broadcast.",
		"Find the others. Your band. I can hear them, faint, on the far bands."])
	var panel := s.get_parent().get_node_or_null("SallyPanel")
	if panel:
		panel.queue_free()
	say("", "Static Sally moved into the camp. Her broadcast heals the shield (+%.1f/s)." % cfg.sally_regen)
	Audio.sfx(&"hack_success")


func sally_on_air() -> bool:
	return Game.get_flag(SALLY_HOME) and cot_ready()


# --- Resources ------------------------------------------------------------------------------

func has(cost: Dictionary) -> bool:
	for k in cost:
		if int(res.get(StringName(k), 0)) < int(cost[k]):
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not has(cost):
		return false
	for k in cost:
		res[StringName(k)] = int(res[StringName(k)]) - int(cost[k])
	resources_changed.emit(res)
	return true


func gain(kind: StringName, n := 1) -> void:
	res[kind] = int(res.get(kind, 0)) + n
	resources_changed.emit(res)
	if kind == &"fragments":
		shield_hp = minf(shield_hp + cfg.fragment_shield, shield_max())


## Scrap from a pile, with the Bench's bonus (fractions carry over).
func pile_scrap(n: int) -> int:
	var bench := _best(&"bench")
	var bonus: float = cfg.bench_bonus[bench - 1] if bench > 0 else 0.0
	_scrap_carry += n * (1.0 + bonus)
	var whole := int(floor(_scrap_carry))
	_scrap_carry -= whole
	return whole


## Drops: little bits that fly to Joep (ResourceDrop).
func spill(drops: Dictionary, pos: Vector2) -> void:
	for k in drops:
		for i in int(drops[k]):
			var d := ResourceDrop.new()
			d.kind = StringName(k)
			d.camp = self
			add_child(d)
			d.global_position = pos
			d.velocity = Vector2(randf_range(-60, 60), randf_range(-130, -80))


## "12 scrap · 3 wire" (what's in `cost`).
static func cost_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for k in [&"scrap", &"wire", &"tubes"]:
		if cost.has(String(k)) or cost.has(k):
			parts.append("%d %s" % [int(cost.get(String(k), cost.get(k, 0))), k])
	return " · ".join(parts)


## What's short of `cost`: "12 scrap" or "".
func short_text(cost: Dictionary) -> String:
	var parts := PackedStringArray()
	for k in cost:
		var miss := int(cost[k]) - int(res.get(StringName(k), 0))
		if miss > 0:
			parts.append("%d %s" % [miss, k])
	return " · ".join(parts)


# --- The shield -----------------------------------------------------------------------------

func _best(kind: StringName) -> int:
	var t := 0
	for p: BuildPlot in plots:
		if p.kind == kind:
			t = maxi(t, p.tier)
	return t


func desk_tier() -> int:
	return desk_plot.tier if desk_plot else 0


func desk_x() -> float:
	return desk_plot.global_position.x if desk_plot else global_position.x


func shield_max() -> float:
	var m: float = cfg.desk_hp[desk_tier()]
	for p: BuildPlot in plots:
		if p.kind == &"antenna" and p.tier > 0:
			m += cfg.antenna_hp[p.tier - 1]
		elif p.kind == &"vanbay" and p.tier > 0:
			m += cfg.van_bay_shield
	return m + int(res[&"fragments"]) * cfg.fragment_shield


func shield_regen() -> float:
	return cfg.desk_regen[desk_tier()] + (cfg.sally_regen if sally_on_air() else 0.0)


func shield_radius() -> float:
	var k := 1.0
	for p: BuildPlot in plots:
		if p.kind == &"antenna" and p.tier > 0:
			k += cfg.antenna_radius[p.tier - 1]
	return cfg.desk_radius[desk_tier()] * k


func shield_up() -> bool:
	return not shield_broken and shield_hp > 0.0


## In the shield's reach (where plots can be built).
func in_signal(x: float) -> bool:
	return absf(x - desk_x()) <= shield_radius() + 6.0


func damage_shield(amount: float) -> void:
	if shield_broken or amount <= 0.0:
		return
	shield_hp = maxf(shield_hp - amount, 0.0)
	if shield:
		shield.hit()
	if shield_hp <= 0.0:
		shield_broken = true
		Audio.sfx(&"static_burst")
		banner.emit("THE SHIELD IS DOWN", "Keep them off the buildings and the Desk")


## A building was built, upgraded or lost a tier: the shield's numbers follow.
func on_built(plot: BuildPlot) -> void:
	shield_hp = minf(shield_hp, shield_max())
	if plot.kind == &"desk" and shield:
		shield.position = plot.position
	if plot.kind == &"cot" and plot.tier > 0 and Game.get_flag(SALLY_FREED) and not Game.get_flag(SALLY_HOME):
		_move_sally_home()


## The nearest standing building on a raider's way in (side -1: from the
## west), else the Desk.
func breach_target(x: float, side: float) -> BuildPlot:
	var best: BuildPlot = null
	var best_d := INF
	for p: BuildPlot in plots:
		if p == desk_plot or not p.standing():
			continue
		var px := p.global_position.x
		if signf(px - desk_x()) != side and not is_equal_approx(px, desk_x()):
			continue                        # on the other side of the camp
		var d := absf(px - x)
		if (px - x) * -side >= -p.half_width() and d < best_d:
			best = p
			best_d = d
	return best if best else desk_plot


## The Desk's HP ran out: the night is lost.
func desk_fell() -> void:
	if phase != Phase.NIGHT:
		return
	nights_lost += 1
	var lost := int(floor(int(res[&"scrap"]) * cfg.night_lost_scrap_loss))
	res[&"scrap"] = int(res[&"scrap"]) - lost
	resources_changed.emit(res)
	banner.emit("THE DESK HAS FALLEN", "The static takes %d scrap. Hold on till dawn..." % lost)
	Audio.sfx(&"break")
	_set_phase(Phase.DAWN)


# --- The day ------------------------------------------------------------------------------

func _set_phase(p: Phase) -> void:
	phase = p
	match p:
		Phase.DAY:
			phase_left = cfg.day_seconds
			banner.emit("DAY %d" % day, "Scavenge, build, explore")
		Phase.DUSK:
			phase_left = cfg.dusk_seconds
			banner.emit("DUSK", "The rifts are opening. Get back to the shield")
			Audio.sfx(&"radio_glitch")
		Phase.NIGHT:
			phase_left = cfg.night_seconds
			night_t = 0.0
			_spawns.clear()
			for e: Array in cfg.wave(day):
				for i in int(e[3]):
					_spawns.append([float(e[0]) + i * cfg.spawn_gap, StringName(e[1]), float(e[2])])
			_spawns.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
			banner.emit("NIGHT %d" % day, "Hold the shield")
			Audio.sfx(&"carrier_tone")
		Phase.DAWN:
			phase_left = cfg.dawn_seconds
			_spawns.clear()
			for r: NightRaider in raiders.duplicate():
				if is_instance_valid(r):
					r.dissolve()
			raiders.clear()
	phase_changed.emit(phase, day)


func _process(delta: float) -> void:
	if not active or level == null:
		return
	_story(delta)
	if phase == Phase.NONE:
		var j := joep()
		if j:
			if not _saw_van_gone and j.global_position.x < van_spot_x:
				_saw_van_gone = true
				_say_lines(VAN_GONE_LINES)
			if j.global_position.x >= found_x:
				found()
		return
	phase_left -= delta
	if phase == Phase.NIGHT:
		_night(delta)
	if not (phase == Phase.NIGHT and shield_broken):
		shield_hp = minf(shield_hp + shield_regen() * delta, shield_max())
	_heal(delta)
	_update_tint()
	if phase_left <= 0.0:
		match phase:
			Phase.DAY:
				_set_phase(Phase.DUSK)
			Phase.DUSK:
				_set_phase(Phase.NIGHT)
			Phase.NIGHT:
				_set_phase(Phase.DAWN)
			Phase.DAWN:
				_dawn()


func _night(delta: float) -> void:
	night_t += delta
	while not _spawns.is_empty() and _spawns[0][0] <= night_t:
		var e: Array = _spawns.pop_front()
		spawn_raider(e[1], e[2])
	raiders = raiders.filter(func(r: NightRaider) -> bool: return is_instance_valid(r) and r.alive)
	if _spawns.is_empty() and raiders.is_empty() and phase_left > cfg.quiet_night_cut:
		phase_left = cfg.quiet_night_cut   # all quiet: dawn comes early


func spawn_raider(kind: StringName, side: float) -> NightRaider:
	var r := NightRaider.new()
	r.kind = kind
	r.camp = self
	r.side = side
	var rift := get_node_or_null(west_rift if side < 0.0 else east_rift) as Node2D
	add_child(r)
	var x := rift.global_position.x if rift else desk_x() + side * 1000.0
	r.global_position = Vector2(x + randf_range(-10, 10), desk_plot.global_position.y if desk_plot else global_position.y)
	raiders.append(r)
	return r


func _dawn() -> void:
	day += 1
	shield_broken = false
	shield_hp = maxf(shield_hp, shield_max() * 0.25)
	for p: BuildPlot in plots:
		p.repair()
	for p: ScrapPile in piles:
		p.refill()
	Audio.sfx(&"fragment")
	_set_phase(Phase.DAY)


## Inside the shield by day, Joep gets his breath back.
func _heal(delta: float) -> void:
	var j := joep()
	if j == null or phase != Phase.DAY or not in_signal(j.global_position.x):
		return
	_hp_carry += cfg.camp_hp_regen * delta
	if _hp_carry >= 1.0:
		_hp_carry -= 1.0
		j.health.heal(1)


## 0 by day .. 1 at night (the tint, the rifts).
func darkness() -> float:
	match phase:
		Phase.DUSK:
			return 0.5 * (1.0 - phase_left / cfg.dusk_seconds)
		Phase.NIGHT:
			return minf(1.0, 0.5 + 0.5 * (cfg.night_seconds - phase_left) / 4.0)
		Phase.DAWN:
			return clampf(phase_left / cfg.dawn_seconds, 0.0, 1.0)
	return 0.0


func _update_tint() -> void:
	if _tint == null:
		return
	var k := darkness()
	_tint.color = cfg.day_tint.lerp(cfg.dusk_tint, minf(k * 2.0, 1.0)).lerp(cfg.night_tint, maxf(k * 2.0 - 1.0, 0.0))


func _story(delta: float) -> void:
	if _lines.is_empty():
		return
	_line_t += delta
	while not _lines.is_empty() and _lines[0][0] <= _line_t:
		var l: Array = _lines.pop_front()
		say(l[1], l[2])
