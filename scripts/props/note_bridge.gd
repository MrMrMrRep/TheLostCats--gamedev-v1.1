class_name NoteBridge
extends StaticBody2D
## Nikki's Riff bridge: a one-way platform of glowing notes anyone can stand
## on (from above). It lasts `lifetime` seconds (5, boosted 8). Switch away
## from Nikki while it's up and she holds the note (`sustained`): it stays
## until she's selected again and moves or casts, and sends an alert pulse
## (Noise) every 1.5 s. She can walk her own bridge: it's gone 0.5 s after she
## steps off it. Gone when a room resets. Origin = top-left of the walking
## surface; rotated a little for a rising or falling bridge.

const HEIGHT := 6.0
const COLORS := [Color("4da3ff"), Color("9ff3ff"), Color("ffd36b")]

var size := Vector2(144, HEIGHT)
var lifetime := 5.0
var caster: BandMember                      # Nikki: walking off it ends it
var sustained := false:
	set(value):
		sustained = value
		_pulse = 0.0
var ending := false                         # her sustain ended: gone once she's off it
var pulse_radius := 144.0                   # each sustain tick (px)
var pulse_interval := 1.5
var grace := 0.5
var boosted := false

var _age := 0.0
var _pulse := 0.0
var _caster_was_on := false
var _off_for := 0.0


func _ready() -> void:
	collision_layer = 1 << 1                # one_way
	collision_mask = 0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	col.shape = rect
	col.position = size / 2.0
	col.one_way_collision = true
	col.one_way_collision_margin = 8.0      # feet walking into a ramp step onto it
	add_child(col)
	add_to_group(&"resettable")
	add_to_group(&"note_bridge")


func _physics_process(delta: float) -> void:
	queue_redraw()
	if sustained:
		_pulse += delta
		if _pulse >= pulse_interval:
			_pulse = 0.0
			NoisePulse.emit_pulse(self, global_position + Vector2(size.x / 2.0, 0).rotated(rotation), pulse_radius, caster)
		return
	_age += delta
	var on := caster_on()
	if on:
		_caster_was_on = true
		_off_for = 0.0
		return
	if _caster_was_on or ending:
		_off_for += delta
		if _off_for >= grace:
			queue_free()
		return
	if _age >= lifetime:
		queue_free()


## Is Nikki standing on it?
func caster_on() -> bool:
	if caster == null or not is_instance_valid(caster) or not caster.is_on_floor():
		return false
	var local := (caster.global_position - global_position).rotated(-rotation)
	return local.x >= -6.0 and local.x <= size.x + 6.0 and absf(local.y) <= 6.0


## Her sustain ends (she moved or cast): gone 0.5 s after she's off it.
func end_sustain() -> void:
	sustained = false
	ending = true
	_off_for = 0.0


## Gone now (a new cast), unless she's standing on it.
func dismiss() -> void:
	sustained = false
	ending = true
	_off_for = grace * 0.5


func time_left() -> float:
	return INF if sustained else lifetime - _age


func reset_state() -> void:
	var level := Level.of(self) if is_inside_tree() else null
	if level and level.solo_respawn:
		return
	queue_free()


func _draw() -> void:
	var left := time_left()
	if not sustained and (left < 1.5 or (ending and not caster_on())) and int(Time.get_ticks_msec() / 60) % 2 == 0:
		return
	var a := clampf(_age / 0.25, 0.0, 1.0) if not sustained else 1.0
	var n := int(size.x / 12.0)
	for i in n:                             # a row of glowing notes
		var c: Color = COLORS[i % COLORS.size()]
		if boosted:
			c = c.lerp(Color("c77dff"), 0.35)
		c.a = 0.85 * a
		var x := i * 12.0 + 6.0
		var bob := sin(Time.get_ticks_msec() / 200.0 + i) * (1.0 if sustained else 0.0)
		draw_circle(Vector2(x - 2, 3 + bob), 2.5, c)
		draw_line(Vector2(x, 3 + bob), Vector2(x, -5 + bob), c, 1.0)
	draw_line(Vector2(0, HEIGHT), Vector2(size.x, HEIGHT), Color(0.6, 0.8, 1.0, 0.5 * a), 1.0)
