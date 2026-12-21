shader_type spatial;
render_mode cull_back, fog_disabled;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a a seed
varying flat float turn;
varying flat int kind;
varying vec3 op;
varying vec3 on;

void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	kind = bk_kind;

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
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp * 2.0;
	float m = max(abs(p.x), abs(p.y));
	float scr = smoothstep(0.80, 0.77, length(pow(abs(p), vec2(6.0))) );
	vec2 s = p * 0.62;
	float T = TIME * (1.0 + 0.6 * heat);
	float v = 0.0;
	if (kind == 0) v = step(0.5, fract(s.x * 4.0 + T));                              // bars going by
	else if (kind == 1) v = step(0.5, fract(length(s) * 4.0 - T));                    // rings
	else if (kind == 2) v = mod(floor(s.x * 5.0 + 9.0) + floor(s.y * 5.0 + 9.0), 2.0);
	else if (kind == 3) v = step(0.5, fract(atan(s.y, s.x) * 0.955 + T * 0.5));        // a fan
	else if (kind == 4) v = step(0.5, fract((s.x + s.y) * 3.5 + T));
	else if (kind == 5) v = step(abs(s.y - 0.18 * sin(s.x * 9.0 + T * 5.0)), 0.09);     // a trace
	else v = step(0.5, fract(s.y * 4.0 + 0.8 * abs(s.x) - T));
	vec3 k = mix(col * 0.30, mix(col, vec3(1.0), 0.25), v);
	k *= 0.86 + 0.14 * step(0.5, fract(p.y * 9.0));
	k += col * 0.35 * exp(-dot(p - vec2(-0.5, 0.5), p - vec2(-0.5, 0.5)) * 3.0);
	float roll = smoothstep(0.12, 0.0, abs(fract(TIME * 0.4 + inst.a) * 2.6 - 1.3 - p.y));
	k += roll * 0.10;
	vec3 shell = mix(col * 0.85, vec3(0.05), smoothstep(0.80, 1.0, m) * 0.35);
	ALB = mix(shell * 0.7, vec3(0.01), scr);
	ROUGHNESS = mix(0.45, 0.12, scr);
	EMI = mix(shell * 0.28, k * (0.95 + 0.25 * beat * heat * 0.4), scr * step(0.6, abs(on.z)));
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -TIME * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(TIME * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALB = mix(ALB, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB;
	EMISSION = EMI;
}
