@tool
class_name WorldWater
extends ColorRect
## A strip of water on the world map (canal in town, ditch outside) using the
## live reflection shader. Keeps the shader's waterline and pixel scale in step
## with the camera every frame. The rect's top edge is the waterline.

const SHADER := preload("res://shaders/water_reflection.gdshader")

@export var water_color := WorldPalette.WATER:
	set(value):
		water_color = value
		_apply()
@export var deep_color := WorldPalette.WATER_DEEP:
	set(value):
		deep_color = value
		_apply()
@export var street_gap := 36.0:             ## world px from the waterline up to where the mirror shows the street side (after the quay's face)
	set(value):
		street_gap = value
		_apply()
@export var quay_rows := 0.0:               ## world px of the quay wall's face over the waterline, mirrored first (then the mirror goes on from street_gap)
	set(value):
		quay_rows = value
		_apply()
@export var wobble := 1.1:                  ## world px the mirror sways sideways out on the water (the ripples)
	set(value):
		wobble = value
		_apply()
@export var light_gain := 2.3:              ## at night lit windows and lamps mirror this much brighter than they show on the facades
	set(value):
		light_gain = value
		_apply()
@export var glints := 0.5:                  ## strength of the light glints drifting on the water
	set(value):
		glints = value
		_apply()

var _mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = water_color
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	material = _mat
	_apply()


func _apply() -> void:
	color = water_color
	if _mat:
		_mat.set_shader_parameter("water_color", water_color)
		_mat.set_shader_parameter("deep_color", deep_color)
		_mat.set_shader_parameter("highlight", WorldPalette.WATER_HI)
		_mat.set_shader_parameter("skip_rows", street_gap)
		_mat.set_shader_parameter("quay_rows", quay_rows)
		_mat.set_shader_parameter("wobble", wobble)
		_mat.set_shader_parameter("glints", glints)
		_mat.set_shader_parameter("light_gain", light_gain)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _mat == null:
		return
	var vp := get_viewport()
	var final := vp.get_final_transform()                 # viewport -> window (stretch)
	var canvas := get_global_transform_with_canvas()      # world -> viewport (camera)
	var top_on_screen := (final * canvas * Vector2.ZERO).y
	var screen_h := float(get_window().size.y) if get_window() else 360.0
	_mat.set_shader_parameter("water_top_uv", top_on_screen / screen_h)
	var to_world := (final * canvas).affine_inverse()      # window -> this rect's local px
	_mat.set_shader_parameter("world_left", (to_world * Vector2.ZERO).x + global_position.x)
	_mat.set_shader_parameter("px_per_world", maxf(final.get_scale().y * canvas.get_scale().y, 0.25))
	_mat.set_shader_parameter("night", WorldDayCycle.night_now)
	_mat.set_shader_parameter("world_tint", WorldDayCycle.tint_now)
	_mat.set_shader_parameter("moon_x", WorldSky.moon_uv_x)
	_mat.set_shader_parameter("moon", WorldSky.moon_amount)
	_mat.set_shader_parameter("rain", WorldWeather.rain_now)
