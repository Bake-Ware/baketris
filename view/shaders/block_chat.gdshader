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
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp * 2.0;
	// a bubble, with its tail at one corner
	vec2 d = abs(fq) * 2.0 - vec2(0.80 - 0.34);
	float b = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 0.42;
	float side = kind % 2 == 0 ? 1.0 : -1.0;
	vec2 t = p - vec2(side * 0.66, -0.74);
	float tail = max(max(-t.x * side - 0.16, t.y * 1.0 - 0.28), t.x * side * 0.75 - t.y * 0.0 - 0.18 + abs(t.y) * 0.2);
	tail = max(tail, -(p.y + 0.96));
	if (bk_has(bk.y, 2) || bk_has(bk.y, side > 0.0 ? 8 : 4)) tail = 9.0;        // (one, at a corner of the whole bubble)
	bool one = block_first();
	float in_ = smoothstep(0.03, -0.03, min(b, tail));
	vec3 base = mix(col, vec3(1.0), 0.08 + 0.18 * smoothstep(-0.8, 0.9, fq.y * 2.0));
	vec3 k = base;
	float T = clock + heat_t * 0.5;
	float ink = 0.0;
	vec3 ic = vec3(1.0);
	if (kind == 0) { for (int i = 0; i < 3; i++) { float y = 0.12 * max(0.0, sin(T * 5.0 - float(i) * 0.9 + sd)); ink = max(ink, smoothstep(0.15, 0.12, length(p - vec2((float(i) - 1.0) * 0.40, y)))); } }          // typing
	else if (kind == 1) { float an = atan(p.y - 0.02, p.x), r = length(p - vec2(0.0, 0.02)); ink = max(smoothstep(0.10, 0.07, length(abs(p - vec2(0.0, 0.18)) - vec2(0.24, 0.0))), smoothstep(0.07, 0.04, abs(r - 0.42)) * step(p.y, -0.10)); }        // :)
	else if (kind == 2) { ink = max(smoothstep(0.13, 0.10, abs(p.x)) * step(abs(p.y - 0.18), 0.34), smoothstep(0.15, 0.12, length(p - vec2(0.0, -0.40)))); }              // !
	else if (kind == 3) { ink = step(abs(p.x + 0.05 * step(p.y, -0.1) + 0.12 * step(p.y, -0.1)), 0.52 - 0.18 * step(p.y, -0.1)) * max(smoothstep(0.09, 0.06, abs(p.y - 0.28)), max(smoothstep(0.09, 0.06, abs(p.y)), smoothstep(0.09, 0.06, abs(p.y + 0.28)))); }   // what was said
	else if (kind == 4) { vec2 h = vec2(abs(p.x), p.y); float hb = 1.0 + 0.08 * max(0.0, sin(T * 6.0 + sd)); h /= hb; ink = smoothstep(0.03, 0.0, min(length(h - vec2(0.23, 0.16)) - 0.27, max(h.x * 0.80 - h.y * 0.62 - 0.38, h.y - 0.15))); }            // a heart
	else if (kind == 5) { float l = min(max(abs((p.x + 0.16) * 0.707 + (p.y + 0.06) * 0.707 + 0.12) - 0.08, abs((p.x + 0.16) * 0.707 - (p.y + 0.06) * 0.707) - 0.26), max(abs((p.x - 0.10) * 0.707 - (p.y - 0.04) * 0.707) - 0.08, abs((p.x - 0.10) * 0.707 + (p.y - 0.04) * 0.707) - 0.46)); ink = smoothstep(0.03, 0.0, l); }     // seen
	else { vec2 q = p - vec2(0.0, 0.14); float r = length(q), an = atan(q.x, q.y); ink = max(smoothstep(0.09, 0.06, abs(r - 0.26)) * step(-0.8, an - 0.0) * step(-2.6, -abs(an - 0.6)) * step(abs(an - 0.5), 2.0), max(smoothstep(0.09, 0.07, abs(p.x)) * step(abs(p.y + 0.20), 0.12), smoothstep(0.13, 0.10, length(p - vec2(0.0, -0.52))))); }       // ?
	k = mix(k, ic, ink * (one ? 0.95 : 0.0));                  // (and one thing said in it)
	k = mix(k, k * 0.86, smoothstep(-0.10, 0.0, min(b, tail)) * 0.6);
	k += 0.14 * smoothstep(0.06, 0.0, abs(b + 0.10)) * step(0.1, fq.y);
	vec3 gap = mix(col * 0.30, vec3(0.55, 0.58, 0.70), 0.25) ;
	k = mix(gap, k, in_);
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.72) * (1.0 + 0.08 * heat * beat * 0.5);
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
