shader_type canvas_item;
// The comic film's grade (scripts/story/static_transition.gd), over the page:
// `shift` 0 keeps the city's own colours (a little warmth, print contrast);
// towards 1 every colour is pulled onto the Static's palette (the user's
// overworld references, docs/art-style.md §3b): ink, petrol, teal, coral,
// moon green, paper. Plus paper grain, a faint print vignette and `glitch`
// (horizontal slices torn sideways, the radio punching through).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float shift : hint_range(0.0, 1.0) = 0.0;
uniform float glitch : hint_range(0.0, 1.0) = 0.0;
uniform float grain : hint_range(0.0, 0.2) = 0.045;
uniform float warmth : hint_range(0.0, 0.3) = 0.08;

const int N = 16;
const vec3 PAL[N] = vec3[](
	vec3(0.078, 0.082, 0.086),   // 141516 ink
	vec3(0.106, 0.114, 0.114),   // 1b1d1d
	vec3(0.122, 0.192, 0.196),   // 1f3132 petrol
	vec3(0.165, 0.294, 0.286),   // 2a4b49
	vec3(0.275, 0.416, 0.420),   // 466a6b
	vec3(0.549, 0.651, 0.647),   // 8ca6a5 mist
	vec3(0.498, 0.878, 0.812),   // 7fe0cf glow
	vec3(0.165, 0.392, 0.443),   // 2a6471 teal
	vec3(0.251, 0.506, 0.333),   // 408155 moon
	vec3(0.525, 0.769, 0.541),   // 86c48a
	vec3(0.486, 0.200, 0.275),   // 7c3346 wine
	vec3(0.796, 0.290, 0.388),   // cb4a63 pink
	vec3(0.827, 0.345, 0.337),   // d35856 coral
	vec3(0.937, 0.227, 0.110),   // ef3a1c red
	vec3(0.957, 0.675, 0.298),   // f4ac4c amber
	vec3(0.949, 0.914, 0.886)    // f2e9e2 paper
);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec3 nearest(vec3 c) {
	float best = 1e9;
	vec3 out_c = c;
	for (int i = 0; i < N; i++) {
		vec3 d = (c - PAL[i]) * vec3(0.30, 0.59, 0.11) * 3.0 + (c - PAL[i]) * 0.5;
		float e = dot(d, d);
		if (e < best) {
			best = e;
			out_c = PAL[i];
		}
	}
	return out_c;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	if (glitch > 0.0) {
		float band = floor(uv.y * 40.0);
		float t = floor(TIME * 12.0);
		if (hash(vec2(band, t)) < glitch * 0.4) {
			uv.x += (hash(vec2(band * 7.0, t)) - 0.5) * 0.08 * glitch;
		}
	}
	vec3 c = texture(screen_tex, uv).rgb;
	if (glitch > 0.0) {
		float o = 0.004 * glitch;
		c.r = texture(screen_tex, uv + vec2(o, 0.0)).r;
		c.b = texture(screen_tex, uv - vec2(o, 0.0)).b;
	}
	// the city: warm, a touch more contrast
	vec3 city = mix(c, c * vec3(1.06, 1.0, 0.9), warmth / 0.08 * 0.5);
	city = (city - 0.5) * 1.06 + 0.5;
	// the Static: the nearest of its colours, a little of the original kept for detail
	float l = dot(c, vec3(0.30, 0.59, 0.11));
	vec3 snapped = nearest(c);
	vec3 stat = mix(snapped, c * vec3(0.8, 1.0, 1.0), 0.3);
	stat = mix(stat, PAL[2], (1.0 - smoothstep(0.0, 0.25, l)) * 0.35);   // petrol in the shadows
	c = mix(city, stat, shift);
	c += (hash(FRAGCOORD.xy + floor(TIME * 18.0)) - 0.5) * grain;
	vec2 d = SCREEN_UV - 0.5;
	c *= 1.0 - 0.35 * dot(d, d);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
