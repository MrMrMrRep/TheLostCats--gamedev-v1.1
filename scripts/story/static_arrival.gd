class_name StaticArrival
extends Node
## The Static map's opening, straight after the comic film (chapter D): from
## black, the van crawls east along the causeway with all five in the back and
## Geordy at the wheel, and they talk: where are we, the green moon, the eye
## in the water, the dead radio, the clock stuck at 02:14. Halfway the engine
## coughs, clunks, groans like nothing on earth and dies in a cloud of smoke.
## Everyone gets out: what now? Geordy spots a big door far down the road. He
## stays with the van to get it going; the band goes to have a look. Then the
## game starts (Joep), with Geordy at the bonnet (`fix_lines`).
## E / Enter / Space skips. Plays once: Game flag `static_map_arrived`.
## A child of the Static map (scenes/world/static_map.tscn); the van and
## Geordy are where the van ends up (the film drives it there).

signal done

const SEEN := &"static_map_arrived"
const SKIP_ACTIONS: Array[StringName] = [&"interact", &"ui_accept", &"jump"]
const SPEED := 48.0                         # px/s: the van crawls
const T_BREAK := 28.5                       # s: the engine starts to go...
const T_STOP := 35.5                        # ...and it has stopped
const T_OUT := 38.0                         # they get out
const T_END := 71.0
const BAR_H := 30.0
const ZOOM_WIDE := 1.0                      # the map's own view
const ZOOM_VAN := 1.5                       # riding along
const ZOOM_TALK := 1.8                      # the talk by the van
const WALK := 30.0
## Where each one stands after getting out (px from the van, in band order:
## Geoff, Nikki, Jay, Joep, the Germ).
const SPOTS := [64.0, -62.0, -86.0, 92.0, 118.0]
const GEORDIE_AT := 50.0                    # at the bonnet, facing the van
const NAMES := {&"geoff": "Geoff", &"nikki": "Nikki", &"jay": "Jay", &"joep": "Joep", &"germ": "The Germ", &"geordie": "Geordy"}

## [s, who, line]: in the van (to T_OUT) the line says who's talking.
const LINES := [
	[2.5, &"joep", "...Guys. Where are we?"],
	[5.5, &"nikki", "That's not the ring road."],
	[8.5, &"jay", "Why is the moon green? Moons aren't green."],
	[11.5, &"germ", "Is that... an eye? In the water?"],
	[14.5, &"geoff", "Don't look at it. Nobody look at it."],
	[17.5, &"geordie", "Radio's gone. Every station. Just hiss."],
	[20.5, &"joep", "No signal on my phone either. Nothing."],
	[23.0, &"nikki", "Geordy... what time is it?"],
	[25.5, &"geordie", "02:14. Same as when we left the café."],
	[28.7, &"geordie", "Uh-oh."],
	[30.2, &"jay", "What was THAT?!"],
	[31.9, &"germ", "That's not a normal noise."],
	[33.4, &"geordie", "No no no no. Come on, girl..."],
	[37.0, &"geoff", "...Well."],
	[41.0, &"germ", "Everybody alright?"],
	[43.6, &"jay", "So what now? We walk back?"],
	[46.2, &"nikki", "Back where? We've been driving for hours. It's the same road all the way."],
	[49.6, &"geoff", "We could wait for a tow truck."],
	[52.0, &"joep", "Out here? Somebody built this road though. It has to go somewhere."],
	[55.6, &"geordie", "Lads. Coming in, I saw something way down the road. A door. A big one."],
	[59.2, &"jay", "A door. In the middle of nowhere. Sure."],
	[62.0, &"geordie", "I'll stay with the van, see if I can get her going. You lot go and have a look."],
	[65.4, &"geordie", "Maybe there's an answer out there. To what this place is."],
	[68.4, &"geoff", "Five lost cats and one big door. What could go wrong."],
]
## [s, sound]
const SOUNDS := [
	[28.5, &"van_sputter"], [30.0, &"van_clunk"], [31.5, &"van_groan"], [33.0, &"van_sputter"],
	[34.4, &"van_die"], [35.3, &"steam_hiss"], [38.0, &"door"], [39.6, &"door_slam"],
]
## Geordy at the bonnet, once it's all over (his talk lines).
const FIX_LINES := [
	"She's not dead. She's just... thinking about it.",
	"Go on, check out that door. I'll catch you up if I get her going.",
	"And don't look at the eye in the water. It looks back.",
]

@export var van: NodePath
@export var geordie: NodePath

var level: Level
var skipped := false
var playing := false

