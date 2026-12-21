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
	float st = floor(clock * 4.0);
	vec2 w = (vec2(inoise((uv + bk_org.xy) * 5.0 + st * 3.0), inoise((uv + bk_org.xy) * 5.0 + st * 3.0 + 20.0)) - 0.5) * 0.045;
	vec2 p = fp + w;
	float m = max(abs(fq.x + w.x), abs(fq.y + w.y));
	vec3 paper = vec3(0.93, 0.93, 0.89);
	// coloured in with a pencil, over the lines, not all of it
	float an = kind % 3 == 0 ? 0.8 : kind % 3 == 1 ? -0.7 : 0.25;
	vec2 h = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * (fp + bk_org.xy + 0.5 * w);
	float zig = h.y * 15.0 + sin(h.x * 4.0) * 0.7 + 1.2 * inoise(vec2(h.x * 3.0, floor(h.y * 15.0)));
	float str = smoothstep(0.50, 0.30, abs(fract(zig) - 0.5)) * (0.55 + 0.45 * inoise((fp + bk_org.xy) * 40.0));
	float gr = 0.72 + 0.28 * ihash(floor(fp * 70.0) + sd);
	float cov = clamp(0.50 + 0.65 * str, 0.0, 1.0) * gr * smoothstep(0.52, 0.45, m);
	vec3 k = mix(paper, col, cov);
	// a doodle in biro on it
	float d = 9.0;
	float r = length(p), a0 = atan(p.y, p.x);
	if (kind == 0) d = abs(r - 0.035 * (a0 + 3.1416) / 1.0 * 0.36 - 0.10 * floor((r - 0.0126 * (a0 + 3.1416)) / 0.08 + 0.5) * 0.8);
	else if (kind == 1) { vec2 e = vec2(abs(p.x), p.y); d = min(abs(r - 0.25), min(length(e - vec2(0.09, 0.07)) - 0.02, abs(length(p - vec2(0.0, 0.02)) - 0.14) + step(-0.04, p.y))); }
	else if (kind == 2) { d = 9.0; for (int i = 0; i < 5; i++) { float q0 = float(i) * 2.5133 + 1.5708, q1 = q0 + 2.5133; vec2 A = vec2(cos(q0), sin(q0)) * 0.28, B = vec2(cos(q1), sin(q1)) * 0.28; vec2 pa = p - A, ba = B - A; d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0))); } }
	else if (kind == 3) d = min(abs(abs(p.x) - 0.09) + step(0.25, abs(p.y)), abs(abs(p.y) - 0.09) + step(0.25, abs(p.x)));
	else if (kind == 4) { vec2 h2 = vec2(abs(p.x), p.y - 0.02); d = abs(min(length(h2 - vec2(0.11, 0.09)) - 0.125, max(h2.x * 0.80 - h2.y * 0.62 - 0.175, h2.y - 0.09))); }
	else if (kind == 5) d = min(abs(p.y - 0.09 * sign(sin(p.x * 24.0)) * (fract(p.x * 7.64) * 2.0 - 1.0)) + step(0.28, abs(p.x)), 9.0);
	else { vec2 b = p + vec2(0.05, 0.05); d = min(abs(max(abs(b.x), abs(b.y)) - 0.17), abs(max(abs(b.x - 0.10), abs(b.y - 0.10)) - 0.17)); d = min(d, min(abs(b.x - b.y - 0.0) + step(0.27, abs(b.x - 0.22)) , 9.0)); }
	vec3 pen = vec3(0.04, 0.07, 0.32);
	k = mix(k, pen, smoothstep(0.022, 0.008, d) * 0.85 * step(m, 0.38) * (block_first() ? 1.0 : 0.0));
	// gone round twice
	vec2 w2 = (vec2(inoise((uv + bk_org.xy) * 3.0 + 50.0 + st * 5.0), inoise((uv + bk_org.xy) * 3.0 + 70.0 + st * 5.0)) - 0.5) * 0.05;
	float m2 = max(abs(fq.x + w2.x), abs(fq.y + w2.y));
	float ln = max(smoothstep(0.016, 0.006, abs(m - 0.445)), smoothstep(0.013, 0.005, abs(m2 - 0.452)) * 0.8);
	k = mix(k, pen, ln * 0.92);
	EMI = k * (abs(on.z) > 0.5 ? 1.0 : 0.72) * (1.0 + 0.08 * heat * beat * 0.5);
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
