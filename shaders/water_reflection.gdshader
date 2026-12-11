// Canal / ditch water, Kingdom-style: a soft mirror of the street side in
// its own colours (a little blurred, darker and tinted toward the water with
// distance). The mirror starts at the quay's coping, so what's near (the road,
// the van, the traffic) is reflected first, then the pavement and the band,
// the houses, the sky. Ripples: the mirror sways sideways and stretches up and
// down in slow rolling waves (calm by the quay, livelier out on the water),
// and thin glints and troughs drift along the surface and shimmer. The sky is
// mirrored above the top of the screen, a dark line runs along the quay;
// at night warm lights stay gold. Everything is anchored to the world and
// moves smoothly (no pixel snapping, no palette snap), so it never flickers
// when the camera moves. The mirror starts with the quay wall's face
// (quay_rows), then goes on from skip_rows above the waterline.
// WorldWater sets the waterline, the pixel scale, the world x and the night.
shader_type canvas_item;
// Unshaded: the night tint (CanvasModulate) skips the water, like the lights
// themselves, so reflected lamps and windows stay bright. The mirrored street
// already carries the tint (it comes from the screen); the water's own
// colours get it from world_tint (WorldWater passes the day cycle's tint).
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform sampler2D lut : filter_nearest;     // V3Painter.palette_lut (1024x32)
uniform bool use_lut = false;
uniform vec4 water_color : source_color = vec4(0.208, 0.376, 0.424, 1.0);
uniform vec4 deep_color : source_color = vec4(0.173, 0.255, 0.322, 1.0);
uniform vec4 highlight : source_color = vec4(0.525, 0.757, 0.733, 1.0);
uniform float water_top_uv = 0.8;           // waterline, 0..1 of the screen height
uniform float px_per_world = 2.0;           // screen pixels per world pixel
uniform float night = 0.0;                  // 0 by day .. 1 at night
uniform vec4 world_tint : source_color = vec4(1.0);   // the night tint, for the water's own colours
uniform float night_clear = 0.3;            // at night this much less water colour over the mirror (lights show)
uniform float streak = 0.3;                 // strength of the light columns at night
uniform float streak_reach = 44.0;          // world rows above the mirrored part a light can come from
uniform float depth_rows = 75.0;          // world rows over which the water darkens
uniform float tint_near = 0.3;              // a teal wash by the quay; the houses stay visible
uniform float tint_far = 0.72;              // ...much more colour further out: the mirror fades into the deep
uniform float band_shift = 2.6;             // world px the rows of the mirror slide apart, out on the water (stepped, like pixel ripples)
uniform float trough_hide = 0.55;                // how much of the mirror the ripple troughs hide, out on the water
uniform float deep_dark = 0.35;             // the bottom of the view this much darker (depth)
uniform float squash = 1.0;                 // 1 = the canal is a straight mirror of the street
uniform float ripple = 0.08;                // (old, unused) almost still: a few lines, not a smear
uniform float wobble = 1.1;                 // world px the mirror sways sideways, out on the water
uniform float stretch = 0.9;                // world rows it stretches up and down, out on the water
uniform float glints = 0.3;                 // strength of the drifting light glints
uniform float moon_x = -1.0;                // the moon's screen x (0..1) at night, < 0: none
uniform float moon = 0.0;                   // how strong its reflection is (night, the moon up)
uniform float rain = 0.0;                   // rain: rings on the water, a duller mirror
uniform float world_left = 0.0;           // world x of the screen's left edge (keeps ripples in place)
uniform float skip_rows = 22.0;             // world rows between the waterline and where the mirror goes on after the quay (the mirror shows what stands there and up)
uniform float light_gain = 1.0;             // at night warm lights mirror this much brighter (the windows are subtle on the facades, bright on the water)
uniform float quay_rows = 0.0;              // world rows of the quay wall's face just above the waterline, mirrored first (a true mirror); 0: none

const vec3 T0 = vec3(0.114, 0.157, 0.220);
const vec3 T1 = vec3(0.173, 0.255, 0.322);
const vec3 T6 = vec3(0.690, 0.863, 0.788);
const vec3 O2 = vec3(0.949, 0.737, 0.345);
const vec3 O3 = vec3(0.973, 0.863, 0.541);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

vec3 snap(vec3 c, vec2 cell) {
	if (!use_lut) {
		return c;
	}
	vec3 d = c * 31.0;                                        // no dither: calm, solid tones
	ivec3 q = ivec3(clamp(floor(d + 0.5), vec3(0.0), vec3(31.0)));
	return texelFetch(lut, ivec2(q.b * 32 + q.r, q.g), 0).rgb;
}

