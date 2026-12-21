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
	vec2 p = fp * 2.0;
	float T = TIME * (1.0 + 0.4 * heat);
	// a pumpkin, squared; what is cut in it, and the candle inside
	float rb = abs(fract(p.x * 1.6 + 0.5) - 0.5) * 2.0;
	float sk = ifbm(uv * vec2(9.0, 3.0) + sd);
	vec3 k = col * mix(0.42, 0.92, pow(rb, 0.6)) * (0.78 + 0.35 * sk);
	k *= 0.82 + 0.20 * smoothstep(-1.0, 1.0, p.y);
	float d = 9.0;
	vec2 e = vec2(abs(p.x), p.y);
	if (kind == 0) { d = max(abs(e.x - 0.36) * 1.2 + (e.y - 0.30) * 0.7, -(e.y - 0.12)) - 0.20; d = min(d, max(abs(e.y + 0.30 - 0.18 * e.x * e.x) - 0.10, e.x - 0.60)); d = max(d, -max(abs(abs(p.x) - 0.20) - 0.07, abs(p.y + 0.24) - 0.07)); }
	else if (kind == 1) { d = length((e - vec2(0.36, 0.22)) * vec2(1.0, 0.75)) - 0.20; d = min(d, length((p - vec2(0.0, -0.36)) * vec2(0.9, 0.7)) - 0.22); }
	else if (kind == 2) { d = max(abs(e.y - 0.24 - (e.x - 0.36) * 0.7) - 0.09, abs(e.x - 0.36) - 0.22); d = min(d, max(abs(p.y + 0.32 - 0.10 * sign(sin(p.x * 11.0))) - 0.09, e.x - 0.60)); }
	else if (kind == 3) { d = max(length(e - vec2(0.36, 0.24)) - 0.22, -(length(e - vec2(0.42, 0.34)) - 0.17)); d = min(d, max(max(length(p - vec2(0.0, -0.10)) - 0.56, p.y + 0.22), -(length(p - vec2(0.0, 0.04)) - 0.56))); }
	else if (kind == 4) { d = max(abs(e.x - 0.36), abs(e.y - 0.22)) - 0.16; d = min(d, max(max(abs(p.y + 0.34) - 0.15, e.x - 0.54), -(abs(fract(p.x * 3.0 + 0.5) - 0.5) - 0.12) * 0.3 - 0.0 * e.x)); }
	else if (kind == 5) { float an = atan(e.y - 0.22, e.x - 0.36), r = length(e - vec2(0.36, 0.22)); d = r - 0.14 - 0.08 * cos(an * 5.0); d = min(d, max(abs(p.y + 0.36) - 0.06, e.x - 0.34)); }
	else { d = max(e.x - 0.60, abs(p.y - 0.24 + 0.16 * (1.0 - e.x * 1.6) * step(e.x, 0.6)) - 0.11); d = min(d, max(max(abs(p.y + 0.30) - 0.20 + e.x * 0.25, e.x - 0.5), -(0.05 - abs(p.y + 0.30 - 0.06 * sin(p.x * 26.0))))); }
	float cut = smoothstep(0.03, -0.02, d);
	float fl = 0.80 + 0.20 * sin(T * 11.0 + sd * 3.0) * sin(T * 7.3 + sd);
	vec3 fire = mix(vec3(1.0, 0.85, 0.35), vec3(1.0, 0.45, 0.08), smoothstep(0.3, -0.6, p.y) * 0.7 + 0.2 * sk);
	fire = mix(fire, mix(col, vec3(1.0, 0.95, 0.7), 0.55), 0.35);
	k = mix(k, col * 0.35 + vec3(0.25, 0.10, 0.0), smoothstep(0.10, 0.0, d) * (1.0 - cut) * 0.75);
	k *= 1.0 - 0.45 * smoothstep(0.82, 1.0, edge);
	ALB = k * (1.0 - cut) * 0.75;
	ROUGHNESS = 0.42;
	EMI = k * 0.24 * (1.0 - cut) + fire * cut * fl * (0.95 + 0.30 * heat * beat * 0.4) + col * 0.16 * exp(-max(d, 0.0) * 7.0) * fl * (1.0 - cut);
	EMI *= abs(on.z) > 0.5 ? 1.0 : 0.55;
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -TIME * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(TIME * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALB = mix(ALB, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
