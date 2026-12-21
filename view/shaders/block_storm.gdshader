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
	vec2 q = uv - round(uv / 7.3) * 0.0;
	vec3 oq = block_in(op);
	float m = max(abs(oq.x * (1.0 - abs(on.x))), max(abs(oq.y * (1.0 - abs(on.y))), abs(oq.z * (1.0 - abs(on.z)))));
	float glaze = smoothstep(0.31, 0.29, m);
	float n = fbm(tq * 5.0);
	vec3 copper = mix(vec3(0.48, 0.22, 0.11), vec3(0.72, 0.40, 0.22), n);
	copper = mix(copper, vec3(0.16, 0.42, 0.36), smoothstep(0.50, 0.70, fbm(tq * 3.0 + 2.0 * 3.7)) * 0.75);
	float crackle = 1.0 - smoothstep(0.0, 0.02, abs(vnoise(tq * 9.0) - 0.5));
	vec3 porc = col * (0.72 + 0.25 * n) - crackle * 0.03;
	float arc_n = abs(vnoise(tq * 3.0 + vec2(0.0, floor(clock * 14.0) * 1.7)) - 0.5);
	float zap = step(0.93 - 0.09 * heat, hash21(vec2(floor(clock * 9.0), inst.a * 91.0)));
	float arc = (1.0 - smoothstep(0.0, 0.045, arc_n)) * zap;
	ALBEDO = mix(copper, porc, glaze);
	METALLIC = mix(0.85, 0.0, glaze);
	ROUGHNESS = mix(0.38, 0.10, glaze);
	EMISSION = col * glaze * (0.14 + 0.07 * heat + 0.06 * beat * heat * 0.4) + vec3(0.65, 0.82, 1.0) * arc * (0.5 + 0.55 * heat);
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
