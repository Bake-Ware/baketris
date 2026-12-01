shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "common.gdshaderinc"
uniform vec3 col : source_color = vec3(0.3, 0.6, 1.0);
varying vec3 wn;
varying vec3 op;
void vertex() { wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); op = NORMAL; }
void fragment() {
	vec3 n = normalize(wn);
	float sw = sin(atan(op.z, op.x) * 3.0 + op.y * 4.0);
	vec3 k = mix(col, vec3(1.0, 0.95, 0.85), smoothstep(0.55, 0.75, sw)) * (0.45 + 0.6 * n.y * 0.5 + 0.35);
	float fr = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	k += fr * 0.4 + pow(max(0.0, dot(n, normalize(vec3(-0.4, 0.7, 0.6)))), 40.0);
	ALBEDO = k;
}
