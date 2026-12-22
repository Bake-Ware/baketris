shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// a wall of stone, shelves of jars on it, and a circle drawn behind everything
	vec2 b = q * vec2(3.0, 5.0);
	b.x += 0.5 * mod(floor(b.y), 2.0);
	vec2 bf = abs(fract(b) - 0.5);
	float mort = smoothstep(0.40, 0.48, max(bf.x, bf.y * 0.96));
	float st = ifbm(q * 6.0 + ihash(floor(b)) * 9.0);
	c = mix(vec3(0.055, 0.035, 0.075), vec3(0.11, 0.075, 0.13), st) * (0.8 + 0.3 * ihash(floor(b) + 3.0));
	c = mix(c, vec3(0.020, 0.012, 0.03), mort * 0.8);
	float r = length(q - vec2(0.0, 0.05)), an = atan(q.y - 0.05, q.x);
	float T = clock * 0.08 + heat_t * 0.08;
	float ring_ = smoothstep(0.010, 0.003, abs(r - 0.92)) + smoothstep(0.008, 0.002, abs(r - 0.80)) + smoothstep(0.008, 0.002, abs(r - 1.22)) + smoothstep(0.006, 0.002, abs(r - 1.27));
	float a1 = an + T;
	float seg = floor(a1 * 3.8197);
	vec2 g = vec2(fract(a1 * 3.8197) - 0.5, (r - 0.86) * 18.0);
	float ru = max(step(abs(g.x - (ihash(vec2(seg, 1.0)) - 0.5) * 0.3), 0.05) * step(abs(g.y), 0.75), step(abs(g.y - (ihash(vec2(seg, 2.0)) - 0.5) * 1.0 + g.x * (ihash(vec2(seg, 3.0)) - 0.5) * 5.0), 0.14) * step(abs(g.x), 0.22));
	ru *= step(0.80, r) * step(r, 0.92);
	float pg = 9.0;
	for (int i = 0; i < 7; i++) {
		float a0 = float(i) * 2.6928 - T * 1.6, a2 = a0 + 2.6928;
		vec2 A = vec2(cos(a0), sin(a0)) * 1.22 + vec2(0.0, 0.05), B = vec2(cos(a2), sin(a2)) * 1.22 + vec2(0.0, 0.05);
		vec2 pa = q - A, ba = B - A;
		pg = min(pg, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)));
	}
	float glow_ = 0.55 + 0.20 * sin(clock * 1.3) + 0.25 * heat + 0.5 * beat * heat * 0.4;
	float ink = min(ring_ + ru + smoothstep(0.008, 0.002, pg), 1.0);
	c += vec3(0.55, 0.25, 1.0) * ink * 0.75 * glow_;
	c += vec3(0.40, 0.14, 0.80) * (exp(-abs(r - 0.92) * 12.0) + exp(-abs(r - 1.22) * 14.0) * 0.6 + exp(-pg * 22.0) * 0.4) * 0.20 * glow_;
	for (int i = 0; i < 2; i++) {                              // the shelves
		float sy = i == 0 ? 0.34 : -0.16;
		if (abs(q.x) > 0.62) {
			if (abs(q.y - sy) < 0.018) c = vec3(0.16, 0.075, 0.035) * (0.7 + 0.5 * inoise(q * vec2(60.0, 9.0)));
			float x = abs(q.x) * 7.5 + float(i) * 3.0 + step(0.0, q.x) * 11.0;
			float id = floor(x), f = fract(x) - 0.5;
			float h = 0.10 + 0.10 * ihash(vec2(id, 1.0 + float(i)));
			float yy = q.y - sy - 0.018;
			float w = yy < h * 0.62 ? 0.36 : yy < h * 0.80 ? 0.36 - (yy - h * 0.62) / (h * 0.18) * 0.20 : 0.16;
			if (yy > 0.0 && yy < h && abs(f) < w && ihash(vec2(id, 9.0)) > 0.18) {
				vec3 jc = 0.5 + 0.5 * cos(6.2832 * (ihash(vec2(id, 4.0 + float(i))) + vec3(0.0, 0.33, 0.67)));
				float lv = step(yy, h * (0.30 + 0.25 * ihash(vec2(id, 5.0))));
				c = mix(vec3(0.06, 0.05, 0.09), jc * (0.35 + 0.12 * sin(clock * 2.0 + id)), lv);
				c += vec3(0.5) * step(abs(f + w * 0.55), 0.035) * 0.4;
				if (yy > h * 0.88) c = vec3(0.20, 0.11, 0.05);
			}
		}
	}
	float sm = ifbm(vec2(q.x * 1.6 + clock * 0.05, q.y * 1.4 - clock * 0.14) + ifbm(q * 2.2 - clock * 0.05) * 0.9);
	c += vec3(0.16, 0.42, 0.18) * smoothstep(0.40, 0.80, sm) * smoothstep(0.35, -0.9, q.y) * 0.55 * (1.0 + 0.3 * heat);
	c += vec3(0.75, 0.42, 0.16) * exp(-length(q - vec2(-1.35, -0.45)) * 2.6) * 0.30 * (0.85 + 0.15 * sin(clock * 8.0)) + vec3(0.75, 0.42, 0.16) * exp(-length(q - vec2(1.35, -0.45)) * 2.6) * 0.30 * (0.85 + 0.15 * sin(clock * 7.1));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
