shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: a bough with a green bird on it, red in front, two tail feathers as long as three of him; he looks at the piece, opens his wings when a row goes. 1: feathers that fly
// up from a cleared row
global uniform vec4 piece_at;
uniform int kind = 0;
uniform float up = 0.0;
uniform float gone = 9.0;
varying flat vec4 cu;
varying vec2 q;
void vertex() {
	cu = INSTANCE_CUSTOM; q = VERTEX.xy;
	if (kind == 1) { float t = max(gone - 0.10 * cu.y, 0.0), a = cu.z * 6.28 + t * (1.0 + 2.0 * cu.y) * (cu.x < 0.5 ? 1.0 : -1.0), s = step(0.001, t) * smoothstep(3.2, 2.4, t) * smoothstep(0.0, 0.2, t); vec2 v = VERTEX.xy * vec2(1.0, 0.55 + 0.45 * abs(cos(t * 3.0 + cu.z * 9.0))) * s; VERTEX.xy = vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a)) + vec2((cu.x - 0.5) * 10.0 * (1.0 + 0.8 * t) + 0.6 * sin(t * 3.0 + cu.w * 9.0), (5.0 + 6.0 * cu.y) * t / (1.0 + 0.7 * t) - 0.55 * t * t); }
}
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void ov(inout vec3 c, inout float a, vec3 k, float d, float px) { float m = smoothstep(px, -px, d); c = mix(c, k, m / max(a + m - a * m, 0.0001)); a = a + m - a * m; }
void fragment() {
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind == 1) { float px = fwidth(q.x) * 1.2, u = q.x + 0.5, w = 0.115 * sin(pow(clamp(u, 0.0, 1.0), 0.6) * 3.1416) * (0.85 + 0.15 * step(0.3, fract(u * 9.0 + abs(q.y) * 6.0))); ov(c, a, mix(vec3(0.0, 0.32, 0.20), cu.w < 0.25 ? vec3(0.95, 0.10, 0.07) : vec3(0.10, 0.95, 0.55), smoothstep(-0.1, 0.1, q.y + 0.05 * sin(u * 9.0 + clock * 3.0))), abs(q.y) - w, px); ov(c, a, vec3(0.9, 1.0, 0.85), max(abs(q.y) - 0.012, abs(q.x) - 0.5), px); ALBEDO = shown(c); ALPHA = a; }
	else {
		vec2 p = vec2((UV.x - 0.5) * 9.0, (0.5 - UV.y) * 13.0); float px = fwidth(p.x) * 1.2;
		vec3 G = vec3(0.012, 0.36, 0.20), T = vec3(0.03, 0.62, 0.52), Rd = vec3(0.80, 0.035, 0.035);
		// his tail, that swings
		for (int k = 0; k < 2; k++) { float f = float(k), y = 2.4 - p.y, sw = (0.10 + 0.05 * y) * sin(clock * 1.1 + heat_t * 0.2 - y * 0.42 + f * 1.3) * (0.7 + 0.5 * up); float x = p.x - 0.62 + 0.28 * f - sw - 0.035 * y * (1.0 - f) ; float L = 7.4 - 0.9 * f; if (y > 0.0 && y < L) { float w = 0.20 * (1.0 - pow(y / L, 5.0)) * (0.85 + 0.15 * step(0.35, fract(y * 3.0 + abs(x) * 3.0))); ov(c, a, mix(G, T, 0.5 + 0.5 * sin(y * 1.1 + clock * 0.6 + f)) * (0.7 + 0.5 * smoothstep(-0.2, 0.2, x)), abs(x) - w, px); ov(c, a, G * 0.5, abs(x) - 0.018, px); } }
		// the bough
		float by = 2.05 + 0.10 * sin(p.x * 1.3) - 0.10 * p.x; ov(c, a, vec3(0.085, 0.050, 0.030) * (0.7 + 0.8 * vnoise(p * vec2(1.5, 7.0))) + vec3(0.35, 0.15, 0.05) * smoothstep(0.0, 0.28, p.y - by) * 0.5, abs(p.y - by) - 0.30 + 0.03 * p.x, px);
		for (int k = 0; k < 6; k++) { float f = float(k), an = -1.2 + 0.5 * sin(f * 5.0) + 0.06 * sin(clock * 0.9 + f); vec2 o = p - vec2(-4.2 + 1.55 * f, by - 0.2), d = vec2(sin(an + 0.5 * f), -0.9); d = normalize(d); float u = dot(o, d) / 1.5, v = dot(o, vec2(-d.y, d.x)); if (u > 0.0 && u < 1.0) ov(c, a, mix(vec3(0.015, 0.060, 0.030), vec3(0.05, 0.17, 0.06), step(0.0, v)), abs(v) - 0.33 * sin(pow(u, 0.7) * 3.1416), px); }
		// himself
		vec2 b = p - vec2(0.45, 3.55 + 0.12 * up); float br = 0.02 * sin(clock * 2.0); 
		if (up > 0.02) for (int s = -1; s <= 1; s += 2) { vec2 w = b - vec2(0.35 * float(s), 0.35); float an = atan(w.y, w.x * float(s)), l = length(w), fl = 0.35 * sin(clock * 11.0) * up; float L = up * (2.5 - 0.6 * abs(an - 0.5 - fl)); ov(c, a, mix(T, G, step(0.5, fract(an * 4.5))) * (0.6 + 0.4 * l / 2.4), max(l - L, abs(an - 0.45 - fl) - 0.62), px); }
		ov(c, a, G * 1.1, length((b - vec2(0.0, 0.0)) * vec2(1.0, 0.62)) - 0.72 - br, px); ov(c, a, Rd * (0.8 + 0.3 * vnoise(b * 6.0)), max(length((b - vec2(-0.08, -0.42)) * vec2(1.05, 0.72)) - 0.60, b.y - 0.02 + 0.12 * sin(b.x * 9.0)), px); ov(c, a, vec3(0.95), max(abs(b.y - 0.02 + 0.12 * sin(b.x * 9.0)) - 0.035, abs(b.x + 0.05) - 0.55), px);
		if (up < 0.98) ov(c, a, mix(G, T, step(0.45, fract((b.y + b.x * 0.5) * 3.0))) * 0.9, length((b - vec2(0.42 * (1.0 - up), -0.12)) * vec2(1.6, 0.60)) - 0.52 * (1.0 - up), px);
		vec2 h = b - vec2(-0.05, 1.28); ov(c, a, T * 0.9, length(h) - 0.56, px); for (int k = 0; k < 6; k++) { float f = float(k) * 0.32 + 0.55; ov(c, a, T * 1.15, sg(h, vec2(0.0, 0.2), vec2(cos(f), sin(f)) * (0.78 + 0.14 * sin(clock * 3.0 + f * 4.0) * up)) - 0.07, px); }
		vec2 lk = clamp(vec2(piece_at.x + 14.0, piece_at.y - 14.0) * 0.012, vec2(-0.05), vec2(0.05)); for (int s = -1; s <= 1; s += 2) { vec2 e = h - vec2(0.05 + 0.24 * float(s), 0.05); ov(c, a, vec3(0.95, 0.92, 0.80), length(e) - 0.17, px); ov(c, a, vec3(0.02), length(e - lk) - 0.105, px); ov(c, a, vec3(1.0), length(e - lk - vec2(-0.03, 0.04)) - 0.03, px); } ov(c, a, vec3(0.98, 0.72, 0.10), max(abs(h.x - 0.06) - 0.15 * (0.10 - h.y + 0.18) * 3.0, abs(h.y + 0.16) - 0.12), px);
		for (int s = -1; s <= 1; s += 2) ov(c, a, vec3(0.75, 0.45, 0.10), sg(p, vec2(0.40 + 0.18 * float(s), 2.55), vec2(0.40 + 0.18 * float(s), 2.22)) - 0.06, px);
		c = pow(max(c, vec3(0.0)), vec3(0.92)); ALBEDO = shown(c); ALPHA = a;
	}
}
