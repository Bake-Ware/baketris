shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = smoothstep(2.0, -14.0, w.z);
	float d = sin(w.x * 0.16 + w.z * 0.22) * 1.6 + sin(w.x * 0.07 - w.z * 0.13 + 2.0) * 2.6 + abs(sin(w.x * 0.11 + w.z * 0.31)) * 1.2;
	VERTEX.z += d * far;
	wp = w + vec3(0.0, d * far, 0.0);
	NORMAL = normalize(vec3(-cos(w.x * 0.16 + w.z * 0.22) * 0.26 * far - cos(w.x * 0.07 - w.z * 0.13 + 2.0) * 0.18 * far, cos(w.x * 0.16 + w.z * 0.22) * 0.35 * far, 1.0));
}
void fragment() {
	float rip = sin(wp.z * 7.0 + sin(wp.x * 1.3) * 2.0 + fbm(wp.xz * 0.6) * 7.0);
	float n = fbm(wp.xz * 0.25);
	ALBEDO = mix(vec3(0.62, 0.38, 0.17), vec3(0.90, 0.64, 0.36), n) * (0.92 + 0.08 * rip);
	ROUGHNESS = 1.0;
	float haze = smoothstep(-8.0, -60.0, wp.z);
	ALBEDO = mix(ALBEDO, mix(vec3(0.85, 0.65, 0.45), vec3(0.9, 0.40, 0.22), heat / 3.0), haze * 0.6);
	EMISSION = vec3(1.0, 0.4, 0.1) * heat * 0.012 * (0.5 + beat);
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
