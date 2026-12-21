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
	float tile = smoothstep(0.40, 0.39, m);
	float ang = atan(uv.y, uv.x);
	float r = length(uv);
	float s8 = cos(ang * 8.0);
	float st = smoothstep(0.012, 0.0, r - 0.23 * (0.80 + 0.20 * s8));                   // an eight-pointed star
	float st2 = smoothstep(0.012, 0.0, r - 0.105 * (0.82 + 0.18 * cos(ang * 8.0 + 3.1416)));
	float strap = smoothstep(0.020, 0.010, abs(fract((uv.x + uv.y) * 3.0) - 0.5) * 0.33) + smoothstep(0.020, 0.010, abs(fract((uv.x - uv.y) * 3.0) - 0.5) * 0.33);
	float n = fbm(tq * 6.0);
	float craze = 1.0 - smoothstep(0.0, 0.03, abs(vnoise(tq * 12.0) - 0.5));
	vec3 sand = mix(vec3(0.55, 0.38, 0.20), vec3(0.82, 0.62, 0.38), n);
	sand = mix(sand, col * 0.7, 0.30);
	vec3 glz = mix(col * (0.72 + 0.22 * n), vec3(0.96, 0.92, 0.84), st * 0.85);
	glz = mix(glz, col * 0.85, st2);
	glz = mix(glz, col * 0.45, clamp(strap, 0.0, 1.0) * (1.0 - st) * 0.55);
	ALBEDO = mix(sand, glz - craze * 0.05, tile);
	ROUGHNESS = mix(0.95, 0.14, tile);
	SPECULAR = mix(0.2, 0.6, tile);
	EMISSION = glz * tile * (0.07 + 0.05 * heat + 0.05 * beat * heat * 0.4) + vec3(1.0, 0.5, 0.1) * st * tile * heat * 0.07;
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
