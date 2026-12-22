shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	c = vec3(0.80, 0.64, 0.42);
	// pages of notes: lines of a hand nobody can read, and figures
	float T = floor(clock * 3.0) / 3.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 o = vec2(i % 2 == 0 ? -1.12 : 1.16, i < 2 ? -0.62 : 0.12);
		vec2 p = q - o + vec2(0.40, 0.0);
		if (p.x > 0.0 && p.x < 0.74 && abs(p.y) < 0.24) {
			float row = floor(p.y * 26.0);
			float ry = fract(p.y * 26.0) - 0.5;
			float len = 0.45 + 0.29 * ihash(vec2(row, fi));
			float x = 0.74 - p.x;                               // right to left
			float wd = inoise(vec2(x * 60.0, row * 7.0 + fi * 31.0)) - 0.5;
			float up = inoise(vec2(x * 130.0, row * 3.0 + fi)) - 0.5;
			float gap = step(0.18, inoise(vec2(x * 17.0, row + fi * 9.0)));
			float write = step(x, len) * step(fract(T * 0.05 + fi * 0.2 + row * 0.02), 0.97);
			float s = smoothstep(0.16, 0.05, abs(ry - wd * 0.7 - up * 0.5)) * gap * write;
			c = mix(c, vec3(0.16, 0.075, 0.03), s * 0.65);
		}
	}
	vec2 m = q - vec2(-1.18, 0.55);                              // a figure in a circle and a square: only their lines
	float g = min(abs(length(m) - 0.30), abs(max(abs(m.x), abs(m.y + 0.04)) - 0.27));
	for (int k = 0; k < 6; k++) { float an = float(k) * 0.5236 + (clock + heat_t) * 0.05; g = min(g, abs(m.x * cos(an) + m.y * sin(an)) + step(0.30, length(m))); }
	c = mix(c, vec3(0.16, 0.075, 0.03), smoothstep(0.007, 0.002, g) * 0.7);
	vec2 s2 = q - vec2(1.2, 0.60);                               // a spiral of squares
	float a2 = atan(s2.y, s2.x), r2 = length(s2);
	float sp = abs(fract(log(r2 + 0.001) * 1.9 - a2 / 6.2832 - (clock + heat_t) * 0.04) - 0.5);
	c = mix(c, vec3(0.16, 0.075, 0.03), smoothstep(0.47, 0.49, sp + 0.49 - 0.5 * step(0.02, sp) * 0.04) * step(r2, 0.34) * 0.6);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
