shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y + 0.10;
	float T = clock * 0.6 + heat_t * 0.4;
	c = mix(vec3(1.0, 0.56, 0.22), vec3(0.42, 0.20, 0.24), smoothstep(-0.1, 0.65, y));
	c = mix(c, vec3(0.10, 0.10, 0.20), smoothstep(0.45, 1.15, y));
	// the mountain, at work
	vec2 v = q - vec2(0.92, -0.10);
	float sl = abs(v.x) - 0.12 - (0.62 - v.y) * 0.62;
	float rough_ = (inoise(vec2(q.x * 14.0, q.y * 10.0)) - 0.5) * 0.06;
	float plume = ifbm(vec2(q.x * 2.2 - v.y * 0.8, q.y * 1.8 - T * 0.25) + ifbm(q * 3.0 + T * 0.1));
	float pw = smoothstep(0.75, 0.0, abs(v.x + 0.35 * (v.y - 0.6) * (v.y - 0.6) ) / (0.18 + max(v.y - 0.55, 0.0) * 1.1)) * smoothstep(0.52, 0.66, v.y);
	c = mix(c, mix(vec3(0.16, 0.10, 0.10), vec3(0.75, 0.28, 0.10), smoothstep(0.7, 0.2, v.y - 0.45)), pw * smoothstep(0.30, 0.55, plume) * 0.95);
	if (sl + rough_ < 0.0 && v.y < 0.60 + rough_) {
		c = mix(vec3(0.14, 0.07, 0.07), vec3(0.30, 0.15, 0.11), inoise(q * 12.0) * 0.6);
		float lv = abs(v.x - 0.05 * sin(v.y * 13.0) - 0.03 * sin(v.y * 31.0)) - 0.016 - 0.03 * smoothstep(0.6, -0.2, v.y) * 0.5;
		c = mix(c, mix(vec3(1.0, 0.28, 0.04), vec3(1.0, 0.82, 0.25), inoise(vec2(q.x * 30.0, q.y * 16.0 + T * 3.0))), smoothstep(0.012, 0.0, lv) * step(v.y, 0.6));
	}
	for (int i = 0; i < 10; i++) {                             // it throws things
		float fi = float(i);
		float f = fract(T * (0.22 + 0.10 * ihash(vec2(fi, 1.0))) + ihash(vec2(fi, 2.0)));
		vec2 b = vec2(0.92 + (ihash(vec2(fi, 3.0)) - 0.5) * 1.3 * f, 0.50 + f * (1.1 + 0.4 * heat) * 0.9 - f * f * (1.5 + 0.2 * heat));
		c += vec3(1.0, 0.5, 0.12) * exp(-length(q - b) * 90.0) * 1.6 * smoothstep(0.2, 1.0, 0.6 + 0.4 * heat);
	}
	// far trees, and beasts among them
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float h = -0.20 - fi * 0.16 + 0.05 * sin(q.x * 3.0 + fi) + 0.07 * (inoise(vec2(q.x * (9.0 - fi * 2.0) + fi * 9.0, fi)) - 0.5) + 0.03 * inoise(vec2(q.x * 40.0, fi));
		vec3 gc = mix(vec3(0.52, 0.28, 0.16), vec3(0.035, 0.07, 0.04), (fi + 1.0) / 3.0);
		if (i == 1) {
			for (int k = 0; k < 2; k++) {                       // long necks, going slowly
				float fk = float(k);
				float x = fract(0.15 + fk * 0.5 + (clock + heat_t) * 0.010) * 4.6 - 2.3;
				float s = 0.34 - 0.08 * fk;
				vec2 d = (q - vec2(x, -0.16 + 0.04 * fk)) / s;
				float st = (clock * 1.4 + heat_t) + fk * 2.0;
				float b = length((d - vec2(0.0, 0.0)) * vec2(0.75, 1.35)) - 0.42;
				float nx = d.x - 0.40 - 0.25 * (d.y - 0.1) - 0.10 * sin(d.y * 1.6 + st * 0.3);
				b = min(b, max(abs(nx) - 0.13 + 0.05 * d.y, abs(d.y - 0.75) - 0.72));
				b = min(b, length((d - vec2(0.92 + 0.10 * sin(1.45 * 1.6 + st * 0.3), 1.46)) * vec2(0.8, 1.6)) - 0.17);
				b = min(b, max(abs(d.y - 0.05 + 0.45 * (d.x + 0.4)) - 0.12 - 0.10 * (d.x + 1.2), abs(d.x + 0.85) - 0.60));
				for (int j = 0; j < 4; j++) b = min(b, max(abs(d.x + 0.36 - 0.24 * float(j) - 0.06 * sin(st + float(j) * 1.7)) - 0.085, abs(d.y + 0.45) - 0.38));
				c = mix(c, mix(vec3(0.22, 0.13, 0.10), vec3(0.14, 0.09, 0.08), fk), smoothstep(0.03, -0.01, b));
			}
		}
		if (q.y < h) c = gc * (0.8 + 0.4 * inoise(q * vec2(50.0, 20.0)));
	}
	for (int i = 0; i < 4; i++) {                              // wings overhead
		float fi = float(i);
		vec2 o = vec2(fract(ihash(vec2(fi, 9.0)) + (clock + heat_t) * (0.02 + 0.01 * fi)) * 4.4 - 2.2, 0.48 + 0.12 * fi + 0.04 * sin(clock + fi));
		vec2 d = (q - o) / (0.11 + 0.03 * fi);
		float fl = sin((clock * 3.0 + heat_t * 2.0) + fi * 2.0) * 0.5;
		float wy = d.y - abs(d.x) * fl + 0.25 * d.x * d.x * fl;
		float b = max(abs(wy) - 0.17 * (1.0 - abs(d.x) * 0.85), abs(d.x) - 1.1);
		b = min(b, max(abs(d.y + 0.02) - 0.05, abs(d.x * 0.2)) + step(0.10, abs(d.x)));
		c = mix(c, vec3(0.10, 0.06, 0.07), smoothstep(0.03, -0.02, b));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
