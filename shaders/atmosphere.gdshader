// The world map's air (WorldAtmosphere): morning mist lying over the canal and
// the low street, drifting slowly (anchored to the world); the low sun's warm
// glow around it at sunset and sunrise; and rain: an overcast, duller scene,
// thin slanting streaks falling in two depths, and the wet street mirroring
// what stands above it. Over the world, under the colour grade.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float mist = 0.0;
uniform float rain = 0.0;
uniform float sunset = 0.0;
uniform vec2 sun_uv = vec2(-1.0);           // the sun on the screen (0..1)
uniform float water_uv = 0.9;               // the waterline's screen y (0..1)
uniform float street_uv = 0.8;              // the street line's screen y (0..1)
uniform float world_left = 0.0;             // world x of the screen's left edge
uniform float px_per_world = 2.0;
uniform vec4 tint : source_color = vec4(1.0);   // the night tint (the mist and rain take it)

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += noise(p) * a;
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float t = TIME;
	float wx = SCREEN_UV.x / px.x / px_per_world + world_left;           // world x
	float rows = (SCREEN_UV.y - water_uv) / px.y / px_per_world;         // world rows below the waterline
	// Rain: the wet street mirrors what stands on it, then everything dulls.
	if (rain > 0.01) {
		float quay = water_uv - 10.0 * px_per_world * px.y;
		if (SCREEN_UV.y > street_uv && SCREEN_UV.y < quay) {
			float my = 2.0 * street_uv - SCREEN_UV.y + 2.0 * px.y;
			float wob = sin(SCREEN_UV.y / px.y * 0.9 + t * 3.0) * px.x * px_per_world * 0.6;
			vec3 m = texture(screen, vec2(SCREEN_UV.x + wob, my)).rgb;
			float fade = 1.0 - (SCREEN_UV.y - street_uv) / max(quay - street_uv, 0.001);
			c = mix(c * 0.82, m, 0.3 * rain * fade) + vec3(0.02, 0.03, 0.05) * rain;
		}
		float lum = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(c, vec3(lum) * vec3(0.92, 0.96, 1.05), 0.28 * rain) * (1.0 - 0.14 * rain);
	}
	// The low sun's warm glow (and a warmer cast over the whole scene).
	if (sunset > 0.01) {
		c *= mix(vec3(1.0), vec3(1.1, 0.96, 0.84), sunset * 0.6);
		if (sun_uv.x >= 0.0) {
			vec2 asp = vec2(px.y / px.x, 1.0);
			float d = distance(SCREEN_UV * asp, sun_uv * asp);
			c += vec3(1.0, 0.5, 0.24) * exp(-d * 2.6) * sunset * 0.28;
		}
	}
	// Morning mist: thickest just above the water, thinning up the facades,
	// patchy and drifting.
	if (mist > 0.01) {
		float band = exp(-pow((rows + 8.0) / 34.0, 2.0)) + 0.35 * exp(-pow((rows + 60.0) / 70.0, 2.0));
		float n = fbm(vec2(wx * 0.014 + t * 0.03, rows * 0.045 + t * 0.01));
		float a = clamp(mist * band * (0.35 + n * 0.9), 0.0, 0.75);
		vec3 mc = vec3(0.78, 0.83, 0.88) * mix(vec3(1.0), tint.rgb, 0.8);
		c = mix(c, mc, a);
	}
	// Rain streaks: thin slanting lines in two depths, falling fast.
	if (rain > 0.01) {
		vec2 p = SCREEN_UV / px;
		for (int k = 0; k < 2; k++) {
			float w = 5.0 + float(k) * 4.0;                  // column spacing (screen px)
			float x = p.x + p.y * 0.22;                      // slant
			float colid = floor(x / w);
			float on = step(fract(x / w), 1.0 / w + 0.02);   // one px wide
			float speed = 900.0 - float(k) * 300.0 + hash(vec2(colid, float(k))) * 200.0;
			float period = 70.0 + float(k) * 40.0 + hash(vec2(colid, 3.0 + float(k))) * 60.0;
			float y = fract((p.y + t * speed + hash(vec2(colid, 7.0)) * 997.0) / period);
			float streak = on * step(y, 0.18 - float(k) * 0.06) * step(0.4, hash(vec2(colid, 11.0 + float(k))));
			c = mix(c, vec3(0.75, 0.82, 0.9) * mix(vec3(1.0), tint.rgb, 0.6), streak * rain * (0.32 - float(k) * 0.12));
		}
	}
	COLOR = vec4(c, 1.0);
}
