shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "haunt.gdshaderinc"
varying flat vec4 inst;
varying vec3 op;
varying vec3 wn;
void vertex() {
	inst = INSTANCE_CUSTOM;
	op = VERTEX;
	float r = VERTEX.y > 0.95 ? 1.0 : 1.0 + 0.10 * sin(atan(VERTEX.x, VERTEX.z) * 3.0 + inst.r * 9.0 + VERTEX.y * 3.0);
	VERTEX.xz *= r;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * hm_float(MODEL_MATRIX[3].xyz, inst.r) / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {                 // wax, lit from within near its top
	vec3 c = vec3(0.72, 0.60, 0.42) * (0.16 + 0.16 * wn.x * -sign(op.x + 0.01) + 0.14 * wn.y);
	float l = hm_lit(inst.r) * hm_flick(inst.r);
	c += mix(hm_fire(), vec3(1.0, 0.75, 0.45), 0.35) * l * (0.10 + 0.95 * pow(clamp(op.y, 0.0, 1.0), 3.0));
	c += vec3(0.10, 0.14, 0.20) * (0.3 + 2.0 * bolt);
	c *= 0.82 + 0.25 * vnoise(vec2(atan(op.x, op.z) * 4.0 + inst.r * 9.0, op.y * 2.0));
	ALBEDO = shown(max(c, 0.0));
}