var _van: StaticVan
var _geordie: LevelNpc
var _home := 0.0                            # where the van stops (where it stands in the scene)
var _y := 0.0
var _t := 0.0
var _line := 0
var _sound := 0
var _engine: AudioStreamPlayer
var _layer: CanvasLayer
var _shade: ColorRect
var _bars: Array[ColorRect] = []
var _eye: Node2D                            # what the camera follows during the film
var _eye_goal := 0.0
var _zoom := ZOOM_WIDE
var _zoom_goal := ZOOM_WIDE
var _bubbles := {}                          # who -> [SpeechBubble, anchor callable, until]
var _out := {}                              # BandMember -> spot x, once they're out
var _cam := {}                              # the band camera's own settings, put back after
var _clank := 4.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_begin.call_deferred()                  # after the Level has placed the band


func _begin() -> void:
	if Game.get_flag(&"lost_cats"):         # Chapter D: the van's gone (Basecamp)
		return
	level = Level.of(self)
	_van = get_node_or_null(van) as StaticVan
	_geordie = get_node_or_null(geordie) as LevelNpc
	if level == null or _van == null:
		return
	_home = _van.global_position.x
	_y = _van.global_position.y
	if _geordie:
		_geordie.lines = PackedStringArray(FIX_LINES)
	if Game.get_flag(SEEN):
		_settle()
		return
	play()


## The van's x at film time t: crawling, then slowing to a stop at home.
func van_x(t: float) -> float:
	var brake := SPEED * (T_STOP - T_BREAK) / 2.0
	if t < T_BREAK:
		return _home - brake - SPEED * (T_BREAK - t)
	var k := clampf((t - T_BREAK) / (T_STOP - T_BREAK), 0.0, 1.0)
	return _home - brake * (1.0 - k) * (1.0 - k)


func play() -> void:
	playing = true
	level.is_busy = true                    # no interacting, no pits
	level.band.locked = true
	level.hud.visible = false
	for m in level.band.members:
		m.set_physics_process(false)
		m.set_active(false)
		m.velocity = Vector2.ZERO
		m.visible = false
		m.global_position = Vector2(_home, _y)
	if _geordie:
		_geordie.visible = false
	_van.driver = _geordie.frames if _geordie else null
	_van.riders.clear()
	for m in level.band.members:
		if m.profile and m.profile.sprite_frames:
			_van.riders.append(m.profile.frames_now())
	_van.broken = false
	_van.lights = true
	# the camera follows the film's eye, no deadzone or look-ahead on top
	var cam := level.band.camera
	_cam = {"deadzone": cam.deadzone, "look": cam.look_ahead, "speed": cam.position_smoothing_speed}
	cam.deadzone = Vector2.ZERO
	cam.look_ahead = 0.0
	cam.position_smoothing_speed = 3.0
	_eye = Node2D.new()
	_eye.name = "ArrivalEye"
	level.add_child(_eye)
	_eye.global_position = Vector2(van_x(0.0) + 90.0, 196.0)
	_eye_goal = _eye.global_position.x
	cam.follow(_eye, true)
	_set_zoom(ZOOM_WIDE)
	# the engine, under everything, until it dies
	_engine = AudioStreamPlayer.new()
	_engine.bus = &"SFX"
	_engine.volume_db = -14.0
	var s: AudioStream = load("res://audio/sfx/van_engine.wav")
	if s is AudioStreamWAV:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	_engine.stream = s
	add_child(_engine)
	_engine.play()
	# letterbox and black
	_layer = CanvasLayer.new()
	_layer.layer = 55
	add_child(_layer)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = StaticPalette.VOID
		bar.size = Vector2(4000, BAR_H)
		bar.position = Vector2(-1000, 0.0 if top else 360.0 - BAR_H)
		_layer.add_child(bar)
		_bars.append(bar)
	_shade = ColorRect.new()
	_shade.color = StaticPalette.VOID
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_shade)
	var skip := Label.new()
	skip.text = "E  skip"
	skip.add_theme_font_size_override("font_size", 8)
	skip.add_theme_color_override("font_color", Color(StaticPalette.PAPER, 0.7))
	skip.position = Vector2(590, 360.0 - BAR_H + 9.0)
	_layer.add_child(skip)
	ScreenFit.pin(skip, 1.0)
	var fade := create_tween()
	fade.tween_interval(0.5)
	fade.tween_property(_shade, "color:a", 0.0, 2.5).set_trans(Tween.TRANS_SINE)
	_place_van(0.0)


