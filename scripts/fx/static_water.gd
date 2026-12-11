@tool
class_name StaticWater
extends WorldWater
## The void sea under the Static map's road: the canal's live mirror
## (shaders/water_reflection.gdshader) in the Static's petrol and ink, always
## at night, with the green moon's streak. No day cycle out here.

@export var moon_x := 0.45                  ## the moon's place on screen (0..1) for its streak


func _init() -> void:
	water_color = Color("1f3132")
	deep_color = Color("141516")
	street_gap = 76.0                       # the mirror starts at the band's feet (the wall face isn't mirrored)
	quay_rows = 0.0
	wobble = 1.4
	light_gain = 2.6
	glints = 0.6


func _apply() -> void:
	super._apply()
	if _mat:
		_mat.set_shader_parameter("highlight", Color("8ca6a5"))


func _process(delta: float) -> void:
	super._process(delta)
	if Engine.is_editor_hint() or _mat == null:
		return
	_mat.set_shader_parameter("night", 0.8)
	_mat.set_shader_parameter("world_tint", Color.WHITE)
	_mat.set_shader_parameter("moon_x", moon_x)
	_mat.set_shader_parameter("moon", 0.5)
	_mat.set_shader_parameter("rain", 0.0)
