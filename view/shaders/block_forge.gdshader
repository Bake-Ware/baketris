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
	float n = fbm(tq * 3.2);
	float n2 = abs(fbm(tq * 2.6 + 1.7 * 3.7 + vec2(clock * 0.05, 0.0)) - 0.5) * 2.0;
	float crack = 1.0 - smoothstep(0.0, 0.11 + 0.03 * heat, n2);
	float rimg = smoothstep(0.70, 1.0, edge) * 0.35;
	vec3 crust = mix(vec3(0.035, 0.028, 0.026), vec3(0.12, 0.095, 0.085), n) + col * 0.10;
	ALBEDO = crust;
	METALLIC = 0.35;
	ROUGHNESS = mix(0.45, 0.8, n);
	float flow = 0.7 + 0.5 * vnoise(tq * 3.0 + vec2(0.0, (clock * 0.6 + heat_t * 0.5)));
	vec3 glow = mix(col, vec3(1.0, 0.85, 0.5), crack * crack * 0.16);
	EMISSION = glow * (crack * (1.0 + 0.30 * heat + 0.25 * beat) + rimg * 0.8) * flow + col * 0.16;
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