func _process(delta: float) -> void:
	if not playing:
		_tinker(delta)
		return
	_t += delta
	for a in SKIP_ACTIONS:
		if Input.is_action_just_pressed(a) and _t > 0.6:
			skipped = true
	if skipped or _t >= T_END:
		_finish()
		return
	_place_van(_t)
	while _sound < SOUNDS.size() and _t >= SOUNDS[_sound][0]:
		_cue(SOUNDS[_sound][1])
		_sound += 1
	if _t >= T_OUT and _out.is_empty():
		_get_out()
	while _line < LINES.size() and _t >= LINES[_line][0]:
		var l: Array = LINES[_line]
		var next: float = LINES[_line + 1][0] if _line + 1 < LINES.size() else T_END
		_say(l[1], l[2], minf(next - l[0], 4.2) + 0.2)
		_line += 1
	_walk(delta)
	_shot()
	_eye.global_position.x = lerpf(_eye.global_position.x, _eye_goal, 1.0 - exp(-delta * 1.6))
	_zoom = lerpf(_zoom, _zoom_goal, 1.0 - exp(-delta * 0.9))
	_set_zoom(_zoom)
	_update_bubbles()


## The van at film time t: where it is, how fast the wheels turn, coughing.
func _place_van(t: float) -> void:
	var x := van_x(t)
	var dt := 0.05
	_van.speed = (van_x(t + dt) - x) / dt if t < T_STOP else 0.0
	_van.global_position.x = x
	if t < T_BREAK:
		_van.sputter = 0.0
	elif t < T_STOP:
		_van.sputter = 0.5 if t < 30.0 else 1.0
	else:
		_van.sputter = 0.0
	if t >= 34.6 and not _van.broken:       # it dies: the lights go, the bonnet smokes
		_van.broken = true
		_van.lights = false
	if t >= T_OUT and _van.driver != null:
		_van.driver = null
		_van.riders.clear()


## Where the camera looks and how close, by the beat.
func _shot() -> void:
	if _t < T_BREAK:
		_eye_goal = _van.global_position.x + 70.0
		_zoom_goal = ZOOM_WIDE if _t < 6.0 else ZOOM_VAN
	elif _t < T_OUT:
		_eye_goal = _van.global_position.x + 30.0
		_zoom_goal = ZOOM_VAN
	elif _t < 55.0:
		_eye_goal = _home + 16.0
		_zoom_goal = ZOOM_TALK
	elif _t < 61.5:                         # "a door, a big one": out wide, looking down the road
		_eye_goal = _home + 230.0
		_zoom_goal = ZOOM_WIDE
	else:
		_eye_goal = _home + 30.0
		_zoom_goal = ZOOM_VAN


func _cue(name: StringName) -> void:
	Audio.sfx(name)
	match name:
		&"van_clunk":
			level.band.camera.shake(3.0, 0.4)
		&"van_die":
			if _engine:
				var t := create_tween()
				t.tween_property(_engine, "volume_db", -40.0, 1.2)
				t.tween_callback(_engine.stop)


## Out of the side door one by one, Geordy out of the cab to the bonnet.
func _get_out() -> void:
	var door := _home - 8.0
	var i := 0
	for m in level.band.members:
		var spot: float = _home + SPOTS[i % SPOTS.size()]
		_out[m] = spot
		m.set_meta(&"arrival_delay", i * 0.45)
		m.global_position = Vector2(door, _y)
		i += 1
	if _geordie:
		_geordie.visible = true
		_geordie.global_position = Vector2(_home + 22.0, _y)


func _walk(delta: float) -> void:
	for m: BandMember in _out:
		var wait: float = m.get_meta(&"arrival_delay", 0.0)
		if _t < T_OUT + wait:
			continue
		m.visible = true
		var goal: float = _out[m]
		var dx := goal - m.global_position.x
		var step := signf(dx) * minf(absf(dx), WALK * delta)
		m.global_position.x += step
		if absf(dx) > 0.5:
			m.facing = signf(dx)
			m.animate_as_follower(WALK)
		else:
			_face_beat(m)
			m.animate_as_follower(0.0)
	if _geordie and _geordie.visible:
		var spr: AnimatedSprite2D = _geordie._sprite
		var gx := _home + GEORDIE_AT
		var dx := gx - _geordie.global_position.x
		if absf(dx) > 0.5:
			_geordie.global_position.x += signf(dx) * minf(absf(dx), WALK * delta)
			spr.flip_h = false
			if spr.animation != &"walk":
				spr.play(&"walk")
		else:
			# at the bonnet he faces the van; looking down the road he turns east
			spr.flip_h = not (_t >= 55.0 and _t < 61.5)
			if spr.animation == &"walk":
				spr.play(&"idle_breathing")


## Standing about: face the middle of the group; down the road (east) when
## Geordy spots the door.
func _face_beat(m: BandMember) -> void:
	var f := signf(_home + 16.0 - m.global_position.x)
	if _t >= 55.6 and _t < 61.5:
		f = 1.0
	m.facing = f if f != 0.0 else 1.0


