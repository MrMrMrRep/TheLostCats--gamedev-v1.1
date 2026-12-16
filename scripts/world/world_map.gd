class_name WorldMap
extends Node2D
## The calm side of the game: Amsterdam left and right of the studio. The active
## member leads; the others trail behind on the leader's exact path (Kingdom
## Eighties style). No switching, no deaths. Bikes (whole band rides, off
## anywhere) and the band van (fast, only at P signs) move the band; doors lead
## into levels; Geordy gives the tour quest. The camera zoom tells you where
## you are: 3x at the studio, 2x in the city, 1x driving the van in town and
## 0.5x on the road outside town (birds fly by). Zoom changes ease slowly (slower still while driving) and
## the view height follows, so the canal stays in shot.

const GROUND_Y := 288.0
const COLOR_GRADE := preload("res://scripts/world/color_grade.gd")
const INTERACT_COOLDOWN := 0.3
const FEET_DROP := 3.0                      # world px the band is drawn below the street line (they walk on the pavement)
const EDGE_MARGIN := 30.0                   # vehicles stop this far from a road block
const WATER_LINE := GROUND_Y + 36.0         # top of the canal (a brick quay wall shows above it)
# Tuning lives in resources/config/ (edit in the inspector, see
# docs/editing-the-world.md): the camera in map_camera_config.tres, the band's
# walk in band_map_config.tres, the bikes and the van in vehicle_config.tres.
# On foot and on the bikes the zoom follows the band's tempo, not the place:
# close when strolling or standing, further out the faster they go, and
# always wide enough for the group (a straggler may drop out of frame). In the
# van the view stays close wherever you drive; only the road trip proper (west
# of the ScenicFrom marker, past the last windmill) opens up, very slowly.

@export var map_width := 3840               ## east end of the map (world x)
@export var start_spawn: NodePath
@export var map_min := 0.0                  ## west end of the map (the cow land goes below 0)

# Rule lines, read from the markers in the Markers folder (drag them in the editor).
var town := Vector2(1100, 3640)             # TownWest..TownEast: the city (no birds)
var city_limit := Vector2.ZERO              # SpeedLimitStart..SpeedLimitEnd: the van keeps to city_speed
var foot_limit := -100000.0                 # FootLimit: west of it is motorway; no walking or cycling
var scenic_from := -100000.0                # ScenicFrom: west of it the road trip opens up
var road_from := -100000.0                  # RoadTransition: the city street begins (west of it: motorway)

var cam_cfg: MapCameraConfig:
	get: return MapCameraConfig.current()
var band_cfg: BandMapConfig:
	get: return BandMapConfig.current()
var veh_cfg: VehicleConfig:
	get: return VehicleConfig.current()

var leader: BandMember
var followers: Array[BandMember] = []
var party: Array[BandMember] = []           # the members out on the map (Game.party, chosen at the base)
var vehicle: Vehicle                        # the one the band is using, or null on foot
var talking := false
var cutscene := false                       # a story scene (WorldIntro) runs the band and the camera
var zoom := 3.0
var _zoom_goal := 3.0                       # where the zoom is heading (set on the physics tick)
var _zoom_time := 1.0                       # ...in about this many seconds (MapCameraConfig)
var _zoom_v := 0.0                          # zoom per second right now (the glide eases in and out)
var radio: VanRadio
var day: WorldDayCycle                      # the clock, the night tint and lights

var _fstate := {}                           # BandMember -> {v, gap, pause, walked, next_pause}
var _bikes := {}                            # BandMember -> BikeSprite (placeholder for members without bike art)
var _lamps := {}                            # BandMember -> NightGlow (bike lights)
var _ride_time := 0.0
var _pace := 1.0                            # 1 walking, BandMapConfig.sprint_factor while sprinting
var _cooldown := 0.0
var _highlighted: Interactable
var _min_x := 0.0
var _max_x := 0.0
var _tempo := 0.0                           # 0 standing .. 1 full speed (eases down slowly)
var _spread := 0.0                          # px from the front member to the back one framed
var _focus: Node2D                          # what the camera follows on foot / on the bikes
var _idle_cam := 0.0                        # seconds the band has stood still (camera wander)
var _foot_note := 0.0                       # cooldown for the "no walking/cycling" line
var _lane_y := 0.0                          # the van's tyre line (world px below the street line)
var _van_side: int = RoadLanes.Side.LEFT    # the motorway lane it's in
var _overtaking := false                    # in the other lane, passing something
const VAN_HALF := 40.0                      # world px from the van's middle to its bumper
const TILT_LIFT := 34.0                     # world px the farthest layer rises at 70% (half as much again at 55%)
const TILT_WATER := 22.0                    # ... and how much more water shows
const VAN_Z := 2                            # traffic behind the van draws at 1, in front of it at 3 (WorldTraffic)
var _drift := 0.0                           # current sideways drift of the shot
var jamming := false                        # standing still a long while: lined up, playing together
var _still := 0.0                           # seconds the band has stood still (for the jam)
var _jam_spots := {}                        # BandMember -> world x in the line-up
var _jam_playing := false

@onready var band: Band = $Band
@onready var hud: MapHud = $MapHud
@onready var dialogue: DialogueBox = $DialogueBox
@onready var birds: WorldBirds = get_node_or_null("Birds")
var cats: Array[WorldCats] = []             # street cats, both sides of the pavement


static func of(node: Node) -> WorldMap:
	return node.get_tree().get_first_node_in_group(&"world_map") as WorldMap


