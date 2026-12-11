class_name StaticTransition
extends Node2D
## The film between the soundcheck and the Static (chapter D's opening,
## scenes/story/static_transition.tscn): an animated comic. Inked, halftoned
## panels (drawn by SpriteCook from the user's references, composed by
## tools/static_art.py into assets/static/film/), panels sliding in, pans and
## zooms, captions and speech balloons. It starts in the city's own colours and
## crosses into the Static's palette (shaders/comic_grade.gdshader, `shift`).
## When the radio turns it goes wild: hard cuts, lightning and thunder, driving
## rain, the picture shaking (`chaos()`), the radio's noise flat out.
##   cafe    0-9     Café De Kat, 2 a.m.; Geordy holds the van door: "In. Now."
##   board   9-17.5  from above along the canal; the cab, Geoff on the radio
##   radio  17.5-25  the dial; static crawls out of the speaker
##   mirror 25-30.5  the band in the rear-view mirror, scared
##   chaos  30.5-35.5 hard cuts: the radio, the faces, the cab, the road (CUTS)
##   front  35.5-40  the van head-on, lightning, lamps bursting
##   moon    40-43   the van under a red moon (a quick pan)
##   tear    43-48   the page tears open like paper
##   rip     48-54.5 the whole world rips apart; the Static behind it
##   skull  54.5-61.5 Geordy drives on; the mirror shows a skull
##   static 61.5-69.5 the causeway through the Static, the eye in the sea
##   title  69.5-75.5 CHAPTER D: INTO THE STATIC
## Then the Static map (where the van breaks down). E / Enter / Space skips.

signal finished(next_scene: String)

const LEVEL := "res://scenes/world/static_map.tscn"
const W := 640.0
const H := 360.0
const SKIP_ACTIONS: Array[StringName] = [&"interact", &"ui_accept", &"jump"]
const IGNORE_INPUT := 0.6                   # the key that opened the door doesn't skip it
const ART := "res://assets/static/film/%s.webp"
const GRADE := preload("res://shaders/comic_grade.gdshader")
const SLIDE := 0.55                         # s a panel takes to slide in
const PAPER := Color("efe4d2")
const INK := Color("141516")
const SHIFT_FROM := 43.0                    # the colours start to turn (the tear)...
const SHIFT_TO := 56.0                      # ...and are the Static's from here