## A speech bubble over whoever talks (in the van: over their window).
func _say(who: StringName, text: String, seconds: float) -> void:
	var line := text
	var in_van := _t < T_OUT
	if in_van:
		line = "%s: %s" % [NAMES.get(who, String(who)), text]
	var b: SpeechBubble
	if _bubbles.has(who):
		b = _bubbles[who][0]
	else:
		b = SpeechBubble.new()
		b.z_index = 45
		level.add_child(b)
	b.set_text(line)
	b.visible = true
	_bubbles[who] = [b, _anchor(who, in_van), _t + seconds]


func _anchor(who: StringName, in_van: bool) -> Callable:
	if who == &"geordie":
		if in_van:
			return func() -> Vector2: return _van.seat_position(-1)
		return func() -> Vector2: return _geordie.global_position + Vector2(0, -38) if _geordie else Vector2(_home, _y - 40)
	var m := level.band.member_by_id(who)
	if in_van:
		var i := level.band.members.find(m)
		return func() -> Vector2: return _van.seat_position(i)
	return func() -> Vector2: return (m.global_position if m else Vector2(_home, _y)) + Vector2(0, -36)


func _update_bubbles() -> void:
	var cam := get_viewport().get_camera_2d()
	var s := 1.0 / cam.zoom.x if cam else 1.0
	for who in _bubbles.keys():
		var e: Array = _bubbles[who]
		var b: SpeechBubble = e[0]
		if _t > e[2]:
			b.visible = false
			continue
		var at: Vector2 = e[1].call()
		b.place(0.0, s)
		b.position += at


## The film's zoom whatever the player's zoom (pause menu) is: the same
## shots at 80% or 120%. (Back to the map's own 1x at the end.)
func _set_zoom(z: float) -> void:
	var player := maxf(Game.view_zoom_shown, 0.1) if playing else 1.0
	level.band.camera.set_scene_zoom(Vector2(z, z) / player)


## Straight to the end (a skip lands here): the van dead at home, everyone out
## where they stand, Geordy at the bonnet; then the game.
func _finish() -> void:
	playing = false
	skipped = true
	for who in _bubbles:
		_bubbles[who][0].queue_free()
	_bubbles.clear()
	if _engine:
		_engine.stop()
	_settle()
	var i := 0
	for m in level.band.members:
		m.global_position = Vector2(_home + SPOTS[i % SPOTS.size()], _y)
		m.facing = 1.0
		m.visible = true
		m.animate_as_follower(0.0)
		m.set_physics_process(true)
		i += 1
	var cam := level.band.camera
	cam.deadzone = _cam.get("deadzone", cam.deadzone)
	cam.look_ahead = _cam.get("look", cam.look_ahead)
	cam.position_smoothing_speed = _cam.get("speed", 8.0)
	_set_zoom(ZOOM_WIDE)                    # (playing is off: the map's 1x, times the player's zoom)
	level.band.locked = false
	level.band.active.set_active(true)
	cam.follow(level.band.active, true)
	if _eye:
		_eye.queue_free()
	level.hud.visible = true
	level.is_busy = false
	Game.set_flag(SEEN)
	if _layer:
		var out := create_tween().set_parallel()
		out.tween_property(_shade, "color:a", 0.0, 0.3)
		out.tween_property(_bars[0], "position:y", -BAR_H, 0.6)
		out.tween_property(_bars[1], "position:y", 360.0, 0.6)
		out.chain().tween_callback(_layer.queue_free)
	done.emit()


## The van as the arrival left it: dead at home, smoking; Geordy at it.
func _settle() -> void:
	_van.global_position.x = _home
	_van.speed = 0.0
	_van.sputter = 0.0
	_van.broken = true
	_van.lights = false
	_van.driver = null
	_van.riders.clear()
	if _geordie:
		_geordie.visible = true
		_geordie.global_position = Vector2(_home + GEORDIE_AT, _y)
		_geordie._sprite.flip_h = true
		_geordie._sprite.play(&"idle_breathing")


## Geordy at work: now and then a clank from under the bonnet.
func _tinker(delta: float) -> void:
	if _geordie == null or level == null or not _geordie.visible:
		return
	_clank -= delta
	if _clank > 0.0:
		return
	_clank = randf_range(5.0, 9.0)
	var cam := get_viewport().get_camera_2d()
	if cam and absf(cam.get_screen_center_position().x - _geordie.global_position.x) < 300.0:
		FloatText.spawn(level, _geordie.global_position + Vector2(-14, -30), ["*clank*", "*tink tink*", "hmm.", "*clunk*"].pick_random(),
			StaticPalette.SCAN)
