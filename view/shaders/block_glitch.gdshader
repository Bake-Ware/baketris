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
	float T = TIME * (1.0 + 0.5 * heat);
	float st = floor(T * 5.0);
	vec2 p = fp + 0.5;
	// a few rows of it are always somewhere else
	float row = floor(p.y * 8.0);
	float bad = step(0.86 - 0.04 * heat, ihash(vec2(row + floor(sd) * 8.0, st)));
	p.x = fract(p.x + bad * (ihash(vec2(row, st + 3.0)) - 0.5) * 0.6);
	vec2 g = floor(p * 8.0);
	float gone = step(0.965, ihash(vec2(sd, floor(T * 0.7))));            // now and then the picture of it is lost
	vec2 c8 = p * vec2(12.0, 16.0);
	int ch = 16 + int(ihash(vec2(floor(p.x * 2.0) + floor(sd) * 3.0, floor(p.y * 2.0) + floor(T * 0.5) * step(0.8, ihash(vec2(sd, 9.0))))) * 10.0);
	if (ihash(vec2(floor(p.x * 2.0), floor(p.y * 2.0) + sd)) > 0.6) ch = 32 + int(ihash(vec2(floor(p.x * 2.0) + sd, floor(p.y * 2.0))) * 5.9);
	ivec2 f = ivec2(int(mod(floor(p.x * 12.0), 6.0)), 7 - int(mod(floor(p.y * 16.0), 8.0)));
	float ink = step(0.5, texelFetch(font, ivec2((ch % 16) * 6 + f.x, (ch / 16) * 8 + f.y), 0).r);
	float band = floor(p.y * 4.0);
	float sh_ = 0.55 + 0.45 * ihash(vec2(band + floor(sd) * 5.0, float(kind)));
	vec3 base = col * 0.34 * sh_;
	vec3 k = mix(base, mix(col, vec3(1.0), 0.35), ink);
	vec3 lost = mod(g.x * 0.5 - mod(g.x * 0.5, 1.0) + floor(g.y * 0.5), 2.0) < 1.0 ? vec3(0.9, 0.0, 0.85) : vec3(0.02);
	k = mix(k, lost, gone);
	k = mix(k, vec3(k.b, k.r, k.g) * 1.2, bad * 0.75);
	float m = max(abs(fp.x), abs(fp.y));
	vec3 rim = vec3(step(0.430, max(abs(fp.x + 0.025), abs(fp.y))), step(0.430, m), step(0.430, max(abs(fp.x - 0.025), abs(fp.y))));
	k = mix(k, mix(col, vec3(1.0), 0.15), rim * 0.95);
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.45) * (1.0 + 0.2 * heat * beat * 0.4);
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
	ALBEDO = ALB + EMI;
}
