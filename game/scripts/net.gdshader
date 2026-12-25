shader_type spatial;
// The goal net. It bulges where the ball hits it and swings back (Stadium.hit_net).
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D mesh : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 hit = vec3(0.0);  // where, metres
uniform vec3 push = vec3(0.0);  // which way and how far, metres

void vertex() {
	float near = exp(-dot(VERTEX - hit, VERTEX - hit) / 1.2);
	VERTEX += push * near * COLOR.r;  // COLOR.r: 0 where it's tied to the frame
}

void fragment() {
	vec4 cords = texture(mesh, UV);
	ALBEDO = cords.rgb;
	ALPHA = cords.a;
}
