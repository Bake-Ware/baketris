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

	float t_ = (clock * 1.2 + heat_t * 0.6) + inst.a * 40.0;
	VERTEX *= 1.0 + 0.020 * vec3(sin(t_), sin(t_ + 2.1), sin(t_ + 4.2));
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
	float T = clock * 0.8 + heat_t * 0.5 + block_own(sd);
	float an = atan(p.y, p.x), r = length(p);
	vec2 aq = abs(fq) * 2.0;
	float R = 0.90 + 0.10 * (inoise((fp + bk_org.xy) * 2.6 + vec2(0.0, clock * 0.5)) - 0.5);
	float sq = pow(pow(aq.x, 4.0) + pow(aq.y, 4.0), 0.25);
	float d = sq - R;
	float in_ = smoothstep(0.03, -0.03, d);
	vec3 pale = vec3(0.86, 0.90, 0.82);
	// the body: grains streaming round in it
	float st = inoise(vec2(an * 2.5 + T * 0.6, r * 5.0)) * 0.5 + inoise(uv * 13.0 + vec2(T * 0.3, 0.0)) * 0.5;
	vec3 body = mix(col * 0.85, mix(col, vec3(1.0), 0.55), smoothstep(0.75, 0.10, min(r, sq)) * 0.7 + st * 0.25);
	// the nucleus: one, or as many as it is of
	vec2 nc = vec2(sin(T * 0.4 + sd), cos(T * 0.33 + sd * 2.0)) * 0.22;
	float nu = length(p - nc) - 0.27;
	if (kind == 1 || kind == 5) nu = min(length(p - nc - vec2(0.2, 0.0)), length(p - nc + vec2(0.2, 0.0))) - 0.18;
	if (kind == 3 || kind == 6) nu = length((p - nc) * vec2(0.65, 1.3)) - 0.22;
	body = mix(body, col * 0.38, smoothstep(0.03, -0.05, nu));
	body = mix(body, col * 0.14, smoothstep(0.02, -0.02, length(p - nc * 1.1 + 0.04) - 0.085));
	for (int i = 0; i < 4; i++) {                             // bubbles in it
		float fi = float(i);
		vec2 o = vec2(sin(T * 0.5 + fi * 2.1 + sd * 3.0), cos(T * 0.43 + fi * 1.7 + sd)) * 0.56;
		float b = abs(length(p - o) - 0.07 - 0.03 * sin(fi * 3.0)) ;
		body = mix(body, mix(col, vec3(1.0), 0.75), smoothstep(0.035, 0.01, b) * 0.8);
	}
	body = mix(body, col * 0.30, smoothstep(-0.10, -0.015, d) * 0.85);             // its skin
	body += vec3(0.35) * smoothstep(0.02, 0.0, abs(d + 0.13)) * 0.45;
	vec3 gap = mix(pale * 0.55, col * 0.55, 0.45);
	vec3 k = mix(gap, body, in_);
	k *= abs(on.z) > 0.5 ? 1.0 : 0.60;
	EMI = k * (0.95 + 0.14 * heat * beat * 0.5);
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
