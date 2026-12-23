shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A dig in the badlands on a fine afternoon: hills in stripes, a wall of earth in layers, a floor laid out in squares with string and pegs, small flags that wave,
// an awning, crates. In OVERDRIVE the light goes and what lies in the ground glows.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
float bx(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)); }
void ov(inout vec3 c, vec3 k, float d, float px) { c = mix(c, k, smoothstep(px, -px, d)); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (boom_t < 1.8) p += vec2(sin(boom_t * 57.0), cos(boom_t * 49.0)) * 0.14 * exp(-boom_t * 2.4);
	float px = fwidth(p.x) * 1.1, night = drive * 0.85;
	vec3 c = mix(vec3(0.98, 0.72, 0.42), vec3(0.16, 0.44, 0.66), smoothstep(9.0, 21.0, p.y));
	vec3 nc = mix(vec3(0.36, 0.13, 0.20), vec3(0.018, 0.020, 0.075), smoothstep(8.0, 19.0, p.y)); vec2 sq = p * 1.4, si = floor(sq); nc += vec3(1.0, 0.95, 0.85) * step(ihash(si), 0.16) * smoothstep(0.14, 0.04, length(sq - si - 0.5)) * (0.6 + 0.4 * sin(clock * 2.0 + ihash(si) * 70.0));
	c = mix(c, nc, night);
	vec2 su = p - vec2(-9.6, 18.3); c += vec3(1.0, 0.80, 0.45) * exp(-length(su) * 0.42) * 0.55 * (1.0 - night); ov(c, mix(vec3(1.0, 0.95, 0.76), vec3(0.95, 0.93, 1.0), night), length(su) - 1.3, px);
	// clouds that have time
	float cl = vnoise(vec2(p.x * 0.17 - clock * 0.020, p.y * 0.55)) * 0.6 + vnoise(vec2(p.x * 0.45 - clock * 0.032, p.y * 1.2)) * 0.4; c = mix(c, vec3(1.0, 0.90, 0.78) * (1.0 - 0.75 * night), smoothstep(0.56, 0.74, cl) * smoothstep(12.0, 15.0, p.y) * 0.65);
	// striped hills, two rows
	for (int k = 0; k < 2; k++) {
		float f = float(k), h = 12.4 - 2.7 * f + (2.6 - f) * smoothstep(0.35, 0.65, vnoise(vec2(p.x * 0.20 + f * 7.0, 2.0))) + 0.5 * vnoise(vec2(p.x * 1.1, f + 4.0)), e = p.y - h;
		float st = p.y * 1.55 + 0.35 * sin(p.x * 0.5 + f) + 0.5 * vnoise(p * vec2(0.7, 0.4)), b = ihash(vec2(floor(st), f)); vec3 m = b < 0.3 ? vec3(0.66, 0.27, 0.16) : (b < 0.55 ? vec3(0.84, 0.52, 0.30) : (b < 0.8 ? vec3(0.75, 0.38, 0.22) : vec3(0.92, 0.72, 0.50)));
		m *= 0.72 + 0.50 * vnoise(vec2(p.x * 2.4 + e * 0.35, 3.0 + f)); m = mix(m, vec3(0.93, 0.66, 0.46), 0.36 - 0.22 * f); m = mix(m, vec3(0.10, 0.06, 0.13), night * 0.9); ov(c, m, e, px);
	}
	// the cut wall of the dig: layers, stones, half a big rib cage still in it
	float top = 7.5 + 0.5 * vnoise(vec2(p.x * 0.5, 1.0)) + 0.25 * vnoise(vec2(p.x * 2.6, 6.0));
	if (p.y < top) {
		float ly = p.y * 1.15 + 0.10 * p.x + 0.9 * vnoise(p * vec2(0.22, 0.4)), b = ihash(vec2(floor(ly), 8.0)); float g = vnoise(p * 4.5) * 0.6 + vnoise(p * 12.0) * 0.4;
		vec3 m = mix(vec3(0.40, 0.21, 0.11), vec3(0.72, 0.46, 0.25), b) * (0.62 + 0.62 * g); m *= 1.0 - 0.45 * smoothstep(0.09, 0.0, fract(ly)); m = mix(m, m * 1.35, smoothstep(0.75, 0.95, fract(ly)));
		vec2 q = p * vec2(1.25, 1.7), i = floor(q); float h = ihash(i + 20.0); vec2 e = q - i - 0.5 - 0.2 * vec2(sin(h * 90.0), cos(h * 60.0)); float r = length(e) - 0.13 - 0.17 * fract(h * 11.0); if (h < 0.26) { m *= 1.0 - 0.4 * smoothstep(0.10, 0.0, r); m = mix(m, mix(vec3(0.62, 0.56, 0.48), vec3(0.80, 0.62, 0.42), fract(h * 31.0)) * (0.55 + 0.75 * smoothstep(-0.3, 0.3, e.y - e.x)), smoothstep(px * 1.7, -px * 1.7, r)); }
		// bones in it
		float bo = 9.0; vec2 w = p - vec2(-9.4, 4.8); for (int k = 0; k < 5; k++) { vec2 a = w - vec2(-1.7 + 0.85 * float(k), 0.0); bo = min(bo, max(abs(length(a - vec2(-0.75, 0.0)) - 1.25) - 0.13, max(-a.x + 0.05, abs(a.y) - 1.15))); } bo = min(bo, sg(w, vec2(-2.6, 1.35), vec2(2.9, 1.05)) - 0.22);
		vec2 w2 = p - vec2(8.7, 4.6); float sp = length(w2), an = atan(w2.y, w2.x) / 6.2832; float t = fract(log(max(sp / 1.5, 0.02)) / 0.62 - an); bo = min(bo, max(sp - 1.5, 0.10 - abs(t - 0.02) * 0.9 * sp - 0.0));
		float bg = smoothstep(px, -px, bo); m *= 1.0 - 0.45 * smoothstep(0.22, 0.0, bo) * (1.0 - bg); m = mix(m, vec3(0.92, 0.82, 0.62) * (0.70 + 0.35 * g), bg);
		m *= 0.60 + 0.45 * smoothstep(top - 7.0, top, p.y); m = mix(m, m * vec3(0.16, 0.13, 0.26), night); m += vec3(0.25, 0.95, 0.85) * bg * night * (0.75 + 0.35 * beat);
		m += vec3(0.25, 0.95, 0.85) * night * exp(-max(bo, 0.0) * 2.5) * 0.18; ov(m, vec3(0.42, 0.50, 0.16) * (1.0 - 0.8 * night), top - p.y - 0.10 - 0.55 * ihash(vec2(floor(p.x * 6.0), 1.0)) * step(0.45, vnoise(vec2(p.x * 0.9, 9.0))), px);
		c = m;
		if (p.y < 2.6) {                                            // the floor, in squares
			float z = 6.0 / (4.2 - p.y); vec2 u = vec2(p.x * z * 0.42, z * 4.6); vec3 fl = vec3(0.78, 0.53, 0.30) * (0.72 + 0.42 * vnoise(u * 3.0)) * (0.85 + 0.2 * step(0.5, mod(floor(u.x / 1.6) + floor(u.y / 1.6), 2.0)));
			vec2 lg = abs(fract(u / 1.6) - 0.5); float ls = min((0.5 - lg.x) * 1.6 / (z * 0.42), (0.5 - lg.y) * 1.6 / max(z * z * 0.77, 0.01)); fl *= 1.0 - 0.35 * smoothstep(0.16, 0.05, abs(ls - 0.09));
			fl = mix(fl, vec3(0.97, 0.94, 0.86), smoothstep(0.045 + px, 0.03, ls)); vec2 pg = (0.5 - lg) * 1.6 / vec2(z * 0.42, z * z * 0.77); fl = mix(fl, vec3(0.90, 0.22, 0.12), smoothstep(px, -px, length(pg * vec2(1.0, 0.8)) - 0.13)); fl = mix(fl, fl * vec3(0.20, 0.17, 0.32), night); c = mix(c, fl, smoothstep(2.6 + px, 2.6 - px, p.y)); c *= 1.0 - 0.35 * smoothstep(0.5, 0.0, abs(p.y - 2.6));
		}
	}
	// an awning over the left, its stripes, a line of small flags from it to the right
	vec2 a = p - vec2(-15.2, 17.0); float sw = 0.12 * sin(clock * 1.1 + p.x * 0.5), ro = max(abs(a.x) - 5.6, max(a.y - 1.9 + 0.30 * abs(a.x) * 0.9 , -a.y - 0.95 + 0.30 * abs(fract(a.x * 0.72) - 0.5) * 1.6 + sw)); 
	ov(c, vec3(0.36, 0.20, 0.10) * (1.0 - 0.6 * night), max(abs(abs(a.x + 0.6) - 4.4) - 0.11, max(a.y, -15.0 - a.y)), px); ov(c, (fract(a.x * 0.36) < 0.5 ? vec3(0.95, 0.88, 0.74) : vec3(0.86, 0.30, 0.17)) * (0.72 + 0.30 * smoothstep(-1.0, 1.5, a.y)) * (1.0 - 0.65 * night), ro, px);
	float ly = 18.9 - 0.10 * p.x * 0.4 - 0.9 * sin((p.x + 10.0) * 0.105 * 3.14159 * 0.35); if (p.x > -10.0) { ov(c, vec3(0.30, 0.20, 0.12), abs(p.y - ly) - 0.03, px); float x = (p.x + 10.0) / 1.25, xi = floor(x), f = (fract(x) - 0.5) * 1.25; float y = ly - p.y; f += 0.18 * y * sin(clock * 2.6 + heat_t * 0.6 + xi); float h = ihash(vec2(xi, 4.0)); ov(c, (h < 0.3 ? vec3(0.92, 0.30, 0.18) : (h < 0.6 ? vec3(0.96, 0.75, 0.22) : vec3(0.18, 0.56, 0.58))) * (1.0 - 0.6 * night), max(abs(f) - 0.40 * (1.0 - y / 0.95), -y), px); }
	// somebody with wide wings, far off
	float fx = mod(clock * 1.1 + heat_t * 0.3, 60.0) - 30.0; vec2 w = p - vec2(fx, 16.4 + 1.2 * sin(clock * 0.31)); float wg = abs(w.y - 0.55 * abs(w.x) * sin(clock * 3.2) * 0.8 - 0.10 * abs(w.x)) - 0.12 * (1.0 - abs(w.x) / 1.7); wg = min(max(wg, abs(w.x) - 1.7), sg(w, vec2(-0.2, 0.0), vec2(0.9, 0.16)) - 0.09); ov(c, vec3(0.34, 0.20, 0.17), wg, px);
	c *= mix(vec3(1.0), vec3(1.15, 0.62, 0.50), mood.x * 0.45);
	c = mix(vec3(dot(c, vec3(0.30, 0.59, 0.11))), c, 0.88);                 // (dust in the air; the well comes first)
	ALBEDO = shown(pow(max(c, vec3(0.0)), vec3(1.60)) * 0.80);
}
