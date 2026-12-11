shader_type canvas_item;
// The Static's CRT look, drawn over what's already on screen: scan lines,
// a little chromatic aberration (red and blue pulled apart), a vignette, a
// tint towards the act's cyan and a faint flicker. `glitch` > 0 tears
// horizontal slices sideways (the van's radio punching through).
// Used by the Signal Rewire minigame and the Static transition film.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float scan_strength : hint_range(0.0, 1.0) = 0.18;
uniform float scan_lines = 180.0;            // dark lines over the screen's height
uniform float aberration_px = 1.2;           // window pixels
uniform float vignette : hint_range(0.0, 2.0) = 0.45;
uniform vec4 tint : source_color = vec4(0.0, 0.94, 1.0, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.04;
uniform float flicker : hint_range(0.0, 0.3) = 0.02;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (glitch > 0.0) {
		float band = floor(uv.y * 48.0);
		float t = floor(TIME * 14.0);
		float r = hash(band * 13.1 + t);
		if (r < glitch * 0.35) {
			uv.x += (hash(band + t * 7.0) - 0.5) * 0.06 * glitch;
		}
	}
	vec2 off = vec2(aberration_px * (1.0 + glitch * 3.0) * SCREEN_PIXEL_SIZE.x, 0.0);
	vec3 col = vec3(
		texture(screen_tex, uv + off).r,
		texture(screen_tex, uv).g,
		texture(screen_tex, uv - off).b);
	float line = 0.5 + 0.5 * sin(uv.y * scan_lines * 6.2831853);
	col *= 1.0 - scan_strength * line;
	vec2 d = uv - 0.5;
	col *= 1.0 - vignette * dot(d, d);
	col = mix(col, tint.rgb * max(max(col.r, col.g), col.b), tint_strength);
	col *= 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 53.0));
	// Never pure black: the darkest the act goes is its indigo.
	col = max(col, vec3(0.039, 0.043, 0.078));
	COLOR = vec4(col, 1.0);
}
