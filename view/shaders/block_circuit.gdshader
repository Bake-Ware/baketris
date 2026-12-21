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
	float edge = block_edge(op);
	float pin = COLOR.r;
	float body = 1.0 - pin;
	vec2 p = uv;
	bool one = block_first();              // a chip has one name and one dot, however long it is
	float lbl = !one ? 0.0 : step(abs(p.x), 0.22) * (step(abs(p.y - 0.07), 0.022) + step(abs(p.y - 0.0), 0.022) * step(p.x, 0.10) + step(abs(p.y + 0.07), 0.022) * step(p.x, 0.16));
	float dot_ = !one ? 0.0 : smoothstep(0.045, 0.035, length(p - vec2(-0.24, 0.24)));
	float frame_ = smoothstep(0.02, 0.012, abs(0.5 - block_rim(op, on) - 0.165));
	float run = smoothstep(0.80, 1.0, fract(atan(p.y, p.x) / 6.2832 + (clock * 0.35 + heat_t * 0.35) + inst.a));
	ALBEDO = mix(col * (0.55 + 0.10 * vnoise(uv * 60.0)), vec3(0.75, 0.76, 0.74), pin);
	ALBEDO = mix(ALBEDO, vec3(0.92), lbl * body * 0.75);
	METALLIC = pin * 0.9;
	ROUGHNESS = mix(0.42, 0.25, pin);
	EMISSION = body * (mix(col, vec3(1.0), 0.35) * (frame_ * (0.25 + (0.7 + 0.5 * heat) * run) + dot_ * (0.6 + 0.6 * step(0.5, fract((clock + heat_t) + inst.a)))) + col * (0.10 + 0.05 * heat + 0.08 * beat * heat * 0.4));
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