## name, start (s), length (s)
const BEATS := [
	["cafe", 0.0, 9.0], ["board", 9.0, 8.5], ["radio", 17.5, 7.5], ["mirror", 25.0, 5.5],
	["chaos", 30.5, 5.0], ["front", 35.5, 4.5], ["moon", 40.0, 3.0], ["tear", 43.0, 5.0],
	["rip", 48.0, 6.5], ["skull", 54.5, 7.0], ["static", 61.5, 8.0], ["title", 69.5, 6.0],
]
## The panels of each page: art, where on the page (px), the crop of the art
## at the page's start and end (0..1 of the picture: x, y, w, h), when it
## slides in (s into the page) and from where.
const PAGES := {
	"cafe": [
		["cafe", Rect2(8, 8, 624, 344), Rect2(0.0, 0.08, 0.82, 0.8), Rect2(0.16, 0.14, 0.82, 0.8), 0.0, Vector2(0, 0)],
		["cafe", Rect2(452, 18, 170, 112), Rect2(0.69, 0.52, 0.16, 0.19), Rect2(0.71, 0.55, 0.12, 0.14), 3.2, Vector2(1, 0)],
	],
	"board": [
		["top", Rect2(8, 8, 624, 150), Rect2(0.0, 0.28, 1.0, 0.43), Rect2(0.0, 0.4, 1.0, 0.43), 0.0, Vector2(0, -1)],
		["cab", Rect2(8, 164, 624, 188), Rect2(0.04, 0.22, 0.92, 0.49), Rect2(0.02, 0.3, 0.92, 0.49), 0.6, Vector2(0, 1)],
	],
	"radio": [
		["hand", Rect2(8, 8, 624, 344), Rect2(0.0, 0.0, 1.0, 0.98), Rect2(0.12, 0.1, 0.7, 0.7), 0.0, Vector2(-1, 0)],
		["cab", Rect2(446, 190, 178, 150), Rect2(0.6, 0.2, 0.24, 0.34), Rect2(0.63, 0.22, 0.2, 0.28), 2.6, Vector2(1, 0)],
	],
	"mirror": [
		["mirror", Rect2(8, 8, 624, 200), Rect2(0.0, 0.14, 1.0, 0.57), Rect2(0.03, 0.18, 0.94, 0.54), 0.0, Vector2(0, -1)],
		["mirror", Rect2(8, 214, 150, 138), Rect2(0.135, 0.33, 0.15, 0.245), Rect2(0.145, 0.35, 0.13, 0.213), 0.8, Vector2(0, 1)],
		["mirror", Rect2(164, 214, 150, 138), Rect2(0.315, 0.33, 0.15, 0.245), Rect2(0.325, 0.35, 0.13, 0.213), 1.1, Vector2(0, 1)],
		["mirror", Rect2(320, 214, 150, 138), Rect2(0.485, 0.33, 0.15, 0.245), Rect2(0.495, 0.35, 0.13, 0.213), 1.4, Vector2(0, 1)],
		["mirror", Rect2(476, 214, 156, 138), Rect2(0.665, 0.33, 0.15, 0.245), Rect2(0.675, 0.35, 0.13, 0.213), 1.7, Vector2(0, 1)],
	],
	"chaos": [],                            # hard cuts instead (CUTS)
	"front": [
		["front", Rect2(8, 8, 624, 344), Rect2(0.0, 0.0, 1.0, 0.98), Rect2(0.2, 0.3, 0.56, 0.55), 0.0, Vector2(0, 0)],
	],
	"moon": [
		["moon", Rect2(8, 8, 624, 344), Rect2(0.0, 0.16, 0.7, 0.69), Rect2(0.3, 0.2, 0.7, 0.69), 0.0, Vector2(1, 0)],
	],
	"tear": [
		["tear", Rect2(8, 8, 624, 344), Rect2(0.05, 0.05, 0.9, 0.88), Rect2(0.0, 0.0, 1.0, 0.98), 0.0, Vector2(0, 0)],
	],
	"rip": [
		["rip", Rect2(8, 8, 624, 344), Rect2(0.0, 0.0, 1.0, 0.98), Rect2(0.22, 0.2, 0.62, 0.62), 0.0, Vector2(0, 0)],
	],
	"skull": [
		["skull", Rect2(8, 8, 624, 344), Rect2(0.12, 0.08, 0.84, 0.82), Rect2(0.0, 0.0, 1.0, 0.98), 0.0, Vector2(1, 0)],
		["skull", Rect2(18, 206, 178, 140), Rect2(0.13, 0.05, 0.2, 0.28), Rect2(0.15, 0.08, 0.16, 0.22), 2.6, Vector2(-1, 0)],
	],
	"static": [
		["static", Rect2(8, 8, 624, 240), Rect2(0.0, 0.18, 0.96, 0.66), Rect2(0.04, 0.24, 0.96, 0.66), 0.0, Vector2(0, -1)],
		["static", Rect2(8, 254, 308, 98), Rect2(0.46, 0.35, 0.3, 0.17), Rect2(0.5, 0.37, 0.22, 0.125), 1.8, Vector2(-1, 0)],
		["static", Rect2(324, 254, 308, 98), Rect2(0.2, 0.76, 0.3, 0.17), Rect2(0.25, 0.78, 0.22, 0.125), 2.4, Vector2(1, 0)],
	],
	"title": [],
}
## The chaos page: hard cuts, each [art, crop (0..1), length s, tilt (rad)],
## faster and faster; a flash of noise between them.
const CUTS := [
	["hand", Rect2(0.42, 0.0, 0.5, 0.55), 0.6, -0.04], ["mirror", Rect2(0.13, 0.3, 0.17, 0.3), 0.5, 0.05],
	["cab", Rect2(0.58, 0.1, 0.38, 0.6), 0.5, -0.06], ["front", Rect2(0.1, 0.05, 0.75, 0.85), 0.45, 0.04],
	["mirror", Rect2(0.665, 0.3, 0.17, 0.3), 0.4, -0.05], ["cab", Rect2(0.04, 0.05, 0.4, 0.65), 0.35, 0.06],
	["mirror", Rect2(0.315, 0.3, 0.17, 0.3), 0.32, 0.05], ["hand", Rect2(0.1, 0.25, 0.5, 0.6), 0.3, -0.07],
	["mirror", Rect2(0.485, 0.3, 0.17, 0.3), 0.28, -0.04], ["front", Rect2(0.25, 0.3, 0.45, 0.5), 0.26, 0.07],
	["cab", Rect2(0.6, 0.2, 0.25, 0.35), 0.24, -0.06], ["mirror", Rect2(0.02, 0.15, 0.96, 0.55), 0.8, 0.0],
]
## When lightning strikes (s); the thunder follows.
const LIGHTNING := [25.3, 30.6, 31.9, 33.4, 34.7, 35.7, 37.9, 41.2, 43.3, 45.2, 48.3, 50.9, 53.4]
## time (s), length, who, line, where it points (page px; a zero vector: no tail)
const LINES := [
	[1.6, 4.4, "Geordy", "In. Now. I want to be on the ring road before the trams start.", Vector2(540, 96)],
	[10.2, 3.2, "Geoff", "Home, Geordy. Or the next floor. Dealer's choice.", Vector2(470, 232)],
	[13.8, 3.0, "Geordy", "Both are the same place tonight.", Vector2(150, 222)],
	[20.4, 3.0, "Radio", "Stay tuned... signal lock required.", Vector2.ZERO],
	[25.8, 2.2, "Nikki", "Geordy... the road.", Vector2(84, 262)],
	[28.2, 2.2, "Geordy", "I know. Hold on.", Vector2.ZERO],
	[31.0, 1.6, "Jay", "What IS that?!", Vector2.ZERO],
	[32.8, 1.5, "Germ", "Hold on to something!", Vector2.ZERO],
	[34.4, 1.2, "Joep", "Make it stop!", Vector2.ZERO],
]
## time, length, text, top-left (page px): the narration boxes
const CAPTIONS := [
	[0.6, 6.4, "AMSTERDAM. 02:14.\nTHE LAST TRAM IS LONG GONE.", Vector2(18, 18)],
	[18.0, 5.6, "SOMEWHERE BETWEEN\nTWO STATIONS...", Vector2(18, 18)],
	[40.1, 2.8, "THE CANAL RAN OUT.\nTHE ROAD DIDN'T.", Vector2(18, 18)],
	[48.6, 4.4, "AND THEN THE WORLD\nTORE OPEN.", Vector2(18, 18)],
	[55.1, 5.2, "GEORDY DIDN'T BLINK.", Vector2(400, 18)],
]

