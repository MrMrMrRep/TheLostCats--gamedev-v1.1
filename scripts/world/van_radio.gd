class_name VanRadio
extends Node
## The band van's radio: four stations and off. R in the van turns the dial:
##   1 ChillX 69.7 FM, 2 Pixel FM, 3 Space FM, 4 Dance Dance Retribution
##   (DDR), 5 off.
## The stations are the user's recorded broadcasts (tools/make_radio_stations.py):
## each one's broadcasts play one after the other, then from the top again
## (ChillX has two, the others one).
##
## They're live: every station is a loop running against the real clock
## (`live()`: Unix time, plus a different start for each station), so tuning
## back in finds it further on, never at the start, and nothing has to play
## to keep it going. Only what you hear is ever playing: one 60 s piece at a
## time (audio/stations/, loaded from the project folder or fetched over HTTP
## in the web build), the next fetched shortly before it's needed. Switching
## stations crackles (static.wav).
##
## Where you hear it: in the van, full (`power(true)`). Out of the van it plays
## on from the parked van (`van`, `listener`): quieter and muffled, fading out
## with distance, silent past RadioConfig.hear_px, where it stops altogether
## (and picks up live again when you come back). The map's music turns down
## while it's that close. The dial position stays (Game.radio_channel).
##
## The intro's van plays the band's own tape (`play_title`), not a station.

signal tuned(text: String)

const STATIONS_PATH := "res://resources/radio/stations.json"
const PIECES := "res://audio/stations/%s/%d_%03d.ogg"
const STATIC := "res://audio/radio/static.wav"
const OFF := 4                              # channel 5 on the dial
const CHANNELS := 5
const BUS := &"Radio"
const TAPES := {"The Lost Cats - Drums Motif": "res://audio/music/drums_motif.wav"}

var config := RadioConfig.get_default()
var is_on := false                          # in the van: the radio is up loud
var van: Node2D                             # the van it plays from when you're out of it
var listener: Node2D                        # who's listening (the band's leader)
var channel: int:
	get:
		return Game.radio_channel
	set(value):
		Game.radio_channel = clampi(value, 0, CHANNELS - 1)
var tape := ""                              # the tape playing ("" none)
var heard := 0.0                            # how loud it is out here, 0..1 (1: in the van)

var _player: AudioStreamPlayer
var _crackle: AudioStreamPlayer
var _http: HTTPRequest
var _static_left := 0.0
var _now: Array = []                        # [station, broadcast, piece] playing
var _cache := {}                            # "station/b/p" -> AudioStream (the one playing and the next)
var _fetching := ""                         # key being fetched over HTTP
var _queue: Array[String] = []
var _bus := -1
var _music_bus := -1
var _title := ""

static var _stations: Array = []


func _ready() -> void:
	_bus = _radio_bus()
	_music_bus = AudioServer.get_bus_index(&"Music")
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	_player.finished.connect(_on_piece_finished)
	add_child(_player)
	_crackle = AudioStreamPlayer.new()
	_crackle.bus = BUS
	_crackle.stream = load(STATIC) if ResourceLoader.exists(STATIC) else null
	add_child(_crackle)
	_http = HTTPRequest.new()
	_http.request_completed.connect(_on_fetched)
	add_child(_http)


func _exit_tree() -> void:
	if _music_bus >= 0:
		AudioServer.set_bus_volume_db(_music_bus, 0.0)


# --- The stations -----------------------------------------------------------

## The stations (resources/radio/stations.json): [{id, name, broadcasts:
## [{title, seconds, pieces: [s, ...]}]}].
static func stations() -> Array:
	if _stations.is_empty() and FileAccess.file_exists(STATIONS_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(STATIONS_PATH))
		if data is Dictionary:
			_stations = data.get("stations", [])
	return _stations


## One station's loop, all its broadcasts, in seconds.
static func loop_seconds(station: int) -> float:
	var total := 0.0
	for b in stations()[station].broadcasts:
		total += float(b.seconds)
	return total


