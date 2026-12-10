// World-map colour grade at night: the grade (shaders/color_grade.gdshaderinc)
// plus the bloom, the lights' soft glow from the screen's mipmaps.
shader_type canvas_item;

#define BLOOM
#include "res://shaders/color_grade.gdshaderinc"
