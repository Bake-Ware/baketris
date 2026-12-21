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
float lum_(vec3 c) { return dot(c, vec3(0.3, 0.6, 0.1)); }
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	kind = bk_kind;

	// moved by hand between one frame and the next
	float st = floor(clock * 8.0) + floor(inst.a * 57.0);
	vec3 h = vec3(inoise(op.xy * 3.0 + st * 1.7 + inst.a * 40.0), inoise(op.yz * 3.0 + st * 2.3 + 9.0), inoise(op.zx * 3.0 + st * 1.1 + 4.0)) - 0.5;
	VERTEX += h * (0.045 + 0.02 * heat);
	float a_ = (ihash(vec2(st, inst.a * 91.0)) - 0.5) * 0.05;
	VERTEX.xy = mat2(vec2(cos(a_), sin(a_)), vec2(-sin(a_), cos(a_))) * VERTEX.xy;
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
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	float st = floor(clock * 8.0) + floor(sd * 3.0);
	vec2 u = tq * 1.0;
	// thumbs have been here: whorls pressed in, and smears
	vec2 tc = fp - vec2(sin(sd * 3.1), cos(sd * 4.7)) * 0.16;
	float r = length(tc * vec2(1.0, 0.78) + (inoise(u * 5.0) - 0.5) * 0.05);
	float wh = sin(r * 95.0 + inoise(u * 7.0) * 5.0) * smoothstep(0.34, 0.12, r);
	float dent = smoothstep(0.30, 0.0, r);
	float lump = ifbm(u * 3.0 + floor(st * 0.5) * 3.0);
	vec3 nn = normalize(NORMAL);
	vec2 gr = vec2(dFdx(wh * 0.010 + lump * 0.12 - dent * 0.05), -dFdy(wh * 0.010 + lump * 0.12 - dent * 0.05)) * 26.0;
	NORMAL = normalize(nn + vec3(-gr.x, -gr.y, 0.0));
	vec3 k = col * (0.80 + 0.34 * lump) * (0.96 + 0.06 * wh);
	k = mix(k, k * vec3(0.55, 0.50, 0.62), smoothstep(0.80, 1.0, edge) * 0.35);
	k = mix(k, vec3(lum_(k)) * 1.05, 0.10);
	ALB = k * 0.95;
	ROUGHNESS = 0.62 - 0.15 * lump;
	SPECULAR = 0.32;
	EMI = k * (0.10 + 0.06 * heat * beat * 0.5);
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
	ALBEDO = ALB;
	EMISSION = EMI;
}
