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
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	fq = abs(fq) * 2.0;
	float m = max(fq.x, fq.y);
	float r = length(p), an = atan(p.y, p.x);
	// cut paper, gilt, on lacquer
	float d = 9.0;
	if (kind == 0) { d = r - (0.46 + 0.16 * cos(an * 5.0)); d = max(d, -(r - 0.14)); d = max(d, -max(abs(fract(an * 0.7958 + 0.5) - 0.5) * r * 1.2 - 0.028, r - 0.52)); }       // a blossom
	else if (kind == 1) { vec2 q = p; float f = max(length((q + vec2(0.08, 0.0)) * vec2(0.72, 1.25)) - 0.42, 0.0 - 9.0); float t = max(abs(q.y) - (q.x - 0.34) * 1.1, q.x - 0.68); t = max(t, 0.34 - q.x); d = min(f, t); d = max(d, -(length(q + vec2(0.36, -0.08)) - 0.06)); d = max(d, -(abs(fract(q.x * 4.5 + 0.4 * cos(q.y * 12.0)) - 0.5) - 0.12) * step(-0.2, q.x) * step(q.x, 0.30) - step(q.x, -0.2) - step(0.30, q.x)); }      // a fish
	else if (kind == 2) { d = r - 0.66; d = max(d, -(max(abs(p.x), abs(p.y)) - 0.20)); d = max(d, -(abs(r - 0.52) - 0.03)); }                 // a coin
	else if (kind == 3) { vec2 e = vec2(abs(p.x), p.y); d = length(e * vec2(0.85, 1.15)) - 0.48; d = min(d, max(abs(p.x) - 0.22, abs(abs(p.y) - 0.50) - 0.06)); d = max(d, -(abs(abs(p.x) - 0.18 - 0.0) - 0.025) * 1.0 - step(0.42, abs(p.y))); d = min(d, max(abs(p.x) - 0.025, abs(p.y + 0.70) - 0.14)); }              // a lantern
	else if (kind == 4) { vec2 q = abs(p); vec2 u = vec2(q.x + q.y, q.x - q.y) * 0.7071; d = min(abs(max(abs(u.x - 0.0), abs(u.y)) - 0.46) - 0.055, min(abs(abs(u.x) - 0.16) - 0.045 + step(0.46, abs(u.y)), abs(abs(u.y) - 0.16) - 0.045 + step(0.46, abs(u.x)))); }       // a knot
	else if (kind == 5) { d = 9.0; for (int i = 0; i < 3; i++) { vec2 o = vec2((float(i) - 1.0) * 0.36, -0.06 + 0.18 * step(0.5, float(i)) * step(float(i), 1.5)); float rr = length(p - o); d = min(d, max(abs(rr - 0.26) - 0.045, -(p.y + 0.30))); d = min(d, abs(rr - 0.11) - 0.04); } d = min(d, max(abs(p.y + 0.30) - 0.04, abs(p.x) - 0.62)); }          // clouds
	else { d = 9.0; for (int i = 0; i < 4; i++) { float rr = 0.18 + float(i) * 0.15; d = min(d, max(abs(r - rr + 0.04 * cos(an * 8.0 + float(i) * 3.14)) - 0.035, r - 0.70)); } d = min(d, r - 0.09); }            // a peony
	float bd = min(abs(m - 0.84) - 0.03, 9.0);
	float ck = max(max(abs(fq.x - 0.74), abs(fq.y - 0.74)) - 0.07, -(max(abs(fq.x - 0.74), abs(fq.y - 0.74)) - 0.035));
	float g = max(smoothstep(0.02, -0.02, d), max(smoothstep(0.015, -0.015, bd), smoothstep(0.015, -0.015, ck)));
	vec3 rf = reflect(-vd, n);
	float gl = smoothstep(-0.5, 0.8, rf.y + 0.3 * rf.x + 0.2 * sin(fp.x * 5.0 - fp.y * 6.0 + clock * 0.7 + MODEL_MATRIX[3].x));
	vec3 gold = mix(vec3(0.42, 0.20, 0.03), vec3(1.0, 0.84, 0.42), gl);
	vec3 lac = col * mix(0.42, 0.86, smoothstep(-1.0, 1.0, fq.y * sign(p.y) + 0.25 * ifbm(tq * 3.0)));
	lac += vec3(1.0) * pow(max(0.0, rf.y + 0.1 * rf.x), 18.0) * 0.5;
	vec3 k = mix(lac * (1.0 - 0.35 * smoothstep(0.08, 0.0, d)), gold, g);
	ALB = k * 0.05;
	EMI = k * (0.96 + 0.14 * heat * beat * 0.5);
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