## Where `station` is now: [broadcast, piece, seconds into the piece]. The
## loop runs against `unix_time` (now by default), each station from its own
## start, so they're never at the same point.
static func live(station: int, unix_time := -1.0) -> Array:
	var st: Dictionary = stations()[station]
	if unix_time < 0.0:
		unix_time = Time.get_unix_time_from_system()
	var t := fposmod(unix_time + float(absi(String(st.id).hash()) % 86400), loop_seconds(station))
	for b in st.broadcasts.size():
		var pieces: Array = st.broadcasts[b].pieces
		for p in pieces.size():
			if t < float(pieces[p]):
				return [b, p, t]
			t -= float(pieces[p])
	return [0, 0, 0.0]


static func station_name(ch: int) -> String:
	if ch == OFF or ch >= stations().size():
		return "Off"
	return stations()[ch].name


# --- The dial ---------------------------------------------------------------

## In the van (true): up loud. Out (false): it plays on from the van, if
## there is one, as far as you can hear it.
func power(on: bool) -> void:
	if on == is_on and tape == "":
		return
	is_on = on
	if tape != "":
		tape = ""
		_player.stop()
		_now = []
	if on:
		_tune(true)
	else:
		tuned.emit("")
		_update_level()
		if heard <= 0.0:
			_stop()


## R in the van: the next channel (after 5, off, back to 1).
func next_channel() -> void:
	tape = ""
	channel = (channel + 1) % CHANNELS
	if not is_on:
		is_on = true
	_tune(true)


## The intro: the band's own tape, straight in (no crackle). False if there's
## no such tape.
func play_title(title: String) -> bool:
	for t: String in TAPES:
		if t.contains(title):
			var s: AudioStream = load(TAPES[t]) if ResourceLoader.exists(TAPES[t]) else null
			if s is AudioStreamWAV and s.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				s.loop_mode = AudioStreamWAV.LOOP_FORWARD
				s.loop_begin = 0
				s.loop_end = int(s.get_length() * s.mix_rate)
			tape = t
			is_on = true
			_now = []
			_player.stream = s
			_player.play()
			_update_level()
			tuned.emit(now_playing())
			return true
	return false


func now_playing() -> String:
	if not is_on:
		return ""
	if tape != "":
		return "Tape  -  " + tape
	if channel == OFF:
		return "5  Off"
	return "%d  %s%s" % [channel + 1, station_name(channel), ("  -  " + _title) if _title != "" else ""]


func playing() -> bool:
	return _player.playing


# --- Playing ----------------------------------------------------------------

## Tune in to the channel, live (with a crackle when it's a change).
func _tune(with_static: bool) -> void:
	_stop()
	_title = ""
	if channel != OFF and channel < stations().size():
		var l := live(channel)
		_title = stations()[channel].broadcasts[l[0]].title
	if with_static and _crackle.stream:
		_crackle.play()
		_static_left = config.static_seconds
	else:
		_static_left = 0.0
		_start_live()
	_update_level()
	tuned.emit(now_playing())


## Play the piece that's on now, from where it is now (fetch it first if need be).
func _start_live() -> void:
	if channel == OFF or channel >= stations().size() or tape != "":
		return
	var l := live(channel)
	var key := _key(channel, l[0], l[1])
	var s: AudioStream = _cache.get(key)
	if s == null:
		_now = []                           # waiting for it (it starts when it's here)
		_want(key)
		return
	_now = [channel, l[0], l[1]]
	_title = stations()[channel].broadcasts[l[0]].title
	_player.stream = s
	_player.play(minf(l[2], maxf(s.get_length() - 0.05, 0.0)))
	for k in _cache.keys():                  # keep only this one (and the next, once fetched)
		if k != key:
			_cache.erase(k)
	if is_on:
		tuned.emit(now_playing())


func _stop() -> void:
	_player.stop()
	_now = []
	_static_left = 0.0


func _on_piece_finished() -> void:
	if tape == "" and not _now.is_empty():
		_start_live()


