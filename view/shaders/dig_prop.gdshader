shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: a dog who digs too, his head deep in a hole, earth flying; comes up to look when something is found. 1: the brush that goes over a cleared row, its cloud
// behind it. 2: a crate, a bucket, brushes in a jar
global uniform vec4 piece_at;
uniform int kind = 0;
uniform float up = 0.0;
uniform float on_ = 0.0;
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k, m / max(a + m - a * m, 0.0001)); a = a + m - a * m; }
void fragment() {
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind == 0) {
		vec2 p = vec2((UV.x - 0.5) * 9.0, (1.0 - UV.y) * 7.2); float px = fwidth(p.x) * 1.2; vec3 fu = vec3(0.92, 0.72, 0.45), br = vec3(0.42, 0.21, 0.10), wh = vec3(0.98, 0.94, 0.86), dk = vec3(0.06, 0.035, 0.03);
		float dg = sin(clock * 9.0 + heat_t * 2.0) * (1.0 - up), li = 1.0;
		// a heap of earth, the hole
		ov(c, a, vec3(0.50, 0.29, 0.15) * (0.7 + 0.5 * vnoise(p * 5.0)), max(length((p - vec2(-2.6, -0.4)) * vec2(0.60, 1.0)) - 1.7, -p.y), px, 1.0); ov(c, a, vec3(0.10, 0.05, 0.03), length((p - vec2(1.3, 0.45)) * vec2(0.42, 1.5)) - 0.80, px, 1.0);
		for (int i = 0; i < 9; i++) { float f = float(i), t = fract(clock * 1.7 + heat_t * 0.4 + f * 0.111 * 3.0), h = ihash(vec2(f, floor(clock * 1.7 + heat_t * 0.4 + f * 0.333))); vec2 e = vec2(0.6 - (2.0 + 2.8 * h) * t, 0.8 + (5.0 + 2.5 * h) * t - 6.6 * t * t); ov(c, a, vec3(0.52, 0.30, 0.15), length(p - e) - 0.11 - 0.09 * h, px, (1.0 - up) * step(0.05, p.y)); }
		// hind part up in the air, tail wagging
		float wag = sin(clock * 11.0) * (0.35 + 0.35 * up); vec2 t0 = vec2(-1.25, 3.35 - 0.6 * up), t1 = t0 + vec2(-0.55 + 0.25 * wag, 1.15 - 0.2 * abs(wag)); ov(c, a, br, sg(p, t0, t1) - 0.17, px, 1.0); ov(c, a, wh, length(p - t1) - 0.19, px, 1.0);
		vec2 sh = vec2(1.05, 1.75 + 1.05 * up), ru = vec2(-0.95, 2.75 - 0.5 * up);
		for (int k = 0; k < 2; k++) { float f = float(k); ov(c, a, fu * (0.70 + 0.3 * f), min(sg(p, ru + vec2(0.0, -0.3), vec2(-1.35 + 0.45 * f, 1.3)) - 0.42, min(sg(p, vec2(-1.35 + 0.45 * f, 1.3), vec2(-0.95 + 0.45 * f, 0.35)) - 0.22, sg(p, vec2(-0.95 + 0.45 * f, 0.30), vec2(-0.65 + 0.45 * f, 0.26)) - 0.21)), px, 1.0); }
		float bo = sg(p, ru, sh) - 0.88 - 0.05 * dg; ov(c, a, fu * (0.62 + 0.45 * smoothstep(0.8, 3.4, p.y)), bo, px, 1.0); ov(c, a, br, max(length((p - vec2(-0.1, 2.95)) * vec2(0.8, 1.2)) - 0.62, bo + 0.0), px, 1.0);
		for (int k = 0; k < 2; k++) { float f = float(k); vec2 h1 = mix(vec2(1.55 + 0.5 * dg * (f * 2.0 - 1.0), 0.45 + 0.25 * dg * (f * 2.0 - 1.0)), vec2(0.95 + 0.5 * f, 0.32), up); ov(c, a, fu * (0.78 + 0.22 * f), sg(p, sh + vec2(0.1, -0.2), h1) - 0.24, px, 1.0); ov(c, a, wh, length((p - h1) * vec2(0.8, 1.0)) - 0.23, px, 1.0); }
		// the head
		vec2 h = p - mix(vec2(1.85 + 0.06 * dg, 1.05), vec2(1.75, 4.15), up); float ro = mix(-0.95, 0.06 * sin(clock * 1.6), up); h = vec2(h.x * cos(ro) + h.y * sin(ro), h.y * cos(ro) - h.x * sin(ro));
		float he = min(length(h * vec2(0.95, 1.0)) - 0.86, bx(h - vec2(0.82, -0.25), vec2(0.62, 0.38), 0.34)); ov(c, a, fu, he, px, 1.0); ov(c, a, wh, max(bx(h - vec2(0.92, -0.28), vec2(0.56, 0.34), 0.32), he), px, 1.0); ov(c, a, br, max(length((h - vec2(-0.05, 0.25)) * vec2(0.9, 1.0)) - 0.42, he), px, 1.0);
		ov(c, a, dk, length((h - vec2(1.36, -0.02)) * vec2(0.9, 1.1)) - 0.17, px, 1.0); ov(c, a, dk, max(abs(h.y + 0.45 - 0.10 * h.x) - 0.03, abs(h.x - 0.95) - 0.42), px, 1.0);
		vec2 look = clamp(vec2(piece_at.x + 14.0, piece_at.y - 4.0) * 0.012, vec2(-0.05), vec2(0.05)); ov(c, a, dk, length(h - vec2(0.33, 0.20) - look) - 0.14, px, 1.0); ov(c, a, vec3(1.0), length(h - vec2(0.30, 0.25) - look) - 0.05, px, 1.0);
		float ea = 0.25 * dg + 0.10 * sin(clock * 2.0); ov(c, a, br * 0.85, length((vec2((h.x + 0.42) * cos(ea) - (h.y - 0.05) * sin(ea), (h.x + 0.42) * sin(ea) + (h.y - 0.05) * cos(ea))) * vec2(1.6, 0.82)) - 0.56, px, 1.0);
		ov(c, a, vec3(0.86, 0.20, 0.14), sg(p, sh + vec2(0.20, 0.62) * up + vec2(0.45, -0.30) * (1.0 - up), sh + vec2(0.95, 0.20) * up + vec2(0.0, 0.7) * (1.0 - up)) - 0.15, px, 1.0);
		if (up > 0.5) { vec2 b = h - vec2(1.0, -0.52); ov(c, a, vec3(0.99, 0.93, 0.78), min(sg(b, vec2(-0.15, 0.0), vec2(0.65, 0.0)) - 0.10, min(length(vec2(b.x - 0.72, abs(b.y) - 0.10)), length(vec2(b.x + 0.22, abs(b.y) - 0.10))) - 0.14), px, 1.0); }
	} else if (kind == 1) {
		vec2 p = vec2((UV.x - 0.5) * 7.0, (UV.y - 0.5) * -5.0); float px = fwidth(p.x) * 1.2;
		float r = length((p - vec2(-1.7, -0.2)) * vec2(0.5, 0.75)), n = vnoise(p * 2.2 + vec2(clock * 3.0, -clock * 1.5)) * 0.6 + vnoise(p * 5.0 + vec2(clock * 5.0, 0.0)) * 0.4; a = smoothstep(1.0, 0.1, r + (n - 0.5) * 0.9) * 0.72 * on_; c = mix(vec3(0.62, 0.40, 0.22), vec3(0.96, 0.80, 0.58), n);
		vec2 b = p - vec2(0.25, 0.05 + 0.18 * sin(clock * 34.0)); float t = 0.62 + 0.14 * sin(clock * 34.0); b = vec2(b.x * cos(t) - b.y * sin(t), b.x * sin(t) + b.y * cos(t));
		float br = max(abs(b.x + 0.25 * b.y * b.y * 0.4) - 0.62 - 0.10 * (-b.y), abs(b.y + 0.35) - 0.55); ov(c, a, vec3(0.90, 0.74, 0.46) * (0.60 + 0.5 * step(0.4, fract(b.x * 9.0 + 0.2 * sin(b.y * 9.0)))), br, px, on_); ov(c, a, vec3(0.75, 0.76, 0.80) * (0.6 + 0.6 * smoothstep(0.5, -0.4, b.x)), bx(b - vec2(0.0, 0.33), vec2(0.62, 0.20), 0.04), px, on_); ov(c, a, vec3(0.80, 0.24, 0.12) * (0.65 + 0.5 * smoothstep(0.3, -0.3, b.x)), min(bx(b - vec2(0.0, 1.10), vec2(0.30 - 0.10 * (b.y - 1.1), 0.72), 0.2), length(b - vec2(0.0, 1.75)) - 0.27), px, on_); ov(c, a, vec3(0.20, 0.08, 0.05), length(b - vec2(0.0, 1.76)) - 0.09, px, on_);
	} else {
		vec2 p = vec2((UV.x - 0.5) * 6.0, (1.0 - UV.y) * 4.0); float px = fwidth(p.x) * 1.2;
		float cr = bx(p - vec2(-1.1, 1.0), vec2(1.55, 0.98), 0.03); vec3 w = mix(vec3(0.42, 0.24, 0.11), vec3(0.72, 0.46, 0.23), vnoise(p * vec2(1.4, 12.0))); w *= 1.0 - 0.5 * smoothstep(0.42, 0.48, abs(fract(p.y * 1.5) - 0.5)); w = mix(w, w * 1.35, step(1.2, abs(p.x + 1.1))); ov(c, a, w, cr, px, 1.0); ov(c, a, vec3(0.22, 0.10, 0.05), min(length(p - vec2(-1.1, 1.05)) - 0.0, 9.0) - 0.0 + 9.0, px, 0.0);
		vec2 b = p - vec2(-1.1, 1.0); float bo = min(sg(b, vec2(-0.55, -0.12), vec2(0.55, 0.12)) - 0.10, min(length(b - vec2(0.62, 0.24)), min(length(b - vec2(0.68, 0.04)), min(length(b - vec2(-0.62, -0.24)), length(b - vec2(-0.68, -0.04))))) - 0.15); ov(c, a, vec3(0.16, 0.08, 0.04), bo, px, 0.85);
		for (int k = 0; k < 3; k++) { float f = float(k) - 1.0; ov(c, a, k == 0 ? vec3(0.85, 0.25, 0.14) : (k == 1 ? vec3(0.95, 0.72, 0.20) : vec3(0.16, 0.52, 0.56)), sg(p, vec2(-1.1 + 0.25 * f, 2.2), vec2(-1.1 + 0.62 * f, 3.25)) - 0.075, px, 1.0); ov(c, a, vec3(0.88, 0.72, 0.46), sg(p, vec2(-1.1 + 0.62 * f, 3.30), vec2(-1.1 + 0.72 * f, 3.62)) - 0.14, px, 1.0); }
		ov(c, a, vec3(0.75, 0.85, 0.88) * (0.6 + 0.4 * step(p.x, -1.2)), bx(p - vec2(-1.1, 2.3), vec2(0.42, 0.42), 0.08), px, 0.92);
		vec2 u = p - vec2(1.5, 0.75); ov(c, a, vec3(0.30, 0.32, 0.36), max(abs(length((u - vec2(0.0, 0.6)) * vec2(1.0, 0.9)) - 0.85) - 0.045, 0.6 - u.y), px, 1.0); ov(c, a, vec3(0.62, 0.38, 0.20), length((u - vec2(0.0, 0.62)) * vec2(0.62, 1.2)) - 0.50, px, 1.0); ov(c, a, mix(vec3(0.42, 0.45, 0.50), vec3(0.85, 0.88, 0.92), smoothstep(0.6, -0.5, u.x)) * 0.9, max(abs(u.x) - 0.66 - 0.22 * u.y, abs(u.y) - 0.68), px, 1.0);
	}
	ALBEDO = shown(pow(max(c, vec3(0.0)), vec3(1.40)) * 1.10); ALPHA = a;
}
