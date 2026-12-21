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
	float n = fbm(tq * 5.0);
	vec2 fq = abs(face_xy(block_in(op), on)), fp = face_xy(op, on);
	float inner = smoothstep(0.345, 0.335, max(fq.x, fq.y));
	vec3 stone = mix(vec3(0.22, 0.20, 0.16), vec3(0.46, 0.42, 0.34), n);
	float moss = smoothstep(0.52, 0.66, fbm(tq * 3.0 + 2.0 * 3.7) + on.y * 0.10);
	stone = mix(stone, vec3(0.10, 0.17, 0.05), moss * 0.7);
	vec3 rim_ = mix(stone, col * 0.75 * (0.6 + 0.6 * n), 0.62);
	vec3 paint = col * (0.60 + 0.65 * n);
	// a groove cut along the middle of the whole of it, and a jewel where each stone was
	float sp = abs(on.z) > 0.5 ? block_spine(fp) : length(fp);
	float gl = max(smoothstep(0.028, 0.018, abs(sp - 0.125)), smoothstep(0.065, 0.055, length(fp)));
	ALBEDO = mix(rim_, paint, inner);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	EMISSION = col * inner * 0.14 + mix(col, vec3(1.0, 0.9, 0.6), 0.25) * gl * (0.45 + 0.35 * heat + 0.35 * beat * heat * 0.4);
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
