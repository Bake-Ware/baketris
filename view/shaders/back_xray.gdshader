shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A dark room with films hung before light: somebody breathes on the left, heart and all, and has swallowed something again; on the right sits a cat that has too, and wags its
// tail; above them a hand that waves and a fish. In OVERDRIVE false colours, and they dance.
uniform float boom_t = 99.0;
uniform float clear_t = 99.0;
uniform float drive = 0.0;
uniform float energy = 0.0;
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float bone(float d, float r) { float q = d / r; return q >= 1.0 ? 0.0 : smoothstep(1.0, 0.82, q) * (0.34 + 0.16 * sqrt(1.0 - q * q) + 0.36 * smoothstep(0.30, 0.86, q)); }
float full(float d, float s) { return smoothstep(s, -s, d); }
float lng(vec2 p, vec2 a, vec2 b, float r) { float t = clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0), k = abs(t - 0.5) * 2.0; return bone(length(p - mix(a, b, t)), r * (0.72 + 0.55 * k * k * k)); }
// what they swallow: a key, a spoon, a duck for the bath, a bell
float thing(vec2 q, int k) {
	float d; if (k == 0) { d = abs(length(q - vec2(0.0, 0.55)) - 0.27) - 0.09; d = min(d, bx(q - vec2(0.0, -0.20), vec2(0.075, 0.52), 0.02)); d = min(d, bx(q - vec2(0.16, -0.55), vec2(0.14, 0.06), 0.01)); d = min(d, bx(q - vec2(0.14, -0.34), vec2(0.12, 0.055), 0.01)); }
	else if (k == 1) { d = (length((q - vec2(0.0, 0.62)) * vec2(1.45, 1.0)) - 0.36) * 0.8; d = min(d, bx(q - vec2(0.0, -0.30), vec2(0.06 + 0.05 * smoothstep(-0.4, -0.9, q.y), 0.62), 0.05)); }
	else if (k == 2) { d = length((q - vec2(0.05, -0.20)) * vec2(0.72, 1.0)) - 0.38; d = min(d, length(q - vec2(-0.28, 0.32)) - 0.27); d = min(d, bx(q - vec2(-0.62, 0.27), vec2(0.13, 0.055), 0.04)); d = max(d, -(length(q - vec2(-0.34, 0.38)) - 0.055)); }
	else { d = max(length(q * vec2(1.0, 0.9)) - 0.45, -q.y - 0.30); d = min(d, bx(q - vec2(0.0, -0.32), vec2(0.52, 0.07), 0.05)); d = min(d, length(q - vec2(0.0, -0.45)) - 0.12); d = min(d, abs(length(q - vec2(0.0, 0.58)) - 0.11) - 0.04); }
	return smoothstep(0.03, -0.03, d);
}
vec2 torso(vec2 q) {                                                       // x bone and flesh, y metal
	float D = 0.0, br = 0.5 + 0.5 * sin(clock * 0.9 + heat_t * 0.25), sway = drive * 0.30 * sin(clock * 5.2) ; q.x -= sway * smoothstep(-6.0, 6.0, q.y); float ax = abs(q.x), w0 = 2.55 + 0.10 * br;
	// flesh, lungs, heart
	float body = max(ax - (2.75 - 0.35 * smoothstep(0.0, -3.5, q.y) + 0.35 * smoothstep(2.5, 4.2, q.y)) - 0.05 * br, q.y - 4.75 + 0.55 * ax * 0.6); body = min(body, bx(q - vec2(0.0, 5.6), vec2(0.72, 1.6), 0.4)); D += 0.17 * full(body, 0.22);
	vec2 lu = vec2(ax - 1.22, q.y - 1.35); D -= 0.10 * full(length(lu * vec2(1.0, 0.50)) - 1.02 - 0.08 * br, 0.25);
	float hb = pow(max(sin(clock * 3.4 + heat_t * 0.9), 0.0), 8.0) + 0.5 * pow(max(sin(clock * 3.4 + heat_t * 0.9 - 0.9), 0.0), 8.0); vec2 he = q - vec2(0.55, 0.55); D += (0.20 + 0.12 * hb) * full(length(he * vec2(0.85, 0.75 + 0.25 * he.x)) - 0.86 - 0.13 * hb, 0.16);
	// the spine
	float sp = (fract(q.y * 1.75) - 0.5) / 1.75; if (q.y > -5.6 && q.y < 6.3) { D += bone(length(vec2(max(ax - 0.17, 0.0), max(abs(sp) - 0.13, 0.0))), 0.16) * 0.75 + bone(sg(vec2(ax, sp), vec2(0.25, 0.02), vec2(0.56, 0.06)), 0.075) * 0.5; }
	// ribs
	for (int i = 0; i < 8; i++) { float f = float(i), y0 = 3.75 - 0.70 * f, w = (1.35 + 1.25 * sin(min(f * 0.24 + 0.32, 1.57))) * (w0 / 2.55); float x = ax / w; if (x < 1.0) { float yc = y0 + 0.42 * sin(x * 2.4) - 1.05 * x * x * (0.55 + 0.05 * f), sl = 1.0 / sqrt(1.0 + pow((0.42 * 2.4 * cos(x * 2.4) - 2.1 * x * (0.55 + 0.05 * f)) / w, 2.0)); D += bone(abs(q.y - yc) * sl, 0.135) * smoothstep(0.08, 0.22, x) * 0.62; float yf = y0 - 1.15 + 0.75 * x * x; D += bone(abs(q.y - yf), 0.11) * smoothstep(0.30, 0.55, x) * step(f, 5.5) * 0.28; } }
	D += lng(vec2(ax, q.y), vec2(0.30, 4.25), vec2(2.75, 4.65), 0.15) * 0.8;
	// the hip
	vec2 h = vec2(ax, q.y + 4.9); { vec2 g = h - vec2(1.22, 0.45); g = vec2(g.x * 0.86 + g.y * 0.50, g.y * 0.86 - g.x * 0.50); D += bone(length(g * vec2(1.0, 0.66)), 0.92) * 0.70; vec2 g2 = h - vec2(0.98, -0.85); D += bone(abs(length(g2 * vec2(1.0, 0.86)) - 0.42), 0.17) * 0.8; }
	// what went down
	float t = fract(clock * 0.028 + heat_t * 0.002) , n = floor(clock * 0.028 + heat_t * 0.002); int k = int(ihash(vec2(n, 7.0)) * 3.99); float dn = smoothstep(0.02, 0.42, t); vec2 at = vec2(0.35 * smoothstep(0.7, 1.0, dn) * 1.6 + 0.10 * sin(dn * 22.0), mix(6.8, -2.45, dn) + 0.10 * hb); float ro = 0.5 * sin(dn * 12.0) + 0.9 * smoothstep(0.75, 1.0, dn) + 0.08 * sin(clock); vec2 o = q - at; o = vec2(o.x * cos(ro) - o.y * sin(ro), o.x * sin(ro) + o.y * cos(ro));
	return vec2(D, thing(o / 1.05, k) * smoothstep(1.0, 0.97, t));
}
vec2 cat(vec2 q) {
	float D = 0.0, br = 0.5 + 0.5 * sin(clock * 1.3), t = clock * 1.7 + heat_t * 0.4; q.x += drive * 0.25 * sin(clock * 5.2 + q.y * 0.4); q.y += drive * 0.15 * abs(sin(clock * 5.2));
	// flesh: a pear, a head, ears, tail
	vec2 h = q - vec2(-0.75, 3.35 + 0.05 * br); float fl = length((q - vec2(0.45, -0.9)) * vec2(0.80, 0.56)) - 1.75 - 0.04 * br; fl = min(fl, length(h * vec2(0.92, 1.05)) - 1.32); fl = min(fl, sg(q, vec2(-0.55, 2.4), vec2(0.0, 1.0)) - 1.0);
	for (int s = -1; s <= 1; s += 2) { vec2 e = h - vec2(0.80 * float(s), 1.05); fl = min(fl, max(abs(e.x + 0.18 * float(s) * e.y) * 1.5 + e.y * 0.85 - 0.62, -e.y - 0.6)); }
	vec2 p0 = vec2(1.9, -3.3); for (int i = 0; i < 9; i++) { float f = float(i), an = -0.3 + 0.30 * f + 0.35 * sin(t - f * 0.45) * (0.2 + 0.1 * f); vec2 p1 = p0 + 0.62 * vec2(cos(an), sin(an)); if (i > 4) p1 = p0 + 0.55 * vec2(cos(an) , sin(an)); fl = min(fl, sg(q, p0, p1) - 0.24); D += lng(q, p0 + (p1 - p0) * 0.10, p1 - (p1 - p0) * 0.10, 0.105) * 0.8; p0 = p1; }
	D += 0.17 * full(fl, 0.16);
	// skull, eyes, teeth
	D += bone(length(h * vec2(1.0, 1.12)), 1.02) * 0.95; D += bone(length((h - vec2(-0.35, -0.62)) * vec2(0.9, 1.4)), 0.52) * 0.5; vec2 look = vec2(0.05 * sin(clock * 0.6), 0.0); for (int s = -1; s <= 1; s += 2) { float e = length(h - vec2(-0.25 + 0.42 * float(s), 0.02) - look); D = mix(D, 0.10, smoothstep(0.30, 0.25, e)); D += 0.4 * smoothstep(0.05, 0.0, abs(e - 0.31)); } D += 0.5 * step(abs(h.x + 0.35), 0.34) * step(abs(h.y + 0.80), 0.09 * (1.0 - abs(fract(h.x * 5.0) - 0.5) * 1.6));
	// backbone, ribs, legs
	vec2 s0 = vec2(-0.25, 2.35); for (int i = 0; i < 11; i++) { float f = float(i + 1) / 11.0; vec2 s1 = vec2(-0.25 + 2.35 * sin(f * 1.75) * (1.0 - 0.1 * f), 2.35 - 5.6 * f); D += bone(length((q - 0.5 * (s0 + s1)) * vec2(1.0, 1.0)), 0.235) * 0.75; if (i > 1 && i < 8) { vec2 m = 0.5 * (s0 + s1); float rl = 1.25 + 0.35 * sin(float(i) * 0.45); vec2 r = q - m; float yc = -0.22 * r.x * r.x * 0.35 - 0.10 * abs(r.x) - 0.32 * sin(clamp(-r.x / rl, 0.0, 1.0) * 1.57) * 1.7; if (r.x < 0.0 && r.x > -rl * 1.45) D += bone(abs(r.y - yc) * 0.86, 0.105) * 0.62; } s0 = s1; }
	D += lng(q, vec2(0.15, 0.9), vec2(-0.75, -0.9), 0.17) + lng(q, vec2(-0.75, -1.05), vec2(-0.95, -3.2), 0.13) + lng(q, vec2(0.55, 0.7), vec2(-0.10, -1.0), 0.15) * 0.6 + lng(q, vec2(-0.10, -1.1), vec2(-0.25, -3.2), 0.12) * 0.6; D += lng(q, vec2(1.75, -2.6), vec2(0.35, -1.75), 0.19) + lng(q, vec2(0.30, -1.85), vec2(1.45, -3.2), 0.15); D += lng(q, vec2(1.45, -3.42), vec2(0.20, -3.5), 0.12); for (int i = 0; i < 3; i++) D += bone(length(q - vec2(-1.08 - 0.19 * float(i), -3.36 - 0.05 * float(i))), 0.13) * 0.9;
	vec2 o = q - vec2(0.35, -0.55 + 0.05 * br); float ro = 0.35 * sin(clock * 0.8); o = vec2(o.x * cos(ro) - o.y * sin(ro), o.x * sin(ro) + o.y * cos(ro)); return vec2(D, thing(o / 0.75, int(ihash(vec2(floor(clock * 0.021), 2.0)) * 3.99)));
}
float hand(vec2 q) {
	float D = 0.0, wv = 0.22 * sin(clock * (clear_t < 2.0 ? 9.0 : 1.6)); q = vec2(q.x * cos(wv) - q.y * sin(wv), q.x * sin(wv) + q.y * cos(wv)); float fl = length((q - vec2(0.0, -0.3)) * vec2(1.0, 0.85)) - 0.78;
	for (int i = 0; i < 5; i++) { float f = float(i) - 2.0, an = i == 0 ? 0.95 : -0.17 * f + 0.02, L = i == 0 ? 0.62 : 1.0 - 0.10 * abs(f - 0.0); vec2 d = vec2(-sin(an), cos(an)) * L, b = vec2(0.27 * f, i == 0 ? -0.75 : -0.35 - 0.04 * f * f); b += d * 0.12; vec2 p1 = b + d * 0.62, p2 = p1 + d * 0.46, p3 = p2 + d * 0.33; D += lng(q, b, p1 - d * 0.05, 0.10) * 0.9 + lng(q, p1 + d * 0.03, p2 - d * 0.04, 0.085) * 0.9 + lng(q, p2 + d * 0.03, p3, 0.07) * 0.9; fl = min(fl, sg(q, b, p3) - 0.165); }
	for (int i = 0; i < 6; i++) { vec2 c = vec2(-0.26 + 0.26 * float(i % 3), -0.78 - 0.21 * float(i / 3)); D += bone(length(q - c), 0.13) * 0.8; } D += lng(q, vec2(-0.16, -1.12), vec2(-0.18, -2.2), 0.13) + lng(q, vec2(0.17, -1.12), vec2(0.17, -2.2), 0.11); fl = min(fl, bx(q - vec2(0.0, -1.6), vec2(0.38, 0.75), 0.2)); return D + 0.17 * full(fl, 0.08);
}
float fish(vec2 q) {
	q.y += 0.12 * sin(q.x * 1.3 - clock * 2.2); float w = 0.86 * sqrt(max(1.0 - pow((q.x + 0.35) / 1.75, 2.0), 0.0)), D = 0.15 * full(abs(q.y) - w, 0.07) * step(q.x, 1.5); D += 0.15 * full(max(abs(q.y) - (q.x - 1.15) * 0.85, max(q.x - 2.1, 1.2 - q.x)), 0.06); D += bone(length((q - vec2(-1.40, 0.0)) * vec2(1.0, 0.9)), 0.52); D = mix(D, 0.1, smoothstep(0.17, 0.13, length(q - vec2(-1.52, 0.13)))); if (q.x > -0.9 && q.x < 1.6) { D += bone(abs(q.y), 0.075) * 0.9; float s = q.x - abs(q.y) * 0.35, r = abs(fract(s * 3.6) - 0.5) / 3.6; D += bone(r, 0.05) * step(abs(q.y), w * 0.86) * step(q.x, 1.15) * 0.8; } if (q.x > 1.5) D += bone(abs(abs(q.y) - (q.x - 1.45) * 0.72), 0.06) * step(q.x, 2.1) + bone(abs(q.y), 0.05) * step(q.x, 2.0); return D;
}
vec3 look_(float D, float M, vec2 p, float lit, float wrm) {               // the film before its light
	D = max(D, 0.0); float g = 0.93 + 0.14 * ihash(floor(p * 24.0)); vec3 c = mix(vec3(0.004, 0.022, 0.050), vec3(0.90, 1.18, 1.28), pow(clamp(D, 0.0, 1.15), 1.75)); vec3 f = D < 0.18 ? mix(vec3(0.05, 0.0, 0.16), vec3(0.62, 0.02, 0.40), D / 0.18) : (D < 0.5 ? mix(vec3(0.62, 0.02, 0.40), vec3(1.0, 0.42, 0.04), (D - 0.18) / 0.32) : mix(vec3(1.0, 0.42, 0.04), vec3(1.0, 1.0, 0.55), clamp((D - 0.5) / 0.5, 0.0, 1.0)));
	c = mix(c, f, wrm); c = mix(c, vec3(1.9, 1.9, 1.8), M); return c * g * lit;
}
void ov(inout vec3 c, vec3 k, float d, float px) { c = mix(c, k, smoothstep(px, -px, d)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.1;
	// the wall: dark tiles, the light of the films on it
	vec3 c = vec3(0.010, 0.020, 0.030); vec2 tl = abs(fract(p / 1.6) - 0.5); c *= 1.0 - 0.45 * smoothstep(0.47, 0.49, max(tl.x, tl.y)); c *= 0.8 + 0.4 * ihash(floor(p / 1.6));
	float bl = boom_t < 2.2 ? step(0.45, fract(boom_t * 6.0 + 0.2)) * step(0.15, boom_t) * 0.8 + 0.2 * smoothstep(1.0, 2.2, boom_t) : 1.0; float fla = 1.0 + 0.05 * beat * heat;
	const vec4 F[4] = { vec4(-15.4, 8.4, 3.35, 6.9), vec4(15.5, 7.4, 3.35, 5.3), vec4(-15.4, 18.75, 2.0, 2.55), vec4(15.5, 16.6, 2.9, 1.85) };
	for (int k = 0; k < 4; k++) {
		vec4 f = F[k]; vec2 q = p - f.xy; float d = bx(q, f.zw + 0.42, 0.15); float n = 0.94 + 0.06 * step(0.15, vnoise(vec2(clock * 6.0, float(k) * 7.0))), lit = bl * n * fla;
		c += mix(vec3(0.20, 0.55, 0.75), vec3(0.9, 0.25, 0.35), drive * 0.8) * exp(-max(d, 0.0) * 0.75) * 0.16 * lit;
		if (d < px) {
			ov(c, vec3(0.16, 0.19, 0.22) * (0.6 + 0.6 * smoothstep(-f.w, f.w, q.y)), d, px); ov(c, vec3(0.72, 0.95, 1.05) * lit * 0.95, bx(q, f.zw + 0.22, 0.06), px);
			vec2 r = q; float cor = max(abs(q.x) + abs(q.y) - f.z - f.w + 0.45, bx(q, f.zw, 0.12)); vec2 i = k == 0 ? torso(q * 0.92 + vec2(0.0, -0.2)) : (k == 1 ? cat(q * 1.03 + vec2(0.35, 0.35)) : (k == 2 ? vec2(hand(q * 0.93 - vec2(0.0, 0.10)), 0.0) : vec2(fish(q * 0.82), 0.0)));
			vec3 fl = look_(i.x, i.y, p, lit, drive * 0.9); fl += vec3(0.05, 0.14, 0.19) * smoothstep(0.9, 0.0, abs(cor)) * 0.35; ov(c, fl, cor, px);
			for (int s = -1; s <= 1; s += 2) { vec2 u = q - vec2(f.z * 0.55 * float(s), f.w + 0.12); ov(c, vec3(0.62, 0.66, 0.70) * (0.5 + 0.7 * smoothstep(-0.3, 0.3, u.y)), bx(u, vec2(0.30, 0.34), 0.06), px); ov(c, vec3(0.16), bx(u + vec2(0.0, 0.16), vec2(0.22, 0.03), 0.02), px); }
		}
	}
	// a bench with the counter on it: a needle that knows the energy, lamps
	if (p.y < 0.75) { c = mix(vec3(0.030, 0.045, 0.055), vec3(0.075, 0.105, 0.120), smoothstep(-2.4, 0.7, p.y)); c = mix(c, vec3(0.22, 0.32, 0.36), smoothstep(px, -px, abs(p.y - 0.66) - 0.07)); }
	for (int k = 0; k < 2; k++) {
		vec2 q = p - vec2(k == 0 ? -9.2 : 9.4, 0.85); ov(c, vec3(0.115, 0.150, 0.150) * (0.7 + 0.3 * smoothstep(-1.4, 1.4, q.y)), bx(q, vec2(2.0, 1.35), 0.22), px); vec2 u = q - vec2(-0.45, -0.55); float l = length(u);
		ov(c, vec3(0.92, 0.86, 0.62) * 0.75, max(l - 1.45, -u.y), px); float an = atan(u.x, u.y); ov(c, vec3(0.05), max(abs(l - 1.18) - 0.09, abs(fract(an * 5.0) - 0.5) - 0.10) + step(1.1, abs(an)), px); ov(c, vec3(0.85, 0.10, 0.05), max(abs(l - 1.32) - 0.05, max(0.45 - an, an - 1.15)), px);
		float na = -1.05 + 1.9 * clamp(energy + 0.10 * beat + 0.06 * (vnoise(vec2(clock * 6.0, float(k))) - 0.5), 0.0, 1.05); ov(c, vec3(0.04), sg(u, vec2(0.0), 1.25 * vec2(sin(na), cos(na))) - 0.035, px); ov(c, vec3(0.08), l - 0.14, px);
		for (int i = 0; i < 3; i++) { vec2 e = q - vec2(1.45, 0.75 - 0.72 * float(i)); float o = step(float(i) * 0.33 + 0.05, energy + 0.2 * beat); vec3 k3 = i == 0 ? vec3(0.2, 1.0, 0.45) : (i == 1 ? vec3(1.0, 0.7, 0.12) : vec3(1.0, 0.15, 0.10)); ov(c, k3 * (0.12 + 1.1 * o), length(e) - 0.19, px); c += k3 * o * exp(-length(e) * 3.0) * 0.25; }
	}
	c += vec3(0.75, 0.95, 1.05) * (boom_t < 0.5 ? exp(-boom_t * 9.0) * 0.8 : 0.0); c *= mix(vec3(1.0), vec3(1.25, 0.50, 0.45), mood.x * 0.5);
	ALBEDO = shown(c);
}
