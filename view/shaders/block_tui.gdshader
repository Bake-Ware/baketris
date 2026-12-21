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
uniform sampler2D font : filter_nearest;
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
	// a cell of text: two characters, in reverse
	vec2 p = floor((fp + 0.5) * vec2(14.0, 16.0));
	vec2 ch = vec2(mod(p.x, 7.0), p.y * 0.5 - 0.5);
	int gl[7] = {8, 9, 5, 7, 6, 41, 4};
	int g = gl[kind];
	vec2 gp = vec2(ch.x - 1.0, 7.0 - ch.y);
	float ink = 0.0;
	if (gp.x >= 0.0 && gp.x < 5.0 && gp.y >= 0.0 && gp.y < 7.0)
		ink = step(0.5, texelFetch(font, ivec2((g % 16) * 6 + int(gp.x), (g / 16) * 8 + int(gp.y)), 0).r);
	float rim = step(6.4, max(abs(p.x - 6.5), abs(p.y - 7.5) * 0.86));
	vec3 k = mix(col * 0.82, col * 0.10, ink);
	k = mix(k, mix(col, vec3(1.0), 0.45), rim);
	k *= 0.90 + 0.10 * step(1.0, mod(p.y, 2.0));
	float cur = step(0.5, fract(clock * 1.6)) * step(0.9, piece) * step(p.y, 2.0) * 0.5;
	k = mix(k, vec3(1.0), cur * 0.6);
	k *= 1.0 + 0.25 * heat * 0.33 * beat;
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.30);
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
