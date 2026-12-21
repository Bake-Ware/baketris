shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying flat int kind;
varying vec3 op;
varying vec3 on;

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	kind = bk_kind;

	turn = morph_glow(MODEL_MATRIX[3].xyz);
	VERTEX = block_die(morph_shape(block_weld(VERTEX, op), MODEL_MATRIX[3].xyz), bn, CUSTOM0, inst.a, MODEL_MATRIX[3].xyz);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));

}
void fragment() {
	vec3 col = inst.rgb;
	float sd = inst.a * 57.0;
	vec2 uv = face_uv(op, on);
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp + 0.5;
	vec2 s = floor(p * 30.0) / 30.0;
	vec2 c_ = p - 0.5;
	float r = length(c_), an = atan(c_.y, c_.x);
	float v = 1.0, d = 0.0;
	// seven ways of engraving a square
	if (kind == 0) v = 0.50 + 0.5 * step(0.5, fract(p.y * 10.0));
	else if (kind == 1) v = 0.28 + 0.60 * step(0.40, abs(fract(r * 9.0) - 0.5) * 2.0);
	else if (kind == 2) v = 0.90 - 0.65 * smoothstep(0.30, 0.22, length(fract(p * 5.0) - 0.5));
	else if (kind == 3) v = 0.12 + 0.70 * step(0.62, fract((p.x + p.y) * 5.0));
	else if (kind == 4) v = 0.10 + 0.55 * step(0.80, max(fract(p.x * 5.0), fract(p.y * 5.0)));
	else if (kind == 5) v = 0.80 - 0.60 * step(0.5, fract(an * 2.546)) ;
	else v = 0.06 + 0.80 * smoothstep(0.12, 0.10, abs(abs(c_.x) + abs(c_.y) - 0.26));
	float m = max(abs(c_.x), abs(c_.y));
	if (m > 0.405) v = 0.98;
	if (m > 0.445) v = 0.02;
	float b = armed * step(0.9, piece) * step(0.5, fract(clock * 3.0));
	v = mix(v, 1.0 - v, b);
	EMI = vec3(pow(v, 2.2)) * (abs(on.z) > 0.5 ? 1.0 : 0.25);
	
	EMI = mix(EMI, vec3(0.0), turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB + EMI;
}
