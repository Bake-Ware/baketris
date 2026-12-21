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
	vec2 p = floor((fp + 0.5) * 7.0);                   // a sprite of 7 by 7
	float frame_ = step(p.x, 0.5) + step(5.5, p.y);      // lit: left and top
	float dark = step(5.5, p.x) + step(p.y, 0.5);
	vec2 g = p - 3.0;
	float ax = abs(g.x), ay = abs(g.y), m = 0.0;
	if (kind == 0) m = step(ax, 0.5) * step(ay, 1.5);
	else if (kind == 1) m = step(ax, 1.5) * step(ay, 1.5) - step(ax, 0.5) * step(ay, 0.5);
	else if (kind == 2) m = step(ax + ay, 1.5);
	else if (kind == 3) m = step(abs(ax - ay), 0.5) * step(ax, 1.5);
	else if (kind == 4) m = step(abs(g.x - g.y), 0.5) * step(ax, 1.5);
	else if (kind == 5) m = step(ay, 0.5) * step(ax, 1.5);
	else m = step(ax, 1.5) * step(ay, 1.5) * mod(p.x + p.y + 1.0, 2.0);
	vec3 base = col * 0.80;
	vec3 hi = mix(col, vec3(1.0), 0.55);
	vec3 lo = col * 0.24;
	vec3 k = base;
	k = mix(k, hi, m);
	k = mix(k, hi, min(frame_, 1.0));
	k = mix(k, lo, min(dark, 1.0));
	if (p.x < 0.5 && p.y > 5.5) k = vec3(1.0);            // the glint
	float run = step(0.5, fract((p.x + p.y) * 0.1 - (clock * 0.5 + heat_t) + inst.a));
	k += hi * 0.10 * heat * run * step(0.5, heat);
	float side = abs(on.z) > 0.5 ? 1.0 : on.y > 0.5 ? 0.75 : 0.35;
	EMI = k * side;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALB = mix(ALB, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB + EMI;
}
