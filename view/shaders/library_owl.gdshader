shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: the librarian, on a pile of books: spectacles, a chain, a bun with a pencil in it. Looks after the piece; at a loud clear a wing goes to its beak.
// kind 1: the desk's green lamp, an open book, an inkwell with a feather
global uniform vec4 piece_at;
uniform int kind = 0;
uniform float shh = 0.0;
uniform float boom_t = 99.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px, float o) { float m = smoothstep(px, -px, d) * o; c = mix(c, k, m / max(a + m - a * m, 0.0001)); a = a + m - a * m; }
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 8.0, (1.0 - UV.y) * 10.0);
	float px = fwidth(p.x) * 1.2, a = 0.0; vec3 c = vec3(0.0), gold = vec3(1.0, 0.68, 0.26);
	// the desk
	ov(c, a, vec3(0.0), bx(p - vec2(0.0, 0.45), vec2(4.2, 0.62), 0.2), 0.25, 0.6);
	vec3 w = mix(vec3(0.16, 0.055, 0.022), vec3(0.34, 0.14, 0.05), vnoise(p * vec2(1.0, 11.0)));
	ov(c, a, w * (p.y > 0.75 ? 1.5 : 0.7), bx(p - vec2(0.0, 0.45), vec2(3.95, 0.52), 0.12), px, 1.0);
	if (kind == 0) {
		for (int i = 0; i < 3; i++) {                                 // what it sits on
			float f = float(i); vec2 q = p - vec2(0.18 * sin(f * 2.4), 1.30 + 0.62 * f); vec3 b = i == 0 ? vec3(0.42, 0.07, 0.06) : (i == 1 ? vec3(0.07, 0.24, 0.17) : vec3(0.46, 0.27, 0.08));
			float d = bx(q, vec2(2.35 - 0.22 * f, 0.30), 0.08); ov(c, a, b * (0.55 + 0.6 * smoothstep(-0.3, 0.3, q.y)), d, px, 1.0); ov(c, a, vec3(0.85, 0.75, 0.55) * (0.6 + 0.4 * step(0.5, fract(q.y * 14.0))), bx(q - vec2(0.18, 0.0), vec2(2.24 - 0.22 * f, 0.19), 0.04), px, 1.0);
			ov(c, a, b * (0.55 + 0.6 * smoothstep(-0.3, 0.3, q.y)), max(d, q.x + 1.72 - 0.2 * f), px, 1.0); ov(c, a, gold * 0.7, max(d, abs(abs(q.x + 1.95 - 0.2 * f) - 0.09) - 0.025), px, 1.0);
		}
		float bob = 0.05 * sin(clock * 1.7) + 0.05 * beat * min(heat, 1.5);
		vec2 o = p - vec2(0.0, 2.90); o.y /= 1.0 + 0.4 * bob;
		vec2 look = clamp(vec2(piece_at.x - 14.5, piece_at.y - 9.0) * 0.045, vec2(-0.26, -0.26), vec2(0.26));
		float up = exp(-boom_t * 0.9) * step(boom_t, 4.0);            // (feathers on end)
		// body
		float an = atan(o.x, o.y - 1.7);
		float bo = length((o - vec2(0.0, 1.70)) * vec2(1.0, 0.84)) - 1.62 - up * 0.13 * abs(sin(an * 21.0));
		vec2 h = o - vec2(look.x * 0.5, 3.35 + 0.05 * sin(clock * 0.9));
		float tilt = 0.12 * sin(clock * 0.5) + 0.10 * shh; h = vec2(h.x * cos(tilt) - h.y * sin(tilt), h.x * sin(tilt) + h.y * cos(tilt));
		float hd = length(h * vec2(0.88, 1.0)) - 1.28 - up * 0.13 * abs(sin(atan(h.x, h.y) * 19.0));
		hd = min(hd, max(abs(abs(h.x) - 0.95) + (h.y - 1.55) * 0.55, 0.6 - h.y));      // the tufts
		vec3 br = vec3(0.36, 0.19, 0.085), cr = vec3(0.82, 0.64, 0.40);
		for (int k = -1; k <= 1; k += 2) ov(c, a, gold * 0.75, min(sg(o, vec2(0.55 * float(k), 0.22), vec2(0.36 * float(k), 0.0)), sg(o, vec2(0.55 * float(k), 0.22), vec2(0.74 * float(k), 0.0))) - 0.10, px, 1.0);
		vec2 fe = o * vec2(3.1, 3.6); fe.x += 0.5 * mod(floor(fe.y), 2.0); float sc = smoothstep(0.12, 0.0, abs(length(vec2(fract(fe.x) - 0.5, fract(fe.y) * 0.9)) - 0.47));
		vec3 be = mix(br, cr, smoothstep(px, -px, length((o - vec2(0.0, 1.35)) * vec2(1.15, 0.82)) - 1.12));
		ov(c, a, (be * (1.0 - 0.45 * sc)) * (0.55 + 0.6 * smoothstep(-1.4, 1.2, o.y - 1.6 - o.x * 0.7)), bo, px, 1.0);
		// a waistcoat's bow and the spectacles' chain
		float ch = abs(length((h - vec2(0.0, 0.3)) * vec2(1.0, 0.72)) - 1.22) - 0.03;
		ov(c, a, (br * 1.1) * (0.55 + 0.7 * smoothstep(-1.0, 1.2, h.y - h.x * 0.6)) * (1.0 - 0.25 * sin(h.x * 14.0 + sin(h.y * 9.0)) * step(0.55, h.y)), hd, px, 1.0);
		// the bun, a pencil through it
		ov(c, a, vec3(0.95, 0.68, 0.10), sg(h, vec2(-0.75, 1.55), vec2(0.85, 1.95)) - 0.07, px, 1.0); ov(c, a, vec3(0.85, 0.25, 0.25), length(h - vec2(-0.78, 1.54)) - 0.10, px, 1.0);
		ov(c, a, br * 0.75 * (0.7 + 0.5 * sin((h.x + h.y) * 16.0) * 0.3 + 0.3), length((h - vec2(0.05, 1.55)) * vec2(0.9, 1.05)) - 0.46, px, 1.0);
		for (int k = -1; k <= 1; k += 2) {
			vec2 e = h - vec2(0.56 * float(k), 0.18); float r = length(e);
			ov(c, a, cr * (0.80 + 0.2 * sin(atan(e.x, e.y) * 26.0)), r - 0.70, px, 1.0);
			float bl = step(0.975, sin(clock * 0.8)) * (1.0 - step(0.2, shh)), nar = 0.30 * shh;
			vec3 ey = mix(vec3(1.0, 0.72, 0.12), vec3(1.0, 0.92, 0.50), smoothstep(0.42, 0.1, r)); ey = mix(ey, vec3(0.02), smoothstep(px, -px, length(e - look * 0.55) - 0.235 + 0.05 * shh - 0.06 * up)); ey = mix(ey, vec3(1.0), smoothstep(px, -px, length(e - look * 0.55 - vec2(-0.08, 0.09)) - 0.07));
			ey = mix(ey, br * 0.8, max(bl, smoothstep(-px, px, e.y - 0.42 + nar * 1.15 + 0.35 * nar * e.x * float(k) * -2.0)));
			ov(c, a, ey, r - 0.44, px, 1.0);
			ov(c, a, gold * (0.6 + 0.5 * smoothstep(-0.5, 0.5, e.y - e.x)), abs(r - 0.545) - 0.050, px, 1.0);
			ov(c, a, vec3(1.0), max(abs(r - 0.36) - 0.03, abs(atan(e.x, e.y) + 0.8) - 0.35), px, 0.6);
		}
		ov(c, a, gold * 0.8, max(abs(h.y - 0.26 + 0.6 * h.x * h.x) - 0.045, abs(h.x) - 0.07), px, 1.0);
		ov(c, a, gold * 0.75, max(max(ch, h.y - 0.05), hd - 0.4), px, 0.9);
		ov(c, a, vec3(0.95, 0.55, 0.10) * (0.7 + 0.5 * smoothstep(-0.4, 0.1, h.y)), abs(h.x) * 1.5 + abs(h.y + 0.30) - 0.30, px, 1.0);
		// wings: the left one keeps still, the right one comes up to the beak
		float wa = smoothstep(0.0, 1.0, shh);
		ov(c, a, br * 0.8 * (0.6 + 0.5 * smoothstep(0.0, 3.0, o.y)) * (1.0 - 0.3 * sc), length((vec2(o.x + 1.48, o.y - 1.55)) * vec2(1.7, 0.75)) - 0.92, px, 1.0);
		vec2 sh_ = vec2(1.45, 2.25), ti = mix(vec2(1.62, 0.55), vec2(0.10 + look.x * 0.5, 3.02), wa); vec2 el = mix(vec2(1.75, 1.4), vec2(1.95, 1.75), wa);
		float wi = min(sg(o, sh_, el) - 0.42, sg(o, el, ti) - mix(0.36, 0.22, clamp(length(o - el) / 2.0, 0.0, 1.0)));
		ov(c, a, br * 0.35, wi - 0.05, px, 0.8); ov(c, a, br * 0.95 * (0.65 + 0.5 * smoothstep(0.5, 3.0, o.y)) * (1.0 - 0.3 * sc), wi, px, 1.0);
		// ... and three short lines beside it
		if (wa > 0.7) for (int k = -1; k <= 1; k++) { float q = float(k) * 0.42; vec2 d = vec2(-cos(q), sin(q)); ov(c, a, vec3(1.0, 0.92, 0.70), sg(h - vec2(-0.15, -0.35), d * 1.55, d * (2.0 + 0.15 * sin(clock * 20.0))) - 0.05, px, 0.9); }
	} else {
		// an open book
		vec2 b = p - vec2(1.55, 1.15); float cu = 0.20 * sin(clamp(abs(b.x) / 1.75, 0.0, 1.0) * 3.1416) ;
		ov(c, a, vec3(0.35, 0.06, 0.05), bx(b - vec2(0.0, -0.08), vec2(1.95, 0.13), 0.05), px, 1.0);
		float pg = max(abs(b.x) - 1.78, max(b.y - 0.30 - cu, -b.y - 0.02)); ov(c, a, vec3(0.93, 0.84, 0.64) * (0.65 + 0.35 * smoothstep(0.0, 0.5, abs(b.x))) * (0.85 + 0.15 * step(0.5, fract((b.y - cu) * 12.0))), pg, px, 1.0);
		// inkwell, feather
		vec2 k = p - vec2(-3.05, 1.0); ov(c, a, vec3(0.03, 0.05, 0.12) + 0.25 * smoothstep(0.1, 0.0, abs(k.x + 0.2)), bx(k - vec2(0.0, 0.32), vec2(0.42, 0.34), 0.12), px, 1.0);
		vec2 f = k - vec2(0.0, 0.6); f = vec2(f.x * 0.93 - f.y * 0.36, f.x * 0.36 + f.y * 0.93); f.x += 0.10 * f.y * f.y * 0.5 + 0.03 * sin(clock * 1.2) * f.y;
		ov(c, a, vec3(0.92, 0.88, 0.80) * (0.75 + 0.25 * step(0.4, fract((f.y - abs(f.x)) * 9.0))), max(abs(f.x) - 0.24 * sin(clamp((f.y - 0.5) / 2.1, 0.0, 1.0) * 3.1416), 0.5 - f.y), px, 1.0); ov(c, a, vec3(0.8), sg(f, vec2(0.0), vec2(0.0, 2.5)) - 0.03, px, 1.0);
		// the lamp
		vec2 l = p - vec2(-0.9, 1.0); float br = 0.9 + 0.10 * heat * beat * 0.5 + 0.35 * exp(-boom_t * 1.2) * step(0.4, fract(boom_t * 9.0));
		vec2 z = l - vec2(0.0, 4.25);
		float con = smoothstep(0.9, 0.2, abs(l.x) / (1.6 + (4.2 - l.y) * 0.28)) * smoothstep(4.3, 3.9, l.y) * smoothstep(-0.5, 2.0, l.y);
		vec3 lc = vec3(1.0, 0.80, 0.42); float ca = con * 0.20 * br; c = mix(c, lc, ca * (1.0 - a) + ca * 0.5); a = max(a, ca);
		ov(c, a, gold * (0.45 + 0.6 * smoothstep(0.1, -0.1, l.x)), max(abs(l.x) - 0.09, abs(l.y - 2.3) - 2.1), px, 1.0); ov(c, a, gold * (0.45 + 0.5 * smoothstep(0.0, 0.4, l.y)), length((l - vec2(0.0, 0.10)) * vec2(1.0, 3.0)) - 0.95, px, 1.0);
		float sd = max(length(z * vec2(0.52, 1.0)) - 1.05, -z.y); 
		ov(c, a, mix(vec3(0.02, 0.24, 0.12), vec3(0.15, 0.85, 0.42), smoothstep(1.0, 0.0, z.y)) * br * (0.65 + 0.4 * smoothstep(1.6, 0.0, abs(z.x))) + vec3(0.9, 1.0, 0.9) * smoothstep(0.10, 0.0, abs(length(z * vec2(0.52, 1.0)) - 0.78)) * smoothstep(0.0, -0.9, z.x) * 0.55, sd, px, 1.0);
		ov(c, a, vec3(1.0, 0.93, 0.70) * 1.1, bx(z - vec2(0.0, -0.04), vec2(1.85, 0.07), 0.05), px, 1.0); ov(c, a, gold * 0.8, length(z - vec2(0.0, 1.12)) - 0.14, px, 1.0);
		ov(c, a, gold * 0.7, abs(l.x - 0.7 - 0.02 * sin(clock * 2.0)) - 0.02 + step(l.y, 3.2) + step(4.2, l.y), px, 1.0);
	}
	ALBEDO = shown(c); ALPHA = a;
}
