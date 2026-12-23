shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "mayan.gdshaderinc"
// Dawn over the forest: mist between the crowns, a great stepped pyramid against the sun at the right, a wheel of days among the leaves at the left, whose rings go round against each
// other a notch at a time; its signs light up at a clear. In OVERDRIVE the sun stands behind the temple, light runs down the stair like a snake.
uniform float boom_t = 99.0;
uniform float clear_t = 99.0;
uniform float drive = 0.0;
uniform float notch = 0.0;
uniform float energy = 0.0;
void ov(inout vec3 c, vec3 k, float d, float px) { c = mix(c, k, smoothstep(px, -px, d)); }
float up(float d, float w) { return smoothstep(w, -w, d); }
float crowns(float x, float f) { float a = 0.0; for (int k = 0; k < 2; k++) { float s = (k == 0 ? 0.42 : 1.1) * (1.0 + 0.2 * f), i = x * s + f * 5.0 + float(k) * 3.0, h = ihash(vec2(floor(i), f + float(k) * 9.0)), u = fract(i) * 2.0 - 1.0; a += sqrt(max(1.0 - u * u, 0.0)) * (0.5 + h) * (k == 0 ? 1.0 : 0.45); } return a; }
float wheel(vec2 q, float r, float a1, float a2, out float id) {
	id = -1.0; float h = up(r - 4.35, 0.05), a = atan(q.x, q.y) / 6.2832; h -= 0.8 * (up(abs(r - 3.35) - 0.06, 0.04) + up(abs(r - 2.15) - 0.06, 0.04) + up(abs(r - 1.15) - 0.06, 0.04));
	if (r > 3.4) { float b = a + a1, f = abs(fract(b * 20.0) - 0.5) / 20.0 * 6.2832 * r; h -= 0.7 * up(abs(f - (4.30 - r) * 0.42) - 0.045, 0.035); }
	else if (r > 2.2) { float b = a + a1, n = floor(b * 12.0), f = fract(b * 12.0) - 0.5; id = mod(n + 24.0, 12.0); vec2 s = vec2(f / 12.0 * 6.2832 * r, r - 2.75) / 1.15; h -= 0.75 * up(my_sign(int(mod(id * 5.0 + 1.0, 8.0)), s), 0.03); h -= 0.6 * up(0.5 / 12.0 * 6.2832 * r - abs(f) / 12.0 * 6.2832 * r - 0.03, 0.03); }
	else if (r > 1.2) { float b = a + a2, n = floor(b * 8.0), f = fract(b * 8.0) - 0.5; id = 20.0 + mod(n + 16.0, 8.0); vec2 s = vec2(f / 8.0 * 6.2832 * r, r - 1.65) / 0.95; h -= 0.75 * up(my_sign(int(mod(id * 3.0, 8.0)), s), 0.035); }
	else { vec2 s = vec2(abs(q.x), q.y); id = 40.0; h -= 0.8 * (up(length(s - vec2(0.38, 0.20)) - 0.17, 0.04) + up(my_box(q - vec2(0.0, -0.45), vec2(0.42, 0.12), 0.06), 0.04) + up(my_seg(q, vec2(0.0, 0.16), vec2(0.0, -0.12)) - 0.05, 0.03)); h = max(h, 0.9 * up(my_box(q - vec2(0.0, -0.62), vec2(0.13, 0.20), 0.1), 0.04)); }
	return h;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(41.0, -25.6) + vec2(0.0, 10.5);
	if (boom_t < 1.8) p += vec2(sin(boom_t * 57.0), cos(boom_t * 49.0)) * 0.14 * exp(-boom_t * 2.4);
	float px = fwidth(p.x) * 1.1, D = drive;
	vec2 sun = vec2(15.3, mix(12.6 + 1.6 * energy, 17.4, D));
	vec3 c = mix(vec3(0.78, 0.34, 0.12), vec3(0.030, 0.085, 0.20), smoothstep(6.0, 21.5, p.y)); c = mix(c, vec3(0.34, 0.13, 0.22), smoothstep(9.0, 13.0, p.y) * smoothstep(20.0, 14.0, p.y) * 0.55);
	c = mix(c, mix(vec3(0.95, 0.42, 0.06), vec3(0.14, 0.02, 0.10), smoothstep(6.0, 21.0, p.y)), D * 0.75);
	vec2 s = p - sun; float sl = length(s); c += vec3(1.0, 0.55, 0.18) * (exp(-sl * 0.26) * 0.75 + exp(-sl * 1.1) * 0.6) * (1.0 + 0.5 * D);
	float ra = atan(s.y, s.x); c += vec3(1.0, 0.62, 0.25) * pow(vnoise(vec2(ra * 7.0 + 20.0, clock * 0.12)), 2.0) * exp(-sl * 0.10) * (0.16 + 0.35 * D + 0.10 * energy) * smoothstep(1.5, 5.0, sl);
	ov(c, vec3(1.25, 0.98, 0.62), sl - 1.9, px); if (D > 0.01) c = mix(c, vec3(1.3, 0.75, 0.25), D * smoothstep(0.10, 0.0, abs(sl - 2.6 - 0.10 * beat)) + D * 0.8 * smoothstep(px, -px, abs(sl - 3.6) - 0.45) * step(abs(fract(ra * 16.0 / 6.2832 + clock * 0.05) - 0.5), 0.22));
	// long clouds
	float cd = vnoise(vec2(p.x * 0.10 - clock * 0.012, p.y * 0.62)) * 0.6 + vnoise(vec2(p.x * 0.28 - clock * 0.02, p.y * 1.4)) * 0.4; c = mix(c, mix(vec3(0.95, 0.42, 0.26), vec3(0.22, 0.13, 0.28), smoothstep(11.0, 20.0, p.y)), smoothstep(0.54, 0.74, cd) * smoothstep(9.0, 13.0, p.y) * 0.7);
	// birds, far off
	for (int i = 0; i < 4; i++) { float f = float(i); vec2 q = p - vec2(mod(clock * 0.9 + heat_t * 0.25 + f * 1.7, 56.0) - 28.0, 16.6 + 1.0 * sin(f * 4.0) + 0.5 * sin(clock * 0.3 + f)); ov(c, vec3(0.05, 0.03, 0.06), max(abs(q.y - abs(q.x) * (0.5 + 0.4 * sin(clock * 6.0 + f * 2.0))) - 0.055, abs(q.x) - 0.5), px); }
	// crowns of trees, far to near; mist lies between them
	for (int k = 0; k < 2; k++) { float f = float(k), y0 = 8.2 - 2.2 * f, h = y0 + crowns(p.x, f) * (1.0 + 0.25 * f) + 0.7 * sin(p.x * 0.16 + f * 2.0); vec3 t = mix(vec3(0.060, 0.105, 0.115), vec3(0.020, 0.062, 0.045), f) * (0.75 + 0.7 * vnoise(p * vec2(1.6, 2.4) + f * 7.0)); t += vec3(0.42, 0.18, 0.05) * smoothstep(0.75, 0.0, h - p.y) * exp(-abs(p.x - sun.x) * 0.10) * 0.8; float mi = smoothstep(y0 + 0.9, y0 - 2.2, p.y + 1.1 * (vnoise(vec2(p.x * 0.22 - clock * 0.05, f * 4.0 + p.y * 0.3)) - 0.5)); t = mix(t, mix(vec3(0.62, 0.36, 0.25), vec3(0.10, 0.20, 0.17), f), mi * 0.62); ov(c, t, p.y - h, px * 1.5);
	}
	// the pyramid
	vec2 q = (p - vec2(15.3, 2.2)) / 0.70; float LV = 1.28; float ppx = px; px /= 0.70;
	if (q.y > -3.0 && q.y < 18.0 && abs(q.x) < 11.0) {
		float i = floor(q.y / LV), f = fract(q.y / LV), w = 9.7 - 0.92 * i - 0.20 * f, d = max(abs(q.x) - w, q.y - 9.0 * LV); float sh = q.x < 0.0 ? 1.0 : 0.72; vec2 bk = vec2(q.x * 1.1 + 0.5 * mod(floor(f * 3.0) + i, 2.0), f * 3.0), bf = abs(fract(bk) - 0.5);
		vec3 stn = vec3(0.27, 0.205, 0.155) * (0.62 + 0.60 * ihash(floor(bk) + i * 13.0)) * (0.8 + 0.4 * vnoise(q * 3.0)); stn *= 1.0 - 0.45 * smoothstep(0.43, 0.49, max(bf.x, bf.y)); stn = mix(stn, vec3(0.055, 0.115, 0.040), smoothstep(0.50, 0.68, vnoise(q * vec2(0.8, 1.4) + 5.0) + 0.16 * step(0.86, f)) * 0.85);
		stn *= sh * (0.55 + 0.55 * f); stn += vec3(0.95, 0.48, 0.18) * smoothstep(0.88, 0.97, f) * (0.20 + 0.3 * energy + 0.6 * D); stn += vec3(0.95, 0.42, 0.12) * smoothstep(0.35, 0.0, w - abs(q.x)) * 0.35;
		ov(c, stn, d, px);
		float sw = 1.25; if (q.y < 9.0 * LV) { float r = abs(q.x); vec3 k3 = vec3(0.245, 0.185, 0.145) * (0.55 + 0.75 * fract(q.y * 3.6)) * (0.85 + 0.25 * vnoise(q * 5.0)); ov(c, k3 * vec3(0.9), r - sw, px); ov(c, vec3(0.26, 0.20, 0.155) * (0.75 + 0.3 * vnoise(q * 4.0)) + vec3(0.9, 0.4, 0.12) * 0.10, abs(r - sw - 0.22) - 0.22, px);
			float y = q.y, wy = 0.70 * sin(y * 1.05 + clock * 1.6 + heat_t * 0.3), hd = 11.5 - mod(clock * 2.6 + heat_t * 0.4, 16.0); float on_ = D * smoothstep(-0.2, 0.2, y - hd) * smoothstep(9.0, 2.0, y - hd); c += vec3(0.35, 1.0, 0.62) * on_ * (smoothstep(0.42, 0.20, abs(q.x - wy)) * (0.8 + 0.5 * step(0.5, fract(y * 1.8))) + 0.35 * exp(-abs(q.x - wy) * 1.8)); }
		// the temple on it, a door with a light
		vec2 t = q - vec2(0.0, 9.0 * LV); if (t.y > 0.0) { vec3 k3 = vec3(0.23, 0.17, 0.13) * (0.75 + 0.45 * vnoise(q * 4.0)); ov(c, k3, max(abs(t.x) - 2.35, t.y - 1.9), px); ov(c, k3 * 1.25, max(abs(t.x) - 2.65 + 0.25 * (t.y - 1.9), abs(t.y - 2.25) - 0.38), px); ov(c, k3 * 0.9, max(abs(t.x) - 1.5, abs(t.y - 3.35) - 0.72) + 0.25 * step(0.5, fract(t.x * 1.33 + 0.25)) * step(3.3, t.y), px);
			float dr = max(abs(abs(t.x) - 0.0) - 0.55, t.y - 1.35); ov(c, mix(vec3(0.95, 0.42, 0.10), vec3(0.5, 1.3, 0.9), D) * (0.75 + 0.25 * sin(clock * 7.0) * 0.4 + 0.5 * energy), dr, px); for (int s0 = -1; s0 <= 1; s0 += 2) ov(c, vec3(0.05, 0.03, 0.02), my_box(t - vec2(1.45 * float(s0), 0.75), vec2(0.28, 0.55), 0.05), px); c += vec3(1.0, 0.5, 0.15) * exp(-length(t - vec2(0.0, 0.7)) * 1.1) * 0.35 * (0.6 + energy); }
		c = mix(c, vec3(0.16, 0.23, 0.18), smoothstep(4.6, -0.5, q.y + 1.2 * vnoise(vec2(p.x * 0.3 - clock * 0.06, 1.0))) * smoothstep(px, -px, d) * 0.55); px = ppx;
	}
	{ float h = 1.6 + crowns(p.x * 1.2 + 3.0, 3.0) * 1.15 + 0.5 * sin(p.x * 0.3); vec3 t = vec3(0.016, 0.072, 0.036) * (0.55 + 1.1 * vnoise(p * vec2(2.2, 3.2))) + vec3(0.30, 0.15, 0.04) * smoothstep(0.55, 0.0, h - p.y) * 0.45; ov(c, t, p.y - h, px * 1.5); }
	// the wheel
	vec2 w = p - vec2(-14.9, 4.6); float r = length(w);
	if (r < 5.2) {
		c *= 1.0 - 0.6 * smoothstep(5.2, 4.2, r); if (r < 4.42) {
			float id, i2; const float EP = 0.035; float h = wheel(w, r, notch, -notch * 1.5, id), hx = wheel(w + vec2(EP, 0.0), length(w + vec2(EP, 0.0)), notch, -notch * 1.5, i2), hy = wheel(w + vec2(0.0, EP), length(w + vec2(0.0, EP)), notch, -notch * 1.5, i2); vec3 n = normalize(vec3(-(hx - h), -(hy - h), 0.42)); float cu = 1.0 - clamp(h, 0.0, 1.0);
			vec3 j = mix(vec3(0.045, 0.17, 0.13), vec3(0.10, 0.36, 0.27), vnoise(w * 1.3) * 0.7 + 0.3 * vnoise(w * 4.0)); if (r > 1.2 && r < 2.15) j = mix(j, vec3(0.36, 0.09, 0.05), 0.75); if (r > 3.4) j = mix(j, vec3(0.30, 0.22, 0.15), 0.6); if (r < 1.1) j = mix(j, vec3(0.50, 0.33, 0.09), 0.65);
			vec3 k3 = j * (0.30 + 1.05 * max(dot(n, normalize(vec3(0.55, 0.60, 0.55))), 0.0)) * mix(1.0, 0.45, cu); k3 += vec3(1.0, 0.62, 0.30) * pow(max(dot(n, normalize(vec3(0.42, 0.42, 0.80))), 0.0), 22.0) * 0.22; k3 = mix(k3, vec3(0.06, 0.13, 0.04), smoothstep(0.62, 0.74, vnoise(w * 1.1 + 9.0)) * 0.8);
			float li = max(D * (0.55 + 0.45 * beat), clear_t < 1.6 ? smoothstep(0.0, 0.12, clear_t - 0.05 * mod(id, 12.0)) * smoothstep(1.6, 0.7, clear_t) : 0.0); li = max(li, 0.5 * step(abs(mod(id, 20.0) - floor(mod(clock * 0.25, 12.0))), 0.1)); k3 += vec3(0.25, 1.0, 0.75) * cu * li * step(0.0, id) * 1.3;
			ov(c, k3, r - 4.35, px);
		}
	}
	// leaves close by, dark, that move
	for (int i = 0; i < 9; i++) { float f = float(i), sd = i % 2 == 0 ? -1.0 : 1.0, bx_ = sd * (11.2 + 1.35 * f - 0.35 * f * step(4.5, f)), an = 1.5708 + sd * (0.75 - 0.27 * f + 0.10 * sin(f * 7.0)) + 0.05 * sin(clock * 0.7 + f * 2.0) + (boom_t < 3.0 ? 0.25 * exp(-boom_t * 1.5) * sin(boom_t * 9.0 + f) : 0.0); vec2 d = vec2(cos(an), sin(an)), b = p - vec2(bx_, -2.9); float u = dot(b, d) / (4.4 + 1.2 * sin(f * 3.0)), v = dot(b, vec2(-d.y, d.x)) + 0.9 * u * u * sd; if (u > 0.0 && u < 1.0) { float hw = 1.05 * sin(pow(u, 0.75) * 3.1416) * (1.0 - 0.16 * step(0.62, fract(u * 7.0 - abs(v) * 0.5)) * smoothstep(0.2, 0.9, abs(v))); vec3 lf = mix(vec3(0.012, 0.050, 0.028), vec3(0.030, 0.120, 0.050), smoothstep(-1.0, 1.0, v * sd) * u) * (0.8 + 0.3 * smoothstep(0.06, 0.0, abs(fract(u * 7.0 - abs(v) * 0.5) - 0.5) - 0.42)); lf += vec3(0.05, 0.12, 0.05) * smoothstep(0.07, 0.03, abs(v)); lf += vec3(0.55, 0.26, 0.08) * smoothstep(0.16, 0.0, hw - abs(v)) * 0.35 * u; ov(c, lf, abs(v) - hw, px); } }
	c = pow(max(c, vec3(0.0)), vec3(1.32)) * 1.22;
	c *= mix(vec3(1.0), vec3(1.2, 0.55, 0.45), mood.x * 0.45);
	ALBEDO = shown(c);
}
