shader_type spatial;
render_mode unshaded;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float caus(vec2 p) {
	float t = clock * 0.5 + heat_t * 0.25;
	vec2 q = p + vec2(vnoise(p * 0.9 + t), vnoise(p * 0.9 - t + 7.0)) * 1.4;
	float a = abs(vnoise(q * 1.3 + t * 0.4) - 0.5), b = abs(vnoise(q * 1.7 - t * 0.5 + 3.0) - 0.5);
	return pow(1.0 - min(a, b) * 2.0, 7.0);
}
void fragment() {
	float n = fbm(wp.xz * 0.5);
	float rip = 0.5 + 0.5 * sin(wp.z * 2.2 + fbm(wp.xz * 0.6) * 6.0);
	vec3 sand = mix(vec3(0.03, 0.07, 0.075), vec3(0.09, 0.17, 0.16), n * 0.7 + rip * 0.3);
	float fade = exp(-max(0.0, -wp.z - 2.0) * 0.06);
	vec3 col = sand + vec3(0.20, 0.75, 0.65) * caus(wp.xz * 0.55) * (0.16 + 0.09 * heat + 0.06 * beat);
	ALBEDO = mix(vec3(0.002, 0.03, 0.04), col, fade);
	ALBEDO = shown(ALBEDO);
}
