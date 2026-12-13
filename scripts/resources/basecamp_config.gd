class_name BasecampConfig
extends Resource
## The numbers of Chapter D's basecamp (docs/plan-lost-cats-basecamp.md, from
## the design doc "Static Between Stations, Complete Basecamp Concept"): the
## day and night, the shield, what each building costs and gives, the night
## raiders and their waves, scavenging. Costs are Dictionaries
## {scrap, wire, tubes}. One entry per tier (index 0 = tier 0 or tier 1, as
## the comment says).

const PATH := "res://resources/config/basecamp_config.tres"

@export_group("Day and night (s)")
@export var day_seconds := 150.0
@export var dusk_seconds := 20.0
@export var night_seconds := 80.0           ## spawns follow the wave's schedule; who's left at dawn dissolves
@export var dawn_seconds := 6.0
@export var day_tint := Color(1, 1, 1)
@export var dusk_tint := Color(1.0, 0.82, 0.78)
@export var night_tint := Color(0.5, 0.56, 0.78)

@export_group("Satellite Desk (tiers 0-3)")
@export var desk_hp: Array[float] = [80.0, 140.0, 220.0, 350.0]       ## shield HP
@export var desk_regen: Array[float] = [1.0, 2.0, 3.5, 5.5]          ## shield HP/s
@export var desk_radius: Array[float] = [150.0, 300.0, 330.0, 360.0] ## px each side of the Desk
@export var desk_cost: Array[Dictionary] = [{}, {"scrap": 40}, {"scrap": 80, "wire": 25},
	{"scrap": 120, "wire": 40, "tubes": 8}]
@export var desk_names: PackedStringArray = ["Broken Desk", "Stabilised Desk", "Broadcast Core", "Master Relay"]
@export var building_hp := 120.0            ## every building's HP in a breach (the Desk: when it hits 0 the night is lost)

@export_group("Buildings")
@export var antenna_hp: Array[float] = [40.0, 90.0, 160.0]           ## tiers 1-3: shield HP each
@export var antenna_radius: Array[float] = [0.15, 0.30, 0.50]        ## tiers 1-3: the radius x (1 + this)
@export var antenna_cost: Array[Dictionary] = [{"scrap": 35, "wire": 12}, {"scrap": 70, "wire": 25, "tubes": 2},
	{"scrap": 110, "wire": 40, "tubes": 6}]
@export var antenna_needs_desk: Array[int] = [0, 2, 2]              ## the Desk tier each antenna tier needs
@export var cot_cost: Dictionary = {"scrap": 25}
@export var bench_cost: Array[Dictionary] = [{"scrap": 30}, {"scrap": 65, "wire": 15}]
@export var bench_bonus: Array[float] = [0.25, 0.5]                 ## tiers 1-2: more scrap from scavenging
@export var lance_cost: Array[Dictionary] = [{"scrap": 55, "wire": 18, "tubes": 3}, {"scrap": 95, "wire": 35, "tubes": 7}]
@export var lance_needs_desk := 3
@export var lance_every: Array[float] = [1.2, 0.7]                  ## s between shots, tiers 1-2
@export var lance_range: Array[float] = [220.0, 320.0]              ## px
@export var lance_damage := 1
@export var lance_stun := 0.5
@export var van_bay_cost: Dictionary = {"scrap": 50, "wire": 10}
@export var van_bay_shield := 30.0          ## the van radio joins the shield (max HP)
@export var fragment_shield := 25.0         ## max HP per Clear Signal Fragment at the Desk
@export var sally_regen := 1.5              ## Sally broadcasting (housed in a cot): shield HP/s
@export var camp_hp_regen := 0.25           ## Joep's HP/s inside the shield by day

@export_group("Night raiders: hp, speed px/s, shield dps, building dps, contact dmg, drops")
@export var mite := {"hp": 1, "speed": 46.0, "shield_dps": 2.0, "building_dps": 4.0, "contact": 1,
	"drops": {"scrap": 1}}
@export var hunter := {"hp": 3, "speed": 34.0, "shield_dps": 6.0, "building_dps": 8.0, "contact": 1,
	"drops": {"scrap": 3, "wire": 1}}
@export var brute := {"hp": 9, "speed": 22.0, "shield_dps": 15.0, "building_dps": 20.0, "contact": 1,
	"drops": {"scrap": 6, "wire": 2, "tubes": 1}}
## Per night: [seconds into the night, kind (mite / hunter / brute), side (-1 west, 1 east), how many].
## Past the last night here the last one repeats, its counts x (1 + wave_growth x nights past it).
@export var waves: Array = [
	[[4.0, "mite", -1, 2], [18.0, "mite", 1, 2]],
	[[3.0, "mite", -1, 3], [14.0, "mite", 1, 3], [30.0, "hunter", -1, 1]],
	[[0.0, "mite", -1, 4], [6.0, "mite", 1, 4], [15.0, "hunter", -1, 1], [16.0, "hunter", 1, 1],
		[28.0, "mite", 1, 4], [45.0, "brute", -1, 1], [52.0, "hunter", 1, 1]],
]
@export var wave_growth := 0.25
@export var spawn_gap := 0.9                ## s between raiders of one group

@export_group("Scavenging and losing")
@export var scavenge_time := 0.8            ## s of E per haul
@export var pile_stock := 4                 ## hauls per pile per day (it fills up again at dawn)
## What one haul gives, per pile kind (ScrapPile.kind).
@export var pile_yield := {"scrap": {"scrap": 3}, "scrap2": {"scrap": 2}, "wire": {"wire": 2, "scrap": 1},
	"tubes": {"tubes": 1, "scrap": 1}}
@export var start_res := {"scrap": 10}      ## what Joep finds at the camp on day 1
@export var pickup_radius := 26.0           ## px: drops fly to Joep from this close
@export var quiet_night_cut := 4.0          ## s: the night's last raider down, every wave out: dawn this soon
@export var knockout_scrap_loss := 0.25     ## Joep knocked out: loses this share of his scrap
@export var night_lost_scrap_loss := 0.3    ## the Desk falls: this share of the scrap is gone


static func current() -> BasecampConfig:
	if ResourceLoader.exists(PATH):
		var c := load(PATH) as BasecampConfig
		if c:
			return c
	return BasecampConfig.new()


## The night's schedule (night counts from 1).
func wave(night: int) -> Array:
	if waves.is_empty():
		return []
	if night <= waves.size():
		return waves[night - 1]
	var k := 1.0 + wave_growth * (night - waves.size())
	var out := []
	for e: Array in waves[-1]:
		out.append([e[0], e[1], e[2], maxi(1, roundi(int(e[3]) * k))])
	return out


func raider(kind: StringName) -> Dictionary:
	match kind:
		&"hunter":
			return hunter
		&"brute":
			return brute
	return mite
