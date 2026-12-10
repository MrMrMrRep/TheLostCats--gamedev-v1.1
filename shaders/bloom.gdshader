// Night bloom: bright lights (lamps, lit windows, neon, headlights) bleed a
// soft glow into the dark around them. A bright-pass over two rings of
// samples around each pixel, added back on top. Only strong highlights glow,
// so the pixel art itself stays crisp. WorldBloom sets `amount` from the night.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount : hint_range(0.0, 2.0) = 0.0;    // 0 by day .. ~1 at night
uniform float threshold : hint_range(0.0, 1.0) = 0.55; // how bright a pixel must be to glow
uniform float radius = 7.0;                            // screen px of the inner ring (the outer is 2.2x)

vec3 bright(vec3 c) {
	float l = max(c.r, max(c.g, c.b));
	return c * smoothstep(threshold, 1.0, l);
}

void fragment() {
	vec4 src = texture(screen, SCREEN_UV);
	vec3 glow = vec3(0.0);
	vec2 px = SCREEN_PIXEL_SIZE * radius;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.785398 + 0.39;
		vec2 d = vec2(cos(a), sin(a));
		glow += bright(texture(screen, SCREEN_UV + d * px).rgb) * 0.6;
		glow += bright(texture(screen, SCREEN_UV + d * px * 2.2).rgb) * 0.4;
	}
	glow /= 8.0;
	COLOR = vec4(src.rgb + glow * amount, 1.0);
}