func _ready() -> void:
	add_to_group(&"world_map")
	var keep: Array[Node] = [band]
	WorldPalette.snap_tree(self, keep)      # style v3: everything on the 32 colours (not the band)
	if get_node_or_null("Buildings/Backyard") == null:
		var yard := WorldBackyard.new()
		yard.name = "Backyard"
		$Buildings.add_child(yard)
	COLOR_GRADE.attach(self)                # teal sky and haze towards a clear azure; at night the bloom
	WorldAtmosphere.attach(self)            # morning mist, the sunset glow, rain (WorldWeather)
	var weather := WorldWeather.new()
	weather.name = "Weather"
	add_child(weather)
	var canal := WorldCanalLife.new()       # boats and birds on the canal, floating on the water
	canal.name = "CanalLife"
	canal.position = Vector2(0, GROUND_Y)
	canal.z_index = $Water.z_index
	add_child(canal)
	var front: Node = get_node_or_null("Houseboats")   # over the moored boats: it sails further out, nearer to us
	move_child(canal, (front if front else $Water).get_index() + 1)
	var plants := WorldWaterPlants.new()   # lily pads, duckweed, drifting leaves, reeds on the water
	plants.name = "WaterPlants"
	plants.water = $Water
	add_child(plants)
	move_child(plants, $Water.get_index() + 1)
	var details := WorldStreetDetails.new() # chimney smoke, flags, curtains, pigeons on the roofs
	details.name = "StreetDetails"
	details.map = self
	add_child(details)
	move_child(details, $Buildings.get_index() + 1)
	var city := WorldCityLife.new()         # terraces, kiosks, ads, light strings (over the buildings, behind the street furniture)
	city.name = "CityLife"
	city.position = Vector2(0, GROUND_Y)
	add_child(city)
	move_child(city, details.get_index() + 1)
	for s in [WorldCats.Side.BACK, WorldCats.Side.FRONT]:
		var c := WorldCats.new()            # cats on the pavement: behind the band, and on the quay side
		c.name = "Cats" if s == WorldCats.Side.BACK else "CatsFront"
		c.side = s
		c.position = Vector2(0, GROUND_Y)
		add_child(c)
		if s == WorldCats.Side.BACK:
			move_child(c, band.get_index())
		else:
			move_child(c, get_node("PeopleFront").get_index() + 1)
		cats.append(c)
	Audio.music(&"map_calm")
	_read_markers()
	zoom = cam_cfg.zoom_walk
	band.locked = true                      # no switching or gather on the map
	_focus = Node2D.new()
	_focus.name = "CameraFocus"
	add_child(_focus)
	radio = VanRadio.new()
	radio.name = "VanRadio"
	add_child(radio)
	radio.tuned.connect(hud.set_radio)
	day = WorldDayCycle.new()
	day.name = "DayCycle"
	add_child(day)
	day.hour_changed.connect(func(_h: float) -> void: hud.set_clock(day.clock_text()))
	hud.set_clock(day.clock_text())
	hud.skip_requested.connect(day.sleep)
	hud.time_shift_requested.connect(func(h: float) -> void:
		day.set_hour(Game.time_of_day + h)
		hud.set_clock(day.clock_text()))
	hud.switch_requested.connect(func() -> void: get_node(^"/root/TouchPad").tap(&"switch_next"))
	hud.inventory_requested.connect(func() -> void: InventoryPopup.open(leader, self))
	var cam := band.camera
	cam.zoom_by_scene = true                # the map sets the zoom, the player's (+ / -) on top
	Game.view_zoom_moved.connect(func(_z: float) -> void: _apply_zoom())
	cam.position_smoothing_speed = cam_cfg.smoothing_speed
	cam.deadzone = cam_cfg.deadzone
	cam.look_ahead = cam_cfg.walk_look_ahead
	cam.sticky_look = true                  # stopping doesn't swing the view back
	cam.set_bounds(Rect2i(int(map_min), -10000, int(map_width - map_min), 20000))
	for m in band.members:
		if Game.in_party(m.profile.id) and not Game.missing(m.profile.id):
			party.append(m)
		else:                               # stays at the base (or is lost: Geoff, till the band finds him)
			m.visible = false
			m.process_mode = Node.PROCESS_MODE_DISABLED
			m.global_position = Vector2(-100000, GROUND_Y)
	if party.is_empty():
		party.append(band.members[0])
		party[0].visible = true
		party[0].process_mode = Node.PROCESS_MODE_INHERIT
	if not party.has(band.active):
		band.switch_to(band.members.find(party[0]), true)
	leader = band.active
	for m in party:
		GameFeel.hook_member(m, self)
		m.speed_scale = band_cfg.walk_speed / m.profile.run_speed()
		m.map_mode = true                   # walk and jump; skills are for the levels
		m.show_name_tag = false
		m.name_tag.visible = false
		BikeRiders.ensure(m)                # bike_pedal / bike_roll for everyone
		m.sprite.position.y += FEET_DROP    # feet on the pavement, not on its back edge
		var bike := BikeSprite.new()
		bike.z_index = 1
		bike.visible = false
		bike.position.y += FEET_DROP
		m.add_child(bike)
		_bikes[m] = bike
		_lamps[m] = NightGlow.attach(m)     # bike lights at night
		var bc := band_cfg
		_fstate[m] = {"v": 0.0, "gap": 0.0, "pause": 0.0, "walked": 0.0,
			"next_pause": randf_range(bc.pause_every.x, bc.pause_every.y), "ride_gap": 0.0,
			"jitter": randf_range(-1.0, 1.0), "phase": randf() * TAU, "sway": randf_range(0.15, 0.3)}
		m.fidget_after = INF                # on the map they play together (_update_jam)
	_line_up(party.filter(func(m: BandMember) -> bool: return m != leader))
	_min_x = map_min + EDGE_MARGIN
	_max_x = map_width - EDGE_MARGIN
	for b in find_children("*", "RoadBarrier", true, false):
		if b.global_position.x < (map_min + map_width) / 2.0:
			_min_x = maxf(_min_x, b.global_position.x + EDGE_MARGIN)
		else:
			_max_x = minf(_max_x, b.global_position.x - EDGE_MARGIN)
	for v in vehicles():
		v.restore_position()
		if v.kind == Vehicle.Kind.VAN:      # parked along the kerb, in front of the band and the pavement
			v.z_index = VAN_Z
			radio.van = v                   # its radio plays on from where it's parked
			_lane_y = RoadLanes.park_y(v.global_position.x)
			v.global_position.y = GROUND_Y + _lane_y
	var spawn := _spawn_from_router()
	if spawn == null:
		spawn = get_node(start_spawn)
	zoom = target_zoom_at(spawn.global_position.x)
	_zoom_goal = zoom
	_apply_zoom()
	place_band(spawn.global_position.x, 1.0)
	if Game.get_flag(&"by_the_van"):        # the van's loaded (storage): out on the street beside it, to get in
		Game.set_flag(&"by_the_van", false)
		for v in vehicles():
			if v.kind == Vehicle.Kind.VAN:
				place_band(v.global_position.x - 40.0, 1.0)
	hud.set_member(leader, band.members.find(leader))
	radio.listener = leader
	_update_vehicle_hint()
	if Game.get_flag(&"intro_pending") and not Game.get_flag(&"intro_seen"):
		var intro := WorldIntro.new()        # chapter A's opening scene
		intro.name = "Intro"
		intro.map = self
		add_child(intro)
		intro.play.call_deferred()
	MapCapture.from_args(self)              # dev: -- --capture=3:11800,... (screenshots, then quit)


