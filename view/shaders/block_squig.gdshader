shader_type spatial;
render_mode cull_back, fog_disabled, unshaded;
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
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = fp;
	vec2 wob = vec2(inoise(uv * 4.0 + floor(clock * 6.0) * 3.0), inoise(uv * 4.0 + 9.0 + floor(clock * 6.0) * 2.0)) - 0.5;
	p += wob * 0.025;
	fq += wob * 0.025;                                        // the line boils
	vec3 base = mix(col, vec3(1.0), 0.16);
	vec3 ink = vec3(0.02, 0.015, 0.04);
	vec3 alt = kind == 0 ? vec3(1.0, 0.85, 0.15) : kind == 1 ? vec3(1.0, 0.45, 0.65) : kind == 2 ? vec3(0.05, 0.65, 0.65) : kind == 3 ? vec3(0.45, 0.15, 0.75) : kind == 4 ? vec3(0.35, 0.95, 0.55) : kind == 5 ? vec3(1.0, 0.35, 0.25) : vec3(0.15, 0.35, 0.95);
	vec3 k = base;
	float f = 0.0;
	if (kind == 0) f = step(abs(p.y - 0.10 * sin(p.x * 16.0)), 0.05) + step(abs(p.y - 0.26 - 0.06 * sin(p.x * 16.0 + 1.0)), 0.03) * 0.0;      // a squiggle
	else if (kind == 1) f = step(length(fract(p * 4.0 + 0.5) - 0.5), 0.22);           // dots
	else if (kind == 2) f = step(abs(p.y * 1.0 - (abs(fract(p.x * 2.5) - 0.5) - 0.25) * 0.8), 0.055);   // a zigzag
	else if (kind == 3) f = step(0.5, fract((p.x + p.y) * 4.0));                         // stripes
	else if (kind == 4) f = step(p.y, 0.20) * step(abs(p.x), (0.22 - p.y) * 0.62) * step(-0.24, p.y);                 // a triangle
	else if (kind == 5) f = mod(floor((p.x + 0.5) * 4.0) + floor((p.y + 0.5) * 4.0), 2.0);       // a check
	else f = step(abs(length(p) - 0.20), 0.055);                                         // a ring
	k = mix(k, alt, min(f, 1.0));
	float m = max(abs(fq.x), abs(fq.y));
	k = mix(k, ink, step(0.425, m));
	if (fq.x > 0.375 && m > 0.375 || fq.y < -0.375 && m > 0.375) k = ink;        // thicker below and right
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.5);
	// armed: the piece burns
	float a = armed * step(0.9, piece);
	if (a > 0.0) {
		float f = fbm(uv * 3.0 + vec2(sd, -clock * 3.0));
		vec3 fire = mix(vec3(1.0, 0.16, 0.02), vec3(1.0, 0.62, 0.12), f) * (1.2 + 1.6 * pow(edge, 2.0)) * (0.8 + 0.3 * sin(clock * 14.0));
		EMI = mix(EMI, fire * 0.42, a * (0.45 + 0.45 * f));
		ALB = mix(ALB, vec3(0.25, 0.06, 0.02), a * 0.8);
	}
	EMI += col * piece * 0.10;
	EMI = mix(EMI, inst.rgb * 1.6 + 0.35, turn * 0.8);
	block_end(ALB, EMI, op, on);
	ALBEDO = ALB + EMI;
}
