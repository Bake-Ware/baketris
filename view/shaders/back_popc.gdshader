shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// the screen, with something old on it
	float T = floor(clock * 18.0) / 18.0;
	vec2 s = q / vec2(1.50, 0.98);
	c = vec3(0.02, 0.012, 0.012);
	vec2 cr = max(abs(s) - vec2(0.94, 0.92), 0.0);
	if (length(cr) < 0.06) {
		vec2 u = q + vec2(ihash(vec2(T, 1.0)) - 0.5, ihash(vec2(T, 2.0)) - 0.5) * 0.006;
		float v = 0.62 + 0.10 * ifbm(u * 2.0);
		float sc = mod(floor(clock / 6.0), 3.0);
		if (sc < 1.0) {                                          // a countdown
			float f = fract(clock * 1.0);
			float an = atan(u.x, u.y) / 6.2832 + 0.5;
			if (an < f) v *= 0.72;
			float r = length(u);
			if (abs(r - 0.55) < 0.012 || abs(r - 0.72) < 0.008 || abs(u.x) < 0.005 || abs(u.y) < 0.005) v = 0.15;
		} else if (sc < 2.0) {                                   // a train coming
			float g = -0.35;
			v = u.y < g ? 0.38 : 0.72 + 0.1 * u.y;
			float tx = abs(u.x) - 0.06 - (g - u.y) * 0.9;
			if (u.y < g && abs(tx) < 0.02 + (g - u.y) * 0.04) v = 0.1;
			float z = fract(clock / 6.0) * 1.2;
			vec2 d = (u - vec2(0.75, -0.10)) / (0.14 + z * 0.35);
			if (length(d) < 1.0) v = length(d) < 0.35 ? 0.98 : 0.10;
			if (max(abs(d.x) - 1.0, abs(d.y + 0.6) - 0.7) < 0.0 && length(d) > 1.0) v = 0.16;
			float st = ifbm(vec2(u.x * 3.0, u.y * 3.0 - clock * 0.8));
			if (u.y > 0.12 && st > 0.5) v = mix(v, 0.9, 0.7);
		} else {                                                  // the sea, a moon
			v = u.y > -0.1 ? 0.30 : 0.18 + 0.4 * step(0.62, inoise(vec2(u.x * 8.0 / (0.2 - u.y), u.y * 60.0 + clock * 4.0))) * exp(-abs(u.x + 0.8) * 1.4);
			if (length(u - vec2(-0.85, 0.45)) < 0.16) v = 0.95;
			float bx = u.x - 0.9 + fract(clock / 6.0) * 0.6;
			if (max(abs(bx) - 0.16 - u.y * 0.3, abs(u.y + 0.10) - 0.04) < 0.0 || (abs(bx) < 0.012 && u.y > -0.1 && u.y < 0.35) || (bx > 0.0 && bx < (0.33 - u.y) * 0.45 && u.y > -0.02)) v = 0.06;
		}
		v *= 0.93 + 0.10 * ihash(vec2(T, 3.0));
		if (ihash(vec2(floor(u.x * 300.0), T)) > 0.997) v *= 0.6;
		if (ihash(floor(u * 60.0) + T) > 0.9992) v = 0.1;
		c = vec3(1.0, 0.90, 0.72) * v * v * (0.95 + 0.12 * heat) * (1.0 - 0.35 * dot(s, s));
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
