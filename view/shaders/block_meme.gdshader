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
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 p = floor((fp) * 26.0) / 26.0 * 2.0;                   // saved small, shown big
	float T = TIME * (1.0 + 0.6 * heat);
	float m = max(abs(p.x), abs(p.y));
	vec3 bg = mix(col * 0.80, mix(col, vec3(1.0), 0.40), smoothstep(-1.0, 1.0, p.y));
	float an = atan(p.y, p.x);
	if (kind == 1 || kind == 4) bg = mix(bg, col * 0.55, step(0.5, fract(an * 1.91 + T * 0.1)));
	// somebody: a lump with a look on its face, each with its own
	vec2 q = p - vec2(0.0, -0.10 + 0.04 * sin(T * 3.0 + sd));
	float body = length(vec2(q.x * (1.0 + 0.15 * q.y), q.y + 0.10)) - 0.66 - 0.05 * sin(atan(q.y, q.x) * 3.0 + float(kind));
	if (kind == 3) body = max(abs(q.x) - 0.50, abs(q.y + 0.05) - 0.62);
	if (kind == 5) body = max(abs(q.x) * 0.9 + q.y * 0.45, -q.y - 0.10) - 0.50;
	vec3 skin = mix(vec3(1.0, 0.92, 0.72), col, 0.42);
	vec3 k = mix(bg, skin, step(body, 0.0));
	k = mix(k, vec3(0.03, 0.02, 0.03), step(abs(body), 0.045));
	float in_ = step(body, -0.05);
	float ink = 0.0;
	vec2 e = vec2(abs(q.x), q.y);
	if (kind == 0) { ink = step(length(e - vec2(0.22, 0.12)), 0.17) - step(length(e - vec2(0.22, 0.12)), 0.11) + step(length(e - vec2(0.20, 0.10)), 0.06) + step(abs(length(q - vec2(0.0, -0.30)) - 0.10), 0.035); }             // oh
	else if (kind == 1) { ink = step(abs(e.y - 0.14), 0.035) * step(abs(e.x - 0.22), 0.13) + step(abs(q.y + 0.22 - q.x * 0.30), 0.04) * step(abs(q.x - 0.06), 0.24) + step(abs(e.y - 0.27 + (q.x) * 0.20), 0.03) * step(abs(e.x - 0.24), 0.12); }     // hm
	else if (kind == 2) { ink = step(abs(e.y - 0.12 - 0.10 * (0.16 - abs(e.x - 0.22)) / 0.16), 0.035) * step(abs(e.x - 0.22), 0.14) + step(length((q - vec2(0.0, -0.18)) * vec2(0.8, 1.0)), 0.28) * step(q.y, -0.14); }           // ha
	else if (kind == 3) { ink = step(length(e - vec2(0.20, 0.16)), 0.085) + step(abs(q.y + 0.24), 0.03) * step(abs(q.x), 0.22); }        // nothing to say
	else if (kind == 4) { ink = step(abs(e.y - 0.10 - abs(e.x - 0.22) * 0.8 * -1.0 - 0.06), 0.04) * step(abs(e.x - 0.22), 0.13) + step(abs(q.y + 0.34 + q.x * q.x * -1.6 - 0.0 + 0.12 * 0.0), 0.04) * step(abs(q.x), 0.24); }           // smug
	else if (kind == 5) { float y = 0.04 * sin(q.x * 26.0 + T * 8.0); ink = step(length(e - vec2(0.17, 0.02)), 0.10) - step(length(e - vec2(0.17, 0.04)), 0.045) + step(abs(q.y + 0.22 - y), 0.035) * step(abs(q.x), 0.24); }              // worried
	else { ink = step(min(abs(e.x - 0.22 + e.y - 0.14), abs(e.x - 0.22 - e.y + 0.14)), 0.045) * step(max(abs(e.x - 0.22), abs(e.y - 0.14)), 0.11) + step(length((q - vec2(0.0, -0.24)) * vec2(1.0, 0.7)), 0.15); }         // gone
	k = mix(k, vec3(0.03, 0.02, 0.03), clamp(ink, 0.0, 1.0) * in_);
	if (kind == 2 || kind == 5) k = mix(k, vec3(0.25, 0.65, 1.0), step(length((q - vec2(0.36, -0.02 - 0.18 * fract(T * 0.8))) * vec2(1.4, 1.0)), 0.08) * in_);
	k = mix(k, vec3(0.98), step(0.885, m));
	k = mix(k, vec3(0.02), step(0.955, m));
	float ja = (ihash(floor(fp * 13.0) + sd) - 0.5) * 0.07;         // it has been saved before
	k += ja;
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.5) * (1.0 + 0.10 * heat * beat * 0.5);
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
