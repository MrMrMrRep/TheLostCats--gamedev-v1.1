class_name MovementProfile
extends Resource
## One band member: stats (docs/skills.md, from CHARACTERSKILLS.md) and the
## movement feel, tuned by outcome (tiles, seconds). Gravity and jump speed
## are derived from jump height and time to apex. The jump numbers are set so
## the gaps in the level docs hold (docs/skills.md "Movement"): Joep and Nikki
## clear 3-tile steps and 4-tile gaps, Geoff and The Germ 2 high / 3 across,
## Jay 2 / 2. Joep's double jump makes 5 high / 7 across.

const TILE := 24.0

enum Weight { LIGHT, MEDIUM, HEAVY }

@export var id: StringName
@export var display_name := ""
@export var nickname := ""                  ## the band's name for them (Sexy Joep, the Germ); "" = none
@export var role := ""                      ## Singer, Guitar, Bass, Keys, Drums
@export var tint := Color.WHITE             ## signature colour (HUD, cue marks, aura)
@export var max_hp := 3
@export var power := 3                      ## heavy plates, heavy levers and crates need 4
@export var slots := 3                      ## inventory slots
@export var weight := Weight.MEDIUM         ## wind pushes light members harder
@export var stamina_mult := 1.0             ## weight multiplier: stamina costs x this, wind / shoves / this
@export var ability: Script                 ## MemberAbility subclass (scripts/abilities/)
## What they say (BandMember.bark()): switch, ability, hurt, death, heal, ...
@export var barks: Dictionary[StringName, String] = {}

@export_group("Sprite")
@export var sprite_frames: SpriteFrames     ## band sheet from the asset repo (tools/sync_sprites.sh); empty = placeholder
@export_file("*.json") var sprite_data := "" ## <member>.json next to it: hurt/hit boxes, spawn events
@export var sprite_scale := 0.5             ## band sheets are drawn at 2x the world (54 px -> 27)
@export var sprite_offset := Vector2(0, -48)  ## puts the feet on the node origin (96 px cells, feet at 95)
## Other clothes, same animations: Geoff's gig outfit (from the green room on,
## Story.dressed_for_gig()). Empty: always the sheet above.
@export var gig_frames: SpriteFrames
@export_file("*.json") var gig_sprite_data := ""

@export_group("Run")
@export var run_speed_tiles := 7.0          ## top speed, tiles per second
@export var accel_time := 0.08              ## seconds from standstill to top speed
@export var decel_time := 0.06              ## seconds from top speed to standstill
@export_range(0.0, 1.0) var air_control := 0.8  ## acceleration multiplier in the air

@export_group("Jump")
@export var jump_height_tiles := 3.0        ## apex height when jump is held
@export var time_to_apex := 0.34            ## seconds from takeoff to apex
@export var fall_gravity_mult := 1.8        ## heavier fall, snappy non-floaty arc
@export var max_fall_tiles := 18.0          ## terminal fall speed, tiles per second
@export var fast_fall_tiles := 26.0         ## terminal fall speed while holding down
@export_range(0.0, 1.0) var jump_cut := 0.45  ## upward speed kept when jump is released early
@export_range(0.0, 1.0) var apex_hang_mult := 0.5  ## gravity multiplier near the apex (jump held)
@export var apex_threshold := 60.0          ## |vertical speed| in px/s that counts as "near apex"

@export_group("Extras")
@export var can_crawl := false              ## crouch and crawl through 1-tile vents (Joep)
@export var can_wall_jump := false          ## wall slide and wall jump (Joep)
@export var air_jumps := 0                  ## extra jumps in the air (Joep: 1)
@export var air_jump_tiles := 2.6           ## height of an air jump
@export var wall_jump_tiles := 2.5          ## height of a wall kick

@export_group("Forgiveness")
@export var coyote_time := 0.1              ## jump still works this long after leaving a ledge
@export var jump_buffer := 0.12             ## jump pressed this long before landing still fires
@export var ceiling_correction_px := 4      ## slide past ceiling corners clipped by up to N px
@export var ledge_correction_px := 3        ## pop onto ledges missed by up to N px


func gravity() -> float:
	var height := jump_height_tiles * TILE
	return 2.0 * height / (time_to_apex * time_to_apex)


func jump_velocity() -> float:
	return -2.0 * jump_height_tiles * TILE / time_to_apex


## Launch speed for a jump of `tiles` with this member's gravity.
func jump_velocity_for(tiles: float) -> float:
	return -sqrt(2.0 * gravity() * tiles * TILE)


func run_speed() -> float:
	return run_speed_tiles * TILE


## "Sexy Joep", "the Germ", or just the name.
func called() -> String:
	return nickname if nickname != "" else display_name


func is_heavy() -> bool:
	return weight == Weight.HEAVY


## The weight multiplier (the same number as the stamina one): wind and
## shoves push by force / weight_mult(), so light members fly further.
func weight_mult() -> float:
	return maxf(stamina_mult, 0.1)


## The sheet they're wearing now (the gig outfit once Story says so).
func frames_now() -> SpriteFrames:
	return gig_frames if gig_frames and Story.dressed_for_gig() else sprite_frames


## frames_now()'s boxes and spawns.
func sprite_data_now() -> String:
	return gig_sprite_data if gig_frames and Story.dressed_for_gig() else sprite_data
