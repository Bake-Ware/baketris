shader_type spatial;
render_mode specular_schlick_ggx;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float n = fbm(wp.xy * 0.7 + wp.z);
	ALBEDO = mix(vec3(0.10, 0.26, 0.38), vec3(0.60, 0.82, 0.92), n * 0.7 + f * 0.4);
	ROUGHNESS = 0.18;
	EMISSION = mix(vec3(0.02, 0.10, 0.16), vec3(0.2, 0.9, 0.7), 0.12 * heat) * (0.5 + f + 0.15 * heat * beat);
}
