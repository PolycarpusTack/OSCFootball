shader_type spatial;
// A stand's supporters (Stadium._terrace): one strip per row, standing on its own step. UV: metres
// along the row, and 0 (over their heads) to 1 (their feet); UV2.x: the row's number. The picture is a
// club's crowd (brand/crowds): ROWS rows of fans. Gangways cut through every few metres.
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D crowd : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float rows = 6.0;  // in the picture
uniform float tile = 26.0;  // the picture's width, metres
uniform float people = 28.0;  // next to each other in it
uniform float cheer = 0.0;  // 0 watching .. 1 jumping (Stadium.cheer)
uniform float aisle_every = 14.0;
uniform float aisle_width = 1.3;

varying float row;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	row = UV2.x;
}

void fragment() {
	float r = floor(row + 0.5);
	float shade = 1.0 - 0.035 * r;  // darker toward the back
	float a = mod(UV.x + aisle_every * 0.5, aisle_every);
	if (a < aisle_width) {  // stairs
		ALBEDO = mix(vec3(0.16), vec3(0.42, 0.42, 0.44), step(0.5, fract(UV.y * 3.0))) * shade;
		if (a < 0.08 || a > aisle_width - 0.08) {
			ALBEDO = vec3(0.65, 0.55, 0.12) * shade;
		}
	} else {
		float x = UV.x / tile + hash(vec2(r, 3.0));  // each row starts elsewhere in the picture
		float who = floor(x * people);
		float mine = hash(vec2(who, r));
		float hop = abs(sin(TIME * (6.0 + 2.0 * mine) + mine * 6.283)) * 0.3 * cheer * step(0.25, mine)
			+ 0.02 * sin(TIME * (0.8 + mine) + mine * 6.283);
		float v = clamp(UV.y * 0.9 + 0.03 + hop, 0.02, 0.97);
		float from = mod(r * 5.0 + 2.0, rows);
		vec2 at = vec2(x, (from + v) / rows);
		vec2 plain = vec2(UV.x / tile, UV.y * 0.9 / rows);  // for the mip level: no jumps in it
		ALBEDO = textureGrad(crowd, at, dFdx(plain) * 0.8, dFdy(plain) * 0.8).rgb * shade * (0.9 + 0.2 * mine)
			* smoothstep(1.25, 0.75, UV.y);
	}
}
