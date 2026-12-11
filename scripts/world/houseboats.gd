@tool
class_name WorldHouseboats
extends Node2D
## Houseboats moored along the canal, in front of the quay wall (closer to us
## than the street, so bigger than the people on it), drawn at the band
## sprites' density (1 unit = half a world px). They sit on the water line, a
## little out from the quay (CanalConfig: size, how far out), and draw their
## own soft reflection (they're in front of the water).
## One node per boat: drag it along the canal, duplicate it for another boat,
## change `seed_value` for a different look. (`spots` can still list several
## boats for one node: local x of each.) Origin = the boat's left end on the
## street line.

const WATER_Y := 36.0                       # world px below the street line (the canal)

@export var spots: Array[float] = []:      ## several boats from this node (local x each); empty = one boat here
	set(value):
		spots = value
		queue_redraw()
@export var seed_value := 3:                ## the boat's look
	set(value):
		seed_value = value
		look_state = 0
		queue_redraw()
@export_storage var look_state := 0         # keeps the exact look a boat had before the boats were split up


func _draw() -> void:
	var cfg := CanalConfig.current()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if look_state != 0:
		rng.state = look_state
	var s := 0.5 * cfg.houseboat_size
	var wy := WATER_Y + cfg.houseboat_drop
	for sx in (spots if not spots.is_empty() else [0.0]):
		draw_set_transform(Vector2(sx, wy), 0.0, Vector2(s, s))
		_boat(rng, -wy / s)
	draw_set_transform(Vector2.ZERO)


