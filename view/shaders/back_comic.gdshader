shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = floor(clock * 8.0) / 8.0;
	// three panels of one night, with white gutters
	float sl = q.x + q.y * 0.10;
	float g1 = -0.62, g2 = 0.62;
	float id = sl < g1 ? 0.0 : sl > g2 ? 2.0 : 1.0;
	vec3 paper = vec3(0.86, 0.80, 0.66);
	if (id < 0.5) {
		// the city, from over the roofs; a moon with a ring
		c = mix(vec3(0.02, 0.10, 0.42), vec3(0.08, 0.40, 0.72), smoothstep(0.9, -0.4, q.y));
		vec2 m = q - vec2(-1.22, 0.52);
		if (length(m) < 0.20) c = vec3(1.0, 0.92, 0.55);
		if (abs(length(m) - 0.27) < 0.012) c = vec3(0.45, 0.75, 1.0);
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float x = q.x * (7.0 - fi * 1.5) + fi * 3.3 + T * 0.02 * fi;
			float b = floor(x);
			float h = -0.25 - fi * 0.28 + ihash(vec2(b, fi)) * 0.55;
			if (q.y < h) {
				c = fi < 0.5 ? vec3(0.02, 0.05, 0.22) : fi < 1.5 ? vec3(0.015, 0.03, 0.13) : vec3(0.006, 0.008, 0.03);
				vec2 w = vec2(fract(x) * 5.0, q.y * 22.0);
				if (ihash(floor(w) + b * 7.0 + fi * 31.0) > 0.62 - 0.1 * heat && abs(fract(w.x) - 0.5) < 0.30 && abs(fract(w.y) - 0.5) < 0.30 && w.x > 1.0 && w.x < 4.0) c = vec3(1.0, 0.82, 0.20);
			}
		}
	} else if (id > 1.5) {
		// lines rushing in to a burst
		vec2 d = q - vec2(1.15, 0.10);
		float an = atan(d.y, d.x);
		float ray = ihash(vec2(floor(an * 22.0), floor(T * 4.0)));
		c = mix(vec3(0.95, 0.10, 0.08), vec3(1.0, 0.62, 0.05), smoothstep(0.9, 0.1, length(d)));
		if (length(d) > 0.34 + ray * 0.25 && fract(an * 22.0) < 0.45 + 0.1 * heat) c = vec3(1.0, 0.93, 0.50);
		float star = 0.20 + 0.07 * cos(an * 9.0 + floor(T * 2.0)) + 0.03 * cos(an * 23.0) + 0.02 * beat * heat;
		if (length(d) < star + 0.10) c = vec3(0.01, 0.008, 0.015);
		if (length(d) < star + 0.085) c = vec3(1.0, 0.98, 0.9);
		if (length(d) < star + 0.02) c = vec3(0.05, 0.45, 0.85);
	} else {
		c = mix(vec3(0.60, 0.06, 0.30), vec3(0.95, 0.35, 0.30), q.y * 0.5 + 0.5);
	}
	float gut = min(abs(sl - g1), abs(sl - g2));
	float out_ = max(abs(q.x) - 1.56, abs(q.y) - 0.955);
	if (gut < 0.030 || out_ > 0.0) c = paper;
	if (abs(gut - 0.036) < 0.007 || abs(out_ + 0.008) < 0.007) c = vec3(0.01, 0.008, 0.012);
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
