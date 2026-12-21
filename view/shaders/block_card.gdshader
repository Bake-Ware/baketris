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
	vec2 cr = max(abs(p) - 0.70, 0.0);
	float card = smoothstep(0.02, -0.02, length(cr) - 0.22);
	vec3 paper = vec3(0.93, 0.91, 0.84) * (0.97 + 0.04 * ihash(floor(uv * 60.0)));
	// the pip: one for each
	float d = 9.0;
	vec2 q = p * 0.98;
	vec2 a_ = vec2(abs(q.x), q.y);
	if (kind == 0) { vec2 h = vec2(a_.x, q.y - 0.10); float r = length(h - vec2(0.24, 0.16)) - 0.26; float t = max(a_.x * 0.80 + (-h.y) * 0.62 - 0.36, h.y - 0.12); d = min(r, t); }          // a heart
	else if (kind == 1) { d = a_.x * 1.25 + abs(q.y) - 0.62; d = min(d, 9.0); d = max(d, -(a_.x * 1.25 + abs(q.y) - 0.30)); }                       // a ring of a diamond
	else if (kind == 2) { float an = atan(q.x, q.y), r = length(q); float s = cos(floor(0.5 + an / 1.2566) * 1.2566 - an) * r; float st = r * cos(mod(an + 0.6283, 1.2566) - 0.6283); d = st + (r - st) * 1.15 - 0.36 - 0.10 * step(0.5, 0.0); float k = abs(mod(an + 0.6283, 1.2566) - 0.6283); d = r - mix(0.62, 0.26, smoothstep(0.0, 0.6283, k)); }      // a star
	else if (kind == 3) { d = min(min(length(q - vec2(0.0, 0.26)) - 0.21, length(a_ - vec2(0.25, -0.06)) - 0.21), max(abs(q.x) - 0.06 - max(-q.y - 0.1, 0.0) * 0.45, abs(q.y + 0.26) - 0.30)); }      // a club
	else if (kind == 4) { vec2 h = vec2(a_.x, -(q.y - 0.12) ); float r = length(h - vec2(0.22, 0.10)) - 0.23; float t = max(a_.x * 0.80 + (q.y - 0.12) * 0.62 - 0.33, -(q.y - 0.12) - 0.12); d = min(min(r, t), max(abs(q.x) - 0.05 - max(-q.y - 0.2, 0.0) * 0.5, abs(q.y + 0.32) - 0.24)); }   // a spade
	else if (kind == 5) { d = max(length(q) - 0.50, -(length(q - vec2(0.20, 0.10)) - 0.40)); }                                         // a moon
	else { d = max(max(abs(q.x) - 0.48, abs(q.y + 0.10) - 0.34), q.y - 0.02 - 0.30 * abs(abs(fract(q.x * 1.04 + 0.5) - 0.5) * 2.0 - 0.0) ); d = max(d, -(abs(q.y + 0.26) - 0.03)); }       // a crown
	float pip = smoothstep(0.02, -0.02, d);
	paper = mix(paper, col, 0.30);
	vec3 k = mix(paper, col * 0.80, pip);
	k = mix(k, mix(col, vec3(1.0), 0.5), smoothstep(-0.02, -0.22, d) * 0.35 * pip);
	// a border in its colour, and small marks at the corners
	float bd = smoothstep(0.03, 0.0, abs(max(abs(p.x), abs(p.y)) - 0.76) - 0.045);
	k = mix(k, col * 0.80, bd);
	vec2 cp = vec2(p.x * sign(p.x * -p.y + 0.0001) , p.y);
	float cm = smoothstep(0.075, 0.05, length(abs(p) - vec2(0.56, 0.56))) * step(0.0, -p.x * p.y);
	k = mix(k, col * 0.7, cm);
	vec3 side = mix(vec3(0.80, 0.77, 0.68), col * 0.6, step(0.5, fract(fp.y * 22.0)) * 0.35);
	k = mix(col * 0.35, k, card);
	float face = step(0.8, abs(on.z));
	k = mix(side * 0.75, k, face);
	float sh_ = 0.5 + 0.5 * sin((fp.x + fp.y) * 3.0 - clock * 0.9 + MODEL_MATRIX[3].x * 0.5 + MODEL_MATRIX[3].y * 0.3);
	ALB = k * 0.80;
	ROUGHNESS = 0.35;
	SPECULAR = 0.35;
	EMI = k * (0.22 + 0.05 * pow(sh_, 8.0)) + col * 0.06 * heat * beat * 0.5;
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
