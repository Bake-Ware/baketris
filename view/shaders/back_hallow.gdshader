shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float y = q.y + 0.05;
	c = mix(vec3(0.62, 0.20, 0.04), vec3(0.12, 0.02, 0.20), smoothstep(-0.2, 0.55, y));
	c = mix(c, vec3(0.018, 0.006, 0.045), smoothstep(0.4, 1.1, y));
	vec2 m = q - vec2(-0.92, 0.42);
	float r = length(m);
	c += vec3(1.0, 0.55, 0.15) * exp(-max(r - 0.30, 0.0) * 3.2) * 0.35;
	if (r < 0.31) c = mix(vec3(1.0, 0.82, 0.45), vec3(0.85, 0.50, 0.18), smoothstep(0.42, 0.66, ifbm(m * 6.0 + 2.0)));
	float cl = ifbm(vec2(q.x * 1.4 + clock * 0.03, q.y * 4.0));
	c = mix(c, vec3(0.05, 0.015, 0.07), smoothstep(0.50, 0.75, cl) * 0.75);
	// the house on the hill, and not a straight line in it
	float h = -0.38 + 0.26 * exp(-(q.x - 1.02) * (q.x - 1.02) * 2.2) + 0.03 * sin(q.x * 9.0);
	vec2 ho = q - vec2(1.06, -0.14);
	ho.x += 0.03 * sin(ho.y * 6.0 + 0.5) + 0.006 * sin(clock * 0.8 + ho.y * 3.0) * heat;
	float b = max(abs(ho.x) - 0.23, abs(ho.y - 0.17) - 0.18);
	b = min(b, max(abs(ho.x + 0.14) - 0.095, abs(ho.y - 0.32) - 0.33));
	b = min(b, max(abs(ho.x - 0.17) - 0.07, abs(ho.y - 0.25) - 0.26));
	b = min(b, max(abs(ho.x + 0.14) * 1.9 + ho.y - 0.96, 0.62 - ho.y));
	b = min(b, max(abs(ho.x - 0.17) * 2.2 + ho.y - 0.76, 0.48 - ho.y));
	b = min(b, max(abs(ho.x) * 0.75 + ho.y - 0.56, 0.32 - ho.y));
	if (b < 0.0) {
		c = vec3(0.020, 0.008, 0.028);
		vec2 wn[5] = {vec2(-0.14, 0.52), vec2(-0.14, 0.30), vec2(0.17, 0.38), vec2(0.02, 0.22), vec2(0.10, 0.10)};
		for (int i = 0; i < 5; i++) {
			vec2 d = ho - wn[i];
			float on_ = step(0.25, ihash(vec2(float(i), floor((clock + heat_t * 0.6) * 0.7 + float(i) * 0.37))));
			float ww = max(abs(d.x) - 0.026, max(abs(d.y) - 0.045, 0.0));
			if (ww < 0.0 || (length(d - vec2(0.0, 0.045)) < 0.026)) c = mix(vec3(0.04, 0.01, 0.04), vec3(1.0, 0.66, 0.16), on_ * (0.8 + 0.2 * sin(clock * 9.0 + float(i)))) * (abs(d.x) < 0.005 ? 0.15 : 1.0);
		}
	}
	// bare trees
	for (int i = 0; i < 2; i++) {
		float fi = float(i);
		vec2 t = q - vec2(i == 0 ? -1.34 : 0.55, -0.52);
		float s = i == 0 ? 1.0 : 0.6;
		t /= s;
		float tk = abs(t.x - 0.08 * sin(t.y * 4.0)) - 0.075 + t.y * 0.055;
		float tb = max(tk, t.y - 1.05);
		for (int k = 0; k < 6; k++) {
			float fk = float(k);
			vec2 o = t - vec2(0.08 * sin((0.35 + fk * 0.12) * 4.0), 0.35 + fk * 0.12);
			float a = (mod(fk, 2.0) < 0.5 ? 1.0 : -1.0) * (0.75 + 0.1 * fk);
			vec2 l = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * o;
			l.x += 0.05 * sin(l.y * 14.0 + fk);
			tb = min(tb, max(abs(l.x) - 0.022 + l.y * 0.035, abs(l.y - 0.24) - 0.24));
		}
		if (tb < 0.0 && t.y > 0.0) c = vec3(0.012, 0.005, 0.018);
	}
	if (q.y < h) c = mix(vec3(0.030, 0.010, 0.035), vec3(0.015, 0.006, 0.018), smoothstep(0.0, 0.3, h - q.y));
	float fog = ifbm(vec2(q.x * 1.5 - clock * 0.05, q.y * 4.0));
	c = mix(c, vec3(0.55, 0.20, 0.10), smoothstep(0.35, 0.8, fog) * smoothstep(-0.2, -0.9, q.y) * 0.55);
	for (int i = 0; i < 9; i++) {                              // bats, more of them the hotter it is
		float fi = float(i);
		float go = step(fi, 2.5 + heat * 2.2);
		float f = fract(ihash(vec2(fi, 1.0)) + (clock + heat_t * 0.5) * (0.05 + 0.04 * ihash(vec2(fi, 2.0))));
		vec2 o = vec2(f * 4.2 - 2.1, 0.05 + 0.85 * ihash(vec2(fi, 3.0)) + 0.12 * sin(f * 22.0 + fi));
		vec2 d = (q - o) / (0.05 + 0.05 * ihash(vec2(fi, 4.0)));
		float fl = sin(clock * 14.0 + fi * 2.0);
		float wy = d.y - abs(d.x) * 0.55 * fl;
		float wg = max(abs(d.x) - 1.1, max(wy - 0.30 + 0.16 * abs(sin(d.x * 2.9)) , -wy - 0.02 - 0.22 * abs(sin(d.x * 2.9 + 1.57))));
		float bd = min(wg, length(d * vec2(1.6, 1.0)) - 0.30);
		if (bd < 0.0 && go > 0.5) c = vec3(0.008, 0.003, 0.012);
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
