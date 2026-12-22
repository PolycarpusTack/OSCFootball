shader_type spatial;
render_mode specular_disabled;  // matte, as the sprites are: a highlight washed the skin out white
// The 3D footballer (Puppet) in his kit, drawn in one go. The mesh's UVs say what a vertex is
// (tools/blender/footballer_gltf.py): U the kit slot, 0 for the shirt in stripes of slots 1 and 2,
// V metres across the part.

const float STRIPE = 0.16;  // metres from one stripe to the next (tools/blender/footballer.py, STRIPE)
uniform vec3 colours[8] : source_color;  // by slot (Puppet.SLOTS)

varying flat int slot;
varying float across;

void vertex() {
	slot = int(round(UV.x));
	across = UV.y;
}

void fragment() {
	int s = slot;
	if (s == 0) {
		s = fract(across / STRIPE) > 0.5 ? 2 : 1;
	}
	ALBEDO = colours[s];
	ROUGHNESS = 1.0;
}
