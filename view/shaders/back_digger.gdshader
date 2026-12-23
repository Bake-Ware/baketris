shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// The pit, late in a dusty afternoon: a low sun, tower cranes, the wheel of a giant that eats a hillside away; terraces of layered earth down to us.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
uniform float wheel = 0.0;
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float truss(vec2 p, vec2 a, vec2 b, float w, float px) {               // a lattice girder
	vec2 d = b - a; float l = length(d); d /= l;
	vec2 q = vec2(dot(p - a, d), dot(p - a, vec2(-d.y, d.x)));
	if (q.x < 0.0 || q.x > l) return 0.0;
	float t = fract(q.x / (w * 2.0)) * 2.0;
	float z = abs(t - 1.0) * 2.0 - 1.0;
	float r = min(abs(abs(q.y) - w), abs(q.y - z * w) * 0.75);
	return smoothstep(0.07 + px, 0.07 - px * 0.3, r) * step(abs(q.y), w + 0.1);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.1;
	float sh = boom_t < 1.6 ? sin(boom_t * 47.0) * 0.16 * exp(-boom_t * 3.0) : 0.0;
	p.y += sh;
	vec2 sun = vec2(13.6, 14.6);
	float ds = length(p - sun);
	vec3 c = mix(vec3(0.96, 0.42, 0.10), vec3(0.10, 0.19, 0.34), smoothstep(8.0, 25.0, p.y));
	c = mix(c, vec3(0.98, 0.72, 0.34), exp(-ds * 0.16) * 0.8);
	float cl = ifbm(vec2(p.x * 0.09 + clock * 0.006, p.y * 0.42));
	c = mix(c, vec3(1.0, 0.70, 0.42), smoothstep(0.50, 0.72, cl) * 0.55 * smoothstep(9.0, 15.0, p.y));
	c = mix(c, vec3(1.0, 0.76, 0.34), smoothstep(1.55 + px, 1.55 - px, ds));
	vec3 hz = vec3(0.86, 0.50, 0.24);
	// far cranes; their jibs turn
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float x = -15.4 + 14.0 * fi + 4.5 * step(1.5, fi), top = 19.4 - 2.6 * mod(fi, 2.0);
		float sw = cos(clock * 0.10 + heat_t * 0.05 + fi * 2.0);
		float k = max(truss(p, vec2(x, 5.0), vec2(x, top), 0.26, px), max(truss(p, vec2(x - 1.7 * sw, top), vec2(x + 7.0 * sw, top), 0.20, px),
			smoothstep(0.05 + px, 0.05, min(seg(p, vec2(x, top + 1.6), vec2(x + 5.0 * sw, top)), min(seg(p, vec2(x, top + 1.6), vec2(x - 1.5 * sw, top)), seg(p, vec2(x, top), vec2(x, top + 1.6)))))));
		float hx = x + (3.4 + 2.0 * sin(clock * 0.13 + fi * 3.0)) * sw, hy = top - 3.2 - 1.6 * sin(clock * 0.21 + fi);
		k = max(k, smoothstep(0.03 + px, 0.03, abs(p.x - hx)) * step(hy, p.y) * step(p.y, top));
		k = max(k, smoothstep(px, -px, max(abs(p.x - hx) - 0.55, abs(p.y - hy) - 0.22)));
		c = mix(c, mix(vec3(0.30, 0.13, 0.08), hz, 0.25), k * 0.9);
		c += vec3(1.0, 0.12, 0.05) * exp(-dot(p - vec2(x, top + 1.7), p - vec2(x, top + 1.7)) * 14.0) * step(0.5, fract(clock * 0.7 + fi * 0.3));
	}
	// the hill, and the giant's wheel in it
	float hill = 9.2 + 1.6 * sin(p.x * 0.17 + 1.0) + 0.5 * vnoise(vec2(p.x * 0.8, 1.0)) + 1.6 * smoothstep(9.0, 20.0, p.x);
	c = mix(c, mix(vec3(0.42, 0.20, 0.10), hz, 0.40) * (0.86 + 0.28 * vnoise(vec2(p.x * 0.4, p.y * 3.0))), smoothstep(px, -px, p.y - hill));
	vec2 w = p - vec2(-15.6, 11.2);
	float r = length(w), an = atan(w.y, w.x) + wheel;
	float teeth = 0.55 * smoothstep(0.30, 0.42, abs(fract(an / 6.2832 * 12.0) - 0.5));
	float wh = max(smoothstep(px, -px, abs(r - 3.0) - 0.36), max(smoothstep(px, -px, abs(r - 3.45 - 0.30) - 0.34) * step(0.32, abs(fract(an / 6.2832 * 12.0) - 0.5)), smoothstep(px, -px, r - 0.75)));
	wh = max(wh, smoothstep(px, -px, abs(fract(an / 6.2832 * 6.0) - 0.5) * r * 1.047 - 0.10) * step(r, 3.0));
	c = mix(c, mix(vec3(0.36, 0.17, 0.06), hz, 0.18) + vec3(0.25, 0.14, 0.03) * smoothstep(-1.0, 3.0, w.y - w.x * 0.6), wh);
	c = mix(c, mix(vec3(0.26, 0.12, 0.07), hz, 0.20), truss(p, vec2(-15.0, 11.4), vec2(-4.0, 14.5), 0.55, px));
	// three terraces, nearer and darker, each with its layers; a truck goes along the middle one
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float y = 7.4 - 3.4 * fi + 0.35 * vnoise(vec2(p.x * 0.5 + 20.0 * fi, 2.0)) + 0.5 * sin(p.x * 0.23 + fi * 2.0);
		float d = y - p.y;
		if (d < -px) continue;
		float ly = p.y * 1.5 + 0.8 * vnoise(vec2(p.x * 0.25, fi * 5.0)) + 0.25 * vnoise(p * 1.7);
		float h = ihash(vec2(floor(ly), fi));
		vec3 e = mix(vec3(0.46, 0.21, 0.085), mix(vec3(0.68, 0.38, 0.14), vec3(0.20, 0.085, 0.05), h), 0.80);
		e *= 0.72 + 0.5 * vnoise(p * vec2(1.1, 6.0)) * (0.7 + 0.6 * vnoise(p * 4.5));
		e *= 0.60 + 0.40 * smoothstep(0.30, 0.10, abs(fract(p.x * 0.55 + 0.2 * vnoise(vec2(p.y, fi))) - 0.5) - 0.1);        // the teeth's scrapes
		e = mix(vec3(0.95, 0.62, 0.30), e, smoothstep(0.0, 0.40, d));                                                   // its lit lip
		e = mix(e, hz * 0.75, 0.24 - 0.11 * fi);
		c = mix(c, e, smoothstep(-px, px, d));
	}
	// dust in the light; more of it the harder they work
	float t = clock * 0.05 + heat_t * 0.03;
	float du = ifbm(p * vec2(0.13, 0.22) + vec2(t * 2.0, -t)) * 0.65 + 0.35 * ifbm(p * 0.5 + vec2(t * 4.0, 0.0));
	c = mix(c, vec3(0.92, 0.62, 0.34), smoothstep(0.40, 0.80, du) * (0.10 + 0.08 * heat + 0.12 * drive) * smoothstep(16.0, 2.0, p.y));
	float sr = pow(vnoise(vec2(atan(p.y - sun.y, p.x - sun.x) * 7.0, clock * 0.08)), 2.0) * exp(-ds * 0.09);
	c += vec3(0.40, 0.24, 0.09) * sr * (0.5 + 0.2 * heat);
	if (boom_t < 4.0) {                                                      // a charge has gone off in the hill
		float up = 1.0 - exp(-boom_t * 2.4);
		for (int i = 0; i < 2; i++) {
			vec2 q = (p - vec2(i == 0 ? -16.0 : 16.5, 3.0 + 7.0 * up)) / vec2(4.2 + 2.6 * up, 1.5 + 8.0 * up);
			float n = ifbm(p * 0.7 + vec2(float(i) * 9.0, -boom_t * 1.6)) + 0.4 * inoise(p * 2.3 - vec2(0.0, boom_t * 3.0));
			float a = smoothstep(1.0, 0.55, length(q) + (0.75 - n) * 0.9) * smoothstep(4.0, 2.0, boom_t);
			vec3 s = mix(vec3(0.20, 0.10, 0.05), vec3(0.80, 0.52, 0.30), smoothstep(0.4, 1.0, n + q.y * 0.25));
			s = mix(s, vec3(1.0, 0.62, 0.14) * 1.2, exp(-boom_t * 5.0) * smoothstep(1.0, 0.2, length(q)));
			c = mix(c, s, a);
		}
	}
	ALBEDO = shown(c * 0.80);
}
