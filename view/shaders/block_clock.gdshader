shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying vec3 op;
varying vec3 on;
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	if (COLOR.r > 0.5) {                                // one wheel a case, and it goes: a tooth a tick
		float tick = (clock * 1.0 + heat_t * 0.7) + inst.a * 7.0;
		float a = (floor(tick) + smoothstep(0.0, 0.18, fract(tick))) * 0.3927 * (bk_kind % 2 == 0 ? 1.0 : -1.0);
		if (abs(VERTEX.z) > 0.42) {
			mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
			VERTEX.xy = m * VERTEX.xy * 1.30;
			bn.xy = m * bn.xy;
		}
		VERTEX = block_first() ? block_top(VERTEX) : vec3(0.0);
	} else VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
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
	float edge = block_edge(op);
	float brass = COLOR.r;
	float sc = vnoise(uv * vec2(70.0, 6.0) + sd);
	vec3 br = mix(vec3(0.62, 0.42, 0.13), vec3(0.86, 0.66, 0.28), sc);
	float tarn = smoothstep(0.45, 0.75, fbm(tq * 4.0));
	br = mix(br, vec3(0.16, 0.20, 0.13), tarn * 0.35);
	float rimm = max(brass, smoothstep(0.72, 0.76, edge));
	float guil = 0.5 + 0.5 * sin(atan(uv.y, uv.x) * 24.0 + length(uv) * 60.0);           // engine turning under the enamel
	vec3 en = col * (0.62 + 0.30 * guil);
	ALBEDO = mix(en, br, rimm);
	METALLIC = mix(0.15, 0.9, rimm);
	ROUGHNESS = mix(0.18, 0.32 + 0.2 * tarn, rimm);
	EMISSION = en * (0.10 + 0.07 * heat) * (1.0 - rimm) + vec3(1.0, 0.25, 0.04) * rimm * heat * heat * 0.035 * (0.6 + beat);
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMISSION = mix(EMISSION, fire * 0.42, a * (0.45 + 0.45 * f));
		ALBEDO = mix(ALBEDO, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMISSION += col * piece * 0.10;
	EMISSION = mix(EMISSION, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = ALBEDO, emi = EMISSION;
	block_end(alb, emi, op, on);
	ALBEDO = alb;
	EMISSION = emi;
}
