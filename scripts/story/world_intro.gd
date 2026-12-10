class_name WorldIntro
extends Node
## Chapter A's opening, on the world map in front of the storage: from black,
## close in (camera zoom 2 easing out to 1.5, panning like a film), Jay cycles
## up slowly and passes Nikki and Joep on foot ("eyo!" "Jay!!" "What is up
## guys!"), locks his bike by the storage gate, the three hang about and Joep
## and Jay light up. The band van rolls in from the east, music up loud,
## Geordie driving and The Germ in the back; they park, get out, say hi and
## light up too. "Anyone seen or heard anything from Geoff?" "Nope." Then
## Geordie sends them off to the International, and the game begins.
## E / Enter / Space skips. Started by the WorldMap when `intro_pending` is set
## (a new tour from the title screen); sets `intro_seen` and `quest_geoff`.

signal done

const SKIP_ACTIONS: Array[StringName] = [&"interact", &"ui_accept", &"jump"]
const BIKE_SPEED := 70.0                    # px/s, an easy morning pace
const WALK_SPEED := 26.0
const ZOOM_FROM := 2.0
const ZOOM_TO := 1.5
const ZOOM_TALK := 2.4                      # the close-up for the conversation (160% of the street view)
const CAM_EASE_JAY := 3.0                   # how tightly the camera keeps Jay in the middle
const BAR_H := 30.0                         # the letterbox bars

var map: WorldMap
var gate_x := 0.0
var skipped := false

var _jay: BandMember
var _joep: BandMember
var _nikki: BandMember
var _germ: BandMember
var _van: Vehicle
var _bikes: Vehicle
var _geordie: Npc
var _cast: Array[BandMember] = []
var _physics := {}                          # BandMember -> was physics processing
var _shade: ColorRect
var _bars: Array[ColorRect] = []
var _skip_label: Label
var _layer: CanvasLayer
var _cam_x := 0.0
var _cam_goal := 0.0
var _cam_ease := 1.2
var _t := 0.0
var _smokers: Array[Node2D] = []            # Geordie's cigarette, on a sheet without a smoking clip
var _moves := {}                            # BandMember -> [target x, speed]
var _van_home := 0.0                        # where the van parks (its spot by the storage)
var _ended := false
var _follow_jay := true                     # the camera rides along with Jay
var _talk := false                          # the conversation: the close-up
var _zoom := ZOOM_FROM
var _nikki_offset := false                  # Nikki's walk starts half a cycle on from Joep's
var _quiet: Array = []                      # the traffic kept clear of the van's lane
var _cam_deadzone := Vector2.ZERO           # the band camera's own, put back after the film
var _tweens: Array[Tween] = []              # stopped by a skip


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Run it (awaitable).
func play() -> void:
	_setup()
	await _script()
	_finish()


func _setup() -> void:
	map.cutscene = true
	map.hud.visible = false
	gate_x = map.get_node("Places/Storage/StorageGate").global_position.x
	_geordie = map.get_node("Places/Storage/Geordie")
	for v in map.vehicles():
		if v.kind == Vehicle.Kind.VAN:
			_van = v
		else:
			_bikes = v
	for m in map.party:
		match m.profile.id:
			&"jay": _jay = m
			&"joep": _joep = m
			&"nikki": _nikki = m
			&"germ": _germ = m
		_physics[m] = m.is_physics_processing()
		m.set_physics_process(false)
		m.set_active(false)
		m.velocity = Vector2.ZERO
		_cast.append(m)
	# Anyone not in the story's cast (a smaller party) just waits by the gate.
	var spare := gate_x - 150.0
	for m in _cast:
		if m not in [_jay, _joep, _nikki, _germ]:
			_put(m, spare, 1.0)
			spare -= 22.0
	if _jay:
		_put(_jay, gate_x - 720.0, 1.0)
		map.ride_sprite(_jay, true)
	if _joep:
		_put(_joep, gate_x - 360.0, 1.0)
	if _nikki:
		_put(_nikki, gate_x - 384.0, 1.0)
	if _germ:
		_germ.visible = false
		_put(_germ, gate_x + 2000.0, -1.0)
	if _bikes:
		_bikes.visible = false
	if _van:
		_van_home = _van.global_position.x
		_van.global_position.x = gate_x + 900.0
		_van.facing = -1.0
		_van.visible = false
	_geordie.away = true                    # in the van (and flag changes leave him there)
	_geordie.visible = false
	# The film look: letterbox bars, a black screen to begin with.
	_layer = CanvasLayer.new()
	_layer.layer = 55
	add_child(_layer)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = WorldPalette.T0
		bar.size = Vector2(4000, BAR_H)
		bar.position = Vector2(-1000, 0.0 if top else 360.0 - BAR_H)
		_layer.add_child(bar)
		_bars.append(bar)
	_shade = ColorRect.new()
	_shade.color = WorldPalette.T0
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_shade)
	_skip_label = Label.new()
	_skip_label.text = "E  skip"
	_skip_label.add_theme_font_size_override("font_size", 8)
	_skip_label.add_theme_color_override("font_color", Color(WorldPalette.W4, 0.7))
	_skip_label.position = Vector2(590, 360.0 - BAR_H + 9.0)
	_layer.add_child(_skip_label)
	ScreenFit.pin(_skip_label, 1.0)
	_cam_x = (_jay.global_position.x if _jay else gate_x - 520.0) + BIKE_SPEED / CAM_EASE_JAY
	_cam_goal = _cam_x
	# No cars queue in front of the band: nothing new comes down the van's lane
	# (westbound) until it's parked.
	for t in map.find_children("*", "WorldTraffic", true, false):
		if t.lane == WorldTraffic.Lane.BACK:
			t.quiet = true
			_quiet.append(t)
	map.zoom = ZOOM_FROM
	map.focus_on(_cam_x, true)
	# The film eases the camera itself: no deadzone or smoothing on top of it.
	var cam := map.band.camera
	_cam_deadzone = cam.deadzone
	cam.deadzone = Vector2.ZERO
	cam.position_smoothing_enabled = false


