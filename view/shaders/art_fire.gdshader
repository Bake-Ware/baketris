shader_type spatial;
render_mode fog_disabled, unshaded;
#include "common.gdshaderinc"
// the cover's burning piece: a dark crate with fire in its seams and running up its sides
varying vec3 op;
varying vec3 on;
varying vec3 wn;
varying flat vec4 inst;
void vertex() { op = VERTEX; on = NORMAL; inst = INSTANCE_CUSTOM; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	vec2 uv = face_uv(op, on);
	float e = edge_of(op);
	float f = fbm(uv * vec2(3.2, 2.4) + vec2(inst.a * 40.0, inst.a * 17.0));
	float l = clamp(dot(wn, normalize(vec3(-0.35, 0.55, 0.75))) * 0.55 + 0.45, 0.0, 1.0);
	float up = clamp(op.y + 0.5, 0.0, 1.0);
	float heat_ = clamp(f * 1.25 + e * e * 0.55 - up * 0.35 + 0.12, 0.0, 1.3);
	vec3 c = mix(vec3(0.16, 0.02, 0.01), vec3(0.85, 0.10, 0.01), smoothstep(0.25, 0.55, heat_));
	c = mix(c, vec3(1.35, 0.42, 0.03), smoothstep(0.50, 0.80, heat_));
	c = mix(c, vec3(1.9, 1.15, 0.30), smoothstep(0.82, 1.15, heat_));
	ALBEDO = c * (0.45 + 0.85 * l);
}
