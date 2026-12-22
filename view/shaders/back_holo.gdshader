shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// a dark room; a floor of lights; beams going up
	c = mix(vec3(0.004, 0.018, 0.030), vec3(0.002, 0.005, 0.012), smoothstep(-0.6, 0.8, q.y));
	if (q.y < -0.35) {
		float d = 0.10 / (-0.35 - q.y + 0.012);
		vec2 g = vec2(q.x * d * 3.0, d * 3.0 - (clock + heat_t) * 0.25);
		vec2 f = abs(fract(g) - 0.5);
		float h = ihash(floor(g));
		c += vec3(0.05, 0.40, 0.50) * smoothstep(0.44, 0.49, max(f.x, f.y)) * exp(-d * 0.5) * 0.6;
		c += vec3(0.1, 0.7, 0.8) * step(0.93, fract(h + clock * 0.2)) * exp(-d * 0.6) * 0.30;
	}
	for (int i = 0; i < 4; i++) {
		float x = -1.2 + float(i) * 0.8;
		float w = 0.10 + (q.y + 0.6) * 0.16;
		float b = smoothstep(w, 0.0, abs(q.x - x)) * smoothstep(-0.65, -0.3, q.y) * exp(-(q.y + 0.6) * 0.8);
		c += vec3(0.03, 0.22, 0.28) * b * (0.55 + 0.45 * step(0.4, fract(q.y * 40.0 - clock * 2.0))) * (1.0 + 0.3 * heat);
	}
	// columns of figures at the sides
	if (abs(q.x) > 1.18) {
		vec2 cs = floor(vec2(abs(q.x) * 46.0, q.y * 30.0 + floor((clock + heat_t) * 2.0)));
		float on_ = step(0.45, ihash(cs)) * step(ihash(vec2(cs.y, 4.0)), (1.56 - abs(q.x)) * 3.5);
		vec2 f = fract(vec2(abs(q.x) * 46.0, q.y * 30.0));
		c += vec3(0.08, 0.60, 0.70) * on_ * step(f.x, 0.7) * step(abs(f.y - 0.5), 0.24) * 0.28;
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
