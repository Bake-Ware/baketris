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
	float ring = length(vec2(op.y, op.z) * vec2(1.0, 1.0) + (vnoise(vec2(op.x * 2.0, sd)) - 0.5) * 0.2);
	float grain = fract((op.y + sd) * 7.0 + fbm(vec2(op.x * 1.6 + sd, op.y * 9.0 + op.z * 9.0)) * 2.2);
	grain = smoothstep(0.0, 0.5, grain) * smoothstep(1.0, 0.6, grain);
	vec3 wood = mix(vec3(0.66, 0.44, 0.24), vec3(0.86, 0.66, 0.42), grain);
	float worn = smoothstep(0.84, 1.02, edge + (fbm(tq * 5.0) - 0.5) * 0.18);
	float d = length(uv - round(uv));
	float inlay = !block_first() ? 0.0 : smoothstep(0.235, 0.22, d) - smoothstep(0.165, 0.15, d);
	vec3 paint = col * (0.88 + 0.12 * grain);
	ALBEDO = mix(paint, wood, clamp(worn + inlay * 0.85, 0.0, 1.0));
	ROUGHNESS = 0.55;
	SPECULAR = 0.45;
	EMISSION = col * heat * (0.03 + 0.06 * beat);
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