## At night the street lamps light the band when they walk under one.
func _process(delta: float) -> void:
	for m in party:
		m.modulate = NightGlow.light_at(m.global_position)
	if not cutscene and is_physics_processing():   # (a cutscene or a capture steers the zoom itself)
		_glide_zoom(delta)


func _physics_process(delta: float) -> void:
	LiveConfig.poll()
	if cutscene:
		day.paused = true
		return
	day.paused = talking                    # time stands still during a conversation
	_cooldown = maxf(_cooldown - delta, 0.0)
	if talking:
		if vehicle == null:
			for m in followers:                 # stand and listen (and fidget)
				_fstate[m].v = 0.0
				m.animate_as_follower(0.0)
		_update_focus(delta)
		_update_zoom(delta)
		return
	if vehicle:
		_drive(delta)
	else:
		_switch_input()
	_update_jam(delta)
	_update_pace()
	_foot_note = maxf(_foot_note - delta, 0.0)
	if vehicle == null and leader.global_position.x < foot_limit:
		leader.global_position.x = foot_limit # on foot: the motorway starts here
		leader.velocity.x = maxf(leader.velocity.x, 0.0)
		_foot_warning(leader)
	if vehicle and vehicle.kind == Vehicle.Kind.BIKES:
		_ride_followers(delta)              # riding: a loose group, each at their own pace
	elif vehicle == null and not jamming:
		_walk_followers(delta)              # walking: each follows at their own pace
	_update_bike_lights()
	_update_focus(delta)
	_update_zoom(delta)
	_touch_buttons()
	_update_interact()


# --- Story scenes (WorldIntro) ----------------------------------------------

## The camera looks at world x `x` (a cutscene steers it).
func focus_on(x: float, instant := false) -> void:
	_focus.global_position = Vector2(x, GROUND_Y)
	if instant:
		band.camera.follow(_focus, true)


func apply_view() -> void:
	_apply_zoom()


func end_cutscene() -> void:
	cutscene = false
	_zoom_goal = zoom                       # carry on from the film's zoom, at rest
	_zoom_v = 0.0
	leader.set_active(true)
	for m in followers:
		_fstate[m].v = 0.0
	_idle_cam = 0.0
	_cooldown = INTERACT_COOLDOWN


var _cut_riders := {}                       # BandMember -> true: on a bike in a cutscene


## Put `m` on a bike (or off it) for a cutscene.
func ride_sprite(m: BandMember, on: bool) -> void:
	if on:
		BikeRiders.mount(m)
		_cut_riders[m] = true
	else:
		if not _cut_riders.has(m):
			return
		BikeRiders.unmount(m)
		_cut_riders.erase(m)
	_bikes[m].visible = on and not JTCBike.has_bike_art(m)


func riding_sprite(m: BandMember) -> bool:
	return _cut_riders.has(m)


func pedal(m: BandMember, speed: float, pedalling: bool) -> void:
	JTCBike.ride(m, speed, veh_cfg.bikes_top_speed, pedalling)
	m.sprite.flip_h = m.facing < 0.0
	_bikes[m].facing = m.facing


# --- Zoom ------------------------------------------------------------------

func x_in(r: Vector2, x: float) -> bool:
	return x >= r.x and x <= r.y


func in_town(x: float) -> bool:
	return x >= town.x and x <= town.y


## Zoom the van wants at world x (on foot and on the bikes it's the tempo).
func target_zoom_at(x: float) -> float:
	if vehicle and vehicle.kind == Vehicle.Kind.VAN:
		if x < scenic_from:
			return cam_cfg.zoom_road
		return lerpf(cam_cfg.zoom_van_slow, cam_cfg.zoom_van, _tempo)
	return _tempo_zoom()


## On foot / bikes: between the slow and the moving zoom by tempo, never
## closer than what fits the group.
func _tempo_zoom() -> float:
	var on_bikes := vehicle != null and vehicle.kind == Vehicle.Kind.BIKES
	var c := cam_cfg
	var near := c.zoom_bike_slow if on_bikes else c.zoom_walk
	var far := c.zoom_bike if on_bikes else c.zoom_walk_moving
	return minf(lerpf(near, far, _tempo), ScreenFit.width(self) / (_spread + c.fit_margin))


## The camera aims at the middle of the group (members within focus_cap of the
## front), leading a little in the direction the band goes.
func _update_focus(delta: float, instant := false) -> void:
	if vehicle and vehicle.kind == Vehicle.Kind.VAN:
		return
	var c := cam_cfg
	var front := leader.global_position.x
	var lo := front
	var hi := front
	for m in followers:
		var mx := m.global_position.x
		if absf(mx - front) <= c.focus_cap:
			lo = minf(lo, mx)
			hi = maxf(hi, mx)
	var spread := hi - lo
	var goal := (lo + hi) / 2.0 + leader.facing * c.focus_lead * _tempo
	# Idle for long: drift slowly sideways, keeping the band (partly) in frame.
	var want_drift := 0.0
	if _idle_cam > c.idle_after:
		var t := _idle_cam - c.idle_after
		var room := maxf(0.0, ScreenFit.width(self) / zoom / 2.0 - 40.0)
		want_drift = sin(t * TAU / c.drift_period) * minf(room, c.drift_max) * clampf(t / 20.0, 0.0, 1.0)
	_drift = 0.0 if instant else lerpf(_drift, want_drift, 1.0 - exp(-delta * c.drift_ease))
	goal += _drift
	var k := 1.0 if instant else 1.0 - exp(-delta * c.focus_ease)
	_spread = lerpf(_spread, spread, k)
	_focus.global_position = Vector2(lerpf(_focus.global_position.x, goal, k), leader.global_position.y)


