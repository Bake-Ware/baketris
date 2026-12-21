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
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	float m = max(abs(fq.x), abs(fq.y)) * 2.0;
	float r = length(p);
	float an = atan(p.y, p.x);
	// inlay: thin gold over enamel
	float g = 0.0;
	if (kind == 0) { vec2 q = p - vec2(0.0, -0.86); float rr = length(q), aa = atan(q.x, q.y); g = step(0.5, fract(aa * 3.2 + 0.5)) * step(rr, 1.5) * step(0.35, rr); g = max(g, smoothstep(0.05, 0.03, abs(rr - 1.5))); g = max(g, step(rr, 0.28)); }
	else if (kind == 1) { float s = abs(p.x) + abs(p.y) * 0.8; g = smoothstep(0.045, 0.03, abs(fract(s * 2.6) - 0.5) - 0.06); }
	else if (kind == 2) { for (int i = 0; i < 4; i++) { vec2 q = p - vec2(0.0, 0.62 - float(i) * 0.42); g = max(g, smoothstep(0.05, 0.03, abs(q.y - abs(q.x) * 0.75 + 0.2))); } }
	else if (kind == 3) { for (int i = 0; i < 3; i++) { vec2 q = p - vec2(0.0, -0.86); g = max(g, smoothstep(0.05, 0.03, abs(length(q) - 0.45 - float(i) * 0.42))); vec2 q2 = p - vec2(0.86, 0.86); g = max(g, smoothstep(0.04, 0.025, abs(length(q2) - 0.30 - float(i) * 0.24)) * step(length(q2), 0.95)); } }
	else if (kind == 4) { g = smoothstep(0.05, 0.03, abs(p.x)) + smoothstep(0.045, 0.03, abs(abs(p.x) - 0.28)) * step(p.y, 0.45) + smoothstep(0.045, 0.03, abs(abs(p.x) - 0.54)) * step(p.y, 0.05) + smoothstep(0.04, 0.025, abs(p.y - 0.45)) * step(abs(p.x), 0.28) + smoothstep(0.04, 0.025, abs(p.y - 0.05)) * step(abs(p.x), 0.54); }
	else if (kind == 5) { float s = fract(p.y * 2.2) - 0.5; float x = fract(p.x * 1.6 + 0.5 * mod(floor(p.y * 2.2), 2.0)) - 0.5; float d = length(vec2(x, (s + 0.5) * 0.62)); g = smoothstep(0.06, 0.035, abs(d - 0.46)) + smoothstep(0.05, 0.03, abs(d - 0.26)); }
	else { g = step(0.5, fract(an * 2.5465)) * step(0.30, r) * step(r, 0.78) + smoothstep(0.05, 0.03, abs(r - 0.78)) + step(r, 0.20); }
	g = clamp(g, 0.0, 1.0) * step(m, 0.80);
	float rim = smoothstep(0.80, 0.82, m) * smoothstep(0.97, 0.93, m);
	g = max(g, rim);
	vec3 rf = reflect(-vd, n);
	float gl = smoothstep(-0.4, 0.7, rf.y + 0.35 * rf.x + 0.15 * sin(fp.x * 4.0 + fp.y * 7.0 + clock * 0.6 + MODEL_MATRIX[3].x));
	vec3 gold = mix(vec3(0.34, 0.17, 0.03), vec3(1.0, 0.80, 0.40), gl);
	vec3 enam = mix(col * 0.30, col * 0.82, smoothstep(-0.8, 0.9, fq.y * 1.4 + rf.y * 0.5));
	enam += vec3(1.0) * pow(max(0.0, rf.y + 0.15 * rf.x), 14.0) * 0.6;
	vec3 k = mix(enam, gold, g);
	ALB = k * 0.06;
	ROUGHNESS = 0.15;
	EMI = k * (0.95 + 0.14 * heat * beat * 0.5);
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
