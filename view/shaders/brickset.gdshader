shader_type spatial;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// the toy's plastic, for the things built of it: each part its own colour, hopping when it is hot
varying flat vec4 inst;
varying vec3 op;
void vertex() {
	inst = INSTANCE_CUSTOM;
	op = VERTEX;
	vec3 at = MODEL_MATRIX[3].xyz;
	float w = sin(at.x * 0.5 + at.z * 0.4 - (clock * 3.0 + heat_t));
	VERTEX.y += max(0.0, w) * (0.12 * heat + 0.25 * beat * max(0.0, heat - 1.0)) / length(MODEL_MATRIX[1].xyz);
}
void fragment() {
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	float fr = pow(1.0 - clamp(dot(n, vd), 0.0, 1.0), 4.0);
	ALBEDO = inst.rgb;
	ROUGHNESS = 0.2;
	SPECULAR = 0.45;
	EMISSION = inst.rgb * 0.10 + vec3(0.85, 0.92, 1.0) * fr * 0.22;
	ALBEDO = shown(ALBEDO);
	EMISSION = shown(EMISSION);
}