## Where the zoom should go and how quickly (on the physics tick, with the
## band's speed). The glide itself runs every drawn frame: _glide_zoom.
func _update_zoom(delta: float) -> void:
	var x := vehicle.global_position.x if vehicle else leader.global_position.x
	var c := cam_cfg
	var target := 0.0
	var time := 0.0
	if vehicle and vehicle.kind == Vehicle.Kind.VAN:
		var frac := clampf(absf(vehicle.velocity.x) / veh_cfg.city_speed, 0.0, 1.0)
		_tempo = frac if frac > _tempo else move_toward(_tempo, frac, delta / c.tempo_settle)
		target = target_zoom_at(x)
		time = c.zoom_out_time * 2.0 if target < zoom else c.zoom_in_time
		if x < scenic_from:
			time = c.scenic_time                # the road trip: open up slowly
	else:
		var speed := absf(vehicle.velocity.x) if vehicle else absf(leader.velocity.x)
		var ref := vehicle.top_speed() if vehicle else band_cfg.walk_speed * _pace
		var frac := clampf(speed / ref, 0.0, 1.0)
		# The tempo picks up at once and calms down slowly, so a short stop
		# doesn't make the view jump, and slowing down eases in over time.
		_tempo = frac if frac > _tempo else move_toward(_tempo, frac, delta / c.tempo_settle)
		target = _tempo_zoom()
		time = c.zoom_out_time if target < zoom else c.zoom_in_time
		_idle_cam = _idle_cam + delta if speed < 2.0 and not talking else 0.0
		if _idle_cam > c.idle_after:            # long idle: wander out, slowly
			target = c.zoom_idle
			time = c.idle_zoom_time
	_zoom_goal = target
	_zoom_time = time
	if birds:
		birds.active = not in_town(x)
		birds.focus_x = x
	for cat in cats:
		cat.focus_x = x


## The zoom glides to _zoom_goal every drawn frame (not on the physics tick, so
## it never stutters): it eases in, keeps going and eases out, and arrives in
## about _zoom_time seconds. No long tail of tiny creeping steps, which on pixel
## art reads as a low frame rate. A new goal on the way carries the speed over.
func _glide_zoom(delta: float) -> void:
	if zoom == _zoom_goal and _zoom_v == 0.0:
		_apply_zoom()
		return
	var r := smooth_damp(zoom, _zoom_goal, _zoom_v, _zoom_time / 3.0, delta)
	zoom = r.x
	_zoom_v = r.y
	if absf(zoom - _zoom_goal) < 0.0015 and absf(_zoom_v) < 0.01:
		zoom = _zoom_goal
		_zoom_v = 0.0
	_apply_zoom()


## A critically damped spring towards `goal` (as Unity's SmoothDamp): settles
## in about 3 x `smooth_time`, never overshoots. Returns (value, velocity).
static func smooth_damp(value: float, goal: float, velocity: float, smooth_time: float, delta: float) -> Vector2:
	var omega := 2.0 / maxf(smooth_time, 0.0001)
	var x := omega * delta
	var decay := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var change := value - goal
	var temp := (velocity + omega * change) * delta
	velocity = (velocity - omega * temp) * decay
	var out := goal + (change + temp) * decay
	if (goal - value > 0.0) == (out > goal):     # don't overshoot
		out = goal
		velocity = 0.0
	return Vector2(out, velocity)


## Camera zoom + view height: the street sits low, with a band of canal below.
func _apply_zoom() -> void:
	var cam := band.camera
	var z := zoom * Game.view_zoom_shown    # the player's zoom (+ / -, gliding) on top of the camera's own
	cam.zoom = Vector2(z, z)
	var view_h := 360.0 / z
	var c := cam_cfg
	# Zoomed out, the view tilts a little: the far layers rise (we see over the
	# roofs, further away) and the camera dips (more water). Zoomed in, the other way, half as much.
	var tilt := clampf((1.0 - Game.view_zoom_shown) / 0.3, -1.5, 1.5)   # 70%: 1, 55% and out: 1.5
	if tilt < 0.0:
		tilt *= 0.5
	WorldParallax.tilt = tilt * TILT_LIFT
	var water_visible := clampf(view_h * c.water_share, c.water_min, c.water_max) + tilt * TILT_WATER   # a strip of canal; facades get the rest
	cam.fixed_y = WATER_LINE + water_visible - view_h / 2.0


## The rule lines come from the markers in the Markers folder (missing
## markers keep the values above).
func _read_markers() -> void:
	town = Vector2(_marker_x(&"TownWest", town.x), _marker_x(&"TownEast", town.y))
	city_limit = Vector2(_marker_x(&"SpeedLimitStart", city_limit.x), _marker_x(&"SpeedLimitEnd", city_limit.y))
	foot_limit = _marker_x(&"FootLimit", foot_limit)
	scenic_from = _marker_x(&"ScenicFrom", scenic_from)
	road_from = _marker_x(&"RoadTransition", road_from)


func _marker_x(marker: StringName, fallback: float) -> float:
	var m := get_node_or_null(NodePath("Markers/" + marker)) as Node2D
	return m.global_position.x if m else fallback


func vehicles() -> Array[Vehicle]:
	var out: Array[Vehicle] = []
	for v in find_children("*", "Vehicle", true, false):
		out.append(v)
	return out


func at_parking(x: float) -> bool:
	for p in get_tree().get_nodes_in_group(&"parking"):
		if p.has_x(x):
			return true
	return false


## Put the band in a line ending at `x`, facing `facing`.
func place_band(x: float, facing: float) -> void:
	_end_jam()
	_still = 0.0
	leader.respawn(Vector2(x, GROUND_Y), leader.health.hp)
	leader.facing = facing
	for m in followers:                     # each stands at their own distance
		var st: Dictionary = _fstate[m]
		st.v = 0.0
		st.pause = 0.0
		m.global_position = Vector2(clampf(x - facing * st.gap, _min_x, _max_x), GROUND_Y)
		m.facing = facing
		m.velocity = Vector2.ZERO
		m.animate_as_follower(0.0)
	_idle_cam = 0.0
	_update_focus(0.0, true)
	band.camera.follow(_focus, true)


func _exit_tree() -> void:
	Audio.hush_music(false, 0.0)            # never carry a silenced van ride into a level
	var pad := get_node_or_null(^"/root/TouchPad")
	if pad:
		pad.set_context({})


