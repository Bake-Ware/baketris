shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y;
	c = mix(vec3(0.09, 0.15, 0.10), vec3(0.015, 0.022, 0.035), smoothstep(-0.2, 0.9, y));
	vec2 m = q - vec2(0.98, 0.56);
	float r = length(m);
	c += vec3(0.60, 0.72, 0.40) * exp(-max(r - 0.2, 0.0) * 3.2) * 0.22;
	if (r < 0.22) c = mix(vec3(0.62, 0.70, 0.42), vec3(0.40, 0.46, 0.28), smoothstep(0.45, 0.62, ifbm(m * 9.0 + 3.0)));
	float cl = ifbm(vec2(q.x * 1.3 + clock * 0.03, q.y * 3.0));
	c = mix(c, vec3(0.02, 0.03, 0.03), smoothstep(0.45, 0.75, cl) * smoothstep(0.0, 0.5, y) * 0.9);
	for (int i = 0; i < 2; i++) {                             // the hill, its stones and its trees
		float fi = float(i);
		float h = -0.16 - fi * 0.10 + 0.10 * sin(q.x * (2.0 + fi) + fi * 2.0);
		float gx = q.x * (9.0 - fi * 3.0) + fi * 4.0;
		float id = floor(gx);
		float f = fract(gx) - 0.5;
		float sh_ = ihash(vec2(id, fi));
		float lean = (ihash(vec2(id, fi + 5.0)) - 0.5) * 0.5;
		float gy = (y - h) * (9.0 - fi * 3.0);
		float fx = f - lean * gy;
		float st = step(abs(fx), 0.20) * step(gy, 0.50 + 0.25 * sh_ + 0.12 * cos(fx * 8.0));
		if (sh_ > 0.75) st = max(step(abs(fx), 0.05) * step(gy, 0.9), step(abs(fx), 0.22) * step(abs(gy - 0.62), 0.05));
		if (sh_ < 0.25) st = 0.0;
		if (y < h || (st > 0.5 && gy > -0.1)) c = mix(vec3(0.030, 0.045, 0.035), vec3(0.008, 0.012, 0.012), fi);
	}
	// shapes going by, not quickly
	for (int i = 0; i < 7; i++) {
		float fi = float(i);
		float sp = 0.020 + 0.012 * ihash(vec2(fi, 2.0));
		float x = fract(ihash(vec2(fi, 1.0)) + (clock + heat_t * 0.8) * sp) * 4.4 - 2.2;
		float sc = 0.16 + 0.07 * ihash(vec2(fi, 3.0));
		float st = (clock * 2.0 + heat_t) + fi * 2.0;
		vec2 d = (q - vec2(x, -0.40 - 0.10 * ihash(vec2(fi, 4.0)) + 0.008 * abs(sin(st)))) / sc;
		d.x += 0.12 * sin(st * 0.5) * d.y - 0.10 * d.y;
		float b = length((d - vec2(0.0, 1.62)) * vec2(1.0, 0.9)) - 0.24;
		b = min(b, max(abs(d.x) - 0.26 + 0.05 * d.y, abs(d.y - 0.85) - 0.55));
		b = min(b, max(abs(d.x - 0.14 - 0.10 * sin(st)) - 0.10, abs(d.y + 0.15) - 0.55));
		b = min(b, max(abs(d.x + 0.14 + 0.10 * sin(st)) - 0.10, abs(d.y + 0.15) - 0.55));
		b = min(b, max(abs(d.x - 0.45) - 0.36, abs(d.y - 1.12 - 0.08 * sin(st)) - 0.085));
		c = mix(c, vec3(0.006, 0.010, 0.010), smoothstep(0.05, -0.02, b));
		float e = min(length(d - vec2(0.05, 1.66)), length(d - vec2(0.19, 1.66)));
		c += vec3(0.85, 1.0, 0.25) * exp(-e * 26.0) * (0.6 + 0.5 * heat * 0.5 + 0.4 * beat * heat * 0.4);
	}
	float fog = ifbm(vec2(q.x * 1.6 - clock * 0.06, q.y * 4.0 + clock * 0.03)) * smoothstep(0.05, -0.75, y);
	c = mix(c, vec3(0.22, 0.34, 0.17) * (1.0 + 0.25 * heat), clamp(fog * 1.25, 0.0, 0.9));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
