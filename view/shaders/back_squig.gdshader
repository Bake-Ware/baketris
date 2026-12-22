shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = clock * 0.6 + heat_t * 0.5;
	float st = floor(clock * 6.0);
	vec2 w = (vec2(inoise(q * 3.0 + st * 2.0), inoise(q * 3.0 + 7.0 + st * 2.0)) - 0.5) * 0.02;
	vec2 p = q + w;
	// four colours of wall, in wonky bands
	float b = p.x * 0.55 + 0.22 * sin(p.y * 2.4 + T * 0.3) + T * 0.06;
	float id = mod(floor(b * 2.0), 4.0);
	c = id < 0.5 ? vec3(0.10, 0.62, 0.62) : id < 1.5 ? vec3(0.95, 0.72, 0.30) : id < 2.5 ? vec3(0.72, 0.30, 0.62) : vec3(0.96, 0.50, 0.45);
	float fb = fract(b * 2.0);
	if (id < 0.5 && length(fract(p * 7.0) - 0.5) < 0.16) c = vec3(0.30, 0.85, 0.78);
	if (id > 0.5 && id < 1.5) { vec2 g = fract(p * 9.0); if (min(g.x, g.y) < 0.07) c = vec3(0.86, 0.50, 0.16); }
	if (id > 1.5 && id < 2.5 && abs(fract(p.y * 5.0) - 0.5 - 0.22 * (abs(fract(p.x * 4.0) - 0.5) * 2.0 - 0.5)) < 0.06) c = vec3(0.95, 0.75, 0.25);
	if (id > 2.5 && fract((p.x + p.y) * 6.0) < 0.30) c = vec3(1.0, 0.66, 0.55);
	if (fb < 0.03) c = vec3(0.02, 0.015, 0.04);
	// shapes tumbling by, with shadows
	for (int i = 0; i < 12; i++) {
		float fi = float(i);
		vec2 h = vec2(ihash(vec2(fi, 1.0)), ihash(vec2(fi, 2.0)));
		vec2 o = vec2(fract(h.x + T * 0.03 * (0.5 + h.y)) * 4.0 - 2.0, (h.y * 2.0 - 1.0) * 0.95 + 0.08 * sin(T * 1.7 + fi));
		if (abs(o.x) < 0.55) o.x += sign(o.x + 0.01) * 0.55;
		float an = T * (0.5 + h.x) * (h.y > 0.5 ? 1.0 : -1.0) + fi;
		float sz = (0.10 + 0.10 * h.x) * (1.0 + 0.15 * beat * heat * 0.5);
		for (int s = 0; s < 2; s++) {
			vec2 d = p - o - (s == 0 ? vec2(0.022, -0.022) : vec2(0.0));
			d = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * d / sz;
			int k = i % 5;
			float f = 9.0;
			if (k == 0) f = max(abs(d.x) * 0.87 + d.y * 0.5, -d.y) - 0.6;
			else if (k == 1) f = abs(length(d) - 0.75) - 0.25;
			else if (k == 2) f = abs(d.y - 0.35 * sin(d.x * 5.0)) - 0.18 + step(1.3, abs(d.x)) * 9.0;
			else if (k == 3) f = max(abs(d.x), abs(d.y)) - 0.75;
			else f = abs(d.y - (abs(fract(d.x * 0.9) - 0.5) * 2.0 - 0.5) * 0.7) - 0.2 + step(1.4, abs(d.x)) * 9.0;
			if (f < 0.0) {
				vec3 cc = i % 4 == 0 ? vec3(1.0, 0.88, 0.20) : i % 4 == 1 ? vec3(0.20, 0.30, 0.90) : i % 4 == 2 ? vec3(0.95, 0.20, 0.50) : vec3(0.30, 0.90, 0.45);
				if (s == 0) c = vec3(0.02, 0.015, 0.04);
				else c = k == 3 && fract(d.x * 2.0) < 0.5 ? vec3(0.98) : cc;
				if (s == 1 && f > -0.07) c = vec3(0.02, 0.015, 0.04);
			}
		}
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