## The phone pad shows what you can do here: on foot jump and E (named for
## what's in reach), on the bikes get off, in the van park and the radio.
func _touch_buttons() -> void:
	var pad := get_node_or_null(^"/root/TouchPad")
	if pad == null:
		return
	var labels := {&"pause": "II"}
	if vehicle and vehicle.kind == Vehicle.Kind.VAN:
		labels[&"use_item"] = "RADIO"
		if at_parking(vehicle.global_position.x):
			labels[&"interact"] = "PARK"
	elif vehicle:
		labels[&"interact"] = "OFF"
	else:
		labels[&"jump"] = "JUMP"
		var e := "E"
		if _highlighted is Vehicle:
			e = "RIDE" if _highlighted.kind == Vehicle.Kind.BIKES else "DRIVE"
		elif _highlighted is Npc:
			e = "TALK"
		elif _highlighted is StorageGate or _highlighted is WorldDoor:
			e = "OPEN" if _highlighted is StorageGate else "ENTER"
		labels[&"interact"] = e
	pad.set_context(labels)


# --- Vehicles --------------------------------------------------------------

func board(v: Vehicle, anywhere := false) -> void:
	if vehicle:
		return
	if v.kind == Vehicle.Kind.VAN and not anywhere and not at_parking(v.global_position.x):
		leader.show_text("The van only stops at P signs")
		return
	vehicle = v
	_lane_y = v.global_position.y - GROUND_Y
	v.occupied = true
	v.velocity = Vector2.ZERO
	v.facing = leader.facing
	leader.velocity = Vector2.ZERO
	leader.set_physics_process(false)
	var riding := v.kind == Vehicle.Kind.BIKES
	for m in party:
		m.visible = riding
		_bikes[m].visible = riding and not JTCBike.has_bike_art(m)
		if riding:
			BikeRiders.mount(m)
	if riding:                              # everyone gets on where they stand
		leader.global_position = v.global_position
		for m in followers:
			_fstate[m].v = 0.0
	if riding:
		band.camera.follow(_focus)
	else:
		band.camera.follow(v)
		band.camera.look_ahead = cam_cfg.drive_look_ahead
	if not riding:                          # in the van only the radio plays
		v.riders.clear()
		for m in [leader] + party.filter(func(x: BandMember) -> bool: return x != leader):
			v.riders.append(m.profile.frames_now())
		var geordie := _geordie()           # Geordy drives the van: he gets in too
		v.driver = geordie.sprite_frames if geordie else null
		if geordie:
			geordie.away = true
			geordie._update_presence()
		radio.power(true)
		Audio.hush_music(true)
		# The story: in with the gear (chapter A done), in with Geoff (chapter B done).
		var note := Story.boarded_van(party.any(func(m: BandMember) -> bool: return m.profile.id == &"geoff"))
		if note != "":
			leader.show_text(note)
	_cooldown = INTERACT_COOLDOWN
	_update_vehicle_hint()


## Geordy, the van's driver (the NPC by the storage).
func _geordie() -> Npc:
	return get_node_or_null("Places/Storage/Geordie") as Npc


func leave_vehicle() -> bool:
	if vehicle == null or _cooldown > 0.0:
		return false
	var v := vehicle
	if v.kind == Vehicle.Kind.VAN and not at_parking(v.global_position.x):
		_say_at(v, "Park at a P sign first")
		return false
	vehicle = null
	v.occupied = false
	radio.power(false)
	Audio.hush_music(false)
	v.velocity = Vector2.ZERO
	v.save_position()
	if v.kind == Vehicle.Kind.VAN:          # it pulls over to the kerb
		_lane_y = RoadLanes.park_y(v.global_position.x)
		create_tween().tween_property(v, "global_position:y", GROUND_Y + _lane_y, 0.5).set_trans(Tween.TRANS_SINE)
	for m in party:
		m.visible = true
		_bikes[m].visible = false
		BikeRiders.unmount(m)
	if v.kind == Vehicle.Kind.VAN and _geordie():   # back at his spot by the storage
		_geordie().away = false
		_geordie()._update_presence()
	leader.set_physics_process(true)
	if v.kind == Vehicle.Kind.BIKES:        # everyone gets off where they are; the bikes park by the leader
		leader.respawn(Vector2(v.global_position.x, GROUND_Y), leader.health.hp)
		leader.facing = v.facing
		for m in followers:
			_fstate[m].v = 0.0
			m.velocity = Vector2.ZERO
			m.animate_as_follower(0.0)
		_idle_cam = 0.0
		band.camera.follow(_focus)
	else:
		place_band(v.global_position.x - v.facing * 28.0, v.facing)
	band.camera.look_ahead = cam_cfg.walk_look_ahead
	_cooldown = INTERACT_COOLDOWN
	_update_vehicle_hint()
	return true


func _drive(delta: float) -> void:
	var dir := Input.get_axis("move_left", "move_right")
	var top := vehicle.top_speed()
	if vehicle.kind == Vehicle.Kind.VAN and x_in(city_limit, vehicle.global_position.x):
		top = minf(top, veh_cfg.city_speed)
	var lo := _min_x
	if vehicle.kind == Vehicle.Kind.BIKES:
		lo = maxf(lo, foot_limit)            # bikes stop at the motorway fork
		if vehicle.global_position.x <= lo + 0.5 and dir < 0.0:
			_foot_warning(vehicle)
	if vehicle.kind == Vehicle.Kind.VAN and dir != 0.0:
		top = _van_top(vehicle.global_position.x, signf(dir), top)
	vehicle.drive(dir, top, delta, lo, _max_x)
	# The van keeps to its lane (RoadLanes): the eastbound side going east, the
	# westbound side going west (turning around, it moves over), on the
	# motorway its own lane unless it's overtaking.
	if vehicle.kind == Vehicle.Kind.VAN:
		var vx := vehicle.global_position.x
		var lane := _choose_lane(vx, vehicle.facing)
		_lane_y = move_toward(_lane_y, lane, veh_cfg.lane_change * delta)
		vehicle.global_position.y = GROUND_Y + _lane_y
	# The leader rides along (visible on the bikes, hidden in the van).
	leader.global_position = vehicle.global_position
	leader.velocity = vehicle.velocity
	leader.facing = vehicle.facing
	leader.sprite.flip_h = vehicle.facing < 0.0
	if vehicle.kind == Vehicle.Kind.BIKES:
		JTCBike.ride(leader, vehicle.velocity.x, top, dir != 0.0)
	else:
		_set_anim(leader, &"idle")
	_bikes[leader].facing = vehicle.facing
	if vehicle.kind == Vehicle.Kind.VAN and Input.is_action_just_pressed("use_item"):
		radio.next_channel()
	if Input.is_action_just_pressed("interact"):
		leave_vehicle()


