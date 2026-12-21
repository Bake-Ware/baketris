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
	vec3 n = normalize(NORMAL), vd = normalize(VIEW);
	vec2 p = fp * 2.0;
	vec2 q = p + vd.xy * 0.25;
	float T = clock * 0.8 + heat_t * 0.5 + block_own(sd);
	// a flask, full of something that will not keep still
	float fill = 0.42 + 0.06 * sin(p.x * 4.0 + T * 2.0) + 0.04 * sin(p.x * 9.0 - T * 3.0);
	bool more = bk_has(bk.y, 1);                              // (the flask goes on above: it is full here)
	float liq = more ? 1.0 : smoothstep(fill + 0.03, fill - 0.03, p.y);
	float sw = ifbm((q + bk_org.xy * 2.0) * 1.6 + vec2(sin(T * 0.4), -T * 0.35) + ifbm(q * 1.3 + T * 0.2) * 1.4);
	vec3 k = mix(col * 0.10, col * 0.22, sw);
	vec3 li = mix(col * 0.36, mix(col, vec3(1.0), 0.28), smoothstep(0.30, 0.75, sw));
	k = mix(k, li, liq);
	k += mix(col, vec3(1.0), 0.6) * smoothstep(0.05, 0.0, abs(p.y - fill)) * (more ? 0.0 : 0.55);
	vec2 g = vec2((p.x + bk_org.x * 2.0) * 3.2, (p.y + bk_org.y * 2.0) * 2.6 - clock * 0.9);
	vec2 gi = floor(g), gf = fract(g) - 0.5;
	float bb = length(gf - (vec2(ihash(gi), ihash(gi + 3.0)) - 0.5) * 0.5);
	float br = 0.10 + 0.14 * ihash(gi + 5.0);
	k += mix(col, vec3(1.0), 0.7) * smoothstep(0.05, 0.0, abs(bb - br)) * step(0.60, ihash(gi + 7.0)) * liq * 0.5;
	// the sign that keeps it in
	float d = 9.0;
	float r = length(p), an = atan(p.y, p.x);
	if (kind == 0) d = min(abs(p.x), min(abs(p.x - 0.22 + (p.y - 0.30) * 0.9) + step(0.30, abs(p.x - 0.18)), abs(p.x - 0.22 + (p.y + 0.02) * 0.9) + step(0.30, abs(p.x - 0.18)))) + step(0.58, abs(p.y));
	else if (kind == 1) d = min(abs(r - 0.42), r - 0.06 + step(r, 0.02));
	else if (kind == 2) { d = 9.0; for (int i = 0; i < 5; i++) { float a0 = float(i) * 2.5133 + 1.5708, a1 = a0 + 2.5133; vec2 A = vec2(cos(a0), sin(a0)) * 0.52, B = vec2(cos(a1), sin(a1)) * 0.52; vec2 pa = p - A, ba = B - A; d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0))); } }
	else if (kind == 3) d = max(abs(length(p) - 0.45), -(length(p - vec2(0.22, 0.12)) - 0.36)) + step(length(p - vec2(0.22, 0.12)), 0.33) * step(abs(r - 0.45), 0.1);
	else if (kind == 4) { vec2 e = vec2(p.x, abs(p.y)); d = min(abs(length(e + vec2(0.0, 0.42)) - 0.70) + step(e.y, 0.0) + step(0.58, abs(p.x)), abs(r - 0.15)); }
	else if (kind == 5) { vec2 t = p + vec2(0.0, 0.10); d = abs(max(abs(t.x) * 0.87 + t.y * 0.5, -t.y) - 0.30); d = min(d, abs(p.y + 0.05) + step(0.30, abs(p.x))); }
	else d = min(min(abs(p.x - 0.28 * sin(p.y * 5.0)) + step(0.55, abs(p.y)), length(p - vec2(0.0, 0.0)) - 0.0 + 0.5), abs(p.y) + step(0.40, abs(p.x)));
	float gl = 0.75 + 0.25 * sin(T * 2.5);
	k += (mix(col, vec3(1.0, 0.95, 0.8), 0.72) * smoothstep(0.065, 0.035, d) * 0.95 + col * exp(-max(d, 0.0) * 9.0) * 0.42) * gl;
	float rim = smoothstep(0.80, 0.98, edge);
	k += mix(col, vec3(0.85, 0.8, 1.0), 0.35) * rim * 0.62;
	vec3 rf = reflect(-vd, n);
	k += vec3(0.9, 0.85, 1.0) * smoothstep(0.04, 0.0, abs(fp.x + 0.33)) * step(abs(fp.y), 0.30) * (bk_has(bk.y, 4) ? 0.0 : 0.22) * step(0.6, on.z);
	k += vec3(1.0) * pow(max(0.0, rf.y), 12.0) * 0.25;
	ALB = col * 0.02;
	EMI = k * (0.96 + 0.25 * heat * beat * 0.4) * (abs(on.z) > 0.5 ? 1.0 : 0.7);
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
