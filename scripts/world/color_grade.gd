class_name WorldColorGrade
extends CanvasLayer
## The world map's colour grade (shaders/color_grade.gdshader): the palette's
## teal sky, haze and water pulled towards a clear azure, like the reference
## street scene. Sits over the world and under the HUD. Tune it live in the
## shader's uniforms (strength 0 turns it off). At night it adds the bloom
## (the lights' soft glow, BLOOM x the night).

const SHADER := preload("res://shaders/color_grade.gdshader")
const SHADER_BLOOM := preload("res://shaders/color_grade_bloom.gdshader")   # at night: + the bloom
const BLOOM := 1.1

var _mat: ShaderMaterial
var _bloom := -1.0


static func attach(parent: Node) -> CanvasLayer:
	var g: CanvasLayer = load("res://scripts/world/color_grade.gd").new()
	g.name = "ColorGrade"
	parent.add_child(g)
	return g


func _ready() -> void:
	layer = 30                              # over the world, under the night fade (35) and the HUD (40)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	rect.material = _mat
	add_child(rect)


func _process(_delta: float) -> void:
	var b := WorldDayCycle.night_now * BLOOM
	if absf(b - _bloom) > 0.005:
		_bloom = b
		var shader := SHADER_BLOOM if b > 0.05 else SHADER   # by day no bloom: no mipmaps to build
		if _mat.shader != shader:
			_mat.shader = shader
		if shader == SHADER_BLOOM:
			_mat.set_shader_parameter("bloom", b)
