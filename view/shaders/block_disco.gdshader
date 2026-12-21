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
	vec3 rv = reflect(-normalize(VIEW), NORMAL);
	float spin = clock * 0.5 + heat_t * 0.5;
	float g1 = pow(max(0.0, sin(rv.x * 11.0 + spin * 2.0) * sin(rv.y * 13.0 - spin * 1.6)), 6.0);
	float cell = hash21(floor((uv + 0.5) * 4.0) + sd);
	float on_ = step(0.72 - 0.14 * heat, fract(cell + floor((clock * 2.0 + heat_t * 2.0)) * 0.37));
	ALBEDO = mix(col * 0.75, col, cell);
	ALBEDO *= 1.0 - 0.75 * smoothstep(0.86, 0.97, edge);
	METALLIC = 0.55;
	ROUGHNESS = 0.08;
	EMISSION = (1.0 - 0.85 * smoothstep(0.86, 0.97, edge)) * col * (0.16 + 0.30 * cell + on_ * (0.30 + 0.22 * heat) + 0.12 * beat * heat * 0.4) + mix(col, vec3(1.0), 0.75) * g1 * (0.7 + 0.3 * heat);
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
