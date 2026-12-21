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
	vec3 vdir = normalize(VIEW);
	float fres = pow(1.0 - clamp(dot(NORMAL, vdir), 0.0, 1.0), 2.2);
	vec3 rv = reflect(-vdir, NORMAL);
	vec2 puv = uv - rv.xy * 0.22;                           // a layer inside the ice
	float veins = 1.0 - smoothstep(0.0, 0.07, abs(fbm(puv * 3.4 + sd) - 0.5));
	float bubbles = smoothstep(0.80, 0.86, vnoise(puv * 15.0 + sd));
	float depth = smoothstep(0.0, 0.8, length(uv - round(uv)) * 1.3);
	vec3 deep = col * 0.22;
	vec3 body = mix(deep, col * 0.75, depth);
	body = mix(body, mix(col, vec3(1.0), 0.75), veins * 0.55 + bubbles * 0.35);
	ALBEDO = mix(body, vec3(0.93, 0.98, 1.0), fres * 0.45);
	METALLIC = 0.0;
	SPECULAR = 0.9;
	ROUGHNESS = 0.06 + 0.10 * fbm(tq * 8.0);
	EMISSION = col * col * (0.22 + 0.12 * heat + 0.12 * beat * heat * 0.4) * (0.4 + depth) + mix(col, vec3(1.0), 0.35) * fres * (0.16 + 0.10 * heat);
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