func _put(m: BandMember, x: float, facing: float) -> void:
	m.global_position = Vector2(x, WorldMap.GROUND_Y)
	m.facing = facing
	m.sprite.flip_h = facing < 0.0
	m.animate_as_follower(0.0)


## Walk (or ride) `m` to `x` at `speed` px/s; _process moves them.
func _go(m: BandMember, x: float, speed: float) -> void:
	if m:
		_moves[m] = [x, speed]


func _arrived(m: BandMember) -> bool:
	return m == null or not _moves.has(m)


func _say(m: BandMember, text: String) -> void:
	if m:
		m.show_text(text)


func _say_geordie(text: String) -> void:
	FloatText.spawn(map, _geordie.global_position + Vector2(0, -44), text, WorldPalette.O3)


## Wait `seconds` (cut short by a skip).
func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _wait_until(cond: Callable, limit := 20.0) -> void:
	var t := 0.0
	while not cond.call() and t < limit and not skipped:
		await get_tree().process_frame
		t += get_process_delta_time()


func _script() -> void:
	# From black to the morning light (black -> white -> the street).
	var tw := create_tween()
	_tweens.append(tw)
	tw.tween_interval(0.4)
	tw.tween_property(_shade, "color", WorldPalette.W5, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.35)
	tw.tween_property(_shade, "color", Color(WorldPalette.W5, 0.0), 1.8).set_trans(Tween.TRANS_SINE)
	# Jay cycles in, Nikki and Joep walk the same way.
	_go(_jay, gate_x + 64.0, BIKE_SPEED)
	_go(_joep, gate_x - 66.0, WALK_SPEED)
	_go(_nikki, gate_x - 90.0, WALK_SPEED)
	await _wait_until(_jay_passing)
	_say(_joep, "eyo!")
	await _wait(0.7)
	_say(_nikki, "Jay!!")
	await _wait(0.8)
	_say(_jay, "What is up guys!")
	await _wait_until(func() -> bool: return _arrived(_jay))
	# Locks the bike by the gate.
	if _jay:
		map.ride_sprite(_jay, false)
		_jay.show_text("*click*")
	if _bikes:
		_bikes.global_position.x = gate_x + 64.0
		_bikes.visible = true
		_bikes.queue_redraw()
	await _wait(0.6)
	_go(_jay, gate_x - 42.0, WALK_SPEED * 1.3)
	await _wait_until(func() -> bool: return _arrived(_jay) and _arrived(_joep) and _arrived(_nikki))
	_face(_jay, -1.0)
	_face(_joep, 1.0)
	_face(_nikki, 1.0)
	await _wait(0.6)
	_light_up(_joep)
	await _wait(0.5)
	_light_up(_jay)
	await _wait(2.0)
	# The van, from the east, music up loud.
	if _van:
		_van.visible = true
		_van.occupied = true
		_van.riders.clear()
		_van.driver = _geordie.sprite_frames    # Geordie at the wheel, the Germ in the back
		if _germ:
			_van.riders.append(_germ.profile.sprite_frames)
		if not map.radio.play_title("Drums Motif"):   # the band's own song, up loud
			map.radio.power(true)
		Audio.hush_music(true)
		var park := _van_home
		_follow_jay = false
		_cam_goal = gate_x - 60.0
		_cam_ease = 0.6
		var drive := create_tween()
		_tweens.append(drive)
		drive.tween_method(_van_to, _van.global_position.x, park, 6.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		await _wait(6.6)
		if not skipped:
			map.radio.power(false)
			Audio.hush_music(false)
			_van.occupied = false
			_van.riders.clear()
			_van.driver = null
			_van.velocity = Vector2.ZERO
			_van.queue_redraw()
	await _wait(0.6)
	# Out they get.
	var vx := _van.global_position.x if _van else gate_x - 190.0
	vx += 34.0                              # the side door
	_geordie.away = false
	_geordie.visible = true
	_geordie.global_position.x = vx + 10.0
	if _germ:
		_germ.visible = true
		_put(_germ, vx + 20.0, 1.0)
		_go(_germ, gate_x - 114.0, WALK_SPEED)
	var walk := create_tween()
	_tweens.append(walk)
	walk.tween_property(_geordie, "global_position:x", gate_x - 150.0, 2.4)
	_geordie_walk(true)
	_talk = true                            # close in on the band for the conversation
	_cam_goal = gate_x - 96.0               # the middle of the group (Geordie to Jay)
	_cam_ease = 1.0
	await _wait(1.0)
	_say_geordie("Morning, legends!")
	await _wait(1.0)
	_say(_germ, "Oi oi!")
	await _wait_until(func() -> bool: return _arrived(_germ))
	_geordie_walk(false)
	_face(_germ, 1.0)
	_face(_nikki, -1.0)
	_say(_jay, "Germ!")
	await _wait(0.8)
	_light_up(_germ)
	_geordie_smokes()
	await _wait(1.6)
	_say_geordie("Anyone seen or heard anything from Geoff?")
	await _wait(2.4)
	_say(_joep, "Nope.")
	await _wait(0.3)
	_say(_nikki, "Nope.")
	await _wait(0.3)
	_say(_jay, "Nope.")
	await _wait(0.3)
	_say(_germ, "Nope.")
	await _wait(1.6)


func _finish() -> void:
	skipped = true                          # stops any wait still running
	_moves.clear()
	for t in _tweens:
		if t.is_valid():
			t.kill()
	# Everything where the film left it (a skip jumps straight here).
	if _jay:
		map.ride_sprite(_jay, false)
		_put(_jay, gate_x - 42.0, -1.0)
	if _joep:
		_put(_joep, gate_x - 66.0, 1.0)
	if _nikki:
		_put(_nikki, gate_x - 90.0, -1.0)
	if _germ:
		_germ.visible = true
		_put(_germ, gate_x - 114.0, 1.0)
	if _bikes:
		_bikes.visible = true
		_bikes.global_position.x = gate_x + 64.0
		_bikes.save_position()
	if _van:
		_van.visible = true
		_van.occupied = false
		_van.riders.clear()
		_van.driver = null
		_van.velocity = Vector2.ZERO
		_van.global_position.x = _van_home
		_van.save_position()
		_van.queue_redraw()
	map.radio.power(false)
	Audio.hush_music(false)
	_geordie.away = false
	_geordie.visible = true
	_geordie.global_position.x = gate_x - 150.0
	_geordie_walk(false)
	for s in _smokers:
		s.queue_free()
	_smokers.clear()
	for m in _cast:
		m.set_physics_process(_physics[m])
	for t in _quiet:
		if is_instance_valid(t):
			t.quiet = false
	_shade.color = Color(WorldPalette.W5, 0.0)
	# Geordie's orders, in close-up (the map eases back out after).
	_talk = true
	_cam_x = gate_x - 96.0
	_cam_goal = _cam_x
	_zoom = ZOOM_TALK
	map.focus_on(_cam_x)
	map.zoom = _film_zoom(_zoom)
	map.apply_view()
	# The mission.
	await map.dialogue.play("Geordie", [
		"We gotta get going! Can you guys get Geoff?!",
		"I talked with him this morning. He was at the International.",
		"He's probably still there. West, on the Warmoesstraat, by the red lights.",
	])
	Game.set_flag(&"intro_seen")
	Game.set_flag(&"intro_pending", false)
	Game.set_flag(&"quest_geoff", "searching")
	var bars := create_tween().set_parallel()
	bars.tween_property(_bars[0], "position:y", -BAR_H, 0.6)
	bars.tween_property(_bars[1], "position:y", 360.0, 0.6)
	_skip_label.visible = false
	map.band.camera.deadzone = _cam_deadzone
	map.band.camera.position_smoothing_enabled = true
	_ended = true
	map.hud.visible = true
	map.end_cutscene()
	done.emit()
	await bars.finished
	queue_free()


## The film's zoom whatever the player's zoom (pause menu) is.
func _film_zoom(z: float) -> float:
	return z / maxf(Game.view_zoom, 0.1)


func _jay_passing() -> bool:
	return _jay == null or _joep == null or _jay.global_position.x > _joep.global_position.x - 34.0


func _face(m: BandMember, f: float) -> void:
	if m:
		m.facing = f
		m.sprite.flip_h = f < 0.0


func _light_up(m: BandMember) -> void:
	if m:
		m.light_up()


func _van_to(x: float) -> void:
	var before := _van.global_position.x
	_van.global_position.x = x
	var dt := maxf(get_process_delta_time(), 0.001)
	_van.velocity.x = (x - before) / dt
	_van.queue_redraw()


func _geordie_walk(on: bool) -> void:
	var spr: AnimatedSprite2D = _geordie._sprite
	if spr == null:
		return
	var walk := &"walk" if spr.sprite_frames.has_animation(&"walk") else &"run"
	if on:
		spr.flip_h = false
		spr.speed_scale = 1.0 if walk == &"walk" else 0.55
		spr.play(walk)
	else:
		spr.flip_h = _geordie.face_left
		spr.speed_scale = 1.0
		spr.play(_geordie._idle_anim)


## Geordie lights up: his own smoking clip, or a drawn cigarette on an old sheet.
func _geordie_smokes() -> void:
	if _geordie.play_extra(&"idle_smoking"):
		return
	var cig := _Cigarette.new()
	cig.position = Vector2(7, -24)
	_geordie.add_child(cig)
	_smokers.append(cig)


func _process(delta: float) -> void:
	if map == null or _ended:
		return
	_t += delta
	if not skipped:
		for a in SKIP_ACTIONS:
			if Input.is_action_just_pressed(a) and _t > 0.5:
				skipped = true
	# Walkers and the rider.
	for m: BandMember in _moves.keys():
		var goal: float = _moves[m][0]
		var speed: float = _moves[m][1]
		var dx := goal - m.global_position.x
		var step := signf(dx) * minf(absf(dx), speed * delta)
		m.global_position.x += step
		if absf(dx) > 0.5:
			m.facing = signf(dx)
		if map.riding_sprite(m):
			map.pedal(m, speed if absf(dx) > 1.0 else 0.0, absf(dx) > 30.0)
		else:
			m.animate_as_follower(speed if absf(dx) > 1.0 else 0.0)
			if m == _nikki and not _nikki_offset and m.sprite.animation != &"" and absf(dx) > 1.0:
				_nikki_offset = true            # not in step with Joep: half a stride on
				var n := m.sprite.sprite_frames.get_frame_count(m.sprite.animation)
				m.sprite.frame = (m.sprite.frame + n / 2) % maxi(n, 1)
		if absf(dx) <= 0.5:
			_moves.erase(m)
	for m in _cast:
		if not _moves.has(m) and not map.riding_sprite(m):
			m.animate_as_follower(0.0)
	# The camera: rides along with Jay (him in the middle: the lead makes up
	# for the easing's lag), then frames the gate, then closes in for the talk.
	if _jay and _follow_jay and not skipped:
		var lead := 0.0
		if _moves.has(_jay):
			lead = signf(_moves[_jay][0] - _jay.global_position.x) * _moves[_jay][1] / CAM_EASE_JAY
		_cam_goal = _jay.global_position.x + lead
		_cam_ease = CAM_EASE_JAY
	_cam_x = lerpf(_cam_x, _cam_goal, 1.0 - exp(-delta * _cam_ease))
	map.focus_on(_cam_x)
	var want := ZOOM_TALK if _talk else lerpf(ZOOM_FROM, ZOOM_TO, smoothstep(0.0, 22.0, _t))
	_zoom = lerpf(_zoom, want, 1.0 - exp(-delta * 1.2))
	map.zoom = _film_zoom(_zoom)
	map.apply_view()


class _Cigarette extends Node2D:
	var _puffs: Array = []
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if fmod(_t, 0.45) < delta:
			_puffs.append([Vector2(2, -1), 0.0])
		for p in _puffs:
			p[1] += delta
			p[0] += Vector2(randf_range(-2, 3), -9) * delta
		_puffs = _puffs.filter(func(p: Array) -> bool: return p[1] < 2.0)
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-2, 0, 4, 1), WorldPalette.W5)
		draw_rect(Rect2(2, 0, 1, 1), WorldPalette.O1 if fmod(_t, 1.2) < 0.9 else WorldPalette.B3)
		for p in _puffs:
			var k: float = p[1] / 2.0
			draw_circle(p[0], 0.8 + k * 2.0, Color(WorldPalette.R3, 0.5 * (1.0 - k)))
