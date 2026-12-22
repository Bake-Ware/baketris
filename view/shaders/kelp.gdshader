shader_type spatial;
render_mode cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying float h;
varying flat float sd;
void vertex() {
	sd = hash21(MODEL_MATRIX[3].xz);
	h = VERTEX.y + 0.5;
	float T = clock + heat_t * 0.4;
	VERTEX.x += (sin(T + sd * 30.0 + h * 5.0) * 0.5 + sin(h * 14.0 + sd * 9.0) * 0.25) * h;
	VERTEX.z += cos(T * 0.8 + sd * 20.0 + h * 4.0) * 0.8 * h;
}
void fragment() {
	float w = 1.0 - smoothstep(0.25, 0.48, abs(UV.x - 0.5) + 0.18 * h + 0.08 * sin(h * 60.0));
	if (w < 0.2) discard;
	vec3 c = mix(vec3(0.005, 0.05, 0.04), vec3(0.04, 0.26, 0.16), h);
	ALBEDO = c;
	ROUGHNESS = 0.7;
	EMISSION = c * 0.25 + mix(vec3(0.1, 0.9, 0.6), vec3(0.9, 0.2, 0.7), heat / 3.0) * smoothstep(0.35, 0.5, abs(UV.x - 0.5) + 0.2 * h) * (0.05 + 0.12 * heat) * (0.5 + 0.5 * sin(h * 20.0 - clock * 3.0));
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
