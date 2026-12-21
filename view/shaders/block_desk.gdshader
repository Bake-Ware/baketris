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
	vec2 p = floor((fp + 0.5) * 16.0);
	vec2 g = p - 7.5;
	vec2 e_ = floor((fq + 0.5) * 16.0);                      // the same, of the window it is part of
	float m = max(abs(g.x), abs(g.y));
	vec3 face = mix(col, vec3(0.60), 0.16);
	vec3 k = face;
	// raised: light from the upper left, two lines of it
	float ul = step(e_.x, 1.5) + step(13.5, e_.y);
	float dr = step(13.5, e_.x) + step(e_.y, 1.5);
	if (e_.x + (15.0 - e_.y) < 15.0 ? ul > 0.5 : false) k = e_.x < 0.5 || e_.y > 14.5 ? mix(face, vec3(1.0), 0.85) : mix(face, vec3(1.0), 0.45);
	else if (dr > 0.5) k = e_.x > 14.5 || e_.y < 0.5 ? vec3(0.01) : face * 0.36;
	// and an icon, sixteen dots across
	float e = 0.0;
	vec2 aa = abs(g);
	if (kind == 0) e = step(aa.x, 1.0) * step(aa.y, 4.0) + step(abs(aa.y - 3.5), 0.6) * step(aa.x, 2.6);
	else if (kind == 1) e = step(m, 4.0) - step(m, 2.6) + step(aa.x, 4.0) * step(abs(g.y - 2.6), 1.0);
	else if (kind == 2) e = step(aa.x + aa.y, 4.2) - step(aa.x + aa.y, 1.6);
	else if (kind == 3) e = step(abs(length(g) - 3.4), 0.8) + step(length(g - vec2(0.5)), 1.1);
	else if (kind == 4) e = step(abs(g.x - g.y), 1.1) * step(m, 4.2) + step(abs(g.x + g.y), 1.1) * step(m, 4.2);
	else if (kind == 5) e = step(g.y, 3.0) * step(-4.0, g.y) * step(aa.x, (3.6 - g.y) * 0.55);
	else e = step(aa.x, 4.0) * step(abs(mod(g.y + 8.5, 3.0) - 1.5), 0.6) * step(aa.y, 4.2);
	k = mix(k, vec3(1.0), min(e, 1.0) * (block_first() ? 1.0 : 0.0));
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : on.y > 0.5 ? 0.8 : 0.32) * (1.0 + 0.12 * heat * beat * 0.5);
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
