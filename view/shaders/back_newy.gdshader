shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float hor = -0.36;
	vec2 u = q;
	float wat = step(q.y, hor);
	if (wat > 0.5) {
		u.y = 2.0 * hor - q.y;
		u.x += (inoise(vec2(q.x * 6.0, q.y * 60.0 + clock * 2.0)) - 0.5) * 0.10 * (hor - q.y) * 2.0;
	}
	c = mix(vec3(0.075, 0.035, 0.12), vec3(0.006, 0.008, 0.035), smoothstep(hor, 0.8, u.y));
	float T = clock * 0.42 + heat_t * 0.22;
	// rockets, one after another
	int cnt = 4 + int(heat * 1.4);
	for (int i = 0; i < 9; i++) {
		if (i >= cnt) break;
		float fi = float(i);
		float t = T + fi * 0.619;
		float id = floor(t), f = fract(t);
		vec2 o = vec2((ihash(vec2(id, fi)) - 0.5) * 3.0, 0.15 + 0.65 * ihash(vec2(id, fi + 7.0)));
		if (abs(o.x) < 0.5) o.x = sign(o.x) * (0.5 + abs(o.x));
		vec3 col_ = 0.5 + 0.5 * cos(6.2832 * (ihash(vec2(id, fi + 3.0)) + vec3(0.0, 0.33, 0.67)));
		if (f < 0.28) {                                           // going up
			float k = f / 0.28;
			vec2 d = u - vec2(o.x + 0.02 * sin(k * 20.0), mix(hor, o.y, 1.0 - (1.0 - k) * (1.0 - k)));
			c += vec3(1.0, 0.75, 0.4) * exp(-length(d * vec2(1.0, 0.35 + step(0.0, d.y) * 2.0)) * 60.0) * 1.2;
		} else {
			float g = (f - 0.28) / 0.72;
			vec2 d = u - o + vec2(0.0, g * g * 0.22);
			float r = length(d), an = atan(d.y, d.x) + ihash(vec2(id, 9.0)) * 6.0;
			float ty = floor(ihash(vec2(id, fi + 11.0)) * 4.0);
			float N = ty < 1.0 ? 22.0 : ty < 2.0 ? 14.0 : ty < 3.0 ? 34.0 : 9.0;
			float R = (0.30 + 0.16 * ihash(vec2(id, 5.0))) * (1.0 - exp(-g * 4.2));
			float a0 = floor(an * N / 6.2832), jit = ihash(vec2(a0, id));
			float rr = R * (ty < 2.0 ? 0.75 + 0.3 * jit : ty < 3.0 ? 1.0 : 0.9);
			float sg = abs(fract(an * N / 6.2832) - 0.5) / N * 6.2832 * r;
			float str = exp(-sg * 110.0) * smoothstep(rr + 0.006, rr - 0.01, r) * smoothstep(rr * (ty > 2.5 ? 0.1 : 0.55), rr, r);
			float pt = exp(-length(vec2(sg, r - rr)) * 95.0);
			float tw = ty > 1.5 ? 0.4 + 0.6 * step(0.4, fract(jit * 7.0 + clock * 6.0)) : 1.0;
			c += (col_ * str * 0.8 + mix(col_, vec3(1.0), 0.45) * pt * 1.3 * tw) * pow(1.0 - g, 1.1) * 1.25;
			c += col_ * exp(-r * 5.0) * exp(-g * 6.0) * 0.45;
		}
	}
	// the town across the water
	float x = u.x * 9.0;
	float id = floor(x), fx = fract(x) - 0.5;
	float hh = hor + 0.05 + 0.26 * ihash(vec2(id, 2.0)) * smoothstep(0.1, 0.7, abs(u.x) + 0.15);
	if (u.y < hh && abs(fx) < 0.44) {
		c = vec3(0.012, 0.010, 0.026);
		vec2 wg = vec2(fx * 9.0, u.y * 60.0);
		c += vec3(1.0, 0.75, 0.4) * step(0.62, ihash(floor(wg) + id * 5.0)) * step(abs(fract(wg.x) - 0.5), 0.28) * step(abs(fract(wg.y) - 0.5), 0.28) * 0.55;
	}
	if (wat > 0.5) { c *= vec3(0.50, 0.55, 0.72) * (0.7 + 0.5 * inoise(vec2(q.x * 9.0, q.y * 90.0 - clock * 1.5))); }
	c += vec3(1.0, 0.7, 0.35) * exp(-abs(q.y - hor) * 90.0) * 0.25;
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
