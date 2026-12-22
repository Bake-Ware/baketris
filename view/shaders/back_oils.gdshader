shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock * 0.05 + heat_t * 0.05;
	float hor = -0.12 + 0.05 * sin(q.x * 1.3 + 0.6);
	vec2 p = q;
	if (q.y > hor) {
		// a sky that is stirred round, and back (wound up for ever it would be all hairlines)
		vec2 cs[3] = {vec2(-0.95, 0.55), vec2(1.05, 0.42), vec2(0.1, 0.85)};
		float sg[3] = {1.0, -1.0, 1.0};
		for (int i = 0; i < 3; i++) {
			vec2 d = p - cs[i];
			float r = length(d);
			float a = sg[i] * 2.4 * exp(-r * 2.1) * (1.0 + 0.3 * heat) + sg[i] * 3.2 * sin(T * 1.9) * exp(-r * 2.6);
			p = cs[i] + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
		}
		float b = fract(p.y * 5.0 + ifbm(p * vec2(2.0, 5.0)) * 0.9 + p.x * 0.8);
		float n = ifbm(p * vec2(7.0, 20.0));
		c = mix(vec3(0.06, 0.16, 0.46), vec3(0.18, 0.46, 0.72), b);
		c = mix(c, vec3(0.95, 0.86, 0.42), smoothstep(0.80, 0.97, b) * 0.75);
		c = mix(c, vec3(0.75, 0.50, 0.62), smoothstep(0.55, 0.0, q.y - hor) * 0.55);
		c *= 0.80 + 0.40 * n;
		for (int i = 0; i < 3; i++) {
			float r = length(q - cs[i]);
			float rg = 0.5 + 0.5 * sin(r * 70.0 - (clock + heat_t));
			c = mix(c, mix(vec3(1.0, 0.72, 0.18), vec3(1.0, 0.96, 0.66), rg), smoothstep(0.17, 0.05, r) * (0.75 + 0.25 * rg));
			c = mix(c, vec3(1.0, 0.98, 0.82), smoothstep(0.06, 0.04, r));
		}
	} else {
		// fields, and a dark tree or two
		float d = hor - q.y;
		float row = fract((q.x * 0.9 + d * 0.3) / (d + 0.16) * 1.3 + ifbm(q * 6.0) * 0.5);
		c = mix(vec3(0.62, 0.42, 0.07), vec3(0.95, 0.75, 0.20), row);
		c = mix(c, vec3(0.22, 0.42, 0.12), smoothstep(0.45, 0.62, ifbm(vec2(q.x * 2.0, d * 7.0) + 3.0)));
		c = mix(c, vec3(0.65, 0.18, 0.12), step(0.80, inoise(q * vec2(34.0, 40.0))) * smoothstep(0.1, 0.4, d) * 0.8);
		c *= 0.82 + 0.35 * inoise(q * vec2(20.0, 60.0));
	}
	for (int i = 0; i < 4; i++) {                             // trees like flames
		float fi = float(i);
		vec2 o = vec2(i % 2 == 0 ? -1.30 + fi * 0.16 : 1.0 + fi * 0.14, -0.62 + 0.10 * fi);
		vec2 d = q - o;
		float h = 0.85 - 0.16 * fi;
		float sw = 0.04 * sin(d.y * 7.0 + (clock * 0.8 + heat_t) + fi) * d.y;
		float w = 0.11 * sin(clamp(d.y / h, 0.0, 1.0) * 3.0) * (1.0 + 0.35 * inoise(vec2(d.y * 14.0, fi * 7.0 + floor(d.x * 9.0))));
		if (d.y > 0.0 && d.y < h && abs(d.x - sw) < w) c = mix(vec3(0.02, 0.09, 0.07), vec3(0.16, 0.30, 0.10), inoise(vec2(d.x * 60.0 - d.y * 12.0, d.y * 9.0 - clock * 0.3)));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
