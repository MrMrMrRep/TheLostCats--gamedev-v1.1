class_name CanalConfig
extends Resource
## Sizes and depth of life on the canal in town (WorldHouseboats, WorldCanalLife).
## File: resources/config/canal_config.tres. The boats are in front of the
## quay, so closer to us than the street: drawn bigger than the people on it,
## and bigger again the further out (the closer to us) they sail.

const PATH := "res://resources/config/canal_config.tres"

@export var houseboat_size := 1.0           ## moored houseboats (1 = ~180 px long, cabin roof ~1.2 band members high)
@export var houseboat_drop := 10.0           ## world px their waterline sits out from the foot of the quay wall
@export var boat_size := 1.0                ## tour boats, sloops, rowing boats (1 = tour boat ~160 px long)
@export var bird_size := 1.0                ## ducks and swans
@export var lane_depth := Vector2(16.0, 44.0)   ## world px below the waterline: the farthest and nearest sailing lane
@export var depth_scale := Vector2(0.9, 1.15)   ## size in the farthest and nearest lane (perspective)


static func current() -> CanalConfig:
	return LiveConfig.fetch(PATH, load("res://scripts/resources/canal_config.gd")) as CanalConfig


## Size factor for something `depth` world px below the waterline.
func scale_at(depth: float) -> float:
	var f := clampf((depth - lane_depth.x) / maxf(lane_depth.y - lane_depth.x, 1.0), 0.0, 1.0)
	return lerpf(depth_scale.x, depth_scale.y, f)