var go_on := true                           # false: only emit finished (tests)
var t := 0.0
var done := false
var _tex := {}                              # art name -> Texture2D
var _grade: ShaderMaterial
var _ink: Node2D                            # captions and balloons, over the grade
var _dots: Texture2D                        # the paper's halftone
var _sounds := {}                           # cue -> played
var _line := -1
var _snow: Array[Texture2D] = []            # TV noise frames
var _shake := Vector2.ZERO                  # this frame's shake (page px)


class Ink:
	extends Node2D
	var film: StaticTransition

	func _draw() -> void:
		film._draw_ink(self)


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


## 0 (calm) .. 1 (everything going wrong): how hard it shakes, rains and hisses.
func chaos() -> float:
	var c := 0.0
	if t < 17.5:
		c = 0.0
	elif t < 25.0:
		c = smoothstep(20.0, 24.8, t) * 0.45          # the radio turns
	elif t < 30.5:
		c = 0.35 + smoothstep(28.0, 30.4, t) * 0.4
	elif t < 43.0:
		c = 1.0 if t < 35.5 else 0.8
	elif t < 54.5:
		c = 1.0 - smoothstep(50.5, 54.4, t) * 0.6
	for at: float in LIGHTNING:              # every strike kicks it
		if t >= at and t < at + 0.35:
			c = maxf(c, 1.0 - (t - at) / 0.35 * 0.4)
	return c


## How bright the lightning is now (0..1).
func flash() -> float:
	var f := 0.0
	for at: float in LIGHTNING:
		var k := t - at
		if k >= 0.0 and k < 0.32:
			f = maxf(f, 1.0 - k / 0.32 if k > 0.1 or k < 0.04 else 0.35)   # a double flicker
	return f


