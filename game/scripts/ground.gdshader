shader_type spatial;
// The pitch: grass (or the indoor carpet), mowing, wear, the markings and the ground up to the
// boards, all worked out per pixel from the place in metres. No baked picture: the lines stay sharp
// close by and don't shimmer far away. Stadium._build_ground sets the measures from Pitch.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec2 pitch = vec2(105.0, 68.0);
uniform float margin = 6.0;
uniform bool indoor = false;
uniform vec2 box = vec2(16.5, 20.16);  // the penalty area: depth, half width
uniform float spot = 11.0;
uniform float circle = 9.15;
uniform vec3 light_grass : source_color = vec3(0.33, 0.60, 0.23);
uniform vec3 dark_grass : source_color = vec3(0.25, 0.50, 0.18);
uniform vec3 dry_grass : source_color = vec3(0.56, 0.55, 0.29);
uniform vec3 carpet : source_color = vec3(0.18, 0.56, 0.36);
uniform vec3 floor_colour : source_color = vec3(0.42, 0.43, 0.45);
uniform sampler2D blades : repeat_enable, filter_linear_mipmap_anisotropic;  // StadiumArt.grass: r blades, g patches

const float LINE = 0.06;  // half a line's width, metres
const float BAND = 5.25;  // mown bands: 20 along the pitch

varying vec2 at;  // metres from the pitch's top-left corner

void vertex() {
	at = VERTEX.xz;
}

// How much of the pixel a line at distance d covers.
float line(float d) {
	return clamp((LINE - abs(d)) / max(fwidth(d), 0.001) + 0.5, 0.0, 1.0);
}

// The edge of a rectangle from -h to h.
float frame(vec2 p, vec2 h) {
	vec2 q = abs(p) - h;
	return line(max(q.x, q.y));
}

float markings(vec2 p) {
	vec2 half_pitch = pitch * 0.5;
	vec2 c = p - half_pitch;
	vec2 m = vec2(half_pitch.x - abs(c.x), c.y);  // both halves in one: metres from the goal line
	float inside = step(-LINE, min(m.x, half_pitch.y - abs(m.y)));
	float l = frame(c, half_pitch);
	l = max(l, line(c.x) * inside);
	l = max(l, line(length(c) - circle));
	l = max(l, clamp((0.2 - length(c)) / max(fwidth(length(c)), 0.001) + 0.5, 0.0, 1.0));
	l = max(l, frame(vec2(m.x, m.y), box) * inside);
	float to_spot = length(m - vec2(spot, 0.0));
	l = max(l, clamp((0.2 - to_spot) / max(fwidth(to_spot), 0.001) + 0.5, 0.0, 1.0));
	if (!indoor) {
		l = max(l, frame(m, vec2(5.5, 9.16)) * inside);
		l = max(l, line(to_spot - 9.15) * step(box.x, m.x));
		vec2 corner = vec2(m.x, half_pitch.y - abs(m.y));
		l = max(l, line(length(corner) - 1.0) * inside);
	}
	return l;
}

void fragment() {
	vec2 half_pitch = pitch * 0.5;
	vec2 m = vec2(half_pitch.x - abs(at.x - half_pitch.x), at.y - half_pitch.y);
	vec2 out_by = abs(at - half_pitch) - half_pitch;
	float outside = max(out_by.x, out_by.y);  // metres outside the lines
	// two sizes of blades, so the tiling doesn't show; the patches are far bigger
	float grain = texture(blades, at / 3.0).r * 0.6 + texture(blades, at.yx / 7.3).r * 0.4;
	float patches = texture(blades, at / 37.0).g * 0.6 + texture(blades, at.yx / 13.0).g * 0.4;
	vec3 colour;
	if (indoor) {
		colour = outside < 0.0 ? carpet * (0.94 + 0.12 * grain) : floor_colour * (0.9 + 0.2 * patches);
	} else {
		// bands across the pitch, and fainter ones along it; none outside the lines
		float e = max(fwidth(at.x), 0.12);
		float t = abs(fract(at.x / BAND / 2.0) - 0.5) * 2.0 * BAND;
		float band = smoothstep(-e, e, t - BAND * 0.5);
		float t2 = abs(fract(at.y / 17.0) - 0.5) * 17.0;
		float cross_band = smoothstep(-0.15, 0.15, t2 - 4.25);
		float mown = outside < 0.0 ? band * 0.75 + cross_band * 0.25 : 0.35;
		colour = mix(dark_grass, light_grass, mown);
		colour *= 0.80 + 0.26 * grain + 0.16 * patches;
		// worn where they play most: the goalmouths, the spots, the middle
		float wear = 0.75 * smoothstep(1.0, 0.0, length((m - vec2(1.2, 0.0)) / vec2(4.5, 5.0)));
		wear = max(wear, 0.55 * smoothstep(1.3, 0.0, length(m - vec2(spot, 0.0))));
		wear = max(wear, 0.4 * smoothstep(3.0, 0.0, length(at - half_pitch)));
		colour = mix(colour, dry_grass * (0.7 + 0.5 * grain), wear * smoothstep(0.3, 0.75, patches * 0.6 + grain * 0.4 + wear * 0.25));
		colour *= 1.0 - 0.3 * smoothstep(margin - 1.6, margin, outside);  // the boards' shade
	}
	colour = mix(colour, vec3(0.93, 0.95, 0.91) * (0.9 + 0.1 * grain), markings(at) * 0.9);
	ALBEDO = colour;
}
