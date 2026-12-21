shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying flat int kind;
varying vec3 op;
varying vec3 on;
float sg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}
float arcd(vec2 p, vec2 c, float r) { return abs(length(p - c) - r); }
// the wires of a figure
float digit(vec2 p, int k) {
	p *= 1.0;
	float d = 9.0;
	if (k == 1) { d = min(sg(p, vec2(0.02, 0.30), vec2(0.02, -0.30)), sg(p, vec2(0.02, 0.30), vec2(-0.10, 0.18))); }
	else if (k == 2) {
		d = p.y > 0.10 || p.x > 0.0 && p.y > 0.02 ? arcd(p, vec2(0.0, 0.14), 0.16) : 9.0;
		d = min(d, sg(p, vec2(0.14, 0.06), vec2(-0.16, -0.30)));
		d = min(d, sg(p, vec2(-0.16, -0.30), vec2(0.17, -0.30)));
	} else if (k == 3) {
		d = p.x > -0.04 || p.y > 0.16 ? arcd(p, vec2(0.0, 0.15), 0.15) : 9.0;
		d = min(d, p.x > -0.04 || p.y < -0.18 ? arcd(p, vec2(0.0, -0.15), 0.16) : 9.0);
	} else if (k == 4) {
		d = min(sg(p, vec2(0.08, 0.30), vec2(-0.18, -0.10)), min(sg(p, vec2(-0.18, -0.10), vec2(0.18, -0.10)), sg(p, vec2(0.08, 0.30), vec2(0.08, -0.31))));
	} else if (k == 5) {
		d = min(sg(p, vec2(0.15, 0.30), vec2(-0.12, 0.30)), sg(p, vec2(-0.12, 0.30), vec2(-0.14, 0.04)));
		d = min(d, p.x > -0.10 || p.y < -0.20 ? arcd(p, vec2(-0.01, -0.12), 0.18) : 9.0);
	} else if (k == 6) {
		d = arcd(p, vec2(0.0, -0.13), 0.17);
		d = min(d, sg(p, vec2(-0.16, -0.08), vec2(0.06, 0.31)));
	} else { d = min(sg(p, vec2(-0.16, 0.30), vec2(0.16, 0.30)), sg(p, vec2(0.16, 0.30), vec2(-0.05, -0.31))); }
	return d;
}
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
	vec3 vd = normalize(VIEW);
	vec3 n = normalize(NORMAL);
	vec2 par = vd.xy * 0.16;
	vec2 p = fp * 1.0 + vec2(par.x, par.y);
	// the cathodes, one behind another: the lit one in front
	float lit = digit(p, kind + 1 - (kind == 6 ? 0 : 0));
	vec2 p2 = fp + vd.xy * 0.34;
	float dim = digit(p2, (kind + 4) % 7 + 1);
	float flick = 0.93 + 0.07 * sin(clock * 37.0 + sd * 9.0) * sin(clock * 23.0 + sd);
	float d = lit;
	float core = smoothstep(0.034, 0.016, d);
	float glow_ = exp(-max(d, 0.0) * 17.0);
	float wide = exp(-max(d, 0.0) * 5.0);
	vec3 gas = mix(vec3(1.0, 0.34, 0.06), col, 0.62);
	vec2 hx = fp * 13.0;
	hx.x += 0.5 * mod(floor(hx.y), 2.0);
	vec2 hf = abs(fract(hx) - 0.5);
	float mesh_ = smoothstep(0.40, 0.48, max(hf.x, hf.y));
	float face = step(0.8, max(abs(on.x), max(abs(on.y), abs(on.z))));
	vec3 k = gas * glow_ * 0.55 + gas * wide * 0.30 + mix(gas, vec3(1.0, 0.86, 0.62), 0.55) * core * 1.5;
	k *= 1.0 - mesh_ * 0.28;
	k += vec3(0.10, 0.06, 0.04) * smoothstep(0.03, 0.015, dim) * (1.0 - core) * 0.6;
	float fr = pow(1.0 - clamp(dot(n, vd), 0.0, 1.0), 2.5);
	ALB = vec3(0.012, 0.010, 0.012) + gas * 0.015;
	METALLIC = 0.2;
	ROUGHNESS = 0.12;
	SPECULAR = 0.8;
	EMI = k * face * flick * (0.95 + 0.22 * heat * 0.5 + 0.35 * beat * heat * 0.33);
	EMI += col * 0.40 * smoothstep(0.80, 1.0, edge) + vec3(0.25, 0.30, 0.36) * fr * 0.25;
	EMI += vec3(0.9, 0.95, 1.0) * smoothstep(0.05, 0.0, abs(fp.x + 0.36 - fp.y * 0.05)) * step(abs(fp.y), 0.34) * 0.10 * face;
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
	ALBEDO = ALB;
	EMISSION = EMI;
}