func _process(delta: float) -> void:
	if _static_left > 0.0:
		_static_left -= delta
		if _static_left <= 0.0:
			_start_live()
	_update_level()
	if tape != "" or channel == OFF:
		return
	var audible := heard > 0.0
	if audible and not _player.playing and _static_left <= 0.0 and _now.is_empty():
		_start_live()                       # (back) in earshot: pick it up live
	elif not audible and (_player.playing or not _now.is_empty()):
		_stop()                             # out of earshot: nothing plays
	elif _player.playing and not _now.is_empty():
		var left: float = _player.stream.get_length() - _player.get_playback_position()
		if left < config.fetch_ahead:
			var nxt := _next_piece(_now)
			var key := _key(nxt[0], nxt[1], nxt[2])
			if not _cache.has(key):
				_want(key)


## How loud from here: 1 in the van; outside, by the distance to the van.
func _update_level() -> void:
	var muffled := false
	if is_on:
		heard = 1.0
	elif van and listener and is_instance_valid(van) and is_instance_valid(listener):
		var d := listener.global_position.distance_to(van.global_position)
		heard = clampf(1.0 - (d - config.near_px) / maxf(config.hear_px - config.near_px, 1.0), 0.0, 1.0)
		muffled = true
	else:
		heard = 0.0
	if channel == OFF and tape == "":
		heard = 0.0 if not is_on else heard
	var db := config.volume_db + (config.outside_db if muffled else 0.0)
	var gain := heard if muffled else 1.0
	_player.volume_db = db + linear_to_db(maxf(gain, 0.0001))
	_crackle.volume_db = _player.volume_db
	if _bus >= 0:
		AudioServer.set_bus_effect_enabled(_bus, 0, muffled)
	if _music_bus >= 0 and not is_on:
		var duck := heard * config.duck_music if _player.playing else 0.0
		AudioServer.set_bus_volume_db(_music_bus, linear_to_db(1.0 - duck))


func _next_piece(at: Array) -> Array:
	var bcs: Array = stations()[at[0]].broadcasts
	var b: int = at[1]
	var p: int = at[2] + 1
	if p >= bcs[b].pieces.size():
		p = 0
		b = (b + 1) % bcs.size()
	return [at[0], b, p]


func _key(st: int, b: int, p: int) -> String:
	return "%d/%d/%d" % [st, b, p]


# --- Loading the pieces -----------------------------------------------------

## Get a piece: from the project folder straight away, else over HTTP.
func _want(key: String) -> void:
	if _cache.has(key) or key == _fetching or _queue.has(key):
		return
	var k := key.split("/")
	var path := PIECES % [stations()[int(k[0])].id, int(k[1]), int(k[2])]
	var local := ProjectSettings.globalize_path(path)
	if not OS.has_feature("web") and local != "" and FileAccess.file_exists(local):
		var s := AudioStreamOggVorbis.load_from_file(local)
		if s:
			_got(key, s)
			return
	_queue.append(key)
	_next_fetch()


func _next_fetch() -> void:
	if _fetching != "" or _queue.is_empty():
		return
	_fetching = _queue.pop_front()
	var k := _fetching.split("/")
	var url := _base_url() + "%s/%d_%03d.ogg" % [stations()[int(k[0])].id, int(k[1]), int(k[2])]
	if _http.request(url) != OK:
		_fetching = ""


func _on_fetched(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var key := _fetching
	_fetching = ""
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var s := AudioStreamOggVorbis.load_from_buffer(body)
		if s:
			_got(key, s)
	_next_fetch()


func _got(key: String, s: AudioStream) -> void:
	_cache[key] = s
	var k := key.split("/")
	if int(k[0]) == channel and _now.is_empty() and _static_left <= 0.0 and heard > 0.0:
		_start_live()                        # it was waiting for this one


## The web build's own stations/ folder (next to index.html), else the config's URL.
func _base_url() -> String:
	if OS.has_feature("web"):
		var href = JavaScriptBridge.eval("new URL('stations/', window.location.href).href", true)
		if href is String and href != "":
			return href
	return config.fallback_url


## The radio's own bus (to the master), with a low-pass for "through the van's walls".
func _radio_bus() -> int:
	var i := AudioServer.get_bus_index(BUS)
	if i >= 0:
		return i
	AudioServer.add_bus()
	i = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, BUS)
	AudioServer.set_bus_send(i, &"Master")
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = config.muffle_hz
	AudioServer.add_bus_effect(i, lp)
	AudioServer.set_bus_effect_enabled(i, 0, false)
	return i
