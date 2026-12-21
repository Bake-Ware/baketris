shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "common.gdshaderinc"
// silk over ribs, a light in it; swings
varying vec3 op;
uniform vec3 col : source_color = vec3(0.9, 0.08, 0.05);
void vertex() {
	op = VERTEX;
	vec3 at = MODEL_MATRIX[3].xyz;
	VERTEX.x += sin((clock * 1.2 + heat_t * 0.6) + at.x * 0.7 + at.y * 0.3) * (2.0 - VERTEX.y) * 0.05;
}
void fragment() {
	float an = atan(op.z, op.x);
	float rib = smoothstep(0.10, 0.02, abs(fract(an * 2.5465) - 0.5) - 0.40 + 0.0);
	float e = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float ct = smoothstep(0.09, 0.07, abs(fract(op.y * 0.9 + 0.5) - 0.5)) * 0.0;
	vec3 k = mix(col * 0.35, col, e) + vec3(1.0, 0.55, 0.15) * pow(e, 2.0) * (0.55 + 0.12 * sin(clock * 5.0 + MODEL_MATRIX[3].x * 3.0) + 0.25 * beat * heat * 0.4);
	k *= 0.75 + 0.25 * step(0.12, abs(fract(an * 2.5465) - 0.5));
	k = mix(k, vec3(1.0, 0.76, 0.28), smoothstep(0.80, 0.84, abs(op.y)));
	ALBEDO = k + ct;
}
