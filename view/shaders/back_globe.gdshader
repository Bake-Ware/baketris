shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// Inside a snow globe: a small town in the snow under a winter moon, a cable car, a pond on which penguins skate, a snowman who looks; the glass bends all
// of it towards its rim, and past the rim lies the dark room it stands in. What shakes it tilts the whole little world.
global uniform vec4 piece_at;
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float shake = 0.0;
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void ov(inout vec3 c, vec3 k, float d, float px) { c = mix(c, k, smoothstep(px, -px, d)); }
void houses(inout vec3 c, vec2 p, float px, float y0, float s, float seed, float far_) {      // a row of them along a hill
	float x = p.x / s, i = floor(x), h = ihash(vec2(i, seed)), h2 = ihash(vec2(i, seed + 1.0));
	if (h < 0.24) return;
	float gx = (i + 0.5) * s, g = y0 + 0.55 * sin(gx * 0.42 + seed) + 0.3 * sin(gx * 1.1 + seed);
	vec2 q = vec2((x - i - 0.5) * s, p.y - g + 0.25 * s) / s; float w = 0.30 + 0.08 * h2, hh = 0.42 + 0.35 * h2;
	float ro = max(q.y - hh - (w + 0.07 - abs(q.x)) * (0.9 + 0.5 * h), hh - 0.02 - q.y), wa = max(abs(q.x) - w, max(q.y - hh, -q.y));
	vec3 k = h2 < 0.25 ? vec3(0.42, 0.16, 0.17) : (h2 < 0.5 ? vec3(0.18, 0.30, 0.40) : (h2 < 0.75 ? vec3(0.46, 0.33, 0.17) : vec3(0.20, 0.33, 0.27)));
	float pp = px / s;
	ov(c, vec3(0.16, 0.13, 0.17), max(abs(q.x - w * 0.55) - 0.045, abs(q.y - hh - 0.26) - 0.14), pp);
	ov(c, mix(k, vec3(0.20, 0.26, 0.42), far_) * (0.75 + 0.35 * smoothstep(w, -w, q.x)), wa, pp);
	vec2 f = vec2(abs(q.x) - w * 0.48, q.y - hh * 0.52); float wi = bx(f, vec2(0.060, 0.075), 0.01), on_ = step(0.25, ihash(vec2(i * 3.0 + step(0.0, q.x), seed + floor(clock * 0.07 + h * 5.0))));
	ov(c, mix(vec3(0.07, 0.09, 0.17), vec3(1.0, 0.68, 0.26) * (1.0 + 0.2 * drive), on_), wi, pp);
	ov(c, vec3(0.84, 0.90, 1.0) * (0.72 + 0.28 * smoothstep(w, -w, q.x)) * mix(1.0, 0.8, far_), ro, pp);
	c += vec3(1.0, 0.55, 0.18) * exp(-length(f * vec2(1.0, 1.3)) * 7.0) * 0.16 * on_;
	// smoke
	if (h > 0.6 && q.y > hh + 0.36 && q.y < hh + 2.0) { float t = (q.y - hh - 0.36) / 1.6; float d = abs(q.x - w * 0.55 - 0.22 * t * sin(q.y * 4.0 - clock * 1.1 + h * 9.0) - 0.25 * t) - 0.05 - 0.13 * t; c = mix(c, vec3(0.62, 0.68, 0.84), smoothstep(0.06, -0.06, d) * (1.0 - t) * 0.40); }
}
vec3 town(vec2 p, float px) {
	vec3 c = mix(vec3(0.62, 0.42, 0.47), vec3(0.035, 0.070, 0.190), smoothstep(4.0, 17.5, p.y));
	c = mix(c, vec3(0.16, 0.24, 0.42), smoothstep(6.0, 11.0, p.y) * smoothstep(18.0, 11.0, p.y) * 0.45);
	vec2 q = p * 1.7, i = floor(q); float h = ihash(i); c += vec3(0.9, 0.95, 1.0) * step(h, 0.16) * smoothstep(0.13, 0.03, length(q - i - 0.5 - 0.3 * vec2(sin(h * 900.0), cos(h * 700.0)))) * (0.6 + 0.4 * sin(clock * 1.5 + h * 700.0)) * smoothstep(9.0, 14.0, p.y);
	vec2 m = (p - vec2(-13.0, 16.4)) * vec2(0.72, 1.0); c += vec3(0.55, 0.65, 0.95) * exp(-length(m) * 0.30) * 0.42; ov(c, vec3(1.0, 0.97, 0.88) * (0.88 + 0.12 * vnoise(m * 1.6)), length(m) - 1.60, px);
	// mountains
	float r = 9.8 + 3.0 * vnoise(vec2(p.x * 0.21, 3.0)) + 0.9 * vnoise(vec2(p.x * 0.8, 8.0)), e = p.y - r;
	vec3 mt = mix(vec3(0.20, 0.27, 0.47), vec3(0.62, 0.70, 0.90), smoothstep(-2.4 * vnoise(p * vec2(1.4, 0.7)) - 0.4, 0.0, e) * (0.5 + 0.5 * step(0.5, vnoise(vec2(p.x * 1.1 + p.y * 0.7, 2.0)))));
	ov(c, mix(mt, vec3(0.55, 0.45, 0.54), smoothstep(9.0, 5.0, p.y) * 0.6), e, px);
	// the cable car
	float cy = 13.4 + 0.10 * p.x + 0.006 * p.x * p.x; ov(c, vec3(0.08, 0.08, 0.14), abs(p.y - cy) - 0.035, px);
	float cx = 27.0 * sin(clock * 0.09 + heat_t * 0.012); vec2 g = p - vec2(cx, 13.4 + 0.10 * cx + 0.006 * cx * cx); float sw = 0.10 * sin(clock * 1.3) + 0.35 * shake * sin(clock * 7.0); g = vec2(g.x * cos(sw) - g.y * sin(sw), g.x * sin(sw) + g.y * cos(sw));
	ov(c, vec3(0.08, 0.08, 0.14), max(abs(g.x) - 0.05, abs(g.y + 0.55) - 0.55), px); ov(c, vec3(0.78, 0.15, 0.17), bx(g - vec2(0.0, -1.75), vec2(1.05, 0.72), 0.25), px); ov(c, vec3(1.0, 0.78, 0.38), bx(g - vec2(0.0, -1.55), vec2(0.85, 0.30), 0.08), px); ov(c, vec3(0.30, 0.06, 0.09), abs(abs(g.x) - 0.28) - 0.04 + step(0.30, abs(g.y + 1.55)), px); ov(c, vec3(0.9, 0.94, 1.0), bx(g - vec2(0.0, -0.98), vec2(0.95, 0.09), 0.08), px);
	// three hills, one before the other, and who lives on them
	for (int k = 0; k < 3; k++) {
		float f = float(k), y0 = 8.4 - 2.5 * f, hy = y0 + 0.55 * sin(p.x * 0.42 + f * 3.0) + 0.3 * sin(p.x * 1.1 + f * 3.0);
		houses(c, p, px, y0, 1.55 + 0.55 * f, f * 3.0, 0.6 - 0.3 * f);
		if (k == 1) houses(c, p + vec2(0.8, 0.0), px, y0 - 0.9, 1.8, 11.0, 0.3);
		vec3 sn = mix(vec3(0.50, 0.58, 0.82), vec3(0.80, 0.86, 1.0), smoothstep(-2.4, 0.0, p.y - hy)) * (0.70 + 0.12 * f) * (0.94 + 0.10 * vnoise(p * 1.3));
		sn += vec3(0.8) * step(0.988, ihash(floor(p * 7.0) + floor(clock * 2.0 + ihash(floor(p * 7.0)) * 5.0)));
		if (k < 2 || p.y > 1.2) ov(c, sn, p.y - hy, px); 
		// firs
		float tx = p.x / 1.15, ti = floor(tx), th = ihash(vec2(ti, f + 20.0)); if (th > 0.62) { float gx = (ti + 0.5) * 1.15, gy = y0 + 0.55 * sin(gx * 0.42 + f * 3.0) + 0.3 * sin(gx * 1.1 + f * 3.0) - 0.4; vec2 t = vec2(p.x - gx, (p.y - gy) / (1.1 + 1.2 * th)); if (t.y > 0.0 && t.y < 1.0) { float st = fract(t.y * 4.0), w = 0.50 * (1.02 - t.y) * (0.65 + 0.35 * (1.0 - st)); ov(c, mix(vec3(0.05, 0.17, 0.20), vec3(0.85, 0.92, 1.0), step(0.60, 1.0 - st) * 0.0 + smoothstep(0.35, 0.0, st) * 0.75), abs(t.x) - w, px); } }
	}
	// the frozen pond and its skaters
	float ic = length((p - vec2(9.0, 0.6)) * vec2(0.115, 0.62)) - 1.0;
	ov(c, vec3(0.86, 0.92, 1.0), ic - 0.10, px);
	if (ic < 0.0) { c = mix(vec3(0.26, 0.42, 0.62), vec3(0.50, 0.66, 0.84), vnoise(p * vec2(0.6, 3.0))) + vec3(0.35) * smoothstep(0.02, 0.0, abs(fract(p.x * 0.21 + p.y * 0.5 + 0.2 * sin(p.x)) - 0.5) - 0.01); c += vec3(0.9, 0.6, 0.3) * 0.14 * smoothstep(0.4, 0.7, vnoise(vec2(p.x * 1.5, 1.0))); }
	for (int k = 0; k < 2; k++) {
		float f = float(k), t = clock * (0.75 + 0.2 * f) + heat_t * 0.35 + f * 2.6; vec2 at = vec2(13.6 - 1.0 * f + (3.6 - 1.3 * f) * sin(t), 0.55 + 0.55 * cos(t) - 0.25 * f); float dirn = cos(t) > 0.0 ? 1.0 : -1.0;
		vec2 b = (p - at) / 0.82; float le = -0.16 * cos(t) + 0.6 * shake * sin(clock * 11.0 + f); b = vec2(b.x * cos(le) - b.y * sin(le), b.x * sin(le) + b.y * cos(le));
		ov(c, vec3(0.16, 0.26, 0.42), length((p - at - vec2(0.0, -0.02)) * vec2(1.0, 4.0)) - 0.62, px * 3.0);
		ov(c, vec3(1.0, 0.55, 0.10), length((vec2(abs(b.x) - 0.24, b.y - 0.05)) * vec2(1.0, 2.0)) - 0.20, px); ov(c, vec3(0.035, 0.045, 0.085), length((b - vec2(0.0, 0.95)) * vec2(1.35, 0.88)) - 0.83, px); ov(c, vec3(0.94, 0.96, 1.0), length((b - vec2(0.07 * dirn, 0.80)) * vec2(1.7, 0.98)) - 0.70, px);
		float fl = 0.3 + 0.25 * sin(t * 4.0); for (int s = -1; s <= 1; s += 2) ov(c, vec3(0.035, 0.045, 0.085), sg(b, vec2(0.52 * float(s), 1.15), vec2((0.72 + fl) * float(s), 0.62 + fl)) - 0.10, px);
		ov(c, k == 0 ? vec3(0.90, 0.16, 0.22) : vec3(0.12, 0.60, 0.60), min(bx(b - vec2(0.0, 1.30), vec2(0.50, 0.10), 0.08), bx(b - vec2(-0.42 * dirn - 0.15 * sin(t * 5.0), 1.12), vec2(0.10, 0.26), 0.05)), px);
		ov(c, vec3(0.98), length(vec2(abs(b.x - 0.10 * dirn) - 0.17, b.y - 1.55)) - 0.115, px); ov(c, vec3(0.02), length(vec2(abs(b.x - 0.13 * dirn) - 0.17, b.y - 1.55)) - 0.06, px); ov(c, vec3(1.0, 0.60, 0.10), length((b - vec2(0.18 * dirn, 1.40)) * vec2(1.0, 1.9)) - 0.12, px);
	}
	// the snowman
	vec2 s = p - vec2(-15.3, -0.1); float ti = 0.05 * sin(clock * 0.8) + 0.22 * shake * sin(clock * 9.0); s = vec2(s.x * cos(ti) - s.y * sin(ti), s.x * sin(ti) + s.y * cos(ti));
	if (abs(s.x) < 4.5 && s.y < 9.0) {
		vec3 sn = vec3(0.90, 0.94, 1.0);
		for (int k = -1; k <= 1; k += 2) { float f = float(k); vec2 a0 = vec2(1.2 * f, 3.6), a1 = vec2(2.9 * f, 4.7 + 0.4 * sin(clock * 1.6 + f) * (0.4 + beat * min(heat, 1.0))); ov(c, vec3(0.20, 0.11, 0.07), min(sg(s, a0, a1) - 0.09, min(sg(s, a1, a1 + vec2(0.35 * f, 0.45)), sg(s, a1, a1 + vec2(0.55 * f, 0.02))) - 0.06), px); }
		for (int k = 0; k < 3; k++) { float f = float(k); vec2 b = s - vec2(0.0, 1.35 + 2.15 * f - 0.14 * f * f); float r = 1.75 - 0.40 * f, d = length(b * vec2(0.95, 1.0)) - r; ov(c, sn * (0.66 + 0.38 * smoothstep(-r, r, b.y - b.x * 0.8)) + vec3(0.10, 0.04, 0.0) * smoothstep(0.4, -1.0, b.y / r), d, px); }
		for (int k = 0; k < 3; k++) ov(c, vec3(0.05), length(s - vec2(0.05, 2.6 + 0.62 * float(k))) - 0.13, px);
		vec2 h = s - vec2(0.0, 5.15); vec2 look = clamp(vec2(piece_at.x + 15.3, piece_at.y - 5.0) * 0.02, vec2(-0.12), vec2(0.12));
		ov(c, vec3(0.10, 0.52, 0.52) * (0.8 + 0.3 * step(0.5, fract(h.x * 2.2))), min(bx(h - vec2(0.0, -0.95), vec2(1.0, 0.24), 0.2), bx(h - vec2(0.62, -1.6), vec2(0.24, 0.75), 0.08)), px);
		for (int k = -1; k <= 1; k += 2) { vec2 e = h - vec2(0.36 * float(k), 0.22) - look; ov(c, vec3(0.03), length(e * vec2(1.0, 0.85)) - 0.14, px); ov(c, vec3(1.0), length(e - vec2(-0.04, 0.06)) - 0.045, px); }
		vec2 no = h - look * 1.5; ov(c, vec3(1.0, 0.45, 0.08), max(abs(no.y + 0.05) - 0.15 * (1.0 - no.x / 0.95), max(-no.x - 0.05, no.x - 0.95)), px);
		ov(c, vec3(0.05), max(abs(h.y + 0.38 - 0.45 * h.x * h.x) - 0.045, abs(h.x) - 0.42), px);
		vec2 ha = h - vec2(0.0, 0.85 + 0.9 * exp(-boom_t * 1.6) * step(boom_t, 3.0)); ov(c, vec3(0.075, 0.07, 0.11), min(bx(ha, vec2(1.15, 0.13), 0.08), bx(ha - vec2(0.0, 0.75), vec2(0.72, 0.72), 0.1)), px); ov(c, vec3(0.90, 0.68, 0.20), bx(ha - vec2(0.0, 0.28), vec2(0.72, 0.13), 0.02), px); ov(c, vec3(0.93, 0.97, 1.0), bx(ha - vec2(0.0, 1.48), vec2(0.74, 0.10), 0.09), px);
	}
	// light on the evening's snow with the energy; golden in OVERDRIVE
	c = pow(max(c, vec3(0.0)), vec3(1.22)) * 1.06;
	c += vec3(1.0, 0.62, 0.22) * drive * (0.10 + 0.08 * beat) * smoothstep(12.0, 2.0, p.y);
	if (drive > 0.01) {                                                                  // OVERDRIVE: a storm of gold under the glass, round and round, and fireworks over the town
		vec2 w = p - vec2(0.0, 9.0); float a = atan(w.y, w.x), rr = length(w * vec2(0.8, 1.0)), sp = fbm(vec2(a * 1.9 + rr * 0.30 - clock * 0.9, rr * 0.42 - clock * 0.12)); c = mix(c, mix(vec3(0.10, 0.03, 0.16), vec3(0.95, 0.46, 0.10), smoothstep(0.42, 0.72, sp)), drive * (0.30 + 0.42 * smoothstep(0.45, 0.70, sp)) * smoothstep(4.0, 11.0, p.y));
		for (int k = 0; k < 5; k++) { float f = float(k), t = clock * 0.55 + f * 0.2, n = floor(t), u = fract(t); vec2 at = vec2((ihash(vec2(n, f)) < 0.5 ? -1.0 : 1.0) * (9.5 + 6.5 * ihash(vec2(n, f + 9.0))), 12.0 + 6.0 * ihash(vec2(n, f + 3.0))), q = p - at + vec2(0.0, 1.2 * u * u); float r0 = 3.2 * (1.0 - pow(1.0 - u, 3.0)), an = atan(q.y, q.x) / 6.2832 * 18.0, l = length(q);
			vec3 k3 = f < 2.0 ? vec3(1.0, 0.75, 0.30) : (f < 4.0 ? vec3(0.40, 0.90, 1.0) : vec3(1.0, 0.45, 0.60)); c += k3 * drive * (1.0 - u) * (1.0 - u) * 2.2 * smoothstep(0.42, 0.10, abs(fract(an) - 0.5)) * smoothstep(r0, r0 - 0.15, l) * smoothstep(r0 * 0.35, r0, l); }
	}
	return c;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	const vec2 C = vec2(0.0, 10.7), R = vec2(19.3, 13.4);
	vec2 u = (p - C) / R; float d = length(u), an = atan(u.y, u.x);
	float px = fwidth(p.x) * 1.1;
	vec3 c;
	if (d < 1.0) {
		float b = smoothstep(0.62, 1.0, d);
		float til = 0.05 * shake * sin(clock * 6.0);
		vec2 q = (p - C) * (1.0 + 0.40 * b * b * b);                   // the glass bends it
		q = vec2(q.x * cos(til) - q.y * sin(til), q.x * sin(til) + q.y * cos(til)) + C;
		c = town(q, px * (1.0 + 2.0 * b));
		c = mix(c, c * vec3(0.55, 0.70, 1.0) + vec3(0.02, 0.04, 0.08), b * b * 0.8);
		// what the glass mirrors: a window of the room, the lamp, its bright rim
		vec2 w = u - vec2(-0.66, 0.52); w = vec2(w.x * 0.78 + w.y * 0.62, w.y * 0.78 - w.x * 0.62); float wi = max(abs(w.x) - 0.17, abs(w.y) - 0.085); wi = max(wi, 0.008 - min(abs(w.x), abs(w.y - 0.0)));
		c += vec3(0.75, 0.85, 1.0) * smoothstep(0.012, -0.012, wi) * 0.13;
		c += vec3(0.80, 0.90, 1.0) * smoothstep(0.022, 0.0, abs(d - 0.93)) * (0.10 + 0.40 * pow(max(cos(an - 2.4), 0.0), 3.0) + 0.25 * pow(max(cos(an + 0.7), 0.0), 6.0));
		c += vec3(0.90, 0.95, 1.0) * smoothstep(0.975, 1.0, d) * 0.35;
	} else {
		// the room: dark, the lights of an evening out of focus; the foot it stands on
		c = mix(vec3(0.050, 0.026, 0.030), vec3(0.020, 0.014, 0.030), smoothstep(-2.0, 22.0, p.y));
		for (int k = 0; k < 2; k++) { vec2 q = p / (3.4 - float(k)) + float(k) * 5.0, i = floor(q); float h = ihash(i + 3.0); float r = length(q - i - 0.5 - 0.15 * vec2(sin(h * 90.0), cos(h * 70.0))); c += mix(vec3(1.0, 0.50, 0.16), vec3(0.95, 0.75, 0.45), h) * step(0.55, h) * smoothstep(0.30, 0.27, r) * (0.10 + 0.05 * sin(clock * 0.8 + h * 50.0)); }
		c *= 1.0 - 0.6 * smoothstep(1.10, 1.0, d);
		c += vec3(0.35, 0.45, 0.70) * smoothstep(1.035, 1.0, d) * 0.55;
	}
	if (p.y < 0.4) {                                                   // the foot: turned wood, a brass band, stars cut in it
		float w = 12.8 + 1.6 * smoothstep(0.0, -1.6, p.y) , f = max(abs(p.x) - w, p.y + 0.85 + p.x * p.x * 0.004);
		float n = vnoise(vec2(p.x * 0.6, p.y * 14.0)), x = p.x / w; vec3 wo = mix(vec3(0.17, 0.060, 0.030), vec3(0.36, 0.15, 0.062), n) * (0.35 + 0.9 * sqrt(max(1.0 - x * x, 0.0)));
		wo *= 0.75 + 0.6 * smoothstep(-1.6, -0.9, p.y) ; ov(c, wo, f, px);
		if (f < 0.0) { float bb = abs(p.y + 1.75 + p.x * p.x * 0.004) - 0.20; ov(c, vec3(1.0, 0.72, 0.28) * (0.35 + 0.75 * pow(abs(sin(x * 4.0 + 0.6)), 3.0)), bb, px); }
	}
	c *= mix(vec3(1.0), vec3(1.15, 0.62, 0.66), mood.x * 0.5);
	ALBEDO = shown(c);
}
