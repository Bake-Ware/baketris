shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
#include "common.gdshaderinc"
// something growing: it sways, and light goes up it
uniform vec3 col : source_color = vec3(0.1, 0.4, 0.5);
uniform vec3 glow : source_color = vec3(0.3, 1.0, 0.8);
uniform float bulb = 0.0;
varying vec3 op;
varying float ht;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ht = VERTEX.y;
	op = VERTEX;
	float a = max(w.y + 3.0, 0.0) * 0.09;
	float T = clock * 0.9 + heat_t * 0.5;
	w.x += sin(T + MODEL_MATRIX[3].x + w.y * 0.4) * a * (0.7 + 0.5 * heat);
	w.z += cos(T * 0.8 + MODEL_MATRIX[3].z) * a * 0.5;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.5);
	float up = pow(0.5 + 0.5 * sin(ht * 2.2 - (clock * 1.5 + heat_t)), 6.0);
	float sp = smoothstep(0.30, 0.22, length(fract(vec2(atan(op.z, op.x) * 1.6, ht * 1.6)) - 0.5));
	vec3 k = col * (0.35 + 0.4 * sp);
	k += glow * (fr * 0.55 + up * 0.35 + sp * 0.25 * (0.4 + 0.6 * up)) * (1.0 + 0.4 * beat * heat * 0.4);
	k += glow * bulb * (0.35 + 0.25 * sin(clock * 2.0 + MODEL_MATRIX[3].x));
	ALBEDO = k;
}
