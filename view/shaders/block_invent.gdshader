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
	vec2 tq = face_uv(op + bk_org, on);
	vec2 fp = face_xy(op, on);          // -0.5..0.5 on the face
	vec2 fq = face_xy(block_in(op), on);
	float edge = block_edge(op);
	vec3 ALB = vec3(0.0), EMI = vec3(0.0);
	vec2 w = (vec2(inoise(tq * 5.0), inoise(tq * 5.0 + 20.0)) - 0.5) * 0.035;
	vec2 p = fp + w;
	fq += w;
	float m = max(abs(fq.x), abs(fq.y));
	vec3 paper = vec3(0.80, 0.64, 0.42);
	float wash = 0.55 + 0.45 * ifbm(tq * 2.5 + 2.0 * 3.7);
	vec3 k = mix(paper, col * 1.05, 0.55 + 0.45 * wash);
	k = mix(k, col * 0.6, smoothstep(0.34, 0.47, m) * 0.35);        // it dried darker at the rim
	// what each is a drawing of
	float d = 9.0;
	float r = length(p), an = atan(p.y, p.x);
	if (kind == 0) d = min(abs(p.x) - 0.0, abs(r - 0.22));
	else if (kind == 1) d = min(abs(r - 0.24 - 0.03 * sign(sin(an * 10.0))), abs(r - 0.08));
	else if (kind == 2) d = abs(max(abs(p.x) * 0.87 + p.y * 0.5, -p.y) - 0.14);
	else if (kind == 3) d = abs(r - 0.045 * mod(an + 3.14159 + floor((r / 0.045 - (an + 3.14159)) / 6.2832 + 0.5) * 6.2832, 99.0));
	else if (kind == 4) d = min(abs(abs(p.x) + abs(p.y) - 0.26), min(abs(p.x), abs(p.y)));
	else if (kind == 5) d = abs(p.y - 0.18 + 1.6 * p.x * p.x - 0.0) + step(0.36, abs(p.x));
	else d = min(abs(p.x - p.y), abs(p.x + p.y));
	float ink = smoothstep(0.022, 0.006, d) * step(max(abs(p.x), abs(p.y)), 0.36) * 0.75 * (block_first() ? 1.0 : 0.0);
	// hatching on the shade side
	float sh_ = smoothstep(0.02, 0.42, fq.x * 0.7 - fq.y * 0.7);
	float ha = smoothstep(0.30, 0.15, abs(fract((p.x + p.y + bk_org.x + bk_org.y) * 11.0) - 0.5)) * step(0.25, sh_);
	ink = max(ink, ha * 0.55 * sh_);
	float ln = smoothstep(0.415, 0.435, m) * (0.75 + 0.25 * inoise(tq * 14.0));
	ink = max(ink, ln);
	k = mix(k, vec3(0.10, 0.045, 0.02), ink);
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.62) * (1.0 + 0.10 * heat * beat * 0.4);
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