## One boat, its left end on the waterline at (0, 0); `quay` = the street
## line in these units (where the mooring lines go).
func _boat(rng: RandomNumberGenerator, quay: float) -> void:
	var p := WorldPalette
	var length := rng.randf_range(300, 420)
	var hull: Color = [p.T0, p.T0, p.G0, p.B0][rng.randi_range(0, 3)]
	var cabin: Color = [p.W1, p.G4, p.T3, p.R2, p.W2][rng.randi_range(0, 4)]
	var ark := rng.randf() < 0.4                # box-shaped "ark" vs. a converted barge
	var hh := 18.0                              # hull above the water
	var ch := 62.0 if ark else 54.0             # cabin height
	var cx := 12.0 if ark else 52.0
	var cw := length - (24.0 if ark else 110.0)
	var top := -hh - ch                         # the cabin's top
	# Reflection first (under the hull), then the hull and the cabin.
	draw_rect(Rect2(4, 2, length - 8, hh), Color(hull, 0.32))
	draw_rect(Rect2(cx + 4, hh + 2, cw - 8, ch * 0.5), Color(cabin.darkened(0.4), 0.14))
	draw_rect(Rect2(-2, -hh - 2, length + 4, hh + 4), PixelArt.OUTLINE)
	draw_rect(Rect2(0, -hh, length, hh), hull)
	draw_rect(Rect2(0, -hh, length, 2), hull.lightened(0.25))                 # deck edge, lit from above
	draw_rect(Rect2(0, -hh + 5, length, 3), p.WHITE.darkened(0.1))           # rubbing strake
	draw_rect(Rect2(0, -4, length, 4), hull.darkened(0.35))                  # wet at the waterline
	var rx := 40.0
	while rx < length - 20.0:                   # rivets / plank joints
		draw_rect(Rect2(rx, -hh + 10, 2, 2), hull.darkened(0.25))
		rx += 34.0
	if not ark:                                 # barge: raised bow (right), rounded stern and rudder (left)
		draw_colored_polygon(PackedVector2Array([Vector2(length, -hh - 6), Vector2(length + 24, -hh - 6),
			Vector2(length + 8, 0), Vector2(length, 0)]), hull)                  # the prow, raking forward
		draw_line(Vector2(length + 24, -hh - 6), Vector2(length + 8, 0), PixelArt.OUTLINE, 2.0)
		draw_rect(Rect2(length - 40, -hh - 6, 40, 6), hull)                  # bow deck
		for k in 4:                              # its railing
			draw_rect(Rect2(length - 38 + k * 11, -hh - 18, 2, 12), p.W5.darkened(0.2))
		draw_rect(Rect2(length - 38, -hh - 18, 36, 2), p.W5.darkened(0.2))
		draw_rect(Rect2(-8, -hh, 10, hh - 2), hull)
		draw_rect(Rect2(-12, -hh + 4, 4, hh + 4), hull.darkened(0.3))        # rudder
		draw_rect(Rect2(cx - 40, -hh - 4, 30, 4), p.W0)                      # aft deck boards
	draw_rect(Rect2(cx - 2, top - 2, cw + 4, ch + 2), PixelArt.OUTLINE)
	draw_rect(Rect2(cx, top, cw, ch), cabin)
	draw_rect(Rect2(cx, top, cw, 3), cabin.lightened(0.2))                   # lit top edge
	draw_rect(Rect2(cx + cw - 8, top, 8, ch), cabin.darkened(0.2))           # shaded right end
	draw_rect(Rect2(cx - 6, top - 8, cw + 12, 8), cabin.darkened(0.35))      # roof
	draw_rect(Rect2(cx - 6, top - 8, cw + 12, 2), cabin.darkened(0.15))
	var wx := cx + 16.0
	while wx < cx + cw - 46.0:
		draw_rect(Rect2(wx, top + 12, 26, 24), p.TRIM)
		draw_rect(Rect2(wx + 3, top + 15, 20, 18), p.O2 if rng.randf() < 0.2 else p.GLASS)
		draw_rect(Rect2(wx + 12, top + 15, 2, 18), p.TRIM)                   # the window's middle bar
		draw_rect(Rect2(wx - 2, top + 36, 30, 3), cabin.darkened(0.3))      # sill
		wx += rng.randf_range(40, 56)
	draw_rect(Rect2(cx + cw - 40, top + 8, 24, ch - 8), cabin.darkened(0.3))  # door
	draw_rect(Rect2(cx + cw - 20, top + 30, 2, 3), p.O3)
	# Roof life: pots with plants, a chimney, sometimes a bike.
	for k in rng.randi_range(2, 4):
		var px := cx + 16 + k * rng.randf_range(36, 60)
		if px < cx + cw - 24:
			draw_rect(Rect2(px, top - 20, 14, 12), p.B2)
			draw_rect(Rect2(px, top - 20, 14, 2), p.B2.lightened(0.2))
			WorldPalette.disc(self, px + 7, top - 26, 8, p.T3)
			draw_rect(Rect2(px + 4, top - 31, 3, 3), p.B3)                   # a flower
	draw_rect(Rect2(cx + cw - 26, top - 36, 8, 28), p.W0)                    # chimney
	draw_rect(Rect2(cx + cw - 28, top - 38, 12, 4), p.W0.darkened(0.3))
	if rng.randf() < 0.4:
		var bx := cx + cw * 0.45
		draw_arc(Vector2(bx, top - 22), 13, 0, TAU, 16, PixelArt.OUTLINE, 3.0)
		draw_arc(Vector2(bx + 44, top - 22), 13, 0, TAU, 16, PixelArt.OUTLINE, 3.0)
		draw_line(Vector2(bx, top - 22), Vector2(bx + 20, top - 40), p.B0, 3.0)
		draw_line(Vector2(bx + 20, top - 40), Vector2(bx + 44, top - 22), p.B0, 3.0)
		draw_line(Vector2(bx + 16, top - 44), Vector2(bx + 24, top - 44), p.B0, 3.0)
	# Mooring lines up to the bollards on the quay.
	draw_line(Vector2(10, -hh), Vector2(2, quay + 12), p.R2, 2.0)
	draw_line(Vector2(length - 14, -hh), Vector2(length - 4, quay + 12), p.R2, 2.0)
