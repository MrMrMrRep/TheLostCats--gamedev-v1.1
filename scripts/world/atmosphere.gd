class_name WorldAtmosphere
extends CanvasLayer
## The air over the world map (shaders/atmosphere.gdshader): morning mist,
## the sunset glow and the rain, from WorldWeather. Over the world (29),
## under the colour grade (30). Off when there's nothing to show.

const SHADER := preload("res://shaders/atmosphere.gdshader")
const STREET_Y := 288.0                     # world y of the street line
const WATER_Y := 324.0                      # ... and of the waterline

var _rect: ColorRect
var _mat: ShaderMaterial


static func attach(parent: Node) -> WorldAtmosphere:
	var a := WorldAtmosphere.new()
	a.name = "Atmosphere"
	parent.add_child(a)
	return a


func _ready() -> void:
	layer = 29
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)


func _process(_delta: float) -> void:
	var rain := WorldWeather.rain_now
	var mist := WorldWeather.mist_now
	var sunset := WorldWeather.sunset_now
	_rect.visible = rain > 0.01 or mist > 0.01 or sunset > 0.01
	if not _rect.visible:
		return
	var vp := get_viewport()
	var to_screen := vp.get_final_transform() * vp.get_canvas_transform()   # world -> window px
	var h := float(get_window().size.y) if get_window() else 360.0
	_mat.set_shader_parameter("rain", rain)
	_mat.set_shader_parameter("mist", mist)
	_mat.set_shader_parameter("sunset", sunset)
	_mat.set_shader_parameter("sun_uv", WorldSky.sun_uv)
	_mat.set_shader_parameter("street_uv", (to_screen * Vector2(0, STREET_Y)).y / h)
	_mat.set_shader_parameter("water_uv", (to_screen * Vector2(0, WATER_Y)).y / h)
	_mat.set_shader_parameter("world_left", (to_screen.affine_inverse() * Vector2.ZERO).x)
	_mat.set_shader_parameter("px_per_world", maxf(to_screen.get_scale().y, 0.25))
	_mat.set_shader_parameter("tint", WorldDayCycle.tint_now)
