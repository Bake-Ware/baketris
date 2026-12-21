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

	float ht = COLOR.r;
	VERTEX += bn * ht * (0.085 + 0.012 * heat);
	VERTEX.x += sin((clock * 2.0 + heat_t) + inst.a * 40.0 + VERTEX.y * 3.0) * 0.022 * ht;
	VERTEX.y += (cos(clock * 1.7 + inst.a * 20.0) * 0.014 - 0.02) * ht * ht;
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
	float h = COLOR.r;                                       // how far up the fur this skin is
	vec3 a3 = abs(on);
	vec2 u = face_uv(op + bk_org, on);
	vec2 comb = vec2(inoise(u * 2.0), inoise(u * 2.0 + 30.0)) - 0.5;
	u += comb * h * 0.35 + vec2(0.0, -0.10) * h * h;
	vec2 g = u * 15.0;
	vec2 i = floor(g), f = fract(g) - 0.5;
	float len = 0.35 + 0.65 * ihash(i + 3.0);
	float strand = length(f - (vec2(ihash(i), ihash(i + 11.0)) - 0.5) * 0.5);
	if (h > 0.02 && (h > len || strand > 0.46 * (1.0 - h * 0.75 / len))) discard;
	float tuft = 0.80 + 0.40 * ihash(i + 5.0);
	vec3 k = col * mix(0.34, 1.12, h) * tuft;
	k = mix(k, mix(col, vec3(1.0), 0.5), h * h * 0.35);
	float blot = smoothstep(0.02, -0.02, length(fp - vec2(sin(sd) * 0.2, cos(sd * 1.7) * 0.2)) - 0.15 - 0.05 * sin(atan(fp.y, fp.x) * 3.0 + sd));
	if (kind == 1 || kind == 4) k = mix(k, k * 0.45 + col * 0.05, blot);                // spots
	if (kind == 2 || kind == 6) k *= 0.72 + 0.28 * step(0.0, sin(fp.x * 17.0 + fp.y * 7.0 + sin(fp.y * 14.0) * 1.2));      // stripes
	ALB = k * 0.85;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMI = k * (0.22 + 0.07 * heat * beat * 0.5);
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
