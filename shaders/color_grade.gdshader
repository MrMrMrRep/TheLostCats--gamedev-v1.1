// World-map colour grade, by day (shaders/color_grade.gdshaderinc). At night
// WorldColorGrade switches to color_grade_bloom.gdshader (the same, plus the
// bloom), so the screen's mipmaps are only built when they're used.
shader_type canvas_item;

#include "res://shaders/color_grade.gdshaderinc"
