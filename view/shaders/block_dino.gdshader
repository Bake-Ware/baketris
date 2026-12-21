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
	vec2 tq = face_uv(op + bk_org, on);
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp * 2.0;
	float m = ifbm(tq * 3.0);
	float gr = ihash(floor(uv * 46.0) + sd);
	vec3 stone = mix(col * 0.80, vec3(0.50, 0.40, 0.28), 0.18) * (0.62 + 0.55 * m) * (0.92 + 0.14 * gr);
	float strat = smoothstep(0.35, 0.65, fract(uv.y * 2.2 + m * 0.7 + sd));
	stone *= 0.90 + 0.14 * strat;
	// what is in the stone
	float d = 9.0;
	float r = length(p), an = atan(p.y, p.x);
	if (kind == 0) {                                              // a backbone
		float y = p.y - 0.15 * sin(p.x * 2.5);
		float s = abs(fract(p.x * 4.0) - 0.5);
		d = min(abs(y) - 0.10, max(s - 0.14, abs(y) - 0.46 + 0.25 * p.x * p.x));
		d = max(d, abs(p.x) - 0.8);
	} else if (kind == 1) {                                        // a coiled shell
		float turns = r / 0.21 - (an + 3.1416) / 6.2832;
		d = abs(fract(turns) - 0.5) * 0.21 - 0.035;
		d = min(d, max(abs(fract(an * 5.0 + r * 3.0) - 0.5) - 0.10, 0.0) * 0.2);
		d = max(d, r - 0.74);
	} else if (kind == 2) {                                        // a foot has been here
		d = length((p - vec2(0.0, -0.22)) * vec2(1.0, 1.15)) - 0.28;
		for (int i = -1; i <= 1; i++) { vec2 q = p - vec2(float(i) * 0.36, 0.36 - 0.10 * abs(float(i))); d = min(d, length(q * vec2(1.6, 0.75)) - 0.20); }
	} else if (kind == 3) {                                        // a fern
		float sp = abs(p.x - 0.06 * sin(p.y * 3.0));
		d = sp - 0.035;
		float lf = abs(fract(p.y * 4.0 - sp * 1.8) - 0.5) - 0.24;
		d = min(d, max(lf * 0.25, sp - 0.50 * (0.85 - p.y * 0.7)));
		d = max(d, abs(p.y) - 0.80);
	} else if (kind == 4) {                                        // a tooth
		d = max(abs(p.x - 0.18 * p.y * p.y) - 0.30 * (p.y * 0.5 + 0.55), abs(p.y) - 0.70);
	} else if (kind == 5) {                                        // a small thing with many ribs
		float tl = length(p * vec2(1.35, 0.95)) - 0.62;
		d = max(tl, abs(fract(p.y * 5.0) - 0.5) - 0.34);
		d = min(d, max(abs(p.x) - 0.10, tl));
	} else {                                                       // bones crossed
		vec2 a_ = vec2(p.x + p.y, p.x - p.y) * 0.7071;
		d = min(max(abs(a_.x) - 0.09, abs(a_.y) - 0.62), max(abs(a_.y) - 0.09, abs(a_.x) - 0.62));
		for (int i = 0; i < 4; i++) { float s1 = i < 2 ? 1.0 : -1.0, s2 = i % 2 == 0 ? 0.11 : -0.11; d = min(d, min(length(a_ - vec2(s2, 0.64 * s1)), length(a_ - vec2(0.64 * s1, s2))) - 0.13); }
	}
	float bone = smoothstep(0.03, -0.02, d);
	float lip = smoothstep(0.09, 0.0, abs(d));
	vec2 gd = vec2(dFdx(d), -dFdy(d));
	vec3 k = mix(stone, mix(vec3(0.94, 0.88, 0.70), col, 0.25) * (0.80 + 0.3 * m), bone);
	k *= 1.0 - 0.45 * smoothstep(0.10, 0.0, d) * (1.0 - bone);
	k *= 1.0 + clamp(dot(gd, vec2(-5.0, 5.0)), -0.35, 0.35) * lip;
	float chip = smoothstep(0.86, 1.0, edge + (m - 0.5) * 0.25);
	k = mix(k, stone * 0.35, chip * 0.6);
	ALB = k * 0.82;
	ROUGHNESS = 0.85;
	EMI = k * 0.17 + col * 0.07 * heat * beat * 0.5;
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
