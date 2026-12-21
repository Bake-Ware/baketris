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
	vec2 p = floor((fp + 0.5) * 8.0);
	vec2 g = abs(p - 3.5);
	float m = max(g.x, g.y), s = 0.34;
	// seven fills, told apart by pattern alone (0 ink, 1 the bare glass)
	if (kind == 0) s = mod(p.y, 2.0) < 1.0 ? 0.0 : 0.62;
	else if (kind == 1) s = m < 1.2 ? 0.66 : 0.30;
	else if (kind == 2) s = min(g.x, g.y) < 1.0 ? 0.0 : 0.64;
	else if (kind == 3) s = mod(p.x + p.y, 4.0) < 2.0 ? 0.02 : 0.62;
	else if (kind == 4) s = mod(p.x - p.y + 16.0, 4.0) < 2.0 ? 0.33 : 0.02;
	else if (kind == 5) s = mod(floor(p.x / 2.0) + floor(p.y / 2.0), 2.0) < 1.0 ? 0.64 : 0.33;
	else s = m < 2.0 && m > 0.9 ? 0.62 : 0.02;
	if (m > 3.0) s = 0.0;
	if (p.x > 6.5 || p.y > 6.5) s = 1.0;                  // the gap between
	float blink = step(0.5, fract(clock * 4.0)) * step(0.9, piece) * armed;
	s = mix(s, 1.0 - s, blink);
	float side = abs(on.z) > 0.5 ? 1.0 : 0.0;
	EMI = vec3(pow(side > 0.5 ? s : 0.1, 2.2));
	
	EMI = mix(EMI, vec3(0.0), turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB + EMI;
}
