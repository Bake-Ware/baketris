shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float st = floor(clock * 4.0);
	float T = floor((clock + heat_t * 0.7) * 4.0) / 4.0;
	vec2 wob = (vec2(inoise(q * 6.0 + st * 3.0), inoise(q * 6.0 + 30.0 + st * 3.0)) - 0.5) * 0.012;
	vec3 paper = vec3(0.90, 0.90, 0.85);
	c = paper * (0.97 + 0.03 * ihash(floor(q * 260.0)));
	float ln = abs(fract(q.y * 11.0) - 0.5);
	c = mix(c, vec3(0.45, 0.62, 0.85), smoothstep(0.035, 0.015, ln - 0.0 + 0.0) * 0.0 + smoothstep(0.47, 0.495, ln) * 0.55);
	c = mix(c, vec3(0.90, 0.35, 0.40), smoothstep(0.006, 0.002, abs(q.x + 1.42)) * 0.8);
	vec2 p = q + wob;
	vec3 pen = vec3(0.04, 0.07, 0.36);
	vec3 gry = vec3(0.16);
	// printed: a block of text, a figure
	for (int s = 0; s < 2; s++) {
		float sd = s == 0 ? -1.0 : 1.0;
		vec2 u = q - vec2(sd * 1.08, s == 0 ? 0.62 : -0.66);
		if (abs(u.x) < 0.34 && abs(u.y) < 0.24) {
			float row = floor(u.y * 22.0), ry = abs(fract(u.y * 22.0) - 0.5);
			float tx = step(0.40, ihash(floor(vec2(u.x * 150.0, u.y * 110.0)) + float(s) * 9.0)) * step(0.20, inoise(vec2(u.x * 24.0, row * 5.0 + float(s))));
			c = mix(c, gry, tx * step(ry, 0.26) * step(u.x, 0.34 - 0.2 * step(0.75, ihash(vec2(row, 3.0)))) * 0.75);
		}
	}
	// and drawn on, in the margins, instead of listening
	float d = 9.0;
	vec2 a = p - vec2(-1.10, 0.02);                              // a rocket that gets nowhere
	a.y -= 0.10 * fract(T * 0.4);
	d = min(d, abs(length(vec2(a.x * 2.3, max(abs(a.y) - 0.06, 0.0))) - 0.14) );
	d = min(d, abs(length(a - vec2(0.0, 0.05)) - 0.028));
	d = min(d, abs(abs(a.x) - 0.06 - (-a.y - 0.05) * 0.5) + step(0.06, abs(a.y + 0.11)));
	for (int i = 0; i < 3; i++) d = min(d, abs(a.x - (float(i) - 1.0) * 0.035 - 0.015 * sin(a.y * 50.0 + T * 9.0)) + step(abs(a.y + 0.26 + 0.03 * float(i % 2)), 0.06) * -0.0 + step(0.06, abs(a.y + 0.26)));
	for (int i = 0; i < 4; i++) {                                  // people of sticks, in a row, running
		float fi = float(i);
		vec2 m = p - vec2(mod(fi * 0.22 + T * 0.10, 0.80) - 1.50, -0.62 + 0.02 * abs(sin(T * 4.0 + fi)));
		float s1 = sin(T * 5.0 + fi * 2.0);
		d = min(d, abs(length(m - vec2(0.0, 0.11)) - 0.030));
		d = min(d, abs(m.x) + step(0.055, abs(m.y - 0.03)));
		d = min(d, abs(m.x - m.y * 0.0 - (0.03 - m.y) * 0.0 - (-0.02 - m.y) * s1 * 0.7) + step(0.045, abs(m.y + 0.065)));
		d = min(d, abs(m.x + (-0.02 - m.y) * s1 * 0.7) + step(0.045, abs(m.y + 0.065)));
		d = min(d, abs(m.y - 0.05 - m.x * s1 * 0.5) + step(0.055, abs(m.x)));
	}
	vec2 sp = p - vec2(1.22, 0.60);                              // round and round
	float sr = length(sp), sa = atan(sp.y, sp.x) / 6.2832;
	d = min(d, abs(fract(sr * 16.0 - sa - T * 0.3) - 0.5) / 16.0 + step(0.20, sr));
	vec2 cu = p - vec2(1.06, 0.20);                              // the box everyone draws
	vec2 o2 = vec2(0.06 + 0.015 * sin(T), 0.06);
	d = min(d, min(abs(max(abs(cu.x), abs(cu.y)) - 0.10), abs(max(abs(cu.x - o2.x), abs(cu.y - o2.y)) - 0.10)));
	for (int i = 0; i < 4; i++) { vec2 k = vec2(i % 2 == 0 ? -0.10 : 0.10, i < 2 ? -0.10 : 0.10); vec2 pa = cu - k; d = min(d, length(pa - o2 * clamp(dot(pa, o2) / dot(o2, o2), 0.0, 1.0))); }
	vec2 fl = p - vec2(1.36, -0.22);                              // a flower
	float fa = atan(fl.y, fl.x), fr_ = length(fl);
	d = min(d, abs(fr_ - 0.06 - 0.035 * abs(cos(fa * 3.0 + 0.3 * sin(T)))));
	d = min(d, abs(fr_ - 0.028));
	d = min(d, abs(fl.x - 0.02 * sin(fl.y * 20.0)) + step(0.10, abs(fl.y + 0.18)));
	vec2 ey = p - vec2(-1.36, 0.42);                              // an eye
	d = min(d, abs(length(vec2(ey.x, abs(ey.y) + 0.10)) - 0.16) + step(0.125, abs(ey.x)));
	d = min(d, abs(length(ey - vec2(0.03 * sin(T * 0.8), 0.0)) - 0.035));
	vec2 sh_ = p - vec2(0.98, -0.30);                              // a sword and a star or two
	d = min(d, abs(sh_.x) + step(0.12, abs(sh_.y)));
	d = min(d, abs(sh_.y + 0.06) + step(0.045, abs(sh_.x)));
	for (int i = 0; i < 5; i++) {
		vec2 sx = p - vec2((ihash(vec2(float(i), 1.0)) > 0.5 ? 1.0 : -1.0) * (0.86 + 0.6 * ihash(vec2(float(i), 2.0))), ihash(vec2(float(i), 3.0)) * 1.7 - 0.85);
		float tw = 0.02 + 0.012 * sin(T * 3.0 + float(i));
		d = min(d, min(min(abs(sx.x) + step(tw, abs(sx.y)), abs(sx.y) + step(tw, abs(sx.x))), min(abs(sx.x - sx.y) + step(tw, abs(sx.x)), abs(sx.x + sx.y) + step(tw, abs(sx.x)))));
	}
	c = mix(c, pen, smoothstep(0.0075, 0.003, d) * 0.82);
	// when it is hot, it is all scribbled over
	float hot = smoothstep(1.4, 3.0, heat);
	float z = abs(q.x) > 0.75 ? abs(fract((q.x * 0.4 + q.y) * 7.0 + 0.35 * sin(q.x * 22.0 + T * 4.0)) - 0.5) : 1.0;
	c = mix(c, vec3(0.85, 0.10, 0.15), smoothstep(0.05, 0.02, z) * hot * 0.40 * step(0.45, inoise(q * 3.0 + floor(T * 2.0))));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