## The van's lane (a tyre line): its own (on the motorway VehicleConfig.van_lane),
## or, while it passes something slower ahead in it, the other lane (on the
## motorway the other lane its way, at the city's edges the oncoming one when
## it's clear; never in the one-lane centre). Back once it's past.
func _choose_lane(vx: float, dir: float) -> float:
	var own_side: int = veh_cfg.van_lane
	var own := RoadLanes.y(vx, dir, own_side)
	var alt := own
	match RoadLanes.section(vx):
		RoadLanes.Section.MOTORWAY:
			alt = RoadLanes.y(vx, dir, 1 - own_side)
		RoadLanes.Section.EDGE:
			alt = RoadLanes.y(vx, -dir)
	var speed := absf(vehicle.velocity.x)
	if alt == own or speed < 5.0:
		_overtaking = false
		return own
	var look := veh_cfg.overtake_look + speed * 0.8
	var cars := _cars_near(vx)
	if not _overtaking:
		var slow := _ahead(cars, vx, dir, own, look)
		if not slow.is_empty() and slow[2] * dir < speed - 5.0 and _lane_free(cars, vx, dir, alt, look):
			_overtaking = true
	elif _lane_free(cars, vx, dir, own, look) or not _lane_free(cars, vx, dir, alt, look * 0.5):
		_overtaking = false                 # past it (or something's coming): back in
	_van_side = (1 - own_side) if _overtaking else own_side
	return alt if _overtaking else own


func _cars_near(vx: float) -> Array:
	var cars := []
	for t in find_children("*", "WorldTraffic", false, false):
		cars += t.cars_between(vx - 400.0, vx + 400.0)
	return cars


## The nearest vehicle ahead of the van in lane `y` within `look` px: [x, y, velocity, half length] or [].
func _ahead(cars: Array, vx: float, dir: float, y: float, look: float) -> Array:
	var best := []
	var best_d := INF
	for c in cars:
		var d: float = (c[0] - vx) * dir - c[3] - VAN_HALF
		if c[2] * dir < -5.0 or c[4] == WorldTraffic.Kind.BIKE:   # oncoming, or a bike (it keeps to the side): they pass
			continue
		if absf(c[1] - y) < 3.0 and d > -VAN_HALF and d < look and d < best_d:
			best = c
			best_d = d
	return best


## Lane `y` has nothing in the way: ahead (oncoming traffic: twice as far, it
## closes in) or alongside / just behind.
func _lane_free(cars: Array, vx: float, dir: float, y: float, look: float) -> bool:
	for c in cars:
		if absf(c[1] - y) >= 3.0:
			continue
		var d: float = (c[0] - vx) * dir
		var reach: float = look * (2.0 if c[2] * dir < 0.0 else 1.0)
		if d > -veh_cfg.overtake_clear - c[3] - VAN_HALF and d < reach + c[3] + VAN_HALF:
			return false
	return true


## The van can't drive through what's ahead in its lane: it follows it.
func _van_top(vx: float, dir: float, top: float) -> float:
	var c := _ahead(_cars_near(vx), vx, dir, _lane_y, 140.0)
	if c.is_empty():
		return top
	var gap: float = (c[0] - vx) * dir - c[3] - VAN_HALF
	var their: float = maxf(c[2] * dir, 0.0)
	return minf(top, their + maxf(gap - 14.0, 0.0) * 1.5)


# --- Followers -------------------------------------------------------------

## On foot, holding left Shift: everyone moves sprint_factor times faster
## (the leader by speed_scale, the followers by their walking pace).
func _update_pace() -> void:
	var bc := band_cfg
	var want := bc.sprint_factor if vehicle == null and not talking and Input.is_action_pressed(&"sprint") else 1.0
	if want == _pace:
		return
	_pace = want
	for m in party:
		m.speed_scale = bc.walk_speed * _pace / m.profile.run_speed()


## The followers, nearest first, each a little further back than the one
## before (their own distance on foot and on the bikes).
func _line_up(others: Array) -> void:
	others.sort_custom(func(a: BandMember, b: BandMember) -> bool:
		return absf(a.global_position.x - leader.global_position.x) < absf(b.global_position.x - leader.global_position.x))
	followers.clear()
	var bc := band_cfg
	for i in others.size():
		var m: BandMember = others[i]
		followers.append(m)
		m.set_physics_process(false)
		var st: Dictionary = _fstate[m]
		st.gap = bc.walk_gap * (i + 1) + st.jitter * bc.gap_jitter
		st.ride_gap = bc.ride_gap * (i + 1) + st.jitter * bc.ride_jitter


## On foot: Tab / Q or 1-5 makes another member of the party the leader; the
## others fall in behind them.
func _switch_input() -> void:
	if talking or _cooldown > 0.0:
		return
	var idx := band.members.find(leader)
	var want := -1
	if Input.is_action_just_pressed("switch_next"):
		want = _next_in_party(idx, 1)
	elif Input.is_action_just_pressed("switch_prev"):
		want = _next_in_party(idx, -1)
	for i in band.members.size():
		if Input.is_action_just_pressed("select_%d" % (i + 1)) and party.has(band.members[i]):
			want = i
	if want >= 0 and band.members[want] != leader:
		switch_leader(band.members[want])


func _next_in_party(from: int, step: int) -> int:
	var i := from
	for k in band.members.size():
		i = wrapi(i + step, 0, band.members.size())
		if party.has(band.members[i]):
			return i
	return from


## Make `m` (in the party) the one you control.
func switch_leader(m: BandMember) -> void:
	if m == leader or not party.has(m) or vehicle:
		return
	_end_jam()
	var old := leader
	old.velocity = Vector2.ZERO
	_fstate[old].v = 0.0
	band.switch_to(band.members.find(m))
	leader = m
	radio.listener = leader
	leader.set_physics_process(true)
	leader.velocity = Vector2.ZERO
	_fstate[m].v = 0.0
	_line_up(party.filter(func(x: BandMember) -> bool: return x != leader))
	hud.set_member(leader, band.members.find(leader))
	old.animate_as_follower(0.0)
	band.camera.follow(_focus)
	leader.show_text(leader.profile.display_name)
	_cooldown = INTERACT_COOLDOWN


