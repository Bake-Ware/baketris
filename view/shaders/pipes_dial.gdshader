shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled, blend_mix, depth_draw_never;
#include "shown.gdshaderinc"
#include "common.gdshaderinc"
// kind 0: a pressure gauge as big as a cart wheel; 1: a valve wheel that somebody seems to turn; 2: a tank of glass with goo in it
uniform int kind = 0;
uniform float v = 0.0;          // what it shows, 0..1.15
uniform float spin = 0.0;
uniform float hot = 0.0;
const vec3 GOO = vec3(0.13, 0.86, 0.04);
float box(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
vec3 brass(vec2 n, vec3 b) {
	float r = n.y * 0.9 - n.x * 0.35;
	return b * (0.22 + 0.65 * smoothstep(-0.8, 0.7, r)) + (b + 0.2) * smoothstep(0.24, 0.0, abs(r - 0.55)) * 0.9 + b * 0.35 * smoothstep(0.2, 0.0, abs(r + 0.75));
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	vec3 c = vec3(0.0); float a = 0.0;
	if (kind == 0) {
		float r = length(p), px = fwidth(p.x) * 1.2, an = atan(p.x, p.y);
		a = smoothstep(px, -px, r - 0.96);
		c = brass(p / max(r, 0.01) * clamp((r - 0.87) * 12.0, -1.0, 1.0), vec3(0.62, 0.42, 0.15));
		float b = length(vec2(abs(fract(an / 6.2832 * 12.0) - 0.5) / 12.0 * 6.2832 * r, r - 0.875));
		c = mix(c, vec3(0.80, 0.66, 0.38), smoothstep(0.030, 0.018, b)); c *= 1.0 - 0.6 * smoothstep(0.014, 0.0, abs(b - 0.032));
		vec3 d = vec3(0.80, 0.76, 0.62) * (0.66 + 0.30 * p.y) * (1.0 - 0.35 * smoothstep(0.5, 0.8, r));
		d *= 0.90 + 0.15 * vnoise(p * 9.0);
		float s = (an + 2.36) / 4.72;
		float in_ = step(0.0, s) * step(s, 1.0);
		d = mix(d, vec3(0.10, 0.50, 0.12), smoothstep(px, -px, abs(r - 0.68) - 0.030) * in_ * step(s, 0.45));
		d = mix(d, vec3(0.80, 0.50, 0.04), smoothstep(px, -px, abs(r - 0.68) - 0.030) * in_ * step(0.45, s) * step(s, 0.75));
		d = mix(d, vec3(0.80, 0.05, 0.02), smoothstep(px, -px, abs(r - 0.68) - 0.040) * in_ * step(0.75, s));
		float tk = abs(fract(s * 10.0 + 0.5) - 0.5) / 10.0 * 4.72 * r, t2 = abs(fract(s * 40.0 + 0.5) - 0.5) / 40.0 * 4.72 * r;
		d = mix(d, vec3(0.03), max(smoothstep(px, -px, max(tk - 0.014, abs(r - 0.56) - 0.075)), smoothstep(px, -px, max(t2 - 0.006, abs(r - 0.60) - 0.030))) * in_);
		float na = -2.36 + 4.72 * v + 0.02 * sin(clock * 31.0) * (0.3 + v);
		vec2 nd = vec2(sin(na), cos(na));
		for (int k = 0; k < 2; k++) {                                   // its shadow, itself
			vec2 q = p + (k == 0 ? vec2(-0.03, 0.05) : vec2(0.0));
			float t = dot(q, nd), w = abs(dot(q, vec2(nd.y, -nd.x)));
			float nn = max(w - 0.030 * (1.0 - clamp(t, 0.0, 0.7)), max(t - 0.62, -t - 0.20));
			d = mix(d, k == 0 ? d * 0.6 : vec3(0.40, 0.03, 0.02), smoothstep(px, -px, nn));
		}
		d = mix(d, brass(p * 12.0, vec3(0.5, 0.36, 0.14)), smoothstep(px, -px, r - 0.075));
		d += vec3(0.8, 0.9, 0.85) * smoothstep(0.05, 0.0, abs(length(p - vec2(0.12, -0.14)) - 0.74)) * smoothstep(0.1, 0.8, dot(p, vec2(-0.7, 0.7))) * 0.5;
		d *= 1.0 + 0.7 * hot;
		c = mix(c, d, smoothstep(px, -px, r - 0.79));
	} else if (kind == 1) {
		float px = fwidth(p.x) * 1.2, r = length(p);
		vec2 q = vec2(p.x * cos(spin) - p.y * sin(spin), p.x * sin(spin) + p.y * cos(spin));
		float an = atan(q.y, q.x);
		float sp = abs(fract(an / 1.2566) - 0.5) * 1.2566 * r;
		float ring = abs(r - 0.80 - 0.02 * cos(an * 10.0)) - 0.105, sk = max(sp - 0.055 - 0.05 * (0.8 - r), r - 0.8), hub = r - 0.20;
		float d = min(ring, min(sk, hub));
		a = smoothstep(px, -px, d);
		vec2 n = ring < sk && ring < hub ? p / r * clamp((r - 0.80) * 9.0, -1.0, 1.0) : (hub < sk ? p * 4.5 : vec2(0.0));
		vec3 red = mix(vec3(0.52, 0.045, 0.025), vec3(0.20, 0.07, 0.03), smoothstep(0.55, 0.75, vnoise(q * 6.0)));
		c = red * (0.35 + 0.75 * smoothstep(-0.9, 0.8, n.y - 0.4 * n.x)) + vec3(0.8, 0.6, 0.45) * smoothstep(0.2, 0.0, abs(n.y - 0.4 * n.x - 0.55)) * 0.45;
		c = mix(c, brass(p * 9.0, vec3(0.5, 0.45, 0.32)), smoothstep(px, -px, r - 0.09));
	} else {
		p *= vec2(1.0, 2.0); float px = fwidth(p.x) * 1.2;
		float g = box(p, vec2(0.80, 1.66), 0.30), cap = min(box(p - vec2(0.0, 1.72), vec2(0.92, 0.20), 0.06), box(p + vec2(0.0, 1.72), vec2(0.92, 0.20), 0.06));
		float x = clamp(p.x / 0.8, -1.0, 1.0), ro = sqrt(1.0 - x * x);
		float lv = -1.5 + 3.0 * clamp(v, 0.0, 1.0) + 0.05 * sin(p.x * 5.0 + clock * 2.6) + 0.03 * sin(p.x * 11.0 - clock * 4.0);
		float w = clock * 0.35 + heat_t * 0.4;
		vec2 q = vec2(asin(x) * 0.7, p.y);
		float n = vnoise(q * vec2(2.2, 1.4) + vec2(w * 0.4, -w)) * 0.6 + 0.4 * vnoise(q * vec2(5.0, 3.0) + vec2(-w, -w * 2.5));
		vec3 goo = GOO * (0.18 + 0.85 * n) * (0.55 + 0.6 * ro) * (1.0 + 0.18 * heat * beat) + vec3(0.6, 0.8, 0.15) * smoothstep(0.64, 0.75, n) * 0.5;
		for (int k = 0; k < 2; k++) {
			float s = 0.30 + 0.2 * float(k);
			vec2 b = q / s + vec2(3.0 * float(k), -w * 3.0);
			vec2 bi = floor(b); float h = ihash(bi);
			goo += vec3(0.5, 0.9, 0.3) * smoothstep(0.07, 0.0, abs(length(b - bi - 0.5) - 0.12 - 0.2 * h)) * step(h, 0.5) * 0.6;
		}
		c = mix(vec3(0.015, 0.040, 0.030) + vec3(0.02, 0.10, 0.03) * ro, goo, smoothstep(px, -px, p.y - lv));
		c += vec3(0.6, 1.0, 0.3) * smoothstep(0.08, 0.0, abs(p.y - lv)) * 0.6;
		c += vec3(0.80, 1.0, 0.9) * (smoothstep(0.06, 0.02, abs(x + 0.62)) * 0.45 + smoothstep(0.03, 0.01, abs(x - 0.75)) * 0.25);
		a = smoothstep(px, -px, g) * 0.96;
		float band = min(abs(p.y - 0.55), abs(p.y + 0.55)) - 0.05;
		vec3 br = vec3(0.50, 0.34, 0.12) * (0.25 + 0.85 * ro) + vec3(0.7, 0.6, 0.4) * smoothstep(0.12, 0.0, abs(x + 0.45)) * 0.5;
		c = mix(c, br * 0.8, smoothstep(px, -px, max(band, g)));
		float k = smoothstep(px, -px, cap);
		c = mix(c, br * (0.8 + 0.3 * step(0.0, sin(p.x * 30.0))), k); a = max(a, k);
	}
	ALBEDO = shown(c); ALPHA = a;
}
