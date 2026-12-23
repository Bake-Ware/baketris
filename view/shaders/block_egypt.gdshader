shader_type spatial;
render_mode cull_disabled, fog_disabled, unshaded;
#include "common.gdshaderinc"
#include "morph.gdshaderinc"
#include "block.gdshaderinc"
#include "egypt.gdshaderinc"
uniform float piece = 0.0;    // 1: the falling piece
varying flat vec4 inst;       // rgb the colour, a its place in its piece
varying flat float turn;
varying flat ivec3 plc;
varying vec3 op;
varying vec3 on;
varying flat float midx;
// Jewellers' work for a king: every piece one plate of gold with coloured stone let into it, a sign to every place; each of the seven its own.
// A clear: the signs flare up, then what held four thousand years goes to sand.
void vertex() {
	BLOCK_INST(INSTANCE_CUSTOM);
	plc = block_place(inst.a);
	vec3 bn = NORMAL;
	VERTEX = block_join(VERTEX, bn);
	op = VERTEX;
	on = bn;
	vec3 mid = MODEL_MATRIX[3].xyz;
	midx = mid.x;
	vec3 v = block_weld(VERTEX, op);
	if (dying > 0.5) {
		float r1 = bk_h(CUSTOM0.w + inst.a * 7.0 + 0.13 + mid.x), r2 = bk_h(CUSTOM0.w * 1.7 + inst.a * 3.0 + 0.71 + mid.x), r3 = bk_h(CUSTOM0.w * 2.3 + 0.37 + mid.x);
		float k = bk2.y, t = max(k - 0.26 - 0.10 * r1 - 0.012 * abs(mid.x), 0.0) * 1.25;
		vec3 c = CUSTOM0.xyz;
		float s = 1.0 - smoothstep(0.35, 0.62 - 0.15 * r2, t);
		mat3 q = bk_rot(normalize(vec3(r1 - 0.5, r2 - 0.5, r3 - 0.4)), t * 9.0 * (r1 - 0.3));
		v = c + vec3(sin(k * 100.0 + r1 * 9.0), cos(k * 90.0 + r2 * 9.0), 0.0) * 0.025 * smoothstep(0.05, 0.25, k) * step(t, 0.0) + q * ((v - c) * s);
		v += vec3((r1 - 0.5) * 3.4 * t + c.x * 1.4 * t, (0.8 + 2.4 * r3) * t - 13.0 * t * t, 0.4 * smoothstep(0.0, 0.1, t) + (1.0 + 2.5 * r2) * t);
		bn = q * bn;
	}
	turn = morph_glow(mid);
	VERTEX = morph_shape(v, mid);
	NORMAL = bn;
	bk_light.a = CUSTOM1.x * dying;
	bk_light.rgb = block_lights((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, normalize(mat3(MODEL_MATRIX) * bn), step(0.9, piece));
}
// how far inside the gold a place is: under 0 the enamel's; y: which enamel (0 its colour, 1 dark, 2 pale)
vec2 inlay(vec2 p, vec2 c4) {
	bool up = bk_has(bk.y, 1) || bk_has(bk.y, 2) || bk.y < 0.5;
	if (bk_kind == 1 && bk.y > 0.5) {                                          // O: one big beetle with its wings out over all four
		vec2 q = vec2(abs(c4.x), c4.y); float d = 9.0, w = 0.0;
		float b = length((q - vec2(0.0, -0.10)) * vec2(1.25, 0.95)) - 0.30; b = max(b, -(abs(c4.x) - 0.016 + step(0.06, c4.y) * 9.0)); b = max(b, -(abs(c4.y - 0.09) - 0.016)); b = min(b, length((q - vec2(0.0, 0.27)) * vec2(0.9, 1.1)) - 0.11);
		float r = length(c4 - vec2(0.0, 0.60)) - 0.125;                       // the sun it carries
		vec2 wi = q - vec2(0.20, 0.0); float a = atan(wi.y, wi.x), l = length(wi); float f = max(abs(fract(a * 3.4) - 0.5) / 3.4 * l * -1.0 + 0.11 * 0.0, max(l - 0.60, 0.16 - l)); f = max(f, max(-0.15 - a, a - 1.18)); f = max(f, 0.016 - (0.5 - abs(fract(a * 3.4) - 0.5)) / 3.4 * l); f = max(f, 0.016 - abs(l - 0.36));
		d = b; if (r < d) { d = r; w = 3.0; } if (f < d) { d = f; w = l > 0.36 ? 1.0 : 2.0; }
		float le = min(eg_seg(q, vec2(0.18, -0.34), vec2(0.36, -0.48)), eg_seg(q, vec2(0.36, -0.48), vec2(0.30, -0.66))) - 0.040; if (le < d) { d = le; w = 0.0; }
		return vec2(d, w);
	}
	if (bk_kind == 0) return vec2(eg_sign(plc.x == 0 ? 8 : (plc.x == 1 ? 4 : (plc.x == 2 ? 3 : 5)), up ? p : vec2(p.x, p.y)), 0.0);       // I: four signs in a row
	if (bk_kind == 2) {                                                         // T: the sun with wings
		if (plc.x == 1) { float r = length(p); return vec2(min(r - 0.20, abs(r - 0.275) - 0.028), r < 0.24 ? 3.0 : 0.0); }
		if (plc.x == 0) return vec2(eg_sign(7, p), 0.0);
		vec2 s = bk_has(bk.y, 1) ? vec2(0.0, 1.0) : (bk_has(bk.y, 2) ? vec2(0.0, -1.0) : (bk_has(bk.y, 4) ? vec2(-1.0, 0.0) : vec2(1.0, 0.0)));
		float u = 0.5 - dot(p, s), v = dot(p, vec2(-s.y, s.x)); float f = max(abs(fract(v * 5.0) - 0.5) / 5.0 - 0.080, max(abs(v) - 0.29, max(u - 0.80 + 0.9 * abs(v + 0.1), 0.03 - u))); return vec2(max(f, 0.018 - abs(u - 0.36)), u > 0.36 ? 1.0 : 2.0);
	}
	if (bk_kind == 3) { return plc.x == 0 || plc.x == 3 ? vec2(eg_sign(11, p), 2.0) : vec2(eg_sign(1, p), 0.0); }         // S: water, flowers at its ends
	if (bk_kind == 4) { vec2 q = p; float d = eg_sign(10, q * 0.92); vec2 c = abs(p) - 0.33; return vec2(min(d, length(c) - 0.055), d < 0.0 ? 2.0 : 0.0); }      // Z: the stars of the ceiling
	if (bk_kind == 5) { float d = eg_sign(2, vec2(p.x - 0.16, p.y)); return vec2(min(d, eg_sign(2, vec2(p.x + 0.16, p.y))), 0.0); }             // J: reeds
	if (bk_kind == 6) return vec2(eg_sign((plc.x & 1) == 0 ? 0 : 6, p), 0.0);                                             // L: sun, loaf
	return vec2(eg_sign(7, p), 0.0);
}
void fragment() {
	vec3 col = inst.rgb;
	float px = fwidth(op.x) + fwidth(op.y);
	vec2 tq = op.xy + bk_org.xy;
	vec3 bq = block_in(op);
	vec2 a = abs(bq.xy);
	const float K = 0.43;
	float e = min(a.x, a.y) > K ? K + length(a - K) : max(a.x, a.y);
	vec2 rn = a.x > a.y ? vec2(sign(bq.x), 0.0) : vec2(0.0, sign(bq.y));
	vec3 l = normalize(vec3(-0.52, 0.62, 0.58)), gold = vec3(1.0, 0.63, 0.17);
	float fl = 0.93 + 0.05 * sin(clock * 9.0 + tq.x) + 0.04 * sin(clock * 13.7 + tq.y);
	vec3 c; float glow = 0.0;
	bool in_ = bk_light.a > 0.5;
	if (abs(on.z) < 0.55 && dying < 0.5) {
		c = gold * (on.y > 0.5 ? 0.85 : 0.36) * (0.8 + 0.2 * step(0.12, abs(fract(op.z * 4.0) - 0.5)));
	} else {
		vec2 c4 = op.xy - vec2(bk_has(bk.y, 8) ? 0.5 : (bk_has(bk.y, 4) ? -0.5 : 0.0), bk_has(bk.y, 1) ? 0.5 : (bk_has(bk.y, 2) ? -0.5 : 0.0));
		vec2 s = inlay(op.xy, c4); const float EPS = 0.012;
		vec2 g = vec2(inlay(op.xy + vec2(EPS, 0.0), c4 + vec2(EPS, 0.0)).x - s.x, inlay(op.xy + vec2(0.0, EPS), c4 + vec2(0.0, EPS)).x - s.x) / EPS;
		// a ground of coloured stone, polished, inside a gold rim; on it the sign, in gold cells filled with stone
		float gr = vnoise(tq * 5.0) * 0.6 + vnoise(tq * vec2(13.0, 9.0)) * 0.4;
		vec3 st = col * (0.56 + 0.34 * gr); st = mix(st, gold * 0.85, smoothstep(0.018, 0.0, abs(vnoise(tq * 2.6 + 7.0) - 0.62)) * 0.55);          // veins
		st *= 0.92 + 0.35 * smoothstep(-0.5, 0.5, bq.y - bq.x);
		st *= 1.0 - 0.55 * smoothstep(0.07, 0.0, (0.385 - e)) - 0.40 * smoothstep(0.06, 0.0, s.x - 0.035);
		float rim = smoothstep(0.385 - px * 0.5, 0.385 + px * 0.5, e), wire = smoothstep(px * 0.6, -px * 0.6, s.x - 0.034);
		vec3 n = vec3(0.0, 0.0, 1.0);
		float m = clamp((e - 0.385) / 0.105, 0.0, 1.0);
		vec3 rnn = normalize(vec3(rn * (m * 2.0 - 1.0) * 1.1, 0.75));
		float notch = abs(fract((a.x > a.y ? tq.y : tq.x) * 6.0) - 0.5);
		vec3 gc = gold * (0.26 + 1.05 * pow(max(dot(rnn, l), 0.0), 1.3)) + vec3(1.0, 0.92, 0.66) * pow(max(dot(rnn, normalize(vec3(-0.3, 0.45, 0.85))), 0.0), 18.0) * 0.55;
		gc *= 1.0 - 0.45 * smoothstep(0.42, 0.47, notch) * smoothstep(0.3, 0.45, m) * smoothstep(0.75, 0.6, m) - 0.35 * smoothstep(0.90, 1.0, m);
		c = mix(st, gc, rim);
		vec3 wn = normalize(vec3(g * clamp((s.x + 0.010) / 0.03, -1.0, 1.0), 0.8));
		vec3 wc = gold * (0.35 + 0.95 * max(dot(wn, l), 0.0)) + vec3(1.0, 0.9, 0.6) * pow(max(dot(wn, normalize(vec3(-0.3, 0.45, 0.85))), 0.0), 14.0) * 0.45;
		vec3 fill = s.y < 0.5 ? mix(col, vec3(1.0, 0.93, 0.78), 0.45) : (s.y < 1.5 ? col * 0.42 + col * col * 0.2 : (s.y < 2.5 ? vec3(0.93, 0.86, 0.70) : vec3(0.92, 0.17, 0.07)));
		fill *= 0.80 + 0.35 * smoothstep(0.0, -0.09, s.x); fill += vec3(0.35) * smoothstep(0.03, 0.0, abs(dot(op.xy, vec2(0.6, 0.8)) - 0.12)) * 0.3;
		c = mix(c, wc, wire * (1.0 - rim)); c = mix(c, fill, smoothstep(px * 0.5, -px * 0.5, s.x + 0.006) * (1.0 - rim));
		glow = smoothstep(0.02, -0.01, s.x) * (1.0 - rim);
		// torchlight wanders over the gold
		float wa = fract((tq.x * 0.7 + tq.y) * 0.05 - clock * 0.06 - heat_t * 0.03); c += gold * smoothstep(0.045, 0.0, abs(wa - 0.5)) * (0.25 + 0.55 * max(rim, wire));
		c += (col * 0.6 + gold * 0.5) * glow * (0.10 * max(heat - 0.7, 0.0) * (0.4 + beat));
	}
	c *= fl;
	c *= 1.0 + 0.10 * piece;
	if (dying > 0.5) {
		float k = bk2.y; vec3 sand = vec3(0.86, 0.62, 0.34) * (0.55 + 0.5 * vnoise(op.xy * 11.0 + op.z * 9.0));
		float crumb = smoothstep(0.18, 0.5, k + 0.25 * (vnoise(tq * 7.0) - 0.5));
		c = in_ ? sand : mix(c, sand, crumb * 0.85);
		c += vec3(1.0, 0.72, 0.26) * (glow * 2.0 + 0.18) * smoothstep(0.0, 0.07, k) * (1.0 - smoothstep(0.22, 0.40, k));
	}
	float ar = armed * step(0.9, piece);
	if (ar > 0.0) {
		float g = fbm(tq * 3.0 + vec2(0.0, -clock * 2.4)) + e * 0.6;
		c = mix(c, mix(vec3(1.0, 0.24, 0.04), vec3(1.0, 0.82, 0.32), smoothstep(0.55, 0.9, g)) * (1.05 + 0.3 * sin(clock * 14.0)), ar * smoothstep(0.42, 0.60, g) * (1.0 - 0.7 * glow));
	}
	c = mix(c, inst.rgb * 1.6 + 0.35, turn * 0.8);
	vec3 alb = c, emi = vec3(0.0);
	block_end(alb, emi, op, on);
	ALBEDO = alb + emi;
}
