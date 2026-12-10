class_name WorldBloom
extends CanvasLayer
## The night bloom (shaders/bloom.gdshader) over the world map: lights bleed a
## soft glow into the dark. Over the colour grade (30), under the HUD (40).
## Off by day (it costs a full-screen pass).

const SHADER := preload("res://shaders/bloom.gdshader")
const STRENGTH := 1.1

var _rect: ColorRect
var _mat: ShaderMaterial


static func attach(parent: Node) -> WorldBloom:
	var b := WorldBloom.new()
	b.name = "Bloom"
	parent.add_child(b)
	return b


func _ready() -> void:
	layer = 31
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	add_child(_rect)


func _process(_delta: float) -> void:
	var n := WorldDayCycle.night_now
	_rect.visible = n > 0.05
	if _rect.visible:
		_mat.set_shader_parameter("amount", n * STRENGTH)
