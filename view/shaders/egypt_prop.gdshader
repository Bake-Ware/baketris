shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "egypt.gdshaderinc"
// kind 0: the coffin on end, its lid, and who lives in it; 1: the black dog that keeps watch, on its shrine; 2: a torch on the wall
global uniform vec4 piece_at;
uniform int kind = 0;
uniform float open_ = 0.0;
uniform float seed_ = 0.0;
uniform float torch = 1.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k, m / max(a + m - a * m, 0.0001)); a = a + m - a * m; }
float body(vec2 p) {                                       // the coffin's outline; p.y 0..13
	float y = p.y, w = y > 10.0 ? 1.55 * sqrt(max(1.0 - pow((y - 10.9) / 1.75, 2.0), 0.0)) : mix(1.45, 2.35, smoothstep(0.6, 7.6, y)) - 1.25 * smoothstep(8.3, 9.9, y) + 0.35 * smoothstep(9.5, 10.0, y);
	return max(abs(p.x) - w, -y) * 0.9;
}
void fragment() {
	vec3 c = vec3(0.0), gold = vec3(1.0, 0.62, 0.16), lap = vec3(0.035, 0.12, 0.34), red = vec3(0.62, 0.10, 0.05), tur = vec3(0.07, 0.46, 0.44); float a = 0.0;
	if (kind == 0) {
		vec2 p = vec2((UV.x - 0.5) * 11.0, (1.0 - UV.y) * 14.0 - 0.6); float px = fwidth(p.x) * 1.2;
		ov(c, a, vec3(0.0), length((p - vec2(0.0, 0.1)) * vec2(0.33, 1.6)) - 1.0, px * 8.0, 0.55);
		ov(c, a, vec3(0.30, 0.16, 0.07) * (0.6 + 0.6 * smoothstep(-0.4, 0.4, p.y)), bx(p - vec2(0.0, 0.0), vec2(3.0, 0.42), 0.05), px, 1.0);
		float d = body(p - vec2(0.0, 0.3));
		if (open_ > 0.001) {
			ov(c, a, gold * 0.4, d - 0.16, px, 1.0);
			ov(c, a, mix(vec3(0.16, 0.06, 0.02), vec3(1.0, 0.70, 0.24), open_ * (0.55 + 0.25 * sin(clock * 3.0)) * exp(-length(p - vec2(0.0, 6.5)) * 0.10)), d, px, 1.0);
			// who lives in it: all wound up, two bright eyes, a loose end; leans out to look
			vec2 m = p - vec2(-0.55 * open_ + 0.10 * sin(clock * 1.7), 0.25 + 0.10 * abs(sin(clock * 3.0))); float ti = 0.10 * open_ * sin(clock * 1.7); m = vec2(m.x * cos(ti) - m.y * sin(ti), m.x * sin(ti) + m.y * cos(ti));
			float bo = min(bx(m - vec2(0.0, 4.4), vec2(1.35, 4.2), 0.7), length((m - vec2(0.0, 9.6)) * vec2(1.0, 0.86)) - 1.30);
			for (int k = -1; k <= 1; k += 2) { float f = float(k), up = open_ * (0.75 + 0.25 * sin(clock * 2.6 + f)); bo = min(bo, min(eg_seg(m, vec2(1.15 * f, 7.6), vec2((1.9 + 0.6 * up) * f, 6.4 + 1.2 * up)), eg_seg(m, vec2((1.9 + 0.6 * up) * f, 6.4 + 1.2 * up), vec2((1.5 + 0.9 * up) * f, 5.2 + 4.0 * up))) - 0.42); }
			float w = abs(fract(m.y * 1.55 + 0.32 * sin(m.x * 1.3 + floor(m.y) * 1.9)) - 0.5); vec3 li = vec3(0.86, 0.76, 0.56) * (0.62 + 0.42 * smoothstep(1.6, -1.4, m.x)) * (1.0 - 0.55 * smoothstep(0.43, 0.49, w));
			ov(c, a, vec3(0.10, 0.05, 0.02), bo - 0.06, px, open_); ov(c, a, li, bo, px, smoothstep(0.0, 0.25, open_));
			ov(c, a, vec3(0.05, 0.025, 0.015), bx(m - vec2(0.0, 9.85), vec2(1.12, 0.36), 0.2), px, open_);
			vec2 look = clamp(vec2(piece_at.x - 14.4, piece_at.y - 10.0) * 0.03, vec2(-0.18), vec2(0.18)); for (int k = -1; k <= 1; k += 2) { float r = length(m - vec2(0.45 * float(k), 9.85)); ov(c, a, vec3(1.0, 0.88, 0.40) * 1.1, r - 0.27, px, open_); ov(c, a, vec3(0.05), length(m - vec2(0.45 * float(k), 9.85) - look) - 0.12, px, open_); }
		}
		// the lid swings off to the right
		float wd = mix(1.0, 0.42, open_); vec2 l = vec2((p.x - 3.55 * open_) / wd, p.y - 0.3 - 0.10 * open_ * p.x); float ld = body(l) * wd, x = l.x, y = l.y;
		ov(c, a, vec3(0.22, 0.10, 0.03), ld - 0.12, px, 1.0);
		float sh = 0.42 + 0.75 * smoothstep(2.4, -1.4, x);
		vec3 k = gold;
		if (y > 9.2) {                                             // a head-cloth in stripes, a calm face
			k = fract(y * 2.2 + 0.25 * abs(x)) < 0.5 ? lap * 1.4 : gold;
			vec2 f = vec2(x, y - 10.75); float fa = length(f * vec2(1.0, 0.82)) - 0.98; if (fa < 0.0) { k = gold * 1.05; k *= 0.82 + 0.25 * smoothstep(0.6, -0.4, f.x);
				vec2 e = vec2(abs(f.x) - 0.40, f.y - 0.12); float ey = max(length(e - vec2(0.0, -0.28)) - 0.38, length(e - vec2(0.0, 0.28)) - 0.38); k = mix(k, vec3(0.02, 0.04, 0.10), smoothstep(px, -px, ey - 0.055)); k = mix(k, vec3(0.95), smoothstep(px, -px, ey)); k = mix(k, vec3(0.02), smoothstep(px, -px, length(e) - 0.095)); k = mix(k, vec3(0.02, 0.04, 0.10), smoothstep(px, -px, min(eg_seg(e, vec2(0.18, 0.0), vec2(0.42, -0.04)) - 0.035, max(abs(length(e - vec2(0.0, -0.35)) - 0.66) - 0.045, max(-e.y + 0.18, abs(e.x) - 0.32)))));
				k = mix(k, red * 0.8, smoothstep(px, -px, length((f - vec2(0.0, -0.58)) * vec2(0.55, 1.5)) - 0.12)); k *= 1.0 - 0.35 * smoothstep(0.05, 0.0, abs(f.x - 0.09) + max(abs(f.y + 0.13) - 0.22, 0.0) * 3.0); }
		} else if (y > 6.9) { float r = length(vec2(x, y - 9.7)); float b = floor(r * 2.6); k = mod(b, 4.0) < 0.5 ? gold : (mod(b, 4.0) < 1.5 ? tur : (mod(b, 4.0) < 2.5 ? red : lap * 1.5)); k *= 1.0 - 0.4 * smoothstep(0.42, 0.5, abs(fract(r * 2.6) - 0.5)) - 0.25 * step(0.35, abs(fract(atan(x, 9.7 - y) * 7.0) - 0.5)); }      // a collar
		else if (y > 5.7) { vec2 q = vec2(x, y - 6.3); float s = length(q) - 0.40; float wi = max(abs(q.y - 0.10 * abs(x)) - 0.36, 0.45 - abs(x)); k = lap; k = mix(k, fract(abs(x) * 4.0) < 0.5 ? tur : gold, smoothstep(px, -px, wi)); k = mix(k, red * 1.3, smoothstep(px, -px, s)); k = mix(k, gold, smoothstep(px, -px, abs(s) - 0.07)); }
		else {                                                     // bands with signs
			float ce = abs(x) - 0.55; k = ce < 0.0 ? gold * 0.95 : lap * 1.2; float yy = y / 1.05; if (ce < 0.0) { float s = eg_sign(int(ihash(vec2(floor(yy), 71.0)) * 11.99), vec2(x * 0.92, fract(yy) - 0.5) * 1.05); k = mix(k, lap * 0.8, smoothstep(px, -px, s)); k += vec3(1.0, 0.7, 0.2) * smoothstep(px, -px, s) * open_ * 1.5; }
			else { float f = fract(y * 1.3 + abs(x) * 0.6); k = f < 0.18 ? gold : (f < 0.5 ? tur : lap * 1.4); k = mix(k, gold, smoothstep(0.09, 0.05, abs(ce - 0.05))); }
		}
		k *= sh; k += gold * 0.35 * smoothstep(0.35, 0.0, abs(x + 1.0 - 0.1 * y * 0.2)) * step(y, 9.0);
		if (seed_ < 0.0) k = c;
		ov(c, a, k * (1.0 - 0.45 * smoothstep(-0.28, 0.0, ld)), ld, px, 1.0);
	} else if (kind == 1) {
		vec2 p = vec2((UV.x - 0.5) * 10.0, (1.0 - UV.y) * 9.0 - 0.4); float px = fwidth(p.x) * 1.2; vec3 bl = vec3(0.022, 0.020, 0.030);
		ov(c, a, vec3(0.0), length((p - vec2(0.0, 0.0)) * vec2(0.24, 1.4)) - 1.0, px * 8.0, 0.5);
		float sh = bx(p - vec2(0.0, 1.45), vec2(3.7 - 0.12 * p.y, 1.45), 0.05); vec3 k = gold * 0.75; vec2 q = vec2(p.x / 1.02, (p.y - 0.45) / 1.75); if (abs(p.y - 1.33) < 0.82) { float s = eg_sign(int(ihash(vec2(floor(q.x + 0.5), 33.0)) * 11.99), vec2(fract(q.x + 0.5) - 0.5, q.y - 0.5) * 1.15); k = mix(lap * 1.2, gold, smoothstep(px, -px, s)); k += vec3(1.0, 0.65, 0.2) * smoothstep(px, -px, s) * open_ * 1.2; k *= 1.0 - 0.5 * smoothstep(0.46, 0.5, abs(fract(q.x + 0.5) - 0.5)); }
		ov(c, a, k * (0.55 + 0.5 * smoothstep(-4.0, 3.0, p.x)), sh, px, 1.0); ov(c, a, gold * (0.6 + 0.5 * smoothstep(-0.2, 0.2, p.y - 3.05)), bx(p - vec2(0.0, 3.05), vec2(4.0, 0.22), 0.06), px, 1.0);
		vec2 d = p - vec2(0.0, 3.25); float an = 0.03 * sin(clock * 1.1);
		float b = min(length((d - vec2(-1.15, 0.85)) * vec2(0.60, 1.0)) - 0.90, length((d - vec2(0.75, 0.95)) * vec2(0.9, 0.85)) - 0.85); b = max(b, -d.y);
		b = min(b, eg_seg(d, vec2(0.6, 0.25), vec2(3.1, 0.22)) - 0.24); b = min(b, eg_seg(d, vec2(1.0, 1.3), vec2(1.55 + an, 2.9)) - 0.52); b = min(b, max(eg_seg(d, vec2(-2.4, 0.8), vec2(-3.5, -1.6)) - 0.20, -9.0));
		vec2 h = d - vec2(1.75 + an, 3.25); float he = min(length(h * vec2(0.9, 1.0)) - 0.58, eg_seg(h, vec2(0.2, -0.05), vec2(1.55, -0.28)) - 0.24);
		for (int s = 0; s < 2; s++) { vec2 e = h - vec2(-0.32 + 0.42 * float(s), 0.35); float t = 0.12 * float(s) - 0.05 - 0.10 * step(0.96, sin(clock * 1.9 + float(s))); e = vec2(e.x * cos(t) - e.y * sin(t), e.x * sin(t) + e.y * cos(t)); he = min(he, max(abs(e.x) - 0.24 * (1.0 - e.y / 1.55) * smoothstep(-0.2, 0.25, e.y + 0.1), max(e.y - 1.5, -e.y)) ); }
		float al = min(b, he); vec3 kb = bl + vec3(0.34, 0.20, 0.09) * smoothstep(0.32, 0.0, abs(al + 0.10)) * smoothstep(0.3, 1.0, d.y * 0.3 + 0.4 + d.x * 0.1) * torch * 0.8;
		ov(c, a, kb, al, px, 1.0);
		ov(c, a, gold, max(abs(dot(d - vec2(1.28, 2.05), vec2(0.36, 0.93))) - 0.15, b - 0.02), px, 1.0); ov(c, a, red * 1.3, max(abs(dot(d - vec2(1.28, 2.05), vec2(0.36, 0.93))) - 0.055, b), px, 1.0);
		ov(c, a, gold * 0.9, max(abs(h.x - 0.28) - 0.0 , 9.0), px, 1.0);
		float ey = max(length((h - vec2(0.12, -0.22)) ) - 0.34, length(h - vec2(0.12, 0.34)) - 0.34); ov(c, a, gold, ey - 0.05, px, 1.0); ov(c, a, mix(vec3(0.03), vec3(1.0, 0.22, 0.05), clamp(mood.x + open_, 0.0, 1.0)), ey + 0.01, px, 1.0);
		ov(c, a, gold * 0.8, max(abs(length(h - vec2(-0.32, 0.8)) - 0.0) - 0.0, 9.0), px, 0.0);
	} else {
		vec2 p = vec2((UV.x - 0.5) * 5.0, (1.0 - UV.y) * 8.0); float px = fwidth(p.x) * 1.2;
		ov(c, a, gold * 0.55, bx(p - vec2(0.0, 1.0), vec2(0.35, 0.55), 0.1), px, 1.0); ov(c, a, vec3(0.20, 0.09, 0.035) * (0.7 + 0.6 * smoothstep(0.2, -0.2, p.x)), eg_seg(p, vec2(0.0, 0.6), vec2(0.0, 2.9)) - 0.17, px, 1.0);
		ov(c, a, gold * (0.5 + 0.6 * smoothstep(0.5, -0.4, p.x)), max(abs(p.x) - 0.30 - 0.30 * clamp((p.y - 2.4) / 0.9, 0.0, 1.0), abs(p.y - 2.85) - 0.45), px, 1.0);
		float h = 2.2 + 1.3 * torch, y = (p.y - 3.1) / h, t = clock * 2.1 + heat_t * 0.4 + seed_ * 9.0;
		float sw = (vnoise(vec2(p.y * 0.9 - t, seed_)) - 0.5) * 1.3 * max(y, 0.0); float f = 1.0 - abs(p.x + sw) / (0.10 + 0.85 * sqrt(max(1.0 - y, 0.0)) * smoothstep(-0.3, 0.25, y)) + (vnoise(vec2(p.x * 2.2 + seed_, p.y * 1.4 - t * 1.6)) - 0.6) * (0.6 + 1.6 * y);
		if (y > -0.1 && y < 1.2 && f > 0.0) { vec3 k = f < 0.3 ? mix(vec3(0.95, 0.16, 0.02), vec3(1.0, 0.45, 0.05), f / 0.3) : mix(vec3(1.0, 0.45, 0.05), vec3(1.0, 0.94, 0.62), min((f - 0.3) / 0.45, 1.0)); float m = smoothstep(0.0, 0.16, f); c = mix(c, k, m); a = max(a, m); }
		float gl = exp(-length((p - vec2(0.0, 4.2)) * vec2(1.0, 0.75)) * 1.15) * 0.5 * smoothstep(2.5, 1.6, abs(p.x)) * smoothstep(8.0, 6.5, p.y); c = mix(vec3(1.0, 0.52, 0.14), c, a / max(a + gl * (1.0 - a), 0.001)); a = a + gl * (1.0 - a);
	}
	ALBEDO = shown(c); ALPHA = a;
}
