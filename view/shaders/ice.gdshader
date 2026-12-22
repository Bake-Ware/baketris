shader_type spatial;
render_mode specular_schlick_ggx;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
uniform float crack = 0.0;           // light in it where a blast has cracked it, going
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float n = fbm(wp.xy * 0.7 + wp.z);
	ALBEDO = mix(vec3(0.10, 0.26, 0.38), vec3(0.60, 0.82, 0.92), n * 0.7 + f * 0.4);
	ROUGHNESS = 0.18;
	EMISSION = mix(vec3(0.02, 0.10, 0.16), vec3(0.2, 0.9, 0.7), 0.12 * heat) * (0.5 + f + 0.15 * heat * beat);
	if (crack > 0.0) {
		float c = abs(vnoise(wp.xy * 1.3 + wp.z * 0.7) - 0.5) + abs(vnoise(wp.xy * 3.1 - wp.z) - 0.5) * 0.35;
		EMISSION += mix(vec3(0.3, 0.9, 1.0), vec3(1.0), crack) * smoothstep(0.05, 0.0, c - 0.02) * crack * crack * 1.6;
	}
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
