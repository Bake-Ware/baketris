shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// A cut through a garden: grass and a strip of sky at the top, black soil with roots in it, clay and stones below, and tunnels, in which somebody
// is always on the way. In OVERDRIVE it rains: the water runs down through it all and stands in the tunnels.
uniform float boom_t = 99.0;
uniform float drive = 0.0;
float seg_(float a, float b, float x) { return smoothstep(a, a + 0.6, x) * smoothstep(b, b - 0.6, x); }
float tun(int i, float x) {                       // the middle of tunnel i at x
	float f = float(i);
	return (i == 0 ? 15.6 : (i == 1 ? 10.2 : (i == 2 ? 4.4 : -0.6))) + 1.15 * sin(x * (0.21 + 0.05 * f) + f * 2.3) + 0.45 * sin(x * 0.63 + f * 4.0);
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	float px = fwidth(p.x) * 1.1;
	if (boom_t < 1.4) p += vec2(sin(boom_t * 61.0), cos(boom_t * 53.0)) * 0.10 * exp(-boom_t * 3.5);
	float top = 21.1 + 0.35 * sin(p.x * 0.4) + 0.2 * sin(p.x * 1.1 + 2.0);
	float n1 = vnoise(p * vec2(0.9, 1.3)), n2 = vnoise(p * 3.7), n3 = vnoise(p * 11.0);
	float g = n1 * 0.5 + n2 * 0.3 + n3 * 0.2;
	// soil, by its depth
	float dep = top - p.y + (n1 - 0.5) * 2.2;
	vec3 c = mix(vec3(0.085, 0.042, 0.022), vec3(0.20, 0.098, 0.045), smoothstep(2.0, 9.0, dep));
	c = mix(c, vec3(0.34, 0.165, 0.070), smoothstep(9.0, 16.0, dep));
	c = mix(c, vec3(0.30, 0.20, 0.115), smoothstep(17.0, 22.0, dep));
	c *= 0.55 + 0.95 * g;
	c = mix(c, c * 1.8 + 0.02, step(0.985, ihash(floor(p * 9.0))));
	// stones, each with its light side
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? 3.1 : 1.35;
		vec2 q = p / s + float(k) * 7.3, i = floor(q);
		float h = ihash(i + float(k) * 40.0);
		if (h < (k == 0 ? 0.42 : 0.30)) {
			vec2 e = q - i - 0.5 - 0.18 * vec2(sin(h * 90.0), cos(h * 70.0));
			float a = h * 30.0; e = vec2(e.x * cos(a) + e.y * sin(a), e.y * cos(a) - e.x * sin(a)) * vec2(1.0, 1.45);
			float r = length(e) + 0.05 * vnoise(e * 7.0 + h * 30.0), R = 0.17 + 0.16 * fract(h * 17.0);
			vec2 l = q - i - 0.5 - 0.18 * vec2(sin(h * 90.0), cos(h * 70.0));
			vec3 st = mix(vec3(0.34, 0.31, 0.28), vec3(0.46, 0.33, 0.21), fract(h * 7.0)) * (0.55 + 1.3 * clamp(dot(l / R, vec2(-0.35, 0.65)) * 0.5 + 0.25, 0.0, 1.0)) * (0.85 + 0.3 * n3);
			c = mix(c * (1.0 - 0.5 * smoothstep(R + 0.10, R, r)), st, smoothstep(px / s, -px / s, r - R) * step(1.3, dep));
		}
	}
	// roots come down from the grass, thinner and thinner
	for (int k = 0; k < 3; k++) {
		float f = float(k), cell = 5.3 - f * 1.4, x = p.x + f * 2.1, i = floor(x / cell), h = ihash(vec2(i, f + 60.0));
		float len = 3.0 + 9.5 * h, y = clamp(dep / len, 0.0, 1.0);
		float m = (i + 0.5) * cell + (h - 0.5) * 2.0 + 0.75 * sin(p.y * 0.8 + h * 20.0) * y + 0.25 * sin(p.y * 2.3 + h * 9.0) * y;
		float w = (0.24 - 0.05 * f) * (1.0 - y);
		float d = abs(x - m) - w;
		c = mix(c, vec3(0.50, 0.33, 0.18) * (0.55 + 0.6 * smoothstep(w, -w, x - m)), smoothstep(px, -px, d) * step(0.0, dep) * step(y, 0.99));
		float b = abs(p.y - (top - len * 0.42) + 0.55 * abs(x - m) + 0.12 * sin(x * 5.0)) - 0.07 * (1.0 - abs(x - m) / 1.6);
		c = mix(c, vec3(0.42, 0.27, 0.15), smoothstep(px, -px, b) * step(abs(x - m), 1.6));
	}
	// tunnels, and who is in them
	for (int k = 0; k < 4; k++) {
		float f = float(k), m = tun(k, p.x), sl = (tun(k, p.x + 0.1) - m) * 10.0;
		float d = (p.y - m) / sqrt(1.0 + sl * sl), w = 0.98 + 0.13 * vnoise(vec2(p.x * 1.4, f * 9.0));
		if (abs(d) > w + 0.4) continue;
		float in_ = smoothstep(px, -px, abs(d) - w);
		vec3 t = vec3(0.040, 0.020, 0.012) * (0.7 + 0.8 * n3) + vec3(0.10, 0.05, 0.025) * smoothstep(-0.2, -1.0, d / w);
		// water stands in it when it rains
		float lvl = -w + 1.25 * drive + 0.06 * sin(p.x * 2.0 + clock * 3.0);
		c = mix(c * (1.0 - 0.45 * smoothstep(0.35, 0.0, abs(d) - w)), t, in_);
		c += vec3(0.24, 0.13, 0.06) * smoothstep(0.12, 0.0, abs(d + w + 0.03)) * 0.7;                 // the lit lower lip
		// a worm on its way: thick and thin
		float dirn = k % 2 == 0 ? 1.0 : -1.0, go = (clock * (0.55 + 0.17 * f) + heat_t * 0.45) * dirn;
		float L = 5.2, sp = 15.0 + 2.0 * f, q = p.x - go * 1.0 + f * 5.0, i = floor(q / sp), x = (q - (i + 0.5) * sp) * dirn;
		float h = ihash(vec2(i, f + 9.0));
		float st = 1.0 + 0.16 * sin(clock * 2.6 + heat_t + f);
		float u = x / (L * st);                                                      // -0.5 its tail .. 0.5 its face
		if (abs(u) < 0.56) {
			float R = 0.58 * (1.0 + 0.13 * sin(u * 13.0 - clock * 5.2 - heat_t * 2.0)) * sqrt(max(1.0 - pow(abs(u) / 0.53, 7.0), 0.0));
			float o = d + w * 0.32 - 0.13 * sin(u * 8.0 + clock * 2.0);
			float a = smoothstep(px, -px, abs(o) - R);
			vec3 b = h < 0.4 ? vec3(0.86, 0.33, 0.30) : (h < 0.7 ? vec3(0.80, 0.42, 0.26) : vec3(0.74, 0.30, 0.42));
			float y = clamp(o / max(R, 0.01), -1.0, 1.0), rg = fract(u * 21.0);
			vec3 wo = b * (0.42 + 0.60 * smoothstep(-1.0, 0.7, y)) * (0.72 + 0.28 * sin(rg * 3.1416)) + vec3(0.55, 0.42, 0.36) * smoothstep(0.20, 0.0, abs(y - 0.55)) * 0.55;
			wo = mix(wo, vec3(0.95, 0.55, 0.36) * (0.5 + 0.5 * smoothstep(-1.0, 0.7, y)), smoothstep(0.07, 0.05, abs(u - 0.18)));
			vec2 e = vec2((u - 0.445) * L * st, o - 0.10);
			float er = length(e);
			wo = mix(wo, vec3(0.96), smoothstep(px, -px, er - 0.19));
			wo = mix(wo, vec3(0.03), smoothstep(px, -px, length(e - vec2(0.05, 0.0)) - 0.095));
			wo = mix(wo, vec3(0.25, 0.03, 0.04), smoothstep(px, -px, max(abs(o + 0.20 - 0.4 * pow((u - 0.47) * L, 2.0)) - 0.03, abs((u - 0.475) * L) - 0.18)));
			c = mix(c, wo, a);
		}
		c = mix(c, vec3(0.10, 0.22, 0.27) + c * 0.45 + vec3(0.4, 0.5, 0.5) * smoothstep(0.08, 0.0, abs(d - lvl)), in_ * smoothstep(px, -px, d - lvl) * step(0.02, drive) * 0.8);
	}
	// rain runs down through the ground
	if (drive > 0.01) {
		float x = p.x * 1.6 + 0.4 * sin(p.y * 0.9), i = floor(x), h = ihash(vec2(i, 3.0));
		float y = fract(p.y * 0.07 + clock * (0.55 + 0.4 * h) + h * 9.0);
		c += vec3(0.25, 0.45, 0.52) * smoothstep(0.10, 0.02, abs(fract(x) - 0.5)) * smoothstep(0.86, 1.0, y) * drive * 0.7;
	}
	// the grass, the sky
	float bl = 0.55 + 1.1 * vnoise(vec2(p.x * 5.0 + 0.6 * (p.y - top) * sin(clock * 1.3 + p.x), 2.0)) * ihash(vec2(floor(p.x * 7.0), 4.0));
	vec3 sky = mix(vec3(0.42, 0.68, 0.80), vec3(0.16, 0.20, 0.27), max(drive, mood.x * 0.8));
	sky += vec3(0.5) * drive * smoothstep(0.92, 1.0, fract(p.y * 0.3 + clock * 2.6 + ihash(vec2(floor(p.x * 5.0), 1.0)))) * 0.4;
	c = mix(c, sky, smoothstep(-px, px, p.y - top));
	vec3 gr = mix(vec3(0.075, 0.24, 0.025), vec3(0.30, 0.55, 0.08), smoothstep(-0.4, 1.0, p.y - top)) * (0.7 + 0.6 * ihash(vec2(floor(p.x * 7.0), 8.0)));
	c = mix(c, gr, smoothstep(px, -px, p.y - top - bl) * smoothstep(-0.55, -0.25, p.y - top + 0.2 * n2));
	ALBEDO = shown(c);
}
