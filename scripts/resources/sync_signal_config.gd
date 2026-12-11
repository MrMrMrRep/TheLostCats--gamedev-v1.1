class_name SyncSignalConfig
extends Resource
## Every number of the Static act's first level, "Sync Signal" (docs/level-sync-signal.md),
## in tiles and seconds. One instance: resources/config/sync_signal_config.tres
## (SyncSignalConfig.get_default()). Phase floors, waveform platforms, the
## hunters, the echoes, the lasers and the sync locks read it.

const PATH := "res://resources/config/sync_signal_config.tres"
const TILE := 24.0

static var _default: SyncSignalConfig

@export_group("Signal strength (phase zones, waveform and scan-line platforms)")
@export var strong_time := 3.2              ## seconds the ground is solid (strong signal)
@export var weak_time := 2.0                ## seconds it is pure static (waveform platforms are up)
@export var warn_time := 0.6                ## the ground flickers this long before it goes
@export var scanline_on := 3.2              ## Carrier Lock's scan-line platforms: on ...
@export var scanline_off := 2.0             ## ... and off
@export var waveform_bob_px := 2.0          ## waveform platforms bob this much

@export_group("Sync locks")
@export var r1_hold := 0.4                  ## Split Frequency: all three held this long (anti-jitter)
@export var r2_window := 4.0                ## Carrier Lock: a pulled lever stays armed this long
@export var r2_window_hacked := 5.5         ## ... after the room's hack
@export var r3_core_time := 3.0             ## Echo Sync: three cats on the Core this long
@export var r3_core_cats := 3
@export var r4_corridor := 4.0              ## Phase Gauntlet: the safe corridor after the dual hold
@export var finale_overlap := 2.5           ## Master Sync: a momentary action counts this long

@export_group("Frequency Hunter")
@export var hunter_cone_tiles := 8.0        ## wakes when a cat is this far ahead of it
@export var hunter_cone_half_tiles := 2.5   ## ... and within this far above / below
@export var hunter_track_tiles := 11.0      ## awake: tracks a cat this far
@export var hunter_beam_speed := 2.2        ## how fast the beam swings onto its target (1/s)
@export var hunter_damage_every := 0.7      ## a hit every this many seconds while the beam is on you
@export var hunter_bridge_wake := 6.0       ## a Riff bridge up this long in its room wakes it
@export var hunter_distract := 4.0          ## Geoff talks to it: it looks away this long
@export var hunter_knockback_tiles := 1.5   ## a slap pushes it back
@export var hunter_hp := 3
@export var elite_cone_tiles := 11.0
@export var elite_cone_half_tiles := 4.0
@export var elite_beam_speed := 3.6
@export var elite_hp := 5

@export_group("Echo Doubles")
@export var echo_lag := 1.2                 ## seconds behind the cat it copies
@export var echo_spawn_after := 2.0         ## one cat active this long in the open: an echo
@export var echo_max := 3
@export var echo_calm := 5.0                ## Geoff's residual voice calms them this long
@export var echo_attack_reach_tiles := 1.25

@export_group("Carrier lasers")
@export var laser_width_tiles := 1.0
@export var laser_weak_width := 0.45        ## the hacked emitter: this much of its width
@export var laser_weak_on := 1.6            ## ... and it blinks: on
@export var laser_weak_off := 1.5           ## ... off
@export var laser_damage_every := 0.6
@export var laser_shutoff := 6.0            ## Geoff's voice node shuts the nearest emitter this long

@export_group("Finale")
@export var elite_spawn_delay := 1.0        ## after the first of the four goes live
@export var geordie_idle := 20.0            ## no input this long: Geordie on the radio


static func get_default() -> SyncSignalConfig:
	if _default == null:
		_default = load(PATH) as SyncSignalConfig
		if _default == null:
			_default = SyncSignalConfig.new()
	return _default


static func px(tiles: float) -> float:
	return tiles * TILE