// At night a warm light (a lit window, a lamp) in the mirror is brightened
// by light_gain: the windows glow softly on the facades, but the water shows
// them as bright as a real canal at night does.
vec3 night_light(vec3 col) {
	float l = dot(col, vec3(0.30, 0.59, 0.11));
	float w = smoothstep(0.16, 0.32, l) * smoothstep(0.05, 0.15, col.r - col.b) * night;
	return mix(col, min(col * light_gain, vec3(1.0)), w);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	float dy = max(SCREEN_UV.y - water_top_uv, 0.0);
	float row = floor(dy / px.y / px_per_world);                  // world rows below the line (stable)
	float wxf = SCREEN_UV.x / px.x / px_per_world + world_left;   // world x, anchored to the world
	float depth = clamp(row / depth_rows, 0.0, 1.0);
	float t = TIME;
	// Rolling ripples, smooth (sub-pixel) and anchored to the world, so
	// nothing swims or pops when the camera moves: the mirror sways sideways
	// and stretches up and down, calm by the quay, livelier further out.
	float calm = mix(0.25, 1.0, depth);
	float w1 = sin(row * 0.9 + wxf * 0.045 + t * 1.6);
	float w2 = sin(row * 0.37 - wxf * 0.021 - t * 1.1 + 2.3);
	float w3 = sin(row * 2.1 + wxf * 0.11 + t * 2.7);
	float sway = (w1 * 0.5 + w2 * 0.35 + w3 * 0.15) * calm * wobble;           // world px
	// Rows of the mirror slide apart in bands of two (a whole world px at a
	// time, slowly): the reflection breaks up into shifted strips.
	float band = floor(row / 2.0);
	float bs = sin(band * 1.93 + wxf * 0.013 + t * 1.15) * 0.6 + sin(band * 0.71 - t * 0.75 + 1.7) * 0.4;
	sway += floor(bs * band_shift * calm + 0.5);
	float lift = sin(wxf * 0.07 + row * 0.6 - t * 1.3) * stretch * calm;      // world rows
	// A flip of the street side. Like a real canal: right under the waterline
	// the quay wall's own face (the nearest thing standing over the water),
	// then straight on to what stands on the street (the band, the tops of the
	// cars, the houses): the road and the pavement are top surfaces, which a
	// reflection never shows.
	float mrow = row * squash;
	float src_row = mrow < quay_rows ? max(mrow + lift, 0.0)
		: max(mrow - quay_rows + skip_rows + lift, skip_rows);
	vec2 ruv = vec2(SCREEN_UV.x + sway * px_per_world * px.x, water_top_uv - (src_row + 0.5) * px_per_world * px.y);
	ruv.y = max(ruv.y, px.y * 0.5);                               // above the screen: the sky's top row
	// A calm mirror: three samples across (just enough to soften the pixels),
	// tinted well into the water colour so it never competes with the street.
	vec2 dx = vec2(px_per_world * px.x, 0.0);
	vec3 s = (texture(screen_tex, ruv).rgb * 2.0
		+ texture(screen_tex, ruv - dx).rgb + texture(screen_tex, ruv + dx).rgb) / 4.0;
	s = night_light(s);
	// The example canal: the street upside down, only a little darker and teal.
	vec3 tint = world_tint.rgb;
	vec3 water = mix(water_color.rgb, deep_color.rgb, depth) * tint;
	vec3 c = mix(s * mix(0.92, 0.78, depth), water, mix(tint_near, tint_far, depth) * (1.0 - night_clear * night));
	// The troughs of the ripples don't mirror the street: lanes of plain
	// water drifting along, more of them further out.
	if (row > 2.0) {
		float tr = 0.5 + 0.5 * sin(band * 2.7 + wxf * 0.06 - t * (band - floor(band / 2.0) * 2.0 > 0.5 ? 1.3 : -1.0));
		float hide = smoothstep(0.55, 0.85, tr) * trough_hide * mix(0.45, 1.0, depth);
		c = mix(c, water * 0.95, hide * (1.0 - 0.5 * night));
	}
	// The waves catch the light: a soft brighter/darker roll with the ripple...
	c *= 1.0 + 0.06 * w1 * calm;
	// ...and thin glints (light) and troughs (dark) drift along the surface,
	// each lane of rows its own way and speed, and shimmer in and out.
	if (row > 3.0) {
		float lane = floor(row / 3.0);
		float on_row = step(mod(row, 3.0), 0.5);
		float dir = mod(lane, 2.0) * 2.0 - 1.0;
		float speed = 4.0 + hash(vec2(lane, 1.0)) * 7.0;
		float len = 8.0 + hash(vec2(lane, 2.0)) * 16.0;
		float seg = floor((wxf + t * speed * dir) / len);
		float h = hash(vec2(seg, lane));
		float shimmer = 0.5 + 0.5 * sin(t * 2.2 + h * 6.283);
		float fade = 1.0 - depth * 0.45;
		if (h > 0.74) {
			c = mix(c, highlight.rgb * tint, glints * on_row * shimmer * fade);
		} else if (h < 0.12) {
			c = mix(c, deep_color.rgb * tint, 0.22 * on_row * shimmer);
		}
	}
	// At night warm lights (windows, lamps) stay gold and bright.
	float lum = dot(s, vec3(0.30, 0.59, 0.11));
	float warm = smoothstep(0.45, 0.6, lum) * smoothstep(0.12, 0.25, s.r - s.b);
	c = mix(c, lum > 0.7 ? O3 : O2, 0.35 * night * warm);
	// Light columns (Kingdom style): a lamp or lit window anywhere up the
	// street above this spot throws a gold streak down the water, broken up by
	// the ripples. Looks further up than the mirror itself, so lamp heads and
	// upper windows reach the short canal strip.
	if (night > 0.01 && row > 2.0) {
		float best = 0.0;
		for (int k = 1; k <= 6; k++) {
			float up = src_row + float(k) * streak_reach / 6.0;
			vec2 suv = vec2(ruv.x, max(water_top_uv - up * px_per_world * px.y, px.y * 0.5));
			vec3 q = night_light(texture(screen_tex, suv).rgb);
			float ql = dot(q, vec3(0.30, 0.59, 0.11));
			float qw = smoothstep(0.42, 0.62, ql) * smoothstep(0.1, 0.25, q.r - q.b);
			best = max(best, qw * (1.0 - float(k) * 0.08));
		}
		// Ripples break the column into drifting dashes that shimmer.
		float wave = 0.5 + 0.5 * sin(row * 1.3 + t * 1.7 + wxf * 0.05);
		float dir = mod(row, 2.0) * 2.0 - 1.0;
		float dash = hash(vec2(floor((wxf + t * 1.5 * dir) / 3.0), floor(row / 2.0)));
		float broken = wave * mix(0.35, 1.0, step(0.3, dash));
		float fade = 1.0 - depth * 0.6;
		c = mix(c, mix(O2, O3, 0.4), clamp(best * broken * fade * streak * night, 0.0, 0.3));
	}
	// The moon: a pale column of broken, shimmering light straight below it.
	if (moon > 0.01 && moon_x >= 0.0 && row > 2.0) {
		float dxm = abs(SCREEN_UV.x - moon_x) / px.x / px_per_world;     // world px from the column
		float width = 2.5 + depth * 9.0;
		float col = 1.0 - smoothstep(width * 0.5, width, dxm + sway * 1.5);
		float dashm = hash(vec2(floor((wxf + t * 2.0 * (mod(row, 2.0) * 2.0 - 1.0)) / 2.0), floor(row / 2.0)));
		float shim = (0.55 + 0.45 * sin(row * 1.7 + t * 2.3)) * mix(0.4, 1.0, step(0.35, dashm));
		c = mix(c, vec3(0.86, 0.88, 0.78) * tint * 1.6, clamp(col * shim * moon * 0.55, 0.0, 0.55));
	}
	// Rain: the mirror goes dull and rings spread where the drops fall.
	if (rain > 0.01 && row > 2.0) {
		c = mix(c, water_color.rgb * tint, 0.25 * rain);
		vec2 cell = vec2(14.0, 6.0);
		vec2 p = vec2(wxf, row);
		vec2 id = floor(p / cell);
		float h = hash(id);
		float age = fract(t * 0.9 + h * 7.0);
		vec2 centre = (id + vec2(0.2 + 0.6 * hash(id + 3.1), 0.5)) * cell;
		vec2 d = (p - centre) * vec2(1.0, 3.2);                       // flat rings: we see the water at a low angle
		float ring = abs(length(d) - age * 7.0);
		float on = step(0.45, h) * (1.0 - age) * (1.0 - smoothstep(0.4, 1.0, ring));
		c = mix(c, highlight.rgb * tint, on * 0.5 * rain);
	}
	// Depth: the water darkens towards the bottom of the view.
	float view = clamp((SCREEN_UV.y - water_top_uv) / max(1.0 - water_top_uv, 0.05), 0.0, 1.0);
	c *= 1.0 - deep_dark * view * view;
	// The dark line along the quay.
	if (row < 1.0) {
		c = T0 * tint;
	} else if (row < 2.5) {
		c = mix(c, T1 * tint, 0.6);
	}
	COLOR = vec4(c, 1.0);                                      // no palette snap: it made blends flicker
}
