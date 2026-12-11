class_name StaticTransition
extends Node2D
## The film between the soundcheck and the Static (chapter D's opening,
## scenes/story/static_transition.tscn). The beat sheet of the design doc's
## section 6 ("Geordie driving"), cut down to 65 s (under 75):
##   cafe    0-8   Café De Kat at night; Geordie holds the van's door: "In. Now."
##   board   8-17  the cab: Geordie at the wheel, Geoff riding up front on the radio
##   drive  17-27  along the canal; Geoff turns the dial; the display glitches
##   smear  27-37  through the windscreen the city smears, the grade flips warm to cold
##   static 37-49  the van on a scan-line road between floating towers; faces lit cyan
##   tower  49-60  the transmitter tower, "Stay tuned... signal lock required."; they
##                 step out by the van; Geordie stays with it
##   title  60-65  STATIC BETWEEN STATIONS - SYNC SIGNAL
## Then Sync Signal, Room 1, by the van (SceneRouter). E / Enter / Space skips.
## Shots are drawn in code over the tour's own sprites (the band sheets,
## Geordie, the van); the CRT shader (shaders/crt_signal.gdshader) does the
## grade and the glitches. 640 x 360, letterboxed.

signal finished(next_scene: String)

const LEVEL := "res://scenes/levels/sync_signal.tscn"
const W := 640.0
const H := 360.0
const BAR_H := 30.0
const SKIP_ACTIONS: Array[StringName] = [&"interact", &"ui_accept", &"jump"]
const IGNORE_INPUT := 0.6                   # the key that opened the door doesn't skip it
## name, start (s), length (s)
const BEATS := [
	["cafe", 0.0, 8.0], ["board", 8.0, 9.0], ["drive", 17.0, 10.0], ["smear", 27.0, 10.0],
	["static", 37.0, 12.0], ["tower", 49.0, 11.0], ["title", 60.0, 5.0],
]
## time (s), length, who, line
const LINES := [
	[1.5, 4.5, "Geordie", "In. Now. I want to be on the ring road before the trams start."],
	[9.5, 3.4, "Geoff", "Home, Geordie. Or the next floor. Dealer's choice."],
	[13.2, 3.2, "Geordie", "Both are the same place tonight."],
	[30.0, 2.6, "Nikki", "Geordie... the road."],
	[33.0, 2.6, "Geordie", "I know. Hold on."],
	[43.5, 2.8, "Joep", "Sexy Joep is officially filing a complaint."],
	[46.5, 2.4, "Germ", "Keep the wheel straight."],
	[50.0, 3.4, "Radio", "Stay tuned... signal lock required."],
	[55.0, 2.4, "Geoff", "Wrong door again... but bigger."],
	[57.4, 2.6, "Geordie", "I'll stay with the van. Don't get lost. Especially you."],
]
const BACK_ROW := [&"nikki", &"jay", &"joep", &"germ"]
const VAN := preload("res://public/assets/vehicles/band_van.png")
const VAN_FRAME := Vector2(112, 56)
const VAN_GROUND := 50.0
const CRT := preload("res://shaders/crt_signal.gdshader")

var go_on := true                           # false: only emit finished (tests)
var t := 0.0
var done := false
var _frames := {}                           # id -> SpriteFrames
var _crt: ShaderMaterial
var _balloon: Label
var _who: Label
var _balloon_panel: Panel
var _line := -1
var _sounds := {}                           # cue -> played


## Seconds the film runs.
func total_time() -> float:
	var last: Array = BEATS[-1]
	return last[1] + last[2]


func beat_name() -> String:
	return beat()[0]


func beat() -> Array:
	for b: Array in BEATS:
		if t < b[1] + b[2]:
			return b
	return BEATS[-1]


