// THE LAUNDROMAT's things: what a piece of the wash is cut like, what is printed on it, how a machine shakes.
uniform float spin = 0.0;       // how far the drums have turned
uniform float drive_ = 0.0;     // the spin cycle
uniform float boom_ = 9.0;      // s since a blast
global uniform vec4 gust;       // x a thing has landed (1, going), yz where

vec3 lc_hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
vec3 lc_dye(float s) {
	float k = floor(fract(s) * 8.0);
	return k < 1.0 ? vec3(0.90, 0.10, 0.22) : k < 2.0 ? vec3(0.05, 0.26, 0.80) : k < 3.0 ? vec3(1.0, 0.58, 0.04) : k < 4.0 ? vec3(0.02, 0.48, 0.38)
		: k < 5.0 ? vec3(0.32, 0.14, 0.70) : k < 6.0 ? vec3(0.95, 0.24, 0.04) : k < 7.0 ? vec3(0.92, 0.86, 0.72) : vec3(0.95, 0.32, 0.50);
}
float lc_seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float lc_box(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float lc_smin(float a, float b, float k) { float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0); return mix(b, a, h) - k * h * (1.0 - h); }
// p -1..1; under 0 is cloth. 0 a sock, 1 a shirt, 2 trousers, 3 a towel
float lc_cut(vec2 p, int k) {
	if (k == 0) return lc_smin(lc_box(p - vec2(-0.22, 0.32), vec2(0.27, 0.68), 0.06), lc_seg(p, vec2(-0.20, -0.52), vec2(0.40, -0.66)) - 0.29, 0.16);
	if (k == 1) {
		vec2 q = vec2(abs(p.x), p.y);
		float d = min(lc_box(p - vec2(0.0, -0.10), vec2(0.50, 0.88), 0.05), lc_seg(q, vec2(0.38, 0.56), vec2(0.74, 0.22)) - 0.21);
		return max(d, 0.21 - length((p - vec2(0.0, 0.82)) * vec2(1.0, 1.3)));
	}
	if (k == 2) {
		float w = 0.52 - 0.06 * smoothstep(0.4, 0.9, p.y);
		return max(max(abs(p.x) - w, abs(p.y) - 0.95), min(0.045 + 0.05 * (0.4 - p.y) - abs(p.x), 0.40 - p.y));
	}
	return lc_box(p, vec2(0.60, 0.95), 0.04);
}
vec3 lc_print(vec2 p, float s, int k) {
	vec3 a = lc_dye(s * 3.7 + 0.05), b = lc_dye(s * 7.3 + 0.42);
	if (distance(a, b) < 0.4) b = a.g > 0.7 ? vec3(0.85, 0.12, 0.22) : vec3(0.94, 0.88, 0.76);
	float w = floor(fract(s * 13.0) * 5.0), f = fwidth(p.x) + fwidth(p.y) + 0.01;
	vec3 c = a;
	if (w < 1.0) c = mix(a, b, smoothstep(-f, f, abs(fract(p.y * 3.0) - 0.5) - 0.25));
	else if (w < 2.0) c = mix(b, a, smoothstep(-f, f, length(fract(p * 2.6 + vec2(floor(p.y * 2.6) * 0.5, 0.0)) - 0.5) - 0.24));
	else if (w < 3.0) { vec2 g = step(vec2(0.5), fract(p * 2.2)); c = mix(vec3(0.95, 0.92, 0.84), a, (g.x + g.y) * 0.5); }
	else if (w < 4.0) c = mix(a, b, smoothstep(f, -f, abs(abs(fract(p.x * 1.5 + 0.5) - 0.5) * 1.4 + abs(fract(p.y * 1.5) - 0.5) - 0.42) - 0.07));
	if (k == 0) c = mix(c, b, max(smoothstep(-f, f, p.y - 0.72), smoothstep(f, -f, 0.35 - p.x)));
	if (k == 1) c = mix(c, b, smoothstep(f, -f, abs(length((p - vec2(0.0, 0.82)) * vec2(1.0, 1.3)) - 0.24) - 0.035));
	if (k == 3) c = mix(c, b, smoothstep(f, -f, abs(abs(p.y) - 0.70) - 0.07));
	return c;
}
// a machine: it hums, it jumps when something lands or it spins
vec2 lc_shake(float s) {
	float k = 0.010 + 0.012 * heat + 0.075 * drive_ + 0.10 * gust.x + 0.16 * exp(-boom_ * 1.6);
	return vec2(sin(clock * 41.0 + s * 40.0), abs(sin(clock * 33.0 + s * 70.0))) * k;
}
