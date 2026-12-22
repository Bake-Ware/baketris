shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y + 0.12;
	c = mix(vec3(0.10, 0.16, 0.36), vec3(0.012, 0.018, 0.075), smoothstep(-0.1, 1.0, y));
	vec2 sc = floor(q * 100.0);
	c += step(0.993, ihash(sc)) * smoothstep(0.05, 0.5, y) * (0.5 + 0.5 * sin(clock * 1.5 + ihash(sc + 3.0) * 60.0)) * 0.8;
	float au = ifbm(vec2(q.x * 1.8 + 0.2 * sin(q.y * 2.0 + clock * 0.25), clock * 0.05));
	c += mix(vec3(0.05, 0.55, 0.30), vec3(0.40, 0.10, 0.45), q.y) * smoothstep(0.48, 0.75, au) * smoothstep(0.1, 0.45, y) * smoothstep(1.1, 0.5, y) * (0.28 + 0.14 * heat);
	for (int i = 0; i < 4; i++) {                              // hills, trees, a village with its lamps lit
		float fi = float(i);
		float h = -0.10 - 0.13 * fi + 0.10 * sin(q.x * (1.6 + fi * 0.5) + fi * 2.2);
		float x = q.x * (10.0 - fi * 1.8) + fi * 5.0;
		float id = floor(x), f = fract(x) - 0.5;
		float sd = ihash(vec2(id, fi));
		float ty = (q.y - h) * (10.0 - fi * 1.8);
		vec3 sn = mix(vec3(0.22, 0.30, 0.52), vec3(0.62, 0.72, 0.92), fi / 3.0);
		if (sd > 0.45 && ty < 1.8 * sd) {                        // a fir, snow on it
			float lv = fract(ty * 2.2);
			float w = (1.8 * sd - ty) * 0.26 + (1.0 - lv) * 0.10;
			if (abs(f) < w && ty > 0.0) c = lv > 0.72 ? sn * 0.95 : mix(vec3(0.03, 0.10, 0.12), vec3(0.04, 0.17, 0.13), fi / 3.0);
		} else if (sd < 0.22) {                                   // a house
			float hh = 0.55 + sd;
			if (abs(f) < 0.34 && ty < hh && ty > 0.0) { c = vec3(0.10, 0.06, 0.07) * (1.0 + fi * 0.3); if (abs(abs(f) - 0.16) < 0.07 && abs(ty - hh * 0.5) < 0.12) c = vec3(1.0, 0.72, 0.28) * (0.85 + 0.15 * sin(clock * 3.0 + id * 5.0)); }
			if (ty > hh && ty < hh + 0.42 && abs(f) < 0.44 - (ty - hh) * 1.0) c = sn * 0.95;
			vec2 sm = vec2(f - 0.2, ty - hh - 0.4);
			if (sm.y > 0.0) c += vec3(0.25) * smoothstep(0.5, 0.75, ifbm(vec2(sm.x * 5.0 + sin(sm.y * 2.0 + clock) * 0.6, sm.y * 2.0 - clock * 0.8))) * smoothstep(0.35, 0.0, abs(sm.x - 0.15 * sm.y)) * smoothstep(1.4, 0.2, sm.y) * 0.5;
		}
		if (q.y < h) c = sn * (0.82 + 0.20 * smoothstep(0.10, 0.0, h - q.y)) + step(0.992, ihash(floor(q * 170.0))) * 0.5 * (0.5 + 0.5 * sin(clock * 3.0 + q.x * 90.0));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