## Riding followers: like walking, each rides after the leader at their own
## distance (which drifts in and out a little), pedals hard to catch up when
## far behind, coasts and brakes like the leader's bikes, turns on their own.
func _ride_followers(delta: float) -> void:
	_ride_time += delta
	var bc := band_cfg
	var vc := veh_cfg
	var top := vehicle.top_speed()
	var lx := leader.global_position.x
	var lv := vehicle.velocity.x
	for m in followers:
		var st: Dictionary = _fstate[m]
		var gap: float = st.ride_gap + sin(_ride_time * st.sway + st.phase) * bc.ride_sway
		var spot := lx - leader.facing * gap  # where they'd like to be
		var off := spot - m.global_position.x
		var want := 0.0
		if absf(lx - m.global_position.x) > gap * 0.5 or absf(lv) > 5.0:
			want = clampf(lv + off * bc.ride_follow, -top * bc.ride_sprint, top * bc.ride_sprint)
			if absf(off) > bc.ride_catch_up:
				want = signf(off) * top * bc.ride_sprint
		if absf(want) < 4.0:
			want = 0.0
		var v: float = st.v
		var rate := vc.bikes_rolling + vc.bikes_drag * absf(v)   # coasting
		if want != 0.0 and signf(want) != signf(v) and absf(v) > 1.0:
			rate = vc.bikes_brake                                    # turning around: brake first
		elif absf(want) > absf(v):
			rate = vc.bikes_pull * (1.0 - clampf(absf(v) / (top * bc.ride_sprint), 0.0, 0.9))
		st.v = move_toward(v, want, rate * delta)
		var x := clampf(m.global_position.x + st.v * delta, maxf(_min_x, foot_limit), _max_x)
		if x != m.global_position.x + st.v * delta:
			st.v = 0.0
		m.global_position = Vector2(x, GROUND_Y)
		m.velocity = Vector2(st.v, 0.0)
		if absf(st.v) > 3.0:
			m.facing = signf(st.v)
		m.sprite.flip_h = m.facing < 0.0
		_bikes[m].facing = m.facing
		JTCBike.ride(m, st.v, top, absf(want) > absf(st.v) + 2.0)


## Lamps on the bikes at night: a white light in front, a red one at the back.
func _update_bike_lights() -> void:
	var riding := vehicle != null and vehicle.kind == Vehicle.Kind.BIKES
	for m in party:
		var g: NightGlow = _lamps.get(m)
		if g == null:
			continue
		g.clear()
		if riding and WorldDayCycle.night_now > 0.0:
			var f := m.facing
			g.add_halo(Vector2(f * 15.0, -17.0), 3.0, 0.0, Color(1.0, 0.97, 0.85, 0.9))
			g.add_halo(Vector2(f * 34.0, 2.0), 22.0, 0.0, Color(1.0, 0.95, 0.75, 0.25), 0.25)
			g.add_halo(Vector2(-f * 15.0, -15.0), 2.5, 0.0, Color(1.0, 0.12, 0.1, 0.85))
		g.queue_redraw()


## Walking followers behave like members following a lure: anyone further
## from the leader than their own gap walks after them (jogs when far
## behind), now and then someone pauses for a moment, and when they stand
## still long enough they smoke, drink or play.
func _foot_warning(at: Node2D) -> void:
	if _foot_note > 0.0:
		return
	_foot_note = 3.0
	_say_at(at, "No walking or cycling on the motorway")


func _walk_followers(delta: float) -> void:
	var lx := leader.global_position.x
	var bc := band_cfg
	for m in followers:
		var st: Dictionary = _fstate[m]
		var dx := lx - m.global_position.x
		var dist := absf(dx)
		var want := 0.0
		if dist > st.gap + 6.0:
			want = signf(dx) * bc.walk_speed * _pace * (bc.jog_factor if dist > st.gap + bc.catch_up else 1.0)
		if st.pause > 0.0:
			st.pause -= delta
			if dist < st.gap + bc.catch_up:
				want = 0.0
		elif absf(st.v) > 1.0:
			st.walked += absf(st.v) * delta
			if st.walked > st.next_pause * bc.walk_speed and dist < st.gap + 40.0:
				st.pause = randf_range(bc.pause_length.x, bc.pause_length.y)   # a look around, a sip
				st.walked = 0.0
				st.next_pause = randf_range(bc.pause_every.x, bc.pause_every.y)
		st.v = move_toward(st.v, want, bc.follow_accel * delta)
		m.global_position = Vector2(clampf(m.global_position.x + st.v * delta, _min_x, _max_x), GROUND_Y)
		if absf(st.v) > 1.0:
			m.facing = signf(st.v)
		m.velocity = Vector2(st.v, 0.0)
		m.animate_as_follower(st.v)


# --- Standing still: the band plays ----------------------------------------

## A long while standing still (band_cfg.jam_after): they walk into a line-up,
## Nikki, Joep, the Germ, Geoff and Jay from left to right (band_cfg.jam_order),
## and all start playing at once. Any move ends it.
func _update_jam(delta: float) -> void:
	var input := Input.get_axis("move_left", "move_right") != 0.0 or Input.is_action_pressed("jump") \
		or Input.is_action_just_pressed("interact")
	if vehicle or talking or input:
		_end_jam()
		_still = 0.0
		return
	if jamming:
		_jam_step(delta)
		return
	var still := absf(leader.velocity.x) < 1.0 and leader.is_on_floor()
	for m in followers:
		still = still and absf(_fstate[m].v) < 1.0
	_still = _still + delta if still else 0.0
	if _still >= band_cfg.jam_after and party.size() > 0:
		_start_jam()


func _start_jam() -> void:
	var order := band_cfg.jam_order
	var line := party.duplicate()
	line.sort_custom(func(a: BandMember, b: BandMember) -> bool: return order.find(a.profile.id) < order.find(b.profile.id))
	var mid := 0.0
	for m in party:
		mid += m.global_position.x
	var half := (line.size() - 1) * band_cfg.jam_spacing * 0.5
	mid = clampf(mid / party.size(), _min_x + half, _max_x - half)
	_jam_spots.clear()
	for i in line.size():
		_jam_spots[line[i]] = mid - half + i * band_cfg.jam_spacing
	jamming = true
	_jam_playing = false
	leader.velocity = Vector2.ZERO
	leader.set_physics_process(false)       # the map walks them all to their spots


