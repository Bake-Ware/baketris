shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"

void fragment() {
	vec2 q = (UV - 0.5) * vec2(2.0, -2.0) * vec2(1.6, 1.0) * 1.12;
	vec3 c = vec3(0.0);
	// a page of a thing being read; it turns every so often, black first
	float per = 9.0 / (1.0 + 0.6 * heat);
	float T = (clock + heat_t * 0.6) / 9.0;
	float pg = floor(T), f = fract(T) * per;
	float v = 0.93;
	vec2 px = (q / 1.12 * vec2(0.625, 1.0) * 0.5 + 0.5) * vec2(1280.0, 800.0);
	px.y = 800.0 - px.y;
	for (int c_ = 0; c_ < 2; c_++) {
		float x0 = c_ == 0 ? 22.0 : 1052.0;
		vec2 p = px - vec2(x0, 60.0);
		if (p.x > 0.0 && p.x < 206.0 && p.y > 0.0 && p.y < 700.0) {
			float fc = float(c_);
			float fig = floor(ihash(vec2(pg, fc)) * 3.0);      // where the picture is
			vec2 fp_ = p - vec2(103.0, 110.0 + fig * 220.0);
			if (abs(fp_.x) < 100.0 && abs(fp_.y) < 100.0) {
				// an engraving: a hill, a sun, a house, or a sea; never the same twice
				vec2 u = fp_ / 100.0;
				u.y = -u.y;
				float sd = pg * 3.0 + fc * 7.0;
				float h1 = -0.2 + 0.35 * sin(u.x * 1.4 + sd) + 0.15 * sin(u.x * 3.7 + sd * 2.0);
				float h2 = -0.55 + 0.2 * sin(u.x * 2.2 + sd * 1.7);
				vec2 su = u - vec2(sin(sd) * 0.6, 0.55);
				float sky = 0.80 - 0.30 * smoothstep(0.10, 0.50, abs(fract(u.y * 11.0) - 0.5) + 0.16 * u.y);
				if (length(su) > 0.30 && fract(atan(su.y, su.x) * 5.1) < 0.18 && length(su) < 0.62) sky = 0.15;
				if (length(su) < 0.26) sky = length(su) > 0.23 ? 0.1 : 0.95;
				v = sky;
				if (u.y < h1) v = 0.15 + 0.70 * step(0.38, fract((u.x * 0.6 + u.y) * 17.0 + sin(u.x * 5.0) * 0.6));
				if (u.y < h2) v = 0.10 + 0.50 * step(0.5, fract((u.x - u.y * 1.4) * 22.0));
				vec2 ho = u - vec2(cos(sd * 2.0) * 0.6, h2 + 0.14);
				if (abs(ho.x) < 0.15 && abs(ho.y) < 0.15) v = 0.95 - 0.8 * step(abs(abs(ho.x) - 0.06), 0.025) * step(abs(ho.y), 0.05);
				if (ho.y > 0.15 && abs(ho.x) < 0.24 - (ho.y - 0.15) * 1.2) v = 0.05;
				if (max(abs(fp_.x) - 97.0, abs(fp_.y) - 97.0) > 0.0) v = 0.05;
			} else {
				float row = floor(p.y / 18.0), ry = mod(p.y, 18.0);
				float para = step(0.12, ihash(vec2(row, pg + fc * 3.0)));
				float end = 206.0 * (para > 0.5 ? 1.0 : 0.35 + 0.5 * ihash(vec2(row, 8.0)));
				vec2 ch = floor(vec2(p.x / 7.0, ry / 2.0));
				float sp = step(0.22, inoise(vec2(floor(p.x / 7.0) * 0.45, row * 5.0 + pg * 11.0 + fc)));
				float gl = step(0.44, ihash(vec2(floor(p.x / 2.0), floor(ry / 2.0) + row * 9.0 + pg * 31.0))) * step(mod(p.x, 7.0), 5.0);
				if (ry > 4.0 && ry < 14.0 && p.x < end && sp > 0.5) v = mix(0.93, 0.16, gl);
				if (row < 2.0) { float gl2 = step(0.40, ihash(vec2(floor(p.x / 5.0), floor(p.y / 4.0) + pg * 7.0 + fc))); v = p.y < 30.0 && p.x < 190.0 && mod(p.x, 22.0) < 17.0 ? mix(0.93, 0.05, gl2) : 0.93; }
			}
		}
	}
	if (px.y > 780.0 && px.y < 784.0) v = px.x < 1280.0 * fract(pg * 0.037) ? 0.15 : 0.75;
	if (f < 0.10) v = 1.0 - v;
	else if (f < 0.20) v = 0.02;
	else if (f < 0.28) v = 0.96;
	c = vec3(pow(v, 2.2));
	ALBEDO = c;
	ALBEDO = shown(ALBEDO);
}
