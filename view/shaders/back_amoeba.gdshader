shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock * 0.20 + heat_t * 0.12;
	float n = ifbm(q * 2.6 + T * 0.1);
	c = mix(vec3(0.60, 0.72, 0.56), vec3(0.78, 0.80, 0.66), n);
	// out of focus, behind
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		vec2 o = vec2(fract(ihash(vec2(fi, 1.0)) + T * 0.05 * (ihash(vec2(fi, 3.0)) - 0.5)) * 3.8 - 1.9, ihash(vec2(fi, 2.0)) * 2.4 - 1.2);
		float r = 0.16 + 0.16 * ihash(vec2(fi, 4.0));
		float d = length(q - o) / r;
		c = mix(c, vec3(0.52, 0.62, 0.56), smoothstep(1.2, 0.8, d) * 0.25);
		c = mix(c, vec3(0.90, 0.92, 0.80), smoothstep(0.16, 0.0, abs(d - 1.1)) * 0.22);
	}
	// two great slow ones, all arms
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 o = vec2(i == 0 ? -1.15 : 1.22, i == 0 ? -0.38 : 0.30) + 0.07 * vec2(sin(T * 1.3 + fi), cos(T * 1.7 + fi * 2.0));
		vec2 d = q - o;
		float f = 0.0;
		for (int k = 0; k < 8; k++) {
			float fk = float(k);
			float a = fk * 0.785 + fi + 0.5 * sin(T * 1.2 + fk * 1.9);
			float l = 0.12 + 0.14 * (0.5 + 0.5 * sin(T * 2.0 + fk * 2.4 + fi * 3.0)) * (1.0 + 0.25 * heat);
			vec2 e = d - vec2(cos(a), sin(a)) * l;
			f += 0.0062 / (dot(e, e) + 0.0030);
		}
		f += 0.020 / (dot(d, d) + 0.006);
		float m = smoothstep(2.55, 2.85, f);
		float st = inoise(d * 26.0 + vec2(sin(T), cos(T)) * 2.0);
		vec3 cc = i == 0 ? vec3(0.42, 0.55, 0.62) : vec3(0.62, 0.45, 0.55);
		vec3 b = mix(cc, cc * 1.4 + 0.15, st * 0.6);
		b = mix(b, cc * 0.40, smoothstep(0.075, 0.055, length(d - vec2(0.03, -0.02))));
		c = mix(c, b, m * 0.85);
		c = mix(c, cc * 0.30, smoothstep(0.55, 0.0, abs(f - 2.8)) * 0.75);
		c = mix(c, vec3(0.96, 0.97, 0.86), smoothstep(0.35, 0.0, abs(f - 2.15)) * 0.4);
	}
	// rods and spirals, swimming
	for (int i = 0; i < 16; i++) {
		float fi = float(i);
		float an = ihash(vec2(fi, 7.0)) * 6.28 + sin(T * 1.5 + fi * 2.0) * 0.8;
		vec2 dir = vec2(cos(an), sin(an));
		vec2 o = vec2(ihash(vec2(fi, 8.0)), ihash(vec2(fi, 9.0))) * vec2(4.0, 2.6) + vec2(cos(fi), sin(fi * 1.7)) * T * 0.5;
		o = mod(o, vec2(4.0, 2.6)) - vec2(2.0, 1.3);
		vec2 d = q - o;
		vec2 l = vec2(dot(d, dir), d.x * -dir.y + d.y * dir.x);
		if (i % 3 == 0) l.y += 0.014 * sin(l.x * 70.0 - clock * 12.0) * step(abs(l.x), 0.10);
		float k = length(vec2(max(abs(l.x) - 0.045, 0.0), l.y)) - 0.017;
		if (i % 3 == 0) k = length(vec2(max(abs(l.x) - 0.09, 0.0), l.y)) - 0.006;
		float tail = abs(l.y - 0.010 * sin(l.x * 90.0 + clock * 18.0)) + step(0.0, l.x + 0.055) + step(l.x, -0.16);
		vec3 cc = i % 2 == 0 ? vec3(0.35, 0.16, 0.42) : vec3(0.12, 0.34, 0.36);
		c = mix(c, cc, smoothstep(0.004, -0.004, k) * 0.85);
		c = mix(c, cc, smoothstep(0.005, 0.001, tail) * 0.5 * step(0.5, mod(fi, 3.0)));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