## 0..1 through the current beat.
func beat_k() -> float:
	var b := beat()
	return clampf((t - b[1]) / b[2], 0.0, 1.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in [&"geoff", &"nikki", &"jay", &"joep", &"germ"]:
		var prof = load("res://resources/profiles/%s.tres" % id)
		_frames[id] = prof.sprite_frames if prof else null
	_frames[&"geordie"] = load("res://assets/sprites/characters/npc_geordie/npc_geordie_frames.tres")
	_build_overlay()
	Audio.music(&"radio_detuned", 0.5)
	var pad = get_tree().root.get_node_or_null("TouchPad")
	if pad and "suspended" in pad:
		pad.suspended = true                # a film: no on-screen pad over it


func _exit_tree() -> void:
	var pad = get_tree().root.get_node_or_null("TouchPad") if is_inside_tree() else null
	if pad and "suspended" in pad:
		pad.suspended = false


func _build_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 55
	add_child(layer)
	var grade := ColorRect.new()
	grade.size = Vector2(W, H)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crt = ShaderMaterial.new()
	_crt.shader = CRT
	grade.material = _crt
	layer.add_child(grade)
	for y in [0.0, H - BAR_H]:
		var bar := ColorRect.new()
		bar.color = StaticPalette.VOID
		bar.position = Vector2(0, y)
		bar.size = Vector2(W, BAR_H)
		layer.add_child(bar)
	_balloon_panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(StaticPalette.NIGHT, 0.9)
	sb.border_color = StaticPalette.SCAN
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	_balloon_panel.add_theme_stylebox_override("panel", sb)
	_balloon_panel.visible = false
	layer.add_child(_balloon_panel)
	_who = _label(9, StaticPalette.WARM)
	_balloon_panel.add_child(_who)
	_balloon = _label(11, StaticPalette.HOT)
	_balloon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balloon_panel.add_child(_balloon)
	var skip := _label(9, StaticPalette.SCAN)
	skip.text = "E  skip"
	skip.position = Vector2(W - 60, H - BAR_H + 9)
	layer.add_child(skip)


func _label(size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", StaticPalette.VOID)
	l.add_theme_constant_override("outline_size", 3)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if done or t < IGNORE_INPUT:
		return
	for a in SKIP_ACTIONS:
		if event.is_action_pressed(a):
			get_viewport().set_input_as_handled()
			skip()
			return


func skip() -> void:
	_finish()


func _finish() -> void:
	if done:
		return
	done = true
	Game.party.assign(Game.MEMBERS)          # the whole band's in the van
	Game.set_flag(&"static_film_seen")
	finished.emit(LEVEL)
	if go_on:
		SceneRouter.go_to(LEVEL)


func _process(delta: float) -> void:
	if done:
		return
	t += delta
	if t >= total_time():
		_finish()
		return
	_cues()
	_grade()
	_lines()
	queue_redraw()


func _cue(name: StringName, at: float) -> void:
	if t >= at and not _sounds.has(String(name) + str(at)):
		_sounds[String(name) + str(at)] = true
		Audio.sfx(name, 0.0)


func _cues() -> void:
	_cue(&"door_slam", 7.4)
	_cue(&"engine_start", 15.8)
	_cue(&"radio_crackle", 20.0)
	_cue(&"radio_glitch", 24.6)
	_cue(&"carrier_tone", 25.0)
	_cue(&"static_wind", 37.0)
	_cue(&"engine_stop", 53.0)
	_cue(&"title_hit", 60.0)
	if t >= 37.0 and not _sounds.has("music"):
		_sounds["music"] = true
		Audio.music(&"static_ambient", 2.0)


## Warm sodium to cold cyan / magenta; glitch spikes at the radio and the crossing.
func _grade() -> void:
	var cold := clampf((t - 27.0) / 10.0, 0.0, 1.0)
	var tint := StaticPalette.WARM.lerp(StaticPalette.CYAN, cold)
	_crt.set_shader_parameter("tint", tint)
	_crt.set_shader_parameter("tint_strength", lerpf(0.10, 0.12, cold))
	_crt.set_shader_parameter("scan_strength", lerpf(0.06, 0.22, cold))
	_crt.set_shader_parameter("aberration_px", lerpf(0.4, 1.6, cold))
	var g := 0.0
	if absf(t - 24.6) < 0.05:
		g = 1.0                             # the radio's one-frame glitch
	elif t > 33.0 and t < 39.0:
		g = 0.35 * (1.0 - absf(t - 36.0) / 3.0) + (0.4 if fmod(t, 1.3) < 0.06 else 0.0)
	elif t > 59.6 and t < 60.4:
		g = 0.8
	elif beat_name() == "title":
		g = 0.25 if fmod(t, 1.7) < 0.08 else 0.0
	_crt.set_shader_parameter("glitch", g)


func _lines() -> void:
	var now := -1
	for i in LINES.size():
		var l: Array = LINES[i]
		if t >= l[0] and t < l[0] + l[1]:
			now = i
	if now == _line:
		return
	_line = now
	if now < 0:
		_balloon_panel.visible = false
		return
	var l: Array = LINES[now]
	_who.text = String(l[2]).to_upper() if l[2] != "Radio" else "[ RADIO ]"
	_who.add_theme_color_override("font_color", StaticPalette.CYAN if l[2] == "Radio" else StaticPalette.WARM)
	_balloon.text = l[3]
	_balloon.custom_minimum_size = Vector2(300, 0)
	_balloon.size = Vector2(300, 0)
	_who.position = Vector2(8, 4)
	_balloon.position = Vector2(8, 16)
	var two := String(l[3]).length() > 50   # a long line wraps
	_balloon_panel.size = Vector2(316, 56 if two else 42)
	_balloon_panel.position = Vector2(W / 2.0 - 158, H - BAR_H - _balloon_panel.size.y - 6)
	_balloon_panel.visible = true
	Audio.sfx(&"radio_blip" if l[2] == "Radio" else &"talk", 0.0)


# --- Drawing -------------------------------------------------------------------------------

func _draw() -> void:
	match beat_name():
		"cafe": _shot_cafe()
		"board": _shot_cab(false)
		"drive": _shot_drive()
		"smear": _shot_smear()
		"static": _shot_static()
		"tower": _shot_tower()
		"title": _shot_title()


## A member (or Geordie) at `feet`, `s` x the world's sprite size.
func _cat(id: StringName, feet: Vector2, s := 1.0, anim := &"idle_breathing", flip := false, tint := Color.WHITE, phase := 0) -> void:
	var f: SpriteFrames = _frames.get(id)
	if f == null or not f.has_animation(anim):
		draw_rect(Rect2(feet - Vector2(6, 26) * s, Vector2(12, 26) * s), StaticPalette.SCAN_DARK)
		return
	var n := f.get_frame_count(anim)
	var fps := f.get_animation_speed(anim)
	var tex := f.get_frame_texture(anim, (int(t * fps) + phase) % n)
	var size := Vector2(96, 96) * 0.5 * s
	var r := Rect2(feet - Vector2(size.x / 2.0, size.y), size)
	if flip:
		draw_set_transform(Vector2(feet.x * 2.0, 0), 0.0, Vector2(-1, 1))
		r.position.x = feet.x - size.x / 2.0
	draw_texture_rect(tex, r, false, tint)
	draw_set_transform(Vector2.ZERO)


func _van(at: Vector2, s: float, frame: int, tint := Color.WHITE, flip := false) -> void:
	var src := Rect2(Vector2(frame % 4 * VAN_FRAME.x, 0), VAN_FRAME)
	draw_set_transform(at, 0.0, Vector2(-s if flip else s, s))
	draw_texture_rect_region(VAN, Rect2(Vector2(-VAN_FRAME.x / 2.0, -VAN_GROUND), VAN_FRAME), src, tint)
	draw_set_transform(Vector2.ZERO)


func _headlight(at: Vector2, dir: float, length: float, a: float) -> void:
	draw_colored_polygon(PackedVector2Array([at, at + Vector2(dir * length, -length * 0.18), at + Vector2(dir * length, length * 0.22)]),
		Color(StaticPalette.WARM, a))


func _sky(top: Color, bottom: Color) -> void:
	for i in 12:
		var k := i / 12.0
		draw_rect(Rect2(0, BAR_H + k * (H - 2 * BAR_H), W, (H - 2 * BAR_H) / 12.0 + 1), top.lerp(bottom, k))


## Café De Kat, night: Geordie holds the door, the band climbs in.
func _shot_cafe() -> void:
	_sky(Color("1a1d33"), Color("3a2a3a"))
	var ground := 268.0
	draw_rect(Rect2(40, 110, 230, ground - 110), Color("3b2a2e"))                 # the café
	draw_rect(Rect2(40, 110, 230, 4), Color("5a4040"))
	for i in 3:
		draw_rect(Rect2(64 + i * 66, 180, 40, 50), Color(StaticPalette.WARM, 0.55))   # warm windows
	draw_rect(Rect2(140, 200, 30, ground - 200), Color("241a1c"))                   # the door
	var on := fmod(t, 2.3) > 0.12 and not (t > 4.0 and t < 4.12)
	draw_string(ThemeDB.fallback_font, Vector2(78, 150), "CAFÉ DE KAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
		Color("ff5c8a") if on else Color("5a2a3a"))
	for i in 9:
		draw_rect(Rect2(270 + i * 44, 168 - (i % 3) * 18, 30, ground - 168 + (i % 3) * 18), Color("221f30"))
	draw_rect(Rect2(0, ground, W, H - ground), Color("2a2838"))                     # wet cobbles
	for i in 30:
		draw_rect(Rect2(fposmod(i * 47.0, W), ground + 6 + (i % 4) * 12, 18, 1), Color(StaticPalette.WARM, 0.12))
	draw_rect(Rect2(560, 150, 3, ground - 150), Color("4a4a5a"))                    # a street lamp
	draw_circle(Vector2(561, 150), 10.0, Color(StaticPalette.WARM, 0.25))
	_van(Vector2(430, ground), 1.6, 0)
	_cat(&"geordie", Vector2(500, ground), 1.5, &"idle_breathing", true)
	var order := [&"geoff", &"nikki", &"jay", &"joep", &"germ"]
	for i in order.size():
		var start := 0.8 + i * 1.1
		var x := lerpf(155.0, 395.0, clampf((t - start) / 2.6, 0.0, 1.0))
		if t < start or x >= 395.0:
			continue
		_cat(order[i], Vector2(x, ground), 1.5, &"walk", false, Color.WHITE, i)
	if t > 5.5:                             # the Germ's last, shoving a flight case
		var cx := lerpf(190.0, 380.0, clampf((t - 5.5) / 2.0, 0.0, 1.0))
		if cx < 380.0:
			draw_rect(Rect2(cx, ground - 22, 30, 22), Color("3a3a44"))
			draw_rect(Rect2(cx, ground - 22, 30, 3), Color("6a6a74"))


## The cab from the dashboard: Geordie at the wheel, Geoff on the radio; the
## four in the back. `cold`: lit by the Static.
func _shot_cab(cold: bool) -> void:
	var outside := StaticPalette.INDIGO if cold else Color("2a2438")
	_sky(outside, outside.darkened(0.3))
	# the windscreen view: lights sliding past
	for i in 8:
		var x := fposmod(i * 97.0 - t * (160.0 if not cold else 60.0), W + 100) - 50
		var c := StaticPalette.CYAN if cold else StaticPalette.WARM
		draw_circle(Vector2(x, 70 + (i % 3) * 8), 3.0, Color(c, 0.6))
	var light := Color(0.75, 0.95, 1.0) if cold else Color(1.0, 0.88, 0.72)
	var dim := light.darkened(0.35)
	draw_rect(Rect2(0, 110, W, 200), Color(StaticPalette.NIGHT, 0.85))             # the cab's shadow
	var back_x := [250.0, 300.0, 350.0, 400.0]
	for i in BACK_ROW.size():
		_cat(BACK_ROW[i], Vector2(back_x[i] + sin(t * 1.3 + i) * 3.0, 286), 1.7, &"idle_breathing", i % 2 == 1, dim, i * 2)
	_cat(&"geordie", Vector2(170, 292), 3.0, &"idle_breathing", false, light)
	_cat(&"geoff", Vector2(470, 292), 3.0, &"idle_breathing", true, light, 3)
	draw_rect(Rect2(0, 268, W, 62), Color("1c1b26"))                                # the dashboard
	draw_rect(Rect2(0, 268, W, 2), Color("3a3848"))
	draw_arc(Vector2(170, 300), 44.0, PI * 1.1, PI * 1.9, 24, Color("2c2a36"), 7.0)   # the wheel
	var radio := Rect2(286, 280, 70, 22)
	draw_rect(radio, Color("121019"))
	var disp := StaticPalette.CYAN if cold else Color("f2a03a")
	draw_rect(Rect2(radio.position + Vector2(4, 4), Vector2(44, 14)), Color(disp, 0.35))
	draw_string(ThemeDB.fallback_font, radio.position + Vector2(6, 15), "??.?" if cold else "98.7", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, disp)
	if cold:
		draw_rect(Rect2(0, BAR_H, W, H - 2 * BAR_H), Color(StaticPalette.CYAN, 0.05))


## Along the canal: the van rolls, Geoff reaches for the dial (the close-up).
func _shot_drive() -> void:
	if t >= 22.0:
		_shot_radio()
		return
	_sky(Color("1b1a30"), Color("2e2440"))
	var road := 236.0
	var scroll := t * 140.0
	for i in 12:                            # canal houses
		var x := fposmod(i * 70.0 - scroll * 0.4, W + 140) - 70
		var h := 90.0 + (i * 37 % 50)
		draw_rect(Rect2(x, road - h, 60, h), Color("2a2134"))
		for j in 3:
			draw_rect(Rect2(x + 8 + j * 16, road - h + 14, 8, 10), Color(StaticPalette.WARM, 0.35 if (i + j) % 3 else 0.0))
	for i in 6:                             # lamps
		var x := fposmod(i * 130.0 - scroll, W + 130) - 30
		draw_rect(Rect2(x, road - 70, 3, 70), Color("4a4a5a"))
		draw_circle(Vector2(x + 1, road - 70), 9.0, Color(StaticPalette.WARM, 0.25))
	draw_rect(Rect2(0, road, W, 24), Color("2a2838"))
	draw_rect(Rect2(0, road + 24, W, H - road - 24), Color("152033"))              # the canal
	for i in 20:
		var x := fposmod(i * 41.0 - scroll * 0.6, W)
		draw_rect(Rect2(x, road + 34 + (i % 5) * 10, 16, 1), Color(StaticPalette.WARM, 0.18))
	var bob := sin(t * 9.0) * 1.0
	_van(Vector2(320, road + 14 + bob), 1.8, int(t * 8.0))
	_headlight(Vector2(320 + 41 * 1.8, road - 8 + bob), 1.0, 160.0, 0.12)


## The radio close-up: Geoff's hand on the dial, the needle drifts, one frame of glitch.
func _shot_radio() -> void:
	_sky(Color("17141f"), Color("0f0d16"))
	var panel := Rect2(120, 90, 400, 170)
	draw_rect(panel, Color("2a2532"))
	draw_rect(panel, Color("4a4256"), false, 3.0)
	var disp := Rect2(150, 120, 240, 60)
	var glitch := absf(t - 24.6) < 0.05
	draw_rect(disp, Color("1a120a") if not glitch else StaticPalette.CYAN_DEEP)
	for i in 25:                            # the dial scale
		draw_rect(Rect2(disp.position.x + 8 + i * 9, disp.position.y + 40, 1, 8 if i % 5 == 0 else 4), Color("f2a03a", 0.8))
	var needle := disp.position.x + 20 + clampf((t - 22.0) / 5.0, 0.0, 1.0) * 190.0
	draw_rect(Rect2(needle, disp.position.y + 6, 2, 46), Color("ff5c3a") if not glitch else StaticPalette.MAGENTA)
	var freq := lerpf(98.7, 87.5, clampf((t - 22.0) / 5.0, 0.0, 1.0))
	draw_string(ThemeDB.fallback_font, disp.position + Vector2(10, 26), ("%.1f" % freq) if not glitch else "SYNC", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
		Color("f2a03a") if not glitch else StaticPalette.CYAN)
	var knob := Vector2(450, 150)
	var turn := (t - 22.0) * 0.9
	draw_circle(knob, 30.0, Color("3a3442"))
	draw_line(knob, knob + Vector2.from_angle(turn - PI / 2.0) * 26.0, Color("8a8296"), 3.0)
	# Geoff's sleeve and hand on the knob
	draw_rect(Rect2(470, 150, 170, 60), Color("5a3a5e"))
	draw_circle(knob + Vector2(18, 4), 18.0, Color("d9a07a"))
	if t > 25.0:                            # the carrier tone: rings over the speaker grille
		for i in 3:
			var r := fposmod((t - 25.0) * 40.0 + i * 20.0, 60.0)
			draw_arc(Vector2(300, 220), r, PI, TAU, 20, Color(StaticPalette.CYAN, 0.5 * (1.0 - r / 60.0)), 1.5)


## Through the windscreen: the city smears; the grade turns cold.
func _shot_smear() -> void:
	var k := beat_k()
	if t >= 32.5:
		_shot_cab(true)
		return
	_sky(Color("1b1a30").lerp(StaticPalette.NIGHT, k), Color("2e2440").lerp(StaticPalette.FOG, k))
	var push := 1.0 + k * 0.4                # a slow push through the glass
	for i in 26:                            # neon bleeding sideways
		var y := 80.0 + (i * 53 % 200)
		var x := fposmod(i * 83.0 - t * 300.0, W + 200) - 100
		var c: Color = [Color("ff5c8a"), StaticPalette.WARM, StaticPalette.CYAN, StaticPalette.MAGENTA][i % 4]
		draw_rect(Rect2(W / 2.0 + (x - W / 2.0) * push, y, 60.0 + k * 140.0, 2.0 + k * 2.0), Color(c, 0.25 + 0.3 * k))
	draw_rect(Rect2(0, 250, W, 80), Color("152033").lerp(StaticPalette.VOID, k))   # the canal...
	for i in 8:                             # ...reflecting a wrong sky
		draw_circle(Vector2(fposmod(i * 90.0 + t * 20.0, W), 290 + (i % 3) * 10), 2.0, Color(StaticPalette.CYAN, 0.6 * k))
	draw_rect(Rect2(0, 230, W, 100), Color(StaticPalette.NIGHT, 0.4))                # the bonnet
	_cat(&"geordie", Vector2(150, 340), 3.2, &"idle_breathing", false, Color(0.25, 0.3, 0.4))   # his silhouette


## The Static: the van on a scan-line road between floating towers.
func _shot_static() -> void:
	if t >= 43.0:
		_shot_cab(true)
		return
	_sky(StaticPalette.VOID, StaticPalette.FOG)
	for i in 7:                             # floating towers
		var x := fposmod(i * 120.0 - t * 25.0, W + 120) - 60
		var y := 120.0 + sin(t * 0.6 + i) * 8.0 + (i % 3) * 20.0
		var h := 70.0 + (i % 4) * 20.0
		draw_line(Vector2(x - 12, y + h), Vector2(x, y), StaticPalette.RUST_DARK, 2.0)
		draw_line(Vector2(x + 12, y + h), Vector2(x, y), StaticPalette.RUST_DARK, 2.0)
		draw_rect(Rect2(x - 16, y + h, 32, 6), Color(StaticPalette.INDIGO, 0.9))     # its island
		draw_circle(Vector2(x, y - 2), 2.0, StaticPalette.RED if int(t * 2.0 + i) % 2 else StaticPalette.RUST)
	for i in 4:
		draw_rect(Rect2(0, 150 + i * 30.0, W, 10), Color(StaticPalette.FOG, 0.12))
	var road := 250.0
	draw_rect(Rect2(0, road, W, 6), Color(StaticPalette.CYAN_DEEP, 0.8))
	var x0 := fposmod(-t * 120.0, 24.0)
	while x0 < W:                           # scan lines on the road
		draw_rect(Rect2(x0, road, 12, 2), StaticPalette.CYAN)
		x0 += 24.0
	for i in 6:
		draw_rect(Rect2(0, road + 10 + i * 7, W, 1), Color(StaticPalette.CYAN, 0.18 - i * 0.025))
	var jitter := Vector2(sin(t * 31.0) * (1.5 if fmod(t, 1.1) < 0.1 else 0.0), 0)
	_van(Vector2(300, road) + jitter, 1.8, int(t * 6.0), Color(0.72, 0.76, 0.95))
	_headlight(Vector2(300 + 41 * 1.8, road - 22), 1.0, 220.0, 0.14)
	if fmod(t, 0.9) < 0.08:                 # the van glitches: a ghost a few px off
		_van(Vector2(306, road - 2), 1.8, 0, Color(StaticPalette.MAGENTA, 0.35))


## The transmitter tower; the van stops; everyone steps out.
func _shot_tower() -> void:
	_sky(StaticPalette.VOID, StaticPalette.INDIGO)
	var ground := 270.0
	var base := Vector2(470, ground)        # the tower, from low down
	var top := Vector2(470, 40)
	for s in [-1.0, 1.0]:
		draw_line(base + Vector2(s * 70, 0), top, StaticPalette.RUST, 3.0)
	var k := 0.0
	while k < 0.95:
		var a := base.lerp(top, k) + Vector2(-70 * (1.0 - k), 0)
		var b := base.lerp(top, k + 0.08) + Vector2(70 * (1.0 - k - 0.08), 0)
		draw_line(a, b, StaticPalette.RUST_DARK, 1.5)
		k += 0.08
	var blink := int(t * 1.5) % 2 == 0
	draw_circle(top, 4.0, StaticPalette.RED if blink else StaticPalette.RUST)
	if blink:
		draw_circle(top, 14.0, Color(StaticPalette.RED, 0.2))
	# the semi-solid platform (it flickers at the edges)
	draw_rect(Rect2(40, ground, 520, 8), StaticPalette.NIGHT)
	draw_rect(Rect2(40, ground, 520, 2), StaticPalette.CYAN if fmod(t, 0.7) > 0.05 else StaticPalette.MAGENTA)
	for i in 12:
		draw_rect(Rect2(40 + i * 44, ground + 10 + (i % 3) * 6, 20, 2), Color(StaticPalette.CYAN, 0.2))
	var stop := clampf((t - 49.0) / 4.0, 0.0, 1.0)
	var vx := lerpf(-60.0, 200.0, 1.0 - pow(1.0 - stop, 2.0))
	_van(Vector2(vx, ground), 1.8, int(vx / 6.0) if stop < 1.0 else 0, Color(0.72, 0.76, 0.95))
	_headlight(Vector2(vx + 41 * 1.8, ground - 22), 1.0, 200.0, 0.16)
	if t > 53.5:
		var order := [&"geoff", &"nikki", &"jay", &"joep", &"germ"]
		for i in order.size():
			var out := clampf((t - 53.5 - i * 0.4) / 1.2, 0.0, 1.0)
			if out <= 0.0:
				continue
			var x := lerpf(vx + 30, 290.0 + i * 34.0, out)
			_cat(order[i], Vector2(x, ground), 1.5, &"walk" if out < 1.0 else &"idle_breathing", false, Color(0.8, 0.9, 1.0), i)
		var gx := lerpf(vx + 20, vx + 70, clampf((t - 54.0) / 1.0, 0.0, 1.0))
		_cat(&"geordie", Vector2(gx, ground), 1.5, &"idle_breathing", t > 57.4, Color(0.85, 0.9, 1.0))


func _shot_title() -> void:
	draw_rect(Rect2(0, 0, W, H), StaticPalette.VOID)
	var k := beat_k()
	var a := clampf(k * 4.0, 0.0, 1.0)
	var font := ThemeDB.fallback_font
	var title := "STATIC BETWEEN STATIONS"
	var sub := "SYNC SIGNAL"
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var shake := 2.0 if fmod(t, 1.7) < 0.08 else 0.0
	draw_string(font, Vector2((W - tw) / 2.0 - shake, 168), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(StaticPalette.MAGENTA, 0.5 * a))
	draw_string(font, Vector2((W - tw) / 2.0 + shake, 168), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(StaticPalette.CYAN, a))
	draw_rect(Rect2((W - tw) / 2.0, 180, tw * clampf(k * 2.0, 0.0, 1.0), 1), Color(StaticPalette.CYAN, 0.6 * a))
	draw_string(font, Vector2((W - sw) / 2.0, 206), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(StaticPalette.HOT, clampf(k * 3.0 - 0.6, 0.0, 1.0)))
