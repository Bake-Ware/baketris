shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform int ring = 0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	if (ring == 1) {
		float r = length(op.xz);
		float b = vnoise(vec2(r * 9.0, 1.0)) * 0.6 + vnoise(vec2(r * 30.0, 2.0)) * 0.4;
		ALBEDO = mix(vec3(0.75, 0.6, 0.45), vec3(0.45, 0.4, 0.6), b);
		EMISSION = ALBEDO * (0.15 + 0.10 * heat);
	} else {
		float b = fbm(vec2(op.x * 0.15 + op.z * 0.1, op.y * 1.1 + fbm(op.xy * 0.4) * 0.8));
		ALBEDO = mix(vec3(0.75, 0.35, 0.20), vec3(0.95, 0.75, 0.50), smoothstep(0.3, 0.7, b));
		ROUGHNESS = 0.9;
		float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = vec3(1.0, 0.45, 0.35) * f * (0.4 + 0.3 * heat) + vec3(1.0, 0.3, 0.1) * heat * 0.02 * beat;
	}
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
