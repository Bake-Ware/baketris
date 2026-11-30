shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
#include "common.gdshaderinc"
uniform float strength = 1.0;
varying flat vec4 inst;
varying vec3 op;
void vertex() {
	inst = INSTANCE_CUSTOM;
	op = VERTEX;
}
void fragment() {
	float e = smoothstep(0.80, 0.94, edge_of(op));
	vec3 c = mix(inst.rgb, vec3(1.0, 0.35, 0.08), armed * 0.7);
	ALBEDO = c * (e * 0.75 + 0.05) * strength;
}
