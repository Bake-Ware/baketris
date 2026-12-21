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
	float m = max(abs(op.x * (1.0 - abs(on.x))), max(abs(op.y * (1.0 - abs(on.y))), abs(op.z * (1.0 - abs(on.z)))));
	float ins = smoothstep(0.375, 0.36, m);
	float an = atan(uv.y, uv.x);
	float star = smoothstep(0.02, 0.0, length(uv) - 0.27 * (0.62 + 0.38 * pow(abs(cos(an * 2.5 + 1.5708)), 1.5)));
	float rays = 0.5 + 0.5 * cos(an * 20.0);
	float bulb = exp(-dot(uv, uv) * 9.0);
	float lit = 0.55 + 0.45 * step(0.5, fract((clock * 0.6 + heat_t * 0.8) + inst.a * 3.0)) * min(1.0, 0.35 + heat * 0.3) + 0.25 * beat * heat * 0.4;
	vec3 plastic = col * (0.62 + 0.20 * rays * bulb);
	ALBEDO = mix(vec3(0.80, 0.82, 0.86), mix(plastic, mix(col, vec3(1.0), 0.82), star), ins);
	METALLIC = mix(0.95, 0.0, ins);
	ROUGHNESS = mix(0.10, 0.12, ins);
	EMISSION = ins * (col * (0.12 + 0.55 * bulb) * lit + mix(col, vec3(1.0), 0.7) * star * 0.22 * lit);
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