## Walk to the spots; once everyone is there, all instruments out at once.
func _jam_step(delta: float) -> void:
	var there := true
	for m: BandMember in _jam_spots:
		var dx: float = _jam_spots[m] - m.global_position.x
		var v := 0.0
		if absf(dx) > 0.5:
			there = false
			v = signf(dx) * minf(band_cfg.walk_speed, absf(dx) / delta)
			m.facing = signf(dx)
		m.global_position.x += v * delta
		if not _jam_playing:
			m.animate_as_follower(v)
	if _jam_playing:
		for m: BandMember in _jam_spots:
			m.animate_as_follower(0.0)      # keeps the loop going
	elif there:
		_jam_playing = true
		for m: BandMember in _jam_spots:
			m.facing = 1.0
			m.start_instrument()


func _end_jam() -> void:
	if not jamming:
		return
	jamming = false
	_jam_playing = false
	for m: BandMember in _jam_spots:
		m.stop_instrument()
		if m in followers:
			_fstate[m].v = 0.0
	_jam_spots.clear()
	leader.velocity = Vector2.ZERO
	leader.set_physics_process(true)


func _set_anim(m: BandMember, anim: StringName) -> void:
	m.play_anim(anim)


# --- Interact, talk, doors -------------------------------------------------

func _update_interact() -> void:
	var best: Interactable = null
	if vehicle == null:
		var best_d := INF
		for node in get_tree().get_nodes_in_group(&"interactable"):
			var it := node as Interactable
			if it.overlaps_body(leader) and it.can_interact(leader):
				var d := it.global_position.distance_squared_to(leader.global_position)
				if d < best_d:
					best = it
					best_d = d
	if best != _highlighted:
		if _highlighted:
			_highlighted.set_highlighted(false)
		_highlighted = best
		if best:
			best.set_highlighted(true)
	if best is Vehicle:
		best.set_prompt_text("E  ride the bikes" if best.kind == Vehicle.Kind.BIKES else "E  drive the van")
	elif best is Npc:
		best.set_prompt_text("E  talk")
	elif best is StorageGate:
		best.set_prompt_text(best.prompt_text())
	if vehicle == null and _cooldown <= 0.0 and Input.is_action_just_pressed("interact"):
		if best:
			best.interact(leader, self)
		else:                               # nothing here: use the selected item
			leader.use_current_item()
		_cooldown = maxf(_cooldown, INTERACT_COOLDOWN)


func talk_to(npc: Npc) -> void:
	if talking:
		return
	talking = true
	if _highlighted:                        # no "E talk" prompt during the conversation
		_highlighted.set_highlighted(false)
		_highlighted = null
	leader.velocity = Vector2.ZERO
	leader.set_active(false)
	await dialogue.play(npc.speaker, npc.lines())
	npc.talked()
	leader.set_active(true)
	talking = false
	_cooldown = INTERACT_COOLDOWN


func enter_door(door: WorldDoor) -> void:
	for v in vehicles():
		v.save_position()
	Game.set_flag(&"map_return", String(door.name))
	SceneRouter.go_to(door.target_scene, door.target_spawn)


## The storage gate's keypad (chapter B). It wants the code from Geordy, and
## it's broken anyway: Joep hacks it (the HackPuzzle, two boards), and the gate
## slides open.
func use_keypad(gate: StorageGate) -> void:
	if talking:
		return
	if not Game.get_flag(&"gate_code"):
		gate.say("ENTER CODE")
		leader.show_text("Geordy knows the code")
		return
	if leader.profile.id != &"joep":
		gate.say("4025... ERROR")
		var joep_here := party.any(func(m: BandMember) -> bool: return m.profile.id == &"joep")
		leader.show_text("It's broken. Joep can hack it (Tab)" if joep_here else "It's broken. Bring Joep (party: the studio)")
		return
	talking = true
	if _highlighted:
		_highlighted.set_highlighted(false)
		_highlighted = null
	leader.velocity = Vector2.ZERO
	leader.set_active(false)
	leader.facing = 1.0 if gate.global_position.x >= leader.global_position.x else -1.0
	leader.sprite.flip_h = leader.facing < 0.0
	leader.show_text("Broken? Hold my beer")
	if leader.sprite_data and not leader.sprite_data.get_spawn("attack_special_a").is_empty():
		leader.play_action(&"attack_special_a")
	await get_tree().create_timer(0.8).timeout
	var puzzle := HackPuzzle.open(self)
	var ok: bool = await puzzle.finished
	if ok:
		gate.open()
		gate.say("ACCESS GRANTED")
		leader.show_text("We're in!")
		await get_tree().create_timer(1.0).timeout
	else:
		leader.show_text("Later...")
	leader.set_active(true)
	talking = false
	_cooldown = INTERACT_COOLDOWN


func _frame_time() -> float:
	await get_tree().process_frame
	return get_process_delta_time()


func _update_vehicle_hint() -> void:
	if vehicle == null:
		hud.set_vehicle_hint("")
	elif vehicle.kind == Vehicle.Kind.BIKES:
		hud.set_vehicle_hint("On the bikes: E to get off anywhere")
	else:
		hud.set_vehicle_hint("Driving the van: park at a P sign and press E.  R: radio (1-4, 5 off)")


func _say_at(node: Node2D, text: String) -> void:
	FloatText.spawn(self, node.global_position + Vector2(0, -40), text)


func _spawn_from_router() -> Node2D:
	if SceneRouter.pending_spawn == &"":
		for arg in OS.get_cmdline_user_args():     # dev: start at a node, -- --spawn=StorageGate
			if arg.begins_with("--spawn="):
				return find_child(arg.trim_prefix("--spawn="), true, false) as Node2D
		return null
	var node := find_child(String(SceneRouter.pending_spawn), true, false) as Node2D
	SceneRouter.pending_spawn = &""
	# Several doors can lead into one level: come back out of the one you used.
	var back_name := String(Game.get_flag(&"map_return", ""))
	var back := find_child(back_name, true, false) as WorldDoor if back_name != "" else null
	Game.set_flag(&"map_return", "")
	if node is WorldDoor and back and back.target_scene == node.target_scene:
		return back
	return node
