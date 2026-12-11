class_name RadioConfig
extends Resource
## The van radio (VanRadio): how loud, how far you hear it from the parked
## van, where the stations' pieces come from. File:
## resources/config/radio_config.tres. The stations themselves:
## resources/radio/stations.json (tools/make_radio_stations.py).

const PATH := "res://resources/config/radio_config.tres"

@export_group("Volume")
@export var volume_db := -7.0               ## in the van
@export var outside_db := -5.0              ## out of the van: this much quieter (through the walls)...
@export var muffle_hz := 1400.0             ## ...and muffled (a low-pass filter)
@export var near_px := 40.0                 ## out of the van, within this: as loud as it gets outside
@export var hear_px := 300.0                ## further than this: silent, and it stops (it picks up live again)
@export var duck_music := 0.75              ## the map's music turns down this much while the radio is that close (0-1)

@export_group("Tuning")
@export var static_seconds := 0.35          ## crackle between two stations
@export var fetch_ahead := 12.0             ## s before a piece ends the next one is fetched

@export_group("Source")
## Where the pieces come from when they aren't in the project folder (exported
## builds): the web build's own `stations/` folder, else this URL.
@export var fallback_url := "https://mrmrmrrep.github.io/TheLostCats--gamedev-v1.1/stations/"


static func get_default() -> RadioConfig:
	return load(PATH) if ResourceLoader.exists(PATH) else RadioConfig.new()
