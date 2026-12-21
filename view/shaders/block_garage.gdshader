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
	float grime = fbm(tq * 4.0);
	float scr = smoothstep(0.72, 0.80, vnoise(vec2(uv.x * 3.0 + uv.y * 9.0, uv.y * 46.0 - uv.x * 30.0) + sd));
	float chip = smoothstep(0.80, 0.97, edge + (fbm(tq * 7.0) - 0.5) * 0.55);
	float bare = clamp(chip + scr * 0.55, 0.0, 1.0);
	vec3 paint = col * mix(0.45, 1.05, smoothstep(0.25, 0.65, grime));
	vec3 steel = vec3(0.42, 0.41, 0.40) * (0.75 + 0.5 * vnoise(uv * vec2(60.0, 4.0)));
	vec3 rust = vec3(0.23, 0.10, 0.04);
	steel = mix(steel, rust, smoothstep(0.5, 0.7, fbm(tq * 5.0 + 9.0)) * 0.8);
	ALBEDO = mix(paint, steel, bare);
	METALLIC = mix(0.15, 0.85, bare);
	ROUGHNESS = mix(0.42 + 0.3 * (1.0 - grime), 0.38, bare);
	EMISSION = col * heat * 0.03 * (0.6 + beat);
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
