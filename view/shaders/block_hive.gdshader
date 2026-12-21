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
	float edge = block_edge(op);
	float r = length(uv);
	float dep = clamp((0.485 - max(abs(op.x), max(abs(op.y), abs(op.z)))) * 9.0, 0.0, 1.0);
	float honey = 1.0 - smoothstep(0.285, 0.315, r + dep * 0.0);
	float n = fbm(uv * 6.0 + sd);
	float comb = 0.5 + 0.5 * sin(uv.x * 60.0) * sin(uv.y * 60.0);
	vec3 wax = mix(vec3(0.40, 0.21, 0.03), vec3(0.66, 0.40, 0.09), n) * (0.9 + 0.1 * comb);
	wax = mix(wax, col * 0.60, 0.45);
	float swirl = fbm(uv * 3.0 + vec2(sd, TIME * 0.12 * (1.0 + heat)));
	vec3 hon = mix(col * 0.60, mix(col, vec3(1.0, 0.9, 0.6), 0.10), swirl);
	ALBEDO = mix(wax, hon, honey);
	ROUGHNESS = mix(0.62, 0.05, honey);
	SPECULAR = mix(0.3, 0.8, honey);
	EMISSION = hon * honey * (0.22 + 0.10 * heat + 0.10 * beat * heat * 0.4);
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -TIME * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(TIME * 14.0));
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
