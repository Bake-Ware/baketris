shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	float T = floor((clock * 6.0 + heat_t * 6.0)) / 6.0;      // it all moves in steps
	vec2 g = floor(q * 80.0);                              // pixels
	float y = g.y / 80.0, x = g.x;
	float b = floor((y + 0.2) * 7.0);
	vec3 sky[6] = {vec3(0.10, 0.02, 0.16), vec3(0.20, 0.03, 0.24), vec3(0.36, 0.05, 0.28), vec3(0.06, 0.02, 0.14), vec3(0.03, 0.02, 0.12), vec3(0.015, 0.01, 0.08)};
	int si = int(clamp(y * 5.0 + 1.0, 0.0, 5.0));
	if (y < -0.05) si = 2;
	c = y < 0.16 ? mix(vec3(0.50, 0.08, 0.26), vec3(0.16, 0.03, 0.26), step(0.02, y)) : y < 0.36 ? vec3(0.09, 0.02, 0.20) : y < 0.62 ? vec3(0.045, 0.015, 0.15) : vec3(0.015, 0.01, 0.085);
	if (heat > 2.0) c = c.gbr * (0.6 + 0.8 * step(0.5, fract(T * 0.5 + b * 0.5)));       // the palette turns
	// stars
	vec2 sc = floor(g / 5.0);
	float st = step(0.985, ihash(sc)) * step(mod(g.x, 5.0), 0.5) * step(mod(g.y, 5.0), 0.5);
	c += st * step(0.02, y) * (ihash(sc + floor(T * 2.0)) > 0.4 ? vec3(1.0) : vec3(0.2, 0.3, 0.7));
	// the moon
	vec2 mo = g - vec2(-92.0, 52.0);
	if (length(mo) < 14.5) c = length(mo - vec2(5.0, 3.0)) < 12.0 ? vec3(0.95, 0.85, 0.45) : vec3(0.75, 0.50, 0.28);
	if (length(mo - vec2(-3.0, 4.0)) < 2.6 || length(mo - vec2(4.0, -5.0)) < 3.4) c = vec3(0.60, 0.38, 0.22);
	// far mountains, with snow
	float mx = x + T * 2.0;
	float h1 = floor(10.0 + 14.0 * abs(fract(mx / 46.0) - 0.5) * 2.0 + 10.0 * abs(fract(mx / 29.0 + 0.3) - 0.5) * 2.0);
	if (g.y < h1 - 14.0) c = g.y > h1 - 19.0 && mod(x + g.y, 2.0) < 1.0 ? vec3(0.65, 0.70, 0.95) : vec3(0.10, 0.08, 0.36);
	// a keep on a hill: towers, lit windows
	float kx = mod(x + T * 5.0, 190.0) - 95.0;
	float tw = -99.0;
	for (int i = 0; i < 4; i++) {
		float cx = -30.0 + float(i) * 20.0, w = i == 1 ? 8.0 : 6.0, top = 2.0 + float(i == 1) * 18.0 + float(i == 2) * 8.0;
		float dx = abs(kx - cx);
		if (dx < w && g.y < top) tw = cx;
		if (dx < w + 2.0 && g.y >= top - 3.0 && g.y < top + 2.0 && (mod(kx - cx + 40.0, 4.0) < 2.0 || g.y < top)) tw = cx;
	}
	if (abs(kx) < 30.0 && g.y < -14.0) tw = 99.0;
	if (tw > -90.0) {
		c = mod(g.y, 4.0) < 1.0 || mod(kx + floor(g.y / 4.0) * 3.0, 6.0) < 1.0 ? vec3(0.06, 0.05, 0.12) : vec3(0.17, 0.14, 0.26);
		if (tw < 90.0 && abs(kx - tw) < 1.5 && mod(g.y + 40.0, 12.0) < 4.0) c = ihash(vec2(tw, floor(g.y / 12.0) + floor(T * 0.7))) > 0.3 ? vec3(1.0, 0.72, 0.12) : vec3(0.05, 0.03, 0.08);
	}
	// pines, and the ground
	float px_ = x + T * 12.0;
	float id = floor(px_ / 14.0);
	float fx = abs(mod(px_, 14.0) - 7.0), hh = 10.0 + floor(ihash(vec2(id, 4.0)) * 12.0);
	float gy = g.y + 46.0;
	if (gy < hh && gy >= 0.0 && fx < 1.0 + mod(hh - gy, 5.0) + (hh - gy) * 0.14) c = mod(hh - gy, 5.0) < 1.0 ? vec3(0.02, 0.22, 0.16) : vec3(0.02, 0.12, 0.12);
	if (gy < 0.0) c = gy > -2.0 ? vec3(0.12, 0.50, 0.18) : mod(floor(px_ / 4.0) + floor(gy / 4.0), 2.0) < 1.0 ? vec3(0.24, 0.10, 0.08) : vec3(0.16, 0.06, 0.06);
	if (gy < -12.0) c = mod(floor(px_ / 8.0) + floor(gy / 4.0) * 1.0, 2.0) < 1.0 ? vec3(0.10, 0.05, 0.08) : vec3(0.07, 0.03, 0.06);
	// OVERDRIVE: rockets over the keep
	if (heat > 1.5) {
		for (int i = 0; i < 3; i++) {
			float ft = fract(T * 0.4 + float(i) * 0.37), fi = floor(T * 0.4 + float(i) * 0.37);
			vec2 fc = vec2((ihash(vec2(fi, float(i))) - 0.5) * 220.0, 20.0 + 45.0 * ihash(vec2(fi, float(i) + 5.0)));
			vec2 dd = g - fc;
			float r = length(dd), aa = floor(atan(dd.y, dd.x) * 2.55);
			if (abs(r - floor(ft * 26.0)) < 1.6 && mod(aa, 2.0) < 1.0) c = mix(vec3(1.0, 0.3, 0.2), vec3(1.0, 0.9, 0.3), mod(fi, 2.0));
		}
	}
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
