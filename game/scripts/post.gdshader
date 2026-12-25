shader_type spatial;
// Round, painted metal without a lamp in the scene: lit from above and the left, as the sprites are.
render_mode unshaded, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.97);

varying vec3 n;

void vertex() {
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	ALBEDO = colour * mix(0.45, 1.0, smoothstep(-0.7, 0.6, dot(normalize(n), normalize(vec3(-0.45, 0.7, 0.55)))));
}