## 0 (the city's colours) .. 1 (the Static's).
func shift() -> float:
	return smoothstep(SHIFT_FROM, SHIFT_TO, t)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR    # HD panels, not pixel art
	for b: Array in BEATS:
		for p: Array in PAGES[b[0]]:
			if not _tex.has(p[0]):
				_tex[p[0]] = load(ART % p[0])
	_dots = _halftone()
	for i in 4:
		_snow.append(_noise_frame(i))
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
	_grade = ShaderMaterial.new()
	_grade.shader = GRADE
	grade.material = _grade
	layer.add_child(grade)
	var top := CanvasLayer.new()
	top.layer = 56
	add_child(top)
	_ink = Ink.new()
	_ink.film = self
	_ink.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	top.add_child(_ink)


## An 8 x 8 tile with one soft dot: the paper's print texture.
func _halftone() -> Texture2D:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		for x in 8:
			var d := Vector2(x - 3.5, y - 3.5).length()
			img.set_pixel(x, y, Color(INK, clampf(1.6 - d, 0.0, 1.0) * 0.08))
	return ImageTexture.create_from_image(img)


## A 160 x 90 frame of TV snow (drawn stretched over the page).
func _noise_frame(i: int) -> Texture2D:
	var img := Image.create(160, 90, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 911 + i
	for y in 90:
		var row := rng.randf() < 0.06          # a torn scanline now and then
		for x in 160:
			var v := rng.randf()
			if row:
				v = 0.5 + v * 0.5
			img.set_pixel(x, y, Color(v, v, v * 1.04, 1.0))
	return ImageTexture.create_from_image(img)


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
	_grade_now()
	_talk()
	queue_redraw()
	_ink.queue_redraw()


func _cue(name: StringName, at: float) -> void:
	if t >= at and not _sounds.has(String(name) + str(at)):
		_sounds[String(name) + str(at)] = true
		Audio.sfx(name, 0.0)


func _cues() -> void:
	for i in 10:                            # rain on the roof, until the world tears
		_cue(&"rain_loop", i * 5.8)
	_cue(&"door_slam", 8.4)
	_cue(&"engine_start", 15.8)
	_cue(&"radio_crackle", 18.4)
	_cue(&"radio_glitch", 20.6)
	_cue(&"carrier_tone", 21.2)
	_cue(&"radio_glitch", 22.8)
	_cue(&"static_burst", 23.9)
	for at: float in LIGHTNING:
		_cue(&"thunder", at + 0.12)
	for at in [30.5, 31.6, 32.5, 33.5, 34.3, 35.0]:   # the chaos: the radio flat out
		_cue(&"static_burst", at)
	_cue(&"radio_glitch", 31.2)
	_cue(&"radio_glitch", 34.0)
	_cue(&"radio_glitch", 43.0)
	_cue(&"static_wind", 43.4)
	_cue(&"static_burst", 44.1)
	_cue(&"static_burst", 48.4)
	_cue(&"static_wind", 49.0)
	_cue(&"title_hit", 69.5)
	if t >= 43.0 and not _sounds.has("music"):
		_sounds["music"] = true
		Audio.music(&"static_ambient", 2.0)


func _grade_now() -> void:
	_grade.set_shader_parameter("shift", shift())
	_grade.set_shader_parameter("warmth", 0.08 * (1.0 - shift()))
	var g := 0.0
	var c := chaos()
	if c > 0.3 and fmod(t * 7.3, 1.0) < c * 0.3:
		g = c * 0.8                         # it glitches as often as it's wild
	if absf(t - 23.9) < 0.12:
		g = 1.0                             # the radio blows
	elif t > 42.6 and t < 45.0:
		g = maxf(g, 0.85 * (1.0 - absf(t - 43.6) / 1.6))   # the tear
	elif t > 69.1 and t < 70.0:
		g = 0.8
	elif beat_name() == "title":
		g = 0.3 if fmod(t, 1.7) < 0.08 else 0.0
	elif t > SHIFT_TO and c < 0.3:
		g = maxf(g, 0.25 if fmod(t, 3.1) < 0.05 else 0.0)
	_grade.set_shader_parameter("glitch", clampf(g, 0.0, 1.0))


func _talk() -> void:
	var now := -1
	for i in LINES.size():
		var l: Array = LINES[i]
		if t >= l[0] and t < l[0] + l[1]:
			now = i
	if now != _line:
		_line = now
		if now >= 0:
			Audio.sfx(&"radio_blip" if LINES[now][2] == "Radio" else &"talk", 0.0)


# --- The pages ---------------------------------------------------------------------------------

func _draw() -> void:
	var b := beat()
	var name: String = b[0]
	var k := t - float(b[1])
	draw_rect(Rect2(0, 0, W, H), PAPER)
	draw_texture_rect(_dots, Rect2(0, 0, W, H), true)
	if name == "title":
		_title(k)
		return
	var c := chaos()
	var j := floori(t * 30.0)                # the picture shakes
	var sx := (fposmod(sin(j * 12.9898) * 43758.5453, 1.0) - 0.5) * 2.0
	var sy := (fposmod(sin(j * 78.233) * 12543.137, 1.0) - 0.5) * 2.0
	_shake = Vector2(sx, sy) * 7.0 * c * c
	draw_set_transform(_shake)
	if name == "tear":
		_tear(k)
	elif name == "chaos":
		_cuts(k)
	else:
		for p: Array in PAGES[name]:
			_panel(p, k, b[2])
	_fx(name, k)
	_storm(name, k, c)
	draw_set_transform(Vector2.ZERO)
	if k < 0.18 and name != "chaos":        # a page turns: a flash of paper
		draw_rect(Rect2(0, 0, W, H), Color(PAPER, 1.0 - k / 0.18))


## The chaos page: one hard cut after the other, tilted, zooming in, with a
## burst of TV snow between them.
func _cuts(k: float) -> void:
	var at := 0.0
	var cut: Array = CUTS[-1]
	for c: Array in CUTS:
		if k < at + float(c[2]):
			cut = c
			break
		at += float(c[2])
	var into := clampf((k - at) / float(cut[2]), 0.0, 1.0)
	var tex: Texture2D = _tex[cut[0]]
	var crop: Rect2 = cut[1]
	var z := 1.0 - 0.12 * into                 # pushing in
	var src := Rect2(crop.position + crop.size * (1.0 - z) * 0.5, crop.size * z)
	var dest := Rect2(8, 8, 624, 344)
	var centre := Vector2(W, H) / 2.0
	draw_set_transform(centre + _shake, float(cut[3]), Vector2.ONE * 1.08)
	draw_rect(Rect2(dest.position - centre, dest.size).grow(3), INK)
	draw_texture_rect_region(tex, Rect2(dest.position - centre, dest.size), _px(tex, src))
	draw_set_transform(_shake)
	if into * float(cut[2]) < 0.07:          # the smash: a frame of snow
		draw_texture_rect(_snow[floori(t * 40.0) % _snow.size()], Rect2(0, 0, W, H), false, Color(1, 1, 1, 0.9))


## Rain, TV snow and lightning, as hard as chaos() says.
func _storm(name: String, k: float, c: float) -> void:
	var rain := 0.0
	if t < 54.5 and name != "title":
		rain = 0.6 + c * 1.6
	if rain > 0.0 and name != "cafe" and name != "board":   # (those two rain already)
		var n := int(60 * rain)
		var slant := 4.0 + c * 10.0
		for i in n:
			var h := fposmod(sin(i * 91.733) * 24634.6345, 1.0)
			var x := fposmod(h * W * 1.4 + t * (120.0 + c * 260.0) - i * 5.0, W * 1.3) - 60.0
			var y := fposmod(h * 811.0 + t * (480.0 + c * 520.0) * (0.8 + h * 0.4), H + 60.0) - 30.0
			draw_line(Vector2(x, y), Vector2(x - slant, y + 12 + c * 10), Color(0.85, 0.92, 1.0, 0.16 + 0.14 * c), 1.0 + c * 0.6)
	var snow := 0.0
	if name == "radio" and k > 2.5:
		snow = clampf((k - 2.5) / 4.0, 0.0, 1.0) * 0.22
	elif c > 0.3:
		snow = 0.08 + c * 0.16
	if snow > 0.0:
		var flick := fposmod(sin(floori(t * 24.0) * 3.7) * 437.5, 1.0)
		draw_texture_rect(_snow[floori(t * 24.0) % _snow.size()], Rect2(0, 0, W, H), false,
			Color(1, 1, 1, snow * (0.6 + 0.8 * flick)))
		for i in int(c * 5.0):              # torn scanlines
			var h := fposmod(sin((floori(t * 18.0) + i * 7) * 5.31) * 9911.3, 1.0)
			draw_rect(Rect2(0, h * H, W, 2 + h * 5), Color(StaticPalette.CYAN if i % 2 else PAPER, 0.25 * c))
	var f := flash()
	if f > 0.0:
		for at: float in LIGHTNING:
			if t >= at and t < at + 0.16:
				_bolt(at)
		draw_rect(Rect2(0, 0, W, H), Color(0.93, 0.96, 1.0, 0.75 * f))


## A forked bolt from the top of the page, different every strike.
func _bolt(seed_t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(seed_t * 100.0)
	var p := Vector2(rng.randf_range(60, W - 60), -4)
	var pts := PackedVector2Array([p])
	while p.y < H * rng.randf_range(0.55, 0.9):
		p += Vector2(rng.randf_range(-26, 26), rng.randf_range(14, 30))
		pts.append(p)
		if rng.randf() < 0.22:              # a fork
			var q := p
			var fork := PackedVector2Array([q])
			for i in 3:
				q += Vector2(rng.randf_range(-30, 30), rng.randf_range(10, 22))
				fork.append(q)
			draw_polyline(fork, Color(0.85, 0.97, 1.0, 0.9), 1.5)
	draw_polyline(pts, Color(StaticPalette.CYAN, 0.5), 7.0)
	draw_polyline(pts, Color(0.97, 1.0, 1.0), 2.5)


## One panel: slides in, its crop easing from start to end over the page.
func _panel(p: Array, k: float, length: float) -> void:
	var appear: float = p[4]
	if k < appear:
		return
	var tex: Texture2D = _tex[p[0]]
	var dest: Rect2 = p[1]
	var e := clampf((k - appear) / SLIDE, 0.0, 1.0)
	e = 1.0 - pow(1.0 - e, 3.0)
	var dir: Vector2 = p[5]
	dest.position += dir * (1.0 - e) * 60.0
	var a := e if dir != Vector2.ZERO else 1.0
	var src := _crop(p, k, length)
	draw_rect(dest.grow(3), Color(INK, a))
	draw_texture_rect_region(tex, dest, _px(tex, src), Color(1, 1, 1, a))
	draw_rect(dest.grow(1), Color(INK, a * 0.6), false, 1.0)


func _crop(p: Array, k: float, length: float) -> Rect2:
	var s := smoothstep(0.0, 1.0, clampf(k / length, 0.0, 1.0))
	var a: Rect2 = p[2]
	var b: Rect2 = p[3]
	return Rect2(a.position.lerp(b.position, s), a.size.lerp(b.size, s))


func _px(tex: Texture2D, r: Rect2) -> Rect2:
	var s := tex.get_size()
	return Rect2(r.position * s, r.size * s)


## The red-moon page tears in two along a ragged line; the Static behind it.
func _tear(k: float) -> void:
	_panel(PAGES["tear"][0], k, 5.0)
	var moon: Array = PAGES["moon"][0]
	var pull := smoothstep(0.2, 1.6, k)
	if pull >= 1.0:
		return
	var tex: Texture2D = _tex["moon"]
	var dest: Rect2 = moon[1]
	var src: Rect2 = moon[3]
	var edge := PackedVector2Array()       # a ragged diagonal, top to bottom
	var n := 18
	for i in n + 1:
		var y := dest.position.y + dest.size.y * i / n
		var x := dest.position.x + dest.size.x * (0.62 - 0.22 * float(i) / n)
		x += (fposmod(sin(i * 12.9898) * 43758.5453, 1.0) - 0.5) * 34.0
		edge.append(Vector2(x, y))
	var left := PackedVector2Array([dest.position])
	left.append_array(edge)
	left.append(Vector2(dest.position.x, dest.end.y))
	var right := edge.duplicate()
	right.reverse()
	right.insert(0, dest.end)
	right.insert(0, Vector2(dest.end.x, dest.position.y))
	_piece(left, tex, dest, src, Vector2(-260, -40) * pull, -0.08 * pull)
	_piece(right, tex, dest, src, Vector2(300, 50) * pull, 0.1 * pull)


func _piece(poly: PackedVector2Array, tex: Texture2D, dest: Rect2, src: Rect2, move: Vector2, turn: float) -> void:
	var uvs := PackedVector2Array()
	var pts := PackedVector2Array()
	var c := dest.get_center()
	for p in poly:
		uvs.append(src.position + (p - dest.position) / dest.size * src.size)
		pts.append(c + (p - c).rotated(turn) + move)
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, PAPER, 3.0)      # the torn paper's white edge


func _fx(name: String, k: float) -> void:
	match name:
		"cafe", "board":                    # rain
			for i in 70:
				var h := fposmod(sin(i * 78.233) * 43758.5453, 1.0)
				var x := fposmod(h * W * 1.3 + t * 90.0 - i * 3.0, W * 1.2) - 40.0
				var y := fposmod(h * 977.0 + t * 420.0 * (0.8 + h * 0.4), H + 40.0) - 20.0
				draw_line(Vector2(x, y), Vector2(x - 3, y + 11), Color(0.85, 0.9, 1.0, 0.18), 1.0)
		"radio":                            # static crawling out of the speaker
			if k > 2.4:
				var amount := clampf((k - 2.4) / 1.2, 0.0, 1.0)
				for j in 5:
					var pts := PackedVector2Array([Vector2(392, 74)])
					var seed_t := floori(t * 14.0) + j * 31
					for s in 6:
						var r := fposmod(sin(float(seed_t * 7 + s) * 12.9898) * 43758.5453, 1.0)
						pts.append(pts[-1] + Vector2(20.0 + r * 16.0, (r - 0.5) * 34.0).rotated(-0.9 + j * 0.45))
					draw_polyline(pts, Color(0.5, 0.88, 0.81, 0.8 * amount), 1.5)
		"moon":                             # speed lines
			for i in 26:
				var h := fposmod(sin(i * 3.17) * 917.13, 1.0)
				var y := 40.0 + h * 290.0
				var x := fposmod(-t * 700.0 * (0.6 + h) + i * 97.0, W + 200.0) - 100.0
				draw_line(Vector2(x, y), Vector2(x + 60 + h * 80, y), Color(PAPER, 0.25), 1.0)
		"skull", "static":                  # drifting static
			for i in 60:
				var h := fposmod(sin(i * 5.71) * 2311.7, 1.0)
				var p := Vector2(fposmod(h * 1931.0 + t * (8 + h * 20), W), fposmod(h * 733.0 - t * (5 + h * 9), H))
				draw_rect(Rect2(p, Vector2(1.5, 1.5)), Color(0.55, 0.65, 0.65, 0.5 * h))
	if name == "skull" and absf(k - 2.6) < 0.25:
		draw_rect(Rect2(0, 0, W, H), Color(0.94, 0.23, 0.11, 0.35 * (1.0 - absf(k - 2.6) / 0.25)))


## The title card: the Static, dark, under the chapter's name.
func _title(k: float) -> void:
	var tex: Texture2D = _tex["static"]
	draw_rect(Rect2(0, 0, W, H), INK)
	var z := 1.0 + k * 0.02
	var src := Rect2(0.5 - 0.5 / z, 0.5 - 0.5 / z, 1.0 / z, 0.98 / z)
	draw_texture_rect_region(tex, Rect2(0, 0, W, H), _px(tex, src), Color(0.55, 0.6, 0.6, clampf(k / 0.8, 0.0, 1.0)))
	draw_rect(Rect2(0, 0, W, H), Color(INK, 0.35))


# --- Words (drawn over the grade, crisp) --------------------------------------------------------

func _draw_ink(on: CanvasItem) -> void:
	var font := ThemeDB.fallback_font
	if beat_name() == "title":
		var k := t - float(beat()[1])
		var a := clampf((k - 0.3) / 0.6, 0.0, 1.0)
		_centred(on, font, "CHAPTER D", 150, 14, Color(StaticPalette.WARM, a))
		_centred(on, font, "INTO THE STATIC", 196, 40, Color(StaticPalette.HOT, a))
		_centred(on, font, "SYNC SIGNAL", 226, 13, Color(StaticPalette.CYAN, clampf((k - 1.2) / 0.6, 0.0, 1.0)))
		_centred(on, font, "E  skip", 344, 9, Color(StaticPalette.SCAN, 0.7))
		return
	for c: Array in CAPTIONS:
		if t >= c[0] and t < c[0] + c[1]:
			_caption(on, font, c[2], c[3], clampf((t - c[0]) / 0.3, 0.0, 1.0) * clampf((c[0] + c[1] - t) / 0.3, 0.0, 1.0))
	if _line >= 0:
		var l: Array = LINES[_line]
		_balloon(on, font, l, clampf((t - l[0]) / 0.25, 0.0, 1.0) * clampf((l[0] + l[1] - t) / 0.2, 0.0, 1.0))
	on.draw_string(font, Vector2(W - 52, H - 8), "E  skip", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(INK, 0.55))


func _centred(on: CanvasItem, font: Font, s: String, y: float, size: int, c: Color) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	on.draw_string_outline(font, Vector2((W - w) / 2.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(INK, c.a))
	on.draw_string(font, Vector2((W - w) / 2.0, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


## A narration box: the city's yellow, the Static's paper later.
func _caption(on: CanvasItem, font: Font, text: String, at: Vector2, a: float) -> void:
	var size := 10
	var lines := text.split("\n")
	var w := 0.0
	for s in lines:
		w = maxf(w, font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	var box := Rect2(at, Vector2(w + 14, lines.size() * 13 + 8))
	var fill := Color("f4d77a").lerp(StaticPalette.PAPER, shift())
	on.draw_rect(Rect2(box.position + Vector2(3, 3), box.size), Color(INK, 0.5 * a))
	on.draw_rect(box, Color(fill, a))
	on.draw_rect(box, Color(INK, a), false, 1.5)
	for i in lines.size():
		on.draw_string(font, at + Vector2(7, 15 + i * 13), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, a))


## A speech balloon pointing at whoever talks; the radio's is a dark box.
func _balloon(on: CanvasItem, font: Font, l: Array, a: float) -> void:
	var size := 11
	var who: String = l[2]
	var text: String = l[3]
	var at: Vector2 = l[4]
	var typing := minf(0.9, float(l[1]) * 0.25)   # a shout is out at once
	var shown := int(clampf((t - float(l[0])) / typing, 0.0, 1.0) * text.length())
	var width := 230.0
	var lines := _wrap(font, text, width, size)
	var box := Rect2(0, 0, width + 16, lines.size() * 14 + 24)
	if at == Vector2.ZERO:
		box.position = Vector2((W - box.size.x) / 2.0, H - box.size.y - 16)
	else:
		box.position = at + Vector2(-box.size.x * 0.5, -box.size.y - 46)
		if box.position.y < 8:
			box.position.y = at.y + 40
	box.position.x = clampf(box.position.x, 8, W - box.size.x - 8)
	box.position.y = clampf(box.position.y, 8, H - box.size.y - 8)
	var fill := Color("fbf8f2")
	if who == "Radio":
		fill = Color(StaticPalette.CYAN_DEEP)
	if at != Vector2.ZERO:                  # the tail
		var below := at.y > box.end.y
		var base := Vector2(clampf(at.x, box.position.x + 20, box.end.x - 20), box.end.y - 2 if below else box.position.y + 2)
		var tip := base.lerp(at, 0.75)
		on.draw_colored_polygon(PackedVector2Array([base + Vector2(-8, 0), base + Vector2(8, 0), tip]), Color(fill, a))
		on.draw_polyline(PackedVector2Array([base + Vector2(-8, 0), tip, base + Vector2(8, 0)]), Color(INK, a), 1.5)
	on.draw_rect(Rect2(box.position + Vector2(3, 3), box.size), Color(INK, 0.35 * a))
	on.draw_rect(box, Color(fill, a))
	on.draw_rect(box, Color(INK, a), false, 1.5)
	var name_c := StaticPalette.CYAN if who == "Radio" else Color("b04a2a")
	on.draw_string(font, box.position + Vector2(8, 12), "[ RADIO ]" if who == "Radio" else who.to_upper(),
		HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(name_c, a))
	var text_c := StaticPalette.HOT if who == "Radio" else INK
	var left := shown
	for i in lines.size():
		var s: String = lines[i]
		var part := s.left(left)
		left -= s.length() + 1
		if part.is_empty():
			break
		on.draw_string(font, box.position + Vector2(8, 26 + i * 14), part, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(text_c, a))


func _wrap(font: Font, text: String, width: float, size: int) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word in text.split(" "):
		var next := word if line.is_empty() else line + " " + word
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = next
	out.append(line)
	return out
