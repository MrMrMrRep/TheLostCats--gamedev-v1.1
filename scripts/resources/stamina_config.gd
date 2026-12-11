class_name StaminaConfig
extends Resource
## The one place for all stamina numbers: per-member pools and the cost of
## each skill. Every cost is multiplied by the member's weight
## (MovementProfile.stamina_mult: Joep 0.75 ... the Germ 1.25). A member
## without an entry has no stamina (skills are free).

@export var members: Dictionary[StringName, StaminaSettings] = {}

@export_group("Skills")
@export var persuade_cost := 10.0           ## Geoff talks someone round
@export var poke_cost := 8.0                ## Nikki's poke
@export var bridge_cost := 30.0             ## Nikki's Riff bridge
@export var slap_cost := 15.0               ## Jay's slap
@export var melee_cost := 0.0               ## the Germ's sticks
@export var stomp_cost := 25.0              ## the Germ's Four on the Floor
@export var boost_cost := 30.0              ## Joep boosts a mate
@export var hack_cost := 0.0                ## Joep hacks (a 1 s channel)


func for_member(id: StringName) -> StaminaSettings:
	return members.get(id)
