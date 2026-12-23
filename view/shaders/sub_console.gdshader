shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
#include "sub.gdshaderinc"
uniform float sd = 0.0;
uniform vec2 size = vec2(9.0, 4.6);
varying vec2 p;
varying vec3 wp;
varying vec3 wn;
void vertex() { p = VERTEX.xy; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
float seg(vec2 q, vec2 a, vec2 b) { vec2 d = b - a; return length(q - a - d * clamp(dot(q - a, d) / dot(d, d), 0.0, 1.0)); }
float rnd(float x) { return fract(sin(x * 91.7 + sd * 7.0) * 4375.85); }
void fragment() {                 // clocks, lamps, switches, levers: a row of each
	float px = fwidth(p.x) + fwidth(p.y);
	vec3 l = sb_light(wp, normalize(wn));
	vec3 c = vec3(0.16, 0.21, 0.20) * (0.8 + 0.4 * vnoise(p * 3.0));
	vec2 b = size * 0.5 - abs(p);
	float e = min(b.x, b.y);
	c = mix(c, vec3(0.55, 0.33, 0.12), smoothstep(0.12 + px, 0.12, e));
	c *= 1.0 - 0.5 * smoothstep(0.06, 0.0, abs(e - 0.16));
	vec3 em = vec3(0.0);
	float pw = min(sb_power(), 1.0);
	// the clocks
	float n = 4.0, cx = (p.x / size.x + 0.5) * n, id = floor(cx);
	vec2 q = vec2((fract(cx) - 0.5) * size.x / n, p.y - size.y * 0.20);
	float R = 0.86, r = length(q);
	c *= 1.0 - 0.5 * smoothstep(0.3, 0.0, r - R - 0.12) * step(R, r);
	if (r < R + 0.14) {
		vec2 m = q / max(r, 0.001) * clamp((r - R - 0.02) / 0.12, -1.0, 1.0);
		float li = 0.35 + 0.7 * max(dot(m, vec2(-0.3, 0.8)), 0.0);
		c = vec3(0.80, 0.48, 0.16) * li * 1.6;
		if (r < R) {
			float a = atan(q.x, q.y), v = id < 0.5 ? 0.25 + 0.22 * heat + 0.08 * beat : id < 1.5 ? 0.12 + 0.8 * danger_ : id < 2.5 ? 0.5 + 0.35 * sin(clock * 0.7) : 0.3 + 0.6 * vnoise(vec2(clock * 0.6, sd));
			v += 0.02 * sin(clock * 23.0 + id * 2.0) + gust.x * 0.12 * sin(clock * 40.0) + (boom_ < 2.5 ? 0.9 * abs(sin(boom_ * 9.0 + id)) * exp(-boom_ * 1.3) : 0.0);
			float na = -2.3 + 4.6 * clamp(v, 0.0, 1.05);
			c = vec3(0.68, 0.70, 0.56) * (1.0 - 0.25 * r / R);
			c = mix(c, vec3(0.75, 0.06, 0.03), smoothstep(px, -px, abs(r - 0.68) - 0.055) * step(1.4, a) * step(a, 2.35));
			c = mix(c, vec3(0.04), smoothstep(px, -px, abs(r - 0.68) - 0.09) * smoothstep(0.02 + px, 0.012, abs(fract(a / 6.28318 * 24.0 + 0.5) - 0.5) / 24.0 * 6.28318 * r) * step(abs(a), 2.35));
			c = mix(c, vec3(0.05, 0.04, 0.04), smoothstep(px, -px, seg(q, -vec2(sin(na), cos(na)) * 0.18, vec2(sin(na), cos(na)) * 0.62) - 0.035));
			c = mix(c, vec3(0.65, 0.38, 0.12), smoothstep(px, -px, r - 0.12));
			em += c * vec3(1.0, 0.80, 0.45) * 0.45 * pw;                              // lit from behind
		}
	}
	// lamps
	float lx = (p.x / size.x + 0.5) * 11.0, li2 = floor(lx);
	vec2 lq = vec2((fract(lx) - 0.5) * size.x / 11.0, p.y + size.y * 0.11);
	float lr = length(lq);
	float on_ = step(0.45, fract(rnd(li2) + floor(clock * (0.7 + rnd(li2 + 5.0) * 2.0)) * 0.37)) * pw;
	vec3 lc = mix(li2 < 4.0 ? vec3(0.15, 1.0, 0.45) : li2 < 8.0 ? vec3(1.0, 0.60, 0.10) : vec3(1.0, 0.12, 0.06), sb_hue(li2 * 0.09 + clock * 0.4), drive_);
	if (danger_ > 0.4) { lc = vec3(1.0, 0.10, 0.04); on_ = step(0.5, fract(clock * 2.0 + li2 * 0.5)) * pw; }
	c = mix(c, vec3(0.30, 0.20, 0.10), smoothstep(px, -px, lr - 0.21));
	c = mix(c, lc * 0.08, smoothstep(px, -px, lr - 0.15));
	em += lc * on_ * (smoothstep(px, -px, lr - 0.15) * 1.1 + 0.25 * exp(-lr * 6.0));
	// switches below, thrown one way or the other
	float sx = (p.x / size.x + 0.5) * 9.0, si = floor(sx);
	vec2 sq = vec2((fract(sx) - 0.5) * size.x / 9.0, p.y + size.y * 0.32);
	float up = step(0.5, fract(rnd(si + 20.0) + floor(clock * 0.23 + rnd(si)) * 0.41)) * 2.0 - 1.0;
	c = mix(c, vec3(0.05, 0.06, 0.06), smoothstep(px, -px, max(abs(sq.x) - 0.17, abs(sq.y) - 0.34)));
	c = mix(c, vec3(0.70, 0.72, 0.70), smoothstep(px, -px, seg(sq, vec2(0.0), vec2(0.0, up * 0.24)) - 0.075));
	c = mix(c, vec3(0.75, 0.08, 0.05), smoothstep(px, -px, length(sq - vec2(0.0, up * 0.28)) - 0.12));
	ALBEDO = shown(c * l * 1.3 + em);
}
