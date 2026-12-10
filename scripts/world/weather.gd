class_name WorldWeather
extends Node
## The weather on the world map: now and then a shower (it comes and goes
## over half a minute), mist over the canal in the early morning, and the
## sunset (and sunrise) glow. Read by the atmosphere overlay
## (WorldAtmosphere), the water (rings in the rain) and the street.
## Dev: -- --weather=rain / mist / dry.

const SHOWER := Vector2(90.0, 200.0)        # seconds a shower lasts
const DRY := Vector2(300.0, 840.0)          # seconds between showers
const FADE := 12.0                          # seconds to come and go

static var rain_now := 0.0                  # 0 dry .. 1 pouring
const MIST_HOURS := Vector4(4.0, 5.0, 6.0, 7.0)   # the morning mist rises 04:00-05:00 and is gone by 07:00
static var mist_now := 0.0                  # 0 clear .. 1 thick morning mist
static var sunset_now := 0.0                # 0 .. 1 the low sun's warm glow (evening, a little in the morning)

var raining := false
var _timer := 0.0
var _forced := ""


func _ready() -> void:
	_timer = randf_range(DRY.x, DRY.y)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--weather="):
			_forced = arg.trim_prefix("--weather=")
	raining = _forced == "rain"
	rain_now = 1.0 if raining else 0.0
	_update_light()


func _exit_tree() -> void:
	rain_now = 0.0
	mist_now = 0.0
	sunset_now = 0.0


func _process(delta: float) -> void:
	if _forced == "":
		_timer -= delta
		if _timer <= 0.0:
			raining = not raining
			_timer = randf_range(SHOWER.x, SHOWER.y) if raining else randf_range(DRY.x, DRY.y)
	rain_now = move_toward(rain_now, 1.0 if raining else 0.0, delta / FADE)
	_update_light()


## Start or stop a shower (and keep it until the next change).
func set_rain(on: bool) -> void:
	raining = on
	_timer = randf_range(SHOWER.x, SHOWER.y) if on else randf_range(DRY.x, DRY.y)


func _update_light() -> void:
	var h := Game.time_of_day
	var morning := smoothstep(MIST_HOURS.x, MIST_HOURS.y, h) * (1.0 - smoothstep(MIST_HOURS.z, MIST_HOURS.w, h))
	mist_now = 1.0 if _forced == "mist" else maxf(morning * 0.8, rain_now * 0.25)
	var evening := smoothstep(17.4, 19.2, h) * (1.0 - smoothstep(20.0, 21.2, h))
	var dawn := smoothstep(5.4, 6.4, h) * (1.0 - smoothstep(7.0, 8.0, h)) * 0.6
	sunset_now = maxf(evening, dawn) * (1.0 - rain_now * 0.8)
