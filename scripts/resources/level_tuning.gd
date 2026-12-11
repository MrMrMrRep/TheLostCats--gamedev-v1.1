class_name LevelTuning
extends Resource
## Every skill and level-object number from the level docs (§8.5 of "Soundcheck
## Gone Wrong"), in tiles and seconds. One instance: resources/config/
## level_tuning.tres (LevelTuning.get_default()). Abilities, enemies and level
## objects read it; a level can carry its own copy (Level.tuning).

const PATH := "res://resources/config/level_tuning.tres"
const TILE := 24.0

static var _default: LevelTuning

@export_group("Nikki: Riff bridge and poke")
@export var bridge_max_tiles := 6.0         ## horizontal length from her front foot
@export var bridge_boost_tiles := 9.0
@export var bridge_rise_tiles := 1.0        ## hold up / down: this much higher / lower over its length
@export var bridge_duration := 5.0
@export var bridge_boost_duration := 8.0
@export var sustain_pulse_interval := 1.5   ## a sustained bridge's alert pulse
@export var sustain_grace := 0.5            ## the bridge stays this long after she steps off it
@export var alert_radius_tiles := 8.0       ## a cast or a poke wakes enemies this far
@export var sustain_radius_tiles := 6.0     ## each sustain pulse
@export var boost_alert_bonus_tiles := 2.0
@export var poke_range_tiles := 10.0
@export var poke_cooldown := 0.6
@export var poke_flinch_tiles := 1.0

@export_group("Jay: slap")
@export var slap_range_tiles := 3.0
@export var slap_boost_range_tiles := 5.0
@export var slap_stun := 1.5
@export var slap_boost_stun := 2.5

@export_group("The Germ: melee, guard, Four on the Floor")
@export var melee_reach_tiles := 1.25
@export var melee_chain_time := 0.6         ## hits this close together count as a combo (3rd = 2 dmg)
@export var stomp_radius_tiles := 1.5
@export var stomp_boost_radius_tiles := 3.0
@export var stomp_stun := 2.0

@export_group("Four + Slap")
@export var combo_window := 0.4             ## both specials within this many seconds
@export var combo_radius_tiles := 4.0       ## the two members this close (or both near one target)
@export var combo_target_radius_tiles := 4.0
@export var combo_damage := 2
@export var combo_stun := 3.0
@export var arm_duration := 6.0             ## hold the special while switching away: armed this long

@export_group("Joep: hack and boost")
@export var hack_channel := 1.0
@export var hack_range_tiles := 1.7
@export var boost_duration := 8.0
@export var boost_range_tiles := 3.0

@export_group("Geoff: persuade and Showstopper")
@export var persuade_range_tiles := 3.3
@export var showstopper_charges := 2
@export var showstopper_recharge := 90.0    ## seconds for the next charge with Geoff in the party
@export var showstopper_boost_recharge := 45.0
@export var showstopper_windup := 0.6
@export var showstopper_radius_tiles := 12.0

@export_group("Level objects")
@export var neon_on := 2.0
@export var neon_off := 1.5
@export var neon_stagger := 0.35
@export var steam_on := 2.0
@export var steam_off := 2.0
@export var wire_cut_time := 6.0
@export var crowd_push := 200.0
@export var latch_after := 3.0              ## R0's plate: stays down after this long


static func get_default() -> LevelTuning:
	if _default == null:
		_default = load(PATH) as LevelTuning
		if _default == null:
			_default = LevelTuning.new()
	return _default


static func px(tiles: float) -> float:
	return tiles * TILE
