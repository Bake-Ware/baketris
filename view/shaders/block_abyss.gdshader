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
	VERTEX = COLOR.r > 0.5 ? block_top(VERTEX) : block_join(VERTEX, bn);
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
	vec2 fc = uv - round(uv / 7.3) * 0.0;
	vec3 vd = normalize(VIEW);
	float fres = pow(1.0 - clamp(dot(NORMAL, vd), 0.0, 1.0), 2.0);
	float dome = COLOR.r;
	float swirl = fbm(op.xy * 4.0 + vec2(sin(clock * 0.5 + sd), cos(clock * 0.4 + sd)) * 0.6 + sd);
	vec3 shell = mix(col * 0.34, col * 0.62, vnoise(uv * vec2(18.0, 5.0) + sd)) + vec3(0.0, 0.02, 0.03);
	float bar = smoothstep(0.35, 0.9, vnoise(tq * 11.0));                     // coral crust
	shell = mix(shell, shell * 1.7 + 0.01, bar * 0.4);
	vec3 jelly = mix(col * 0.7, mix(col, vec3(1.0), 0.22), swirl);
	ALBEDO = mix(shell, jelly, dome);
	ROUGHNESS = mix(0.75, 0.08, dome);
	SPECULAR = 0.6;
	float pulse = 0.75 + 0.25 * sin((clock * 1.6 + heat_t) + sd * 3.0) + 0.3 * beat * heat * 0.4;
	EMISSION = col * mix(0.08, 0.46 + 0.16 * heat, dome * (0.4 + 0.6 * swirl)) * pulse + mix(col, vec3(0.6, 1.0, 1.0), 0.5) * fres * mix(0.10, 0.40, dome);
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
