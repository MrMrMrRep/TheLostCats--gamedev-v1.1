@tool
class_name WorldWaterPlants
extends Node2D
## Life on the canal's surface, drawn in front of the water and behind the
## houseboats and boats: lily pads with the odd flower, mats of duckweed,
## drifting leaves and a feather, and clumps of reeds along the ditches.
## One small SpriteCook texture per kind (assets/sprites/world/scenery/
## water_*.png, cut by tools/spritecook/water_plants.py), drawn at the world's
## art density (1 art px = 0.5 world px), lit from the top-left, in the water's
## own depth shading: nearer the viewer (lower on the water) a touch darker.
## Sparse and seeded, and only what's near the camera is drawn.
## Origin: world 0, 0 (the water strips are in world coordinates).

const LILY := preload("res://assets/sprites/world/scenery/water_lily.png")
const DUCKWEED := preload("res://assets/sprites/world/scenery/water_duckweed.png")
const LEAVES := preload("res://assets/sprites/world/scenery/water_leaves.png")
const REEDS := preload("res://assets/sprites/world/scenery/water_reeds.png")
const TEX := {&"lily": LILY, &"duckweed": DUCKWEED, &"leaves": LEAVES, &"reeds": REEDS}
const SCALE := 0.5                         # art px = half a world px
const DEPTH := 44.0                        # world px below the waterline plants float (the strip at walk zoom)

var _spots: Array = []                    # [world x, world y of the base, kind, flip, depth 0..1]
var _win := Vector2(-INF, INF)

@export var water: Node2D:                ## the Water layer (its strips give the spans and the waterline)
	set(value):
		water = value
		_spots = []
		queue_redraw()
@export var spacing := Vector2(110.0, 280.0):   ## world px between two plants (min, max)
	set(value):
		spacing = value
		_spots = []
		queue_redraw()
@export var seed_value := 4:
	set(value):
		seed_value = value
		_spots = []
		queue_redraw()


func _ready() -> void:
	z_index = 4


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if ViewWindow.stale(self, _win):
		queue_redraw()


## One spot every `spacing` px along each water strip, in its top rows: the
## part of the water that always shows at walking zoom. A few lie deeper
## (only seen zoomed out). Reeds stand along the ditches.
func spots() -> Array:
	if not _spots.is_empty() or water == null:
		return _spots
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for strip in water.get_children():
		var r := strip as ColorRect
		if r == null:
			continue
		var top := r.position.y
		var ditch := top > 325.0             # outside town the strip is the polder ditch (the canal is at 324)
		var x := r.position.x + rng.randf_range(10.0, 60.0)
		while x < r.position.x + r.size.x - 10.0:
			var kind: StringName = &"lily"
			var roll := rng.randf()
			if ditch and roll < 0.55:
				kind = &"reeds"
			elif roll < 0.42:
				kind = &"duckweed"
			elif roll < 0.66:
				kind = &"leaves"
			elif roll < 0.86:
				kind = &"lily"
			else:
				kind = &"duckweed"
			var deep := rng.randf() < 0.18
			var y := top + rng.randf_range(2.0, DEPTH * (2.2 if deep else 1.0))
			if kind == &"reeds":
				y = top + rng.randf_range(14.0, 34.0)   # low enough never to stand in front of the band's feet
			_spots.append([x, y, kind, rng.randf() < 0.5, clampf((y - top) / 160.0, 0.0, 1.0)])
			x += rng.randf_range(spacing.x, spacing.y)
	return _spots


func _draw() -> void:
	_win = ViewWindow.range_for(self)
	for s: Array in spots():
		var x: float = s[0]
		var tex := TEX[s[2]] as Texture2D
		var w := tex.get_width() * SCALE
		if not ViewWindow.overlaps(_win, x, w):
			continue
		var at := Vector2(x, s[1])
		var depth: float = s[4]
		if s[2] == &"reeds":
			at.y -= tex.get_height() * SCALE * 0.5    # stands on the waterline, grows up
		draw_set_transform(at, 0.0, Vector2(-SCALE if s[3] else SCALE, SCALE))
		draw_texture(tex, Vector2(-tex.get_width() / 2.0, -tex.get_height() / 2.0),
			Color.WHITE.lerp(WorldPalette.T2, depth * 0.3))
	draw_set_transform(Vector2.ZERO)
