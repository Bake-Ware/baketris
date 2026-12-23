shader_type spatial;
render_mode cull_back, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// striped sugar on anything long and round: candy canes, the well's posts, sticks. Along its own y.
uniform float pitch = 1.1;
uniform float run = 0.0;
uniform float lit = 0.10;
uniform vec3 ca : source_color = vec3(0.93, 0.10, 0.24);
uniform vec3 cb : source_color = vec3(1.0, 0.94, 0.90);
varying vec3 op;
varying vec3 vn;
void vertex() {
	op = VERTEX;
	vn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	float a = atan(op.x, op.z) / 6.2832;
	float s = fract(op.y * pitch + a - run);
	float e = fwidth(op.y) * pitch * 1.5 + 0.004;
	float k = smoothstep(0.0, e, s) * smoothstep(0.50 + e, 0.50, s);
	float th = smoothstep(e * 1.5, 0.0, abs(s - 0.72) - 0.030);
	vec3 c = mix(lin(cb), lin(ca), max(k, th * 0.85));
	vec3 n = normalize(vn);
	float g = smoothstep(0.05, 0.02, abs(n.x + 0.42)) * step(0.0, n.z);
	ALBEDO = shown(c * 0.8);
	EMISSION = shown(c * lit + vec3(1.0) * g * 0.35);
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
