shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// a fan of rays behind a city of steps
	vec2 o = q - vec2(0.0, -0.55);
	float r = length(o), an = atan(o.x, o.y);
	float ray = step(0.5, fract(an * 5.0 + (clock + heat_t) * 0.015));
	float ring_ = step(0.06, abs(fract(r * 2.6 - heat_t * 0.02) - 0.5));
	c = mix(vec3(0.030, 0.022, 0.030), vec3(0.13, 0.075, 0.020), ray * (0.55 + 0.25 * sin(r * 3.0 - (clock * 0.6 + heat_t))) * (1.0 + 0.35 * heat + 0.4 * beat * heat * 0.4));
	c += vec3(0.85, 0.58, 0.18) * (1.0 - ring_) * 0.16;
	c += vec3(0.9, 0.55, 0.18) * exp(-r * 1.6) * 0.30;
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float x = q.x * (3.2 - fi * 0.8) + fi * 2.3;
		float id = floor(x), f = abs(fract(x) - 0.5);
		float h = -0.10 - 0.22 * fi + 0.62 * ihash(vec2(id, fi + 2.0)) * (1.0 - 0.18 * fi) + 0.20 * smoothstep(0.3, 1.2, abs(q.x));
		float st = f < 0.07 ? 0.34 : f < 0.17 ? 0.20 : f < 0.28 ? 0.08 : f < 0.40 ? 0.0 : -0.16;
		float top = h + st * (0.8 + 0.5 * ihash(vec2(id, fi + 9.0)));
		float spire = f < 0.012 ? 0.22 : 0.0;
		if (q.y < top + spire) {
			vec3 wall = mix(vec3(0.085, 0.060, 0.050), vec3(0.016, 0.012, 0.016), fi / 2.0);
			c = wall;
			float col_ = abs(fract(x * 13.0) - 0.5);
			float row = fract(q.y * 26.0);
			float lit = step(0.42 - 0.10 * heat, ihash(vec2(floor(x * 13.0), floor(q.y * 26.0) + fi * 40.0 + floor(clock * 0.3 + ihash(vec2(id, 3.0)) * 9.0) * 0.0)));
			c += vec3(1.0, 0.74, 0.32) * step(col_, 0.24) * step(0.25, row) * step(row, 0.75) * lit * (0.55 - 0.10 * fi) * step(q.y, top - 0.03);
			c += vec3(1.0, 0.78, 0.36) * smoothstep(0.012, 0.0, abs(q.y - top)) * 0.55;
			c += vec3(0.8, 0.5, 0.2) * step(abs(f - 0.17), 0.008) * 0.20;
		}
	}
	for (int i = 0; i < 2; i++) {                              // trains on the high line
		float fi = float(i);
		float ty = -0.42 - 0.22 * fi;
		if (abs(q.y - ty) < 0.012) c = vec3(0.30, 0.20, 0.10);
		if (q.y < ty && q.y > ty - 0.5 && abs(fract(q.x * 2.2 + fi * 0.3) - 0.5) < 0.03) c = vec3(0.05, 0.035, 0.03);
		float x = fract(q.x * 0.25 * (i == 0 ? 1.0 : -1.0) - (clock * 0.05 + heat_t * 0.04) + fi * 0.4);
		if (x < 0.22 && q.y > ty + 0.012 && q.y < ty + 0.075) { float car = fract(x / 0.044); c = vec3(0.10, 0.065, 0.04); if (car > 0.08 && car < 0.92 && fract(car * 4.0) > 0.25 && q.y > ty + 0.034 && q.y < ty + 0.060) c = vec3(1.0, 0.82, 0.45); if (car < 0.04) c = vec3(0.0); }
	}
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 s = q - vec2(-1.2 + fi * 1.2, -0.7);
		float a = 0.5 * sin((clock + heat_t * 0.5) * (0.22 + 0.08 * fi) + fi * 2.0);
		float al = abs(s.x * cos(a) - s.y * sin(a)), up = s.x * sin(a) + s.y * cos(a);
		c += vec3(1.0, 0.86, 0.60) * smoothstep(0.015 + 0.09 * up, 0.0, al) * step(0.0, up) * exp(-up * 0.8) * 0.13;
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
