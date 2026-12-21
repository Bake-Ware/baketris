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
	VERTEX = block_join(VERTEX, bn);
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
	vec3 oq = block_in(op);
	float m = max(abs(oq.x * (1.0 - abs(on.x))), max(abs(oq.y * (1.0 - abs(on.y))), abs(oq.z * (1.0 - abs(on.z)))));
	float panel = smoothstep(0.385, 0.375, m);
	float line = smoothstep(0.012, 0.006, abs(m - 0.40));
	vec2 p = tq * 2.6;
	vec2 c1 = fract(p) - 0.5, c2 = fract(p + 0.5) - 0.5;                  // overlapping waves, in gold
	float d = min(length(vec2(c1.x, c1.y + 0.5)), length(vec2(c2.x, c2.y + 0.5)));
	float wave = smoothstep(0.018, 0.004, abs(fract(d * 5.0) - 0.5) * 0.2) * step(d, 0.5);
	float petal = smoothstep(0.03, 0.0, length(uv) - 0.17 * (0.7 + 0.3 * cos(atan(uv.y, uv.x) * 5.0)));
	float gold = max(line, max(petal, wave * 0.35 * (1.0 - petal)) * panel);
	vec3 lacq = mix(vec3(0.020, 0.014, 0.014), col * 0.80, panel);
	float speck = step(0.996, hash21(floor(tq * 60.0))) * panel;
	ALBEDO = mix(lacq, vec3(0.95, 0.72, 0.28), clamp(gold + speck * 0.7, 0.0, 1.0));
	METALLIC = gold * 0.8;
	ROUGHNESS = mix(0.10, 0.28, gold);
	SPECULAR = 0.7;
	EMISSION = col * panel * (0.20 + 0.06 * heat) + vec3(1.0, 0.70, 0.25) * gold * (0.06 + 0.20 * heat + 0.15 * beat * heat * 0.4);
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
