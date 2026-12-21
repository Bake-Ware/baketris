shader_type spatial;
render_mode cull_back;
#include "common.gdshaderinc"
// a striped box, or anything else in two colours of stripe
uniform vec3 a : source_color = vec3(0.85, 0.06, 0.08);
uniform vec3 b : source_color = vec3(0.98, 0.95, 0.88);
uniform float stripes = 4.0;
uniform float cur = 0.0;          // a curtain: hung in folds
varying vec3 op;
void vertex() {
	op = VERTEX;
	if (cur > 0.0) VERTEX.z += sin(VERTEX.x * 2.6 + sin(VERTEX.y * 0.2) + clock * 0.4) * 0.35;
}
void fragment() {
	if (cur > 0.0) {
		float f = 0.5 + 0.5 * sin(op.x * 2.6 + sin(op.y * 0.2) + clock * 0.4);
		ALBEDO = mix(a * 0.25, a, f) * (0.9 + 0.1 * ihash(floor(op.xy * 30.0)));
		EMISSION = a * pow(f, 6.0) * 0.08;
	} else {
		float an = atan(op.z, op.x);
		ALBEDO = mix(a, b, step(0.5, fract(an * stripes / 3.1416)));
		EMISSION = ALBEDO * 0.10;
	}
	ROUGHNESS = 0.6;
}
