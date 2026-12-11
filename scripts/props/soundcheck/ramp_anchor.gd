class_name RampAnchor
extends Node2D
## The chain anchor of a HangingRamp: Jay's slap (`slappable`) or, if the ramp
## allows it, Nikki's poke (`pokeable`) drops the ramp.

var ramp: HangingRamp


func _ready() -> void:
	add_to_group(&"slappable")
	if ramp and ramp.break_by_poke:
		add_to_group(&"pokeable")


func on_slap(by: BandMember) -> void:
	ramp.on_slap(by)


func on_poke(by: BandMember) -> void:
	ramp.on_slap(by)
