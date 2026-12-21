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
	vec3 vd = normalize(VIEW);
	float f1 = 0.5 + 0.5 * dot(normalize(on + vec3(0.001)), normalize(vec3(0.45, 0.75, 0.55)));
	float fres = pow(1.0 - clamp(dot(NORMAL, vd), 0.0, 1.0), 1.8);
	vec2 par = uv - vd.xy * 0.35;
	float shard = abs(fract(par.x * 2.3 + par.y * 1.1 + sd) - 0.5) + abs(fract(par.y * 2.7 - par.x * 1.6 + sd * 2.0) - 0.5);   // facets seen through it
	float star = step(0.985, hash21(floor(par * 26.0 + sd))) * (0.5 + 0.5 * sin(clock * 5.0 + sd * 9.0 + par.x * 40.0));
	vec3 deep = col * col * 0.30;
	ALBEDO = mix(deep, col * 0.95, clamp(f1 * 0.65 + (shard - 0.35) * 0.55, 0.0, 1.0));
	METALLIC = 0.25;
	ROUGHNESS = 0.08;
	SPECULAR = 0.9;
	EMISSION = col * (0.15 + 0.05 * heat + 0.06 * beat * heat * 0.4) * (0.4 + shard) + mix(col, vec3(1.0), 0.6) * (fres * (0.18 + 0.03 * heat) + star * 0.9) + col * smoothstep(0.75, 1.0, edge) * 0.10 * heat;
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
